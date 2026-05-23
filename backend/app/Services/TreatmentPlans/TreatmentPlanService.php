<?php

namespace App\Services\TreatmentPlans;

use App\Models\DentalChartItem;
use App\Models\Patient;
use App\Models\ServiceCatalogItem;
use App\Models\TreatmentPlan;
use App\Models\TreatmentPlanItem;
use App\Models\TreatmentPlanStage;
use App\Models\User;
use App\Models\Visit;
use App\Models\VisitTooth;
use App\Services\Accounting\AccountingService;
use App\Services\AuditLogService;
use App\Support\Audit\AuditEvent;
use Illuminate\Support\Arr;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

final class TreatmentPlanService
{
    public function __construct(
        private readonly AuditLogService $auditLogService,
        private readonly AccountingService $accountingService,
    ) {}

    public function create(array $data, ?User $actor): TreatmentPlan
    {
        return DB::transaction(function () use ($data, $actor): TreatmentPlan {
            $patient = $this->patientFrom($data);
            $plan = TreatmentPlan::query()->create([
                'patient_id' => $patient->id,
                'doctor_id' => $data['doctor_id'] ?? null,
                'branch_id' => $data['branch_id'] ?? $patient->branch_id,
                'plan_number' => $this->planNumber(),
                'title' => $data['title'],
                'diagnosis' => $data['diagnosis'] ?? null,
                'summary' => $data['summary'] ?? null,
                'priority' => $data['priority'] ?? 'normal',
                'status' => $data['status'] ?? 'draft',
                'approval_status' => $data['approval_status'] ?? 'draft',
                'notes' => $data['notes'] ?? null,
                'created_by' => $actor?->id,
                'updated_by' => $actor?->id,
                'sync_version' => 1,
            ]);

            $this->syncStages($plan, $data['stages'] ?? []);
            $this->syncItems($plan, $data['items'] ?? []);
            $this->recalculate($plan);
            $this->record('treatment_plans.created', $plan->refresh(), $actor);

            return $this->load($plan);
        });
    }

    public function update(TreatmentPlan $plan, array $data, ?User $actor): TreatmentPlan
    {
        return DB::transaction(function () use ($plan, $data, $actor): TreatmentPlan {
            $payload = Arr::only($data, [
                'doctor_id',
                'branch_id',
                'title',
                'diagnosis',
                'summary',
                'priority',
                'status',
                'approval_status',
                'notes',
            ]);

            if (isset($data['patient_uuid']) || isset($data['patient_id'])) {
                $payload['patient_id'] = $this->patientFrom($data)->id;
            }

            if ($payload !== []) {
                $payload['updated_by'] = $actor?->id;
                $payload['sync_version'] = $plan->sync_version + 1;
                $plan->fill($payload)->save();
            }

            if (array_key_exists('stages', $data)) {
                $this->syncStages($plan->refresh(), $data['stages'] ?? []);
            }

            if (array_key_exists('items', $data)) {
                $this->syncItems($plan->refresh(), $data['items'] ?? []);
            }

            $this->recalculate($plan->refresh());
            $this->record('treatment_plans.updated', $plan->refresh(), $actor);

            return $this->load($plan);
        });
    }

    public function delete(TreatmentPlan $plan, ?User $actor): void
    {
        DB::transaction(function () use ($plan, $actor): void {
            $plan->items()->delete();
            $plan->delete();
            $this->record('treatment_plans.deleted', $plan, $actor);
        });
    }

    public function submit(TreatmentPlan $plan, array $data, ?User $actor): TreatmentPlan
    {
        return $this->transition($plan, $actor, [
            'status' => 'proposed',
            'approval_status' => 'pending',
            'submitted_at' => now(),
            'approval_note' => $data['note'] ?? $plan->approval_note,
        ], 'treatment_plans.submitted');
    }

    public function approve(TreatmentPlan $plan, array $data, ?User $actor): TreatmentPlan
    {
        return $this->transition($plan, $actor, [
            'status' => 'approved',
            'approval_status' => 'approved',
            'approved_at' => now(),
            'rejected_at' => null,
            'approval_note' => $data['note'] ?? $plan->approval_note,
        ], 'treatment_plans.approved');
    }

    public function reject(TreatmentPlan $plan, array $data, ?User $actor): TreatmentPlan
    {
        return $this->transition($plan, $actor, [
            'status' => 'draft',
            'approval_status' => 'rejected',
            'rejected_at' => now(),
            'approval_note' => $data['note'] ?? $plan->approval_note,
        ], 'treatment_plans.rejected');
    }

    public function patientAccept(TreatmentPlan $plan, array $data, ?User $actor): TreatmentPlan
    {
        return $this->transition($plan, $actor, [
            'status' => $plan->status === 'approved' ? 'in_progress' : $plan->status,
            'approval_status' => 'patient_approved',
            'patient_approved_at' => now(),
            'approval_note' => $data['note'] ?? $plan->approval_note,
        ], 'treatment_plans.patient_approved');
    }

    public function completeItem(TreatmentPlan $plan, TreatmentPlanItem $item, array $data, ?User $actor): TreatmentPlan
    {
        if ($item->treatment_plan_id !== $plan->id) {
            throw ValidationException::withMessages(['item' => ['Treatment plan item does not belong to this plan.']]);
        }

        return DB::transaction(function () use ($plan, $item, $data, $actor): TreatmentPlan {
            $visitId = $this->visitId($data);
            if ($visitId !== null) {
                $visit = Visit::query()->find($visitId);
                if (! $visit || (int) $visit->patient_id !== (int) $plan->patient_id) {
                    throw ValidationException::withMessages(['visit_id' => ['The selected visit does not belong to this treatment plan patient.']]);
                }
            }

            $item->forceFill([
                'visit_id' => $visitId ?? $item->visit_id,
                'status' => 'completed',
                'completed_at' => now(),
                'notes' => $data['notes'] ?? $item->notes,
                'sync_version' => $item->sync_version + 1,
            ])->save();

            if ($item->dental_chart_item_id) {
                DentalChartItem::query()
                    ->whereKey($item->dental_chart_item_id)
                    ->update([
                        'status' => 'completed',
                        'visit_id' => $visitId,
                        'updated_by' => $actor?->id,
                        'updated_at' => now(),
                    ]);
            }

            if ($visitId !== null) {
                $this->syncCompletedItemToVisitTooth($item->refresh(), $visitId);
            }

            $this->recalculate($plan->refresh());
            $this->record('treatment_plans.item_completed', $plan->refresh(), $actor, [
                'item_id' => $item->id,
                'item_uuid' => $item->uuid,
                'visit_id' => $visitId,
            ]);

            return $this->load($plan);
        });
    }

    public function createInvoice(TreatmentPlan $plan, ?User $actor)
    {
        $plan = $this->load($plan);
        $items = $plan->items
            ->filter(fn (TreatmentPlanItem $item): bool => $this->isInvoiceableCompletedTreatmentItem($item))
            ->map(fn (TreatmentPlanItem $item): array => [
                'treatment_plan_item_id' => $item->id,
                'service_id' => $item->service_id,
                'visit_id' => $item->visit_id,
                'tooth_number' => $item->tooth_number,
                'surface' => $item->surface,
                'description' => $item->description,
                'quantity' => (float) $item->quantity,
                'unit_price' => (float) $item->unit_price,
                'discount_value' => (float) $item->discount_value,
                'tax_value' => (float) $item->tax_value,
            ])
            ->values()
            ->all();

        if ($items === []) {
            throw ValidationException::withMessages([
                'items' => ['At least one completed treatment service linked to a completed visit is required to create an invoice.'],
            ]);
        }

        $invoice = $this->accountingService->createInvoice([
            'patient_id' => $plan->patient_id,
            'doctor_id' => $plan->doctor_id,
            'branch_id' => $plan->branch_id,
            'invoice_date' => now()->toISOString(),
            'notes' => 'Generated from treatment plan '.$plan->plan_number,
            'items' => $items,
        ], $actor);

        $this->record('treatment_plans.invoice_created', $plan, $actor, ['invoice_id' => $invoice->id]);

        return $invoice;
    }

    private function isInvoiceableCompletedTreatmentItem(TreatmentPlanItem $item): bool
    {
        return $item->status === 'completed'
            && $item->service_id !== null
            && $item->visit_id !== null
            && $item->visit?->status === 'completed';
    }

    private function transition(TreatmentPlan $plan, ?User $actor, array $payload, string $event): TreatmentPlan
    {
        return DB::transaction(function () use ($plan, $actor, $payload, $event): TreatmentPlan {
            $payload['updated_by'] = $actor?->id;
            $payload['sync_version'] = $plan->sync_version + 1;
            $plan->fill($payload)->save();
            $this->recalculate($plan->refresh(), keepStatus: true);
            $this->record($event, $plan->refresh(), $actor);

            return $this->load($plan);
        });
    }

    private function syncStages(TreatmentPlan $plan, array $stages): void
    {
        if ($stages === []) {
            $stages = [['name' => 'Treatment', 'sequence' => 1, 'status' => 'planned']];
        }

        $seen = [];
        foreach ($stages as $index => $stage) {
            $uuid = $stage['uuid'] ?? null;
            $model = $uuid
                ? $plan->stages()->where('uuid', $uuid)->first()
                : null;
            $model ??= new TreatmentPlanStage(['treatment_plan_id' => $plan->id]);
            if ($uuid && ! $model->exists) {
                $model->forceFill(['uuid' => $uuid]);
            }
            $model->fill([
                'name' => $stage['name'] ?? 'Treatment',
                'sequence' => (int) ($stage['sequence'] ?? ($index + 1)),
                'status' => $stage['status'] ?? 'planned',
                'planned_start_at' => isset($stage['planned_start_at']) ? Carbon::parse($stage['planned_start_at']) : null,
                'planned_end_at' => isset($stage['planned_end_at']) ? Carbon::parse($stage['planned_end_at']) : null,
                'completed_at' => ($stage['status'] ?? null) === 'completed' ? ($model->completed_at ?? now()) : null,
                'notes' => $stage['notes'] ?? null,
                'sync_version' => $model->exists ? $model->sync_version + 1 : 1,
            ])->save();
            $seen[] = $model->id;
        }

        $plan->stages()->whereNotIn('id', $seen)->delete();
    }

    private function syncItems(TreatmentPlan $plan, array $items): void
    {
        $stages = $plan->stages()->get();
        $seen = [];

        foreach ($items as $item) {
            $model = isset($item['uuid'])
                ? $plan->items()->where('uuid', $item['uuid'])->first()
                : null;
            $model ??= new TreatmentPlanItem([
                'treatment_plan_id' => $plan->id,
                'patient_id' => $plan->patient_id,
            ]);
            if (($item['uuid'] ?? null) && ! $model->exists) {
                $model->forceFill(['uuid' => $item['uuid']]);
            }

            $quantity = $this->money($item['quantity'] ?? 1);
            $service = $this->serviceFrom($item);
            $unitPrice = $this->money($item['unit_price'] ?? $service?->default_unit_price ?? 0);
            if ($service && $unitPrice <= 0 && (float) $service->default_unit_price > 0) {
                $unitPrice = $this->money($service->default_unit_price);
            }
            $discount = $this->money($item['discount_value'] ?? 0);
            $tax = $this->money($item['tax_value'] ?? 0);
            $stageId = $this->stageId($stages, $item);
            $dentalChartItem = $this->dentalChartItemFor($item, $plan);
            $dentalChartItemId = $dentalChartItem?->id;
            $description = $item['description'] ?? $service?->name;
            if (! $description) {
                throw ValidationException::withMessages(['items.*.description' => ['A treatment description or service is required.']]);
            }

            $model->fill([
                'stage_id' => $stageId,
                'patient_id' => $plan->patient_id,
                'dental_chart_item_id' => $dentalChartItemId,
                'visit_id' => $this->visitId($item),
                'service_id' => $service?->id,
                'tooth_number' => $item['tooth_number'] ?? null,
                'surface' => $item['surface'] ?? null,
                'treatment_code' => $item['treatment_code'] ?? $service?->code,
                'description' => $description,
                'priority' => $item['priority'] ?? 'normal',
                'status' => $item['status'] ?? 'planned',
                'quantity' => $quantity,
                'unit_price' => $unitPrice,
                'discount_value' => $discount,
                'tax_value' => $tax,
                'estimated_total' => $this->money(max(0, $quantity * $unitPrice - $discount + $tax)),
                'completed_at' => ($item['status'] ?? null) === 'completed' ? ($model->completed_at ?? now()) : null,
                'notes' => $item['notes'] ?? null,
                'sync_version' => $model->exists ? $model->sync_version + 1 : 1,
            ])->save();
            $seen[] = $model->id;

            if ($dentalChartItem) {
                $dentalStatus = in_array($dentalChartItem->status, ['current', 'follow_up'], true)
                    ? 'planned'
                    : $dentalChartItem->status;

                $dentalChartItem->forceFill([
                    'treatment_plan_item_id' => $model->id,
                    'status' => $dentalStatus,
                    'updated_at' => now(),
                ])->save();
            }
        }

        $plan->items()->whereNotIn('id', $seen)->delete();
    }

    private function recalculate(TreatmentPlan $plan, bool $keepStatus = false): void
    {
        $items = $plan->items()->get();
        $total = $items->sum(fn (TreatmentPlanItem $item): float => (float) $item->estimated_total);
        $count = $items->count();
        $completed = $items->where('status', 'completed')->count();
        $progress = $count === 0 ? 0 : (int) round(($completed / $count) * 100);
        $status = $plan->status;

        if (! $keepStatus && $count > 0 && $completed === $count) {
            $status = 'completed';
        } elseif (! $keepStatus && $status === 'approved' && $completed > 0) {
            $status = 'in_progress';
        }

        $plan->forceFill([
            'estimated_total' => $this->money($total),
            'progress_percent' => $progress,
            'status' => $status,
            'completed_at' => $status === 'completed' ? ($plan->completed_at ?? now()) : null,
        ])->save();

        foreach ($plan->stages()->with('items')->get() as $stage) {
            $stageItems = $stage->items;
            $stageStatus = match (true) {
                $stageItems->isNotEmpty() && $stageItems->every(fn ($item): bool => $item->status === 'completed') => 'completed',
                $stageItems->contains(fn ($item): bool => in_array($item->status, ['accepted', 'in_progress', 'completed'], true)) => 'in_progress',
                default => $stage->status,
            };
            $stage->forceFill([
                'status' => $stageStatus,
                'completed_at' => $stageStatus === 'completed' ? ($stage->completed_at ?? now()) : null,
            ])->save();
        }
    }

    private function patientFrom(array $data): Patient
    {
        $patient = isset($data['patient_id']) ? Patient::query()->find($data['patient_id']) : null;
        if (! $patient && isset($data['patient_uuid'])) {
            $patient = Patient::query()->where('uuid', $data['patient_uuid'])->first();
        }
        if (! $patient) {
            throw ValidationException::withMessages(['patient_id' => ['A patient is required for the treatment plan.']]);
        }

        return $patient;
    }

    private function dentalChartItemId(array $item): ?int
    {
        if (isset($item['dental_chart_item_id'])) {
            return (int) $item['dental_chart_item_id'];
        }
        if (isset($item['dental_chart_item_uuid'])) {
            return DentalChartItem::query()->where('uuid', $item['dental_chart_item_uuid'])->value('id');
        }

        return null;
    }

    private function dentalChartItemFor(array $item, TreatmentPlan $plan): ?DentalChartItem
    {
        $id = $this->dentalChartItemId($item);
        if ($id === null) {
            return null;
        }

        $chartItem = DentalChartItem::query()->find($id);
        if (! $chartItem) {
            return null;
        }

        if ((int) $chartItem->patient_id !== (int) $plan->patient_id) {
            throw ValidationException::withMessages([
                'items.*.dental_chart_item_id' => ['The selected diagnosis does not belong to this treatment plan patient.'],
            ]);
        }

        return $chartItem;
    }

    private function visitId(array $item): ?int
    {
        if (isset($item['visit_id'])) {
            return (int) $item['visit_id'];
        }
        if (isset($item['visit_uuid'])) {
            return Visit::query()->where('uuid', $item['visit_uuid'])->value('id');
        }

        return null;
    }

    private function serviceFrom(array $item): ?ServiceCatalogItem
    {
        if (empty($item['service_id'])) {
            return null;
        }

        return ServiceCatalogItem::query()->find((int) $item['service_id']);
    }

    private function syncCompletedItemToVisitTooth(TreatmentPlanItem $item, int $visitId): void
    {
        if (! $item->service_id && ! $item->treatment_code) {
            return;
        }

        $query = VisitTooth::query()
            ->where('visit_id', $visitId)
            ->where('tooth_number', $item->tooth_number ?? '')
            ->where(function ($query) use ($item): void {
                if ($item->service_id) {
                    $query->where('service_id', $item->service_id);
                } else {
                    $query->where('treatment_code', $item->treatment_code);
                }
            });

        $visitTooth = $query->first() ?? new VisitTooth([
            'visit_id' => $visitId,
            'tooth_number' => $item->tooth_number ?: 'general',
        ]);

        $visitTooth->fill([
            'treatment_plan_item_id' => $item->id,
            'dental_chart_item_id' => $item->dental_chart_item_id,
            'surface' => $item->surface,
            'treatment_code' => $item->treatment_code,
            'service_id' => $item->service_id,
            'proposed_unit_price' => $item->unit_price,
            'notes' => $item->notes,
        ])->save();
    }

    private function stageId($stages, array $item): ?int
    {
        if (isset($item['stage_uuid'])) {
            return $stages->firstWhere('uuid', $item['stage_uuid'])?->id;
        }
        if (isset($item['stage_sequence'])) {
            return $stages->firstWhere('sequence', (int) $item['stage_sequence'])?->id;
        }

        return $stages->first()?->id;
    }

    public function load(TreatmentPlan $plan): TreatmentPlan
    {
        return $plan->refresh()->load([
            'patient',
            'doctor',
            'stages',
            'items.stage',
            'items.patient',
            'items.visit',
            'items.service',
            'items.dentalChartItem',
            'items.invoiceItems.invoice.payments',
        ]);
    }

    private function planNumber(): string
    {
        return 'TP-'.now()->format('Ymd').'-'.str_pad((string) (TreatmentPlan::query()->count() + 1), 4, '0', STR_PAD_LEFT);
    }

    private function money(mixed $value): float
    {
        return round((float) $value, 2);
    }

    private function record(string $event, TreatmentPlan $plan, ?User $actor, array $properties = []): void
    {
        $this->auditLogService->record(
            new AuditEvent($event, TreatmentPlan::class, (string) $plan->id, [
                'patient_id' => $plan->patient_id,
                'status' => $plan->status,
                'approval_status' => $plan->approval_status,
                'progress_percent' => $plan->progress_percent,
                'sync_version' => $plan->sync_version,
                ...$properties,
            ]),
            $actor,
        );
    }
}
