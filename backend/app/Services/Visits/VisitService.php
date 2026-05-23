<?php

namespace App\Services\Visits;

use App\Models\Appointment;
use App\Models\ClinicalLabCase;
use App\Models\DentalChartItem;
use App\Models\Patient;
use App\Models\ServiceCatalogItem;
use App\Models\ToothEvent;
use App\Models\TreatmentPlan;
use App\Models\TreatmentPlanItem;
use App\Models\User;
use App\Models\Visit;
use App\Models\VisitTooth;
use App\Services\AuditLogService;
use App\Services\Patients\PatientStatusPolicyService;
use App\Support\Audit\AuditEvent;
use App\Support\Permissions\PermissionKey;
use Illuminate\Auth\Access\AuthorizationException;
use Illuminate\Support\Arr;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

final class VisitService
{
    private const VISIT_FIELDS = [
        'patient_id',
        'doctor_id',
        'appointment_id',
        'branch_id',
        'visit_date',
        'chief_complaint',
        'diagnosis',
        'treatment_done',
        'clinical_notes',
        'next_visit_recommendation',
        'status',
    ];

    public function __construct(
        private readonly AuditLogService $auditLogService,
        private readonly PatientStatusPolicyService $patientStatusPolicy,
    ) {}

    public function create(array $data, ?User $actor): Visit
    {
        return DB::transaction(function () use ($data, $actor): Visit {
            $payload = $this->normalize($data);
            $payload['status'] ??= 'draft';
            $payload['created_by'] = $actor?->id;
            $payload['updated_by'] = $actor?->id;
            $payload['sync_version'] = 1;

            $patient = $this->patientForPayload($payload);
            if ($patient) {
                $this->patientStatusPolicy->assertCareAllowed($patient, $actor, $data);
            }

            $visit = Visit::query()->create($payload);
            $this->syncTeeth($visit, $data['teeth'] ?? [], $actor);
            $this->linkAppointment($visit);
            $this->recordToothEvents($visit, 'note', $actor);
            $this->record('visits.created', $visit, $actor);
            if ($patient) {
                $this->patientStatusPolicy->recordCareOverride(
                    $patient,
                    'visits.create',
                    Visit::class,
                    (string) $visit->id,
                    $actor,
                    $data,
                    ['visit_uuid' => $visit->uuid],
                );
            }

            return $visit->load(['patient', 'doctor', 'appointment', 'teeth.service', 'teeth.treatmentPlanItem', 'teeth.dentalChartItem', 'teeth.clinicalLabCase']);
        });
    }

    public function update(Visit $visit, array $data, ?User $actor): Visit
    {
        return DB::transaction(function () use ($visit, $data, $actor): Visit {
            $payload = $this->normalize($data, $visit);
            $patient = null;
            if ($payload !== [] || array_key_exists('teeth', $data)) {
                $patient = $this->patientForPayload($payload, $visit);
                if ($patient) {
                    $this->patientStatusPolicy->assertCareAllowed($patient, $actor, $data);
                }
            }

            if ($payload !== []) {
                $payload['updated_by'] = $actor?->id;
                $payload['sync_version'] = $visit->sync_version + 1;
                $visit->fill($payload)->save();
            }

            if (array_key_exists('teeth', $data)) {
                $this->syncTeeth($visit, $data['teeth'] ?? [], $actor);
            }

            if ($patient) {
                $this->patientStatusPolicy->recordCareOverride(
                    $patient,
                    'visits.update',
                    Visit::class,
                    (string) $visit->id,
                    $actor,
                    $data,
                    ['visit_uuid' => $visit->uuid],
                );
            }

            if (($payload['status'] ?? null) === 'cancelled') {
                $this->releaseVisitTreatmentPlanLinks($visit->refresh(), $actor);
            }

            $this->linkAppointment($visit->refresh());
            $this->record('visits.updated', $visit, $actor, ['changed' => array_keys($payload)]);

            return $visit->refresh()->load(['patient', 'doctor', 'appointment', 'teeth.service', 'teeth.treatmentPlanItem', 'teeth.dentalChartItem', 'teeth.clinicalLabCase']);
        });
    }

    public function complete(Visit $visit, array $data, ?User $actor): Visit
    {
        return DB::transaction(function () use ($visit, $data, $actor): Visit {
            $this->assertLabWorkReadyForVisitCompletion($visit->refresh());

            $payload = Arr::only($data, ['clinical_notes', 'treatment_done']);
            $payload['status'] = 'completed';
            $payload['updated_by'] = $actor?->id;
            $payload['sync_version'] = $visit->sync_version + 1;
            $visit->fill($payload)->save();

            $this->recordToothEvents($visit->refresh()->load('teeth'), 'treatment', $actor);
            $this->syncDentalChart($visit, $actor);
            $this->completeTreatmentPlanItems($visit, $actor);
            $this->completeAppointment($visit);
            $this->record('visits.completed', $visit, $actor);

            return $visit->refresh()->load(['patient', 'doctor', 'appointment', 'teeth.service', 'teeth.treatmentPlanItem', 'teeth.dentalChartItem', 'teeth.clinicalLabCase']);
        });
    }

    public function delete(Visit $visit, ?User $actor): void
    {
        DB::transaction(function () use ($visit, $actor): void {
            $this->releaseVisitTreatmentPlanLinks($visit, $actor);
            $visit->delete();
            $this->record('visits.deleted', $visit, $actor);
        });
    }

    private function normalize(array $data, ?Visit $visit = null): array
    {
        if (isset($data['patient_uuid'])) {
            $patient = Patient::query()->where('uuid', $data['patient_uuid'])->first();
            if ($patient) {
                $data['patient_id'] = $patient->id;
            }
        }

        if (isset($data['appointment_uuid'])) {
            $appointment = Appointment::query()->where('uuid', $data['appointment_uuid'])->first();
            if ($appointment) {
                $data['appointment_id'] = $appointment->id;
                $data['patient_id'] ??= $appointment->patient_id;
                $data['branch_id'] ??= $appointment->branch_id;
                $data['doctor_id'] ??= $appointment->doctor_id;
            }
        }

        $payload = Arr::only($data, self::VISIT_FIELDS);

        if (! $visit && ! isset($payload['patient_id'])) {
            throw ValidationException::withMessages([
                'patient_id' => ['A patient is required for the visit.'],
            ]);
        }

        if (array_key_exists('visit_date', $payload)) {
            $payload['visit_date'] = Carbon::parse($payload['visit_date']);
        }

        return $payload;
    }

    private function patientForPayload(array $payload, ?Visit $visit = null): ?Patient
    {
        $patientId = $payload['patient_id'] ?? $visit?->patient_id;
        if (! $patientId) {
            return null;
        }

        if ($visit?->relationLoaded('patient') && (int) $visit->patient_id === (int) $patientId) {
            return $visit->patient;
        }

        return Patient::query()->find((int) $patientId);
    }

    private function syncTeeth(Visit $visit, array $teeth, ?User $actor): void
    {
        $existingLinkedTeeth = $visit->teeth()
            ->whereNotNull('treatment_plan_item_id')
            ->get();
        $incomingPlanItemIds = collect($teeth)
            ->pluck('treatment_plan_item_id')
            ->filter(fn ($id): bool => $id !== null && $id !== '')
            ->map(fn ($id): int => (int) $id)
            ->unique()
            ->values();

        $removedLinkedTeeth = $existingLinkedTeeth
            ->filter(fn (VisitTooth $tooth): bool => ! $incomingPlanItemIds->contains((int) $tooth->treatment_plan_item_id))
            ->values();
        $this->releaseTreatmentPlanLinksFromTeeth($visit, $removedLinkedTeeth);

        $previousStatusByPlanItemId = $existingLinkedTeeth
            ->filter(fn (VisitTooth $tooth): bool => $tooth->previous_treatment_plan_item_status !== null)
            ->mapWithKeys(fn (VisitTooth $tooth): array => [
                (int) $tooth->treatment_plan_item_id => $tooth->previous_treatment_plan_item_status,
            ]);
        $linkedPlanIds = [];

        $visit->teeth()->delete();

        foreach ($teeth as $tooth) {
            $payload = Arr::only($tooth, [
                'tooth_number',
                'treatment_plan_item_id',
                'previous_treatment_plan_item_status',
                'dental_chart_item_id',
                'clinical_lab_case_id',
                'surface',
                'surface_count',
                'condition_before',
                'condition_after',
                'severity',
                'material_type',
                'is_emergency_override',
                'emergency_override_reason',
                'treatment_code',
                'service_id',
                'proposed_unit_price',
                'notes',
            ]);
            if (empty($payload['clinical_lab_case_id']) && ! empty($tooth['clinical_lab_case_uuid'])) {
                $payload['clinical_lab_case_id'] = ClinicalLabCase::query()
                    ->where('uuid', $tooth['clinical_lab_case_uuid'])
                    ->value('id');
            }
            $payload['is_emergency_override'] = (bool) ($payload['is_emergency_override'] ?? false);
            if (array_key_exists('emergency_override_reason', $payload) && $payload['emergency_override_reason'] !== null) {
                $payload['emergency_override_reason'] = trim((string) $payload['emergency_override_reason']);
            }
            $payload['surface_count'] ??= $this->surfaceCountFrom($payload['surface'] ?? null);
            $payload['severity'] ??= $this->severityFromCondition($payload['condition_before'] ?? null);

            if (! empty($payload['service_id'])) {
                $service = ServiceCatalogItem::query()->with('pricingRules')->find($payload['service_id']);
                if ($service) {
                    $payload['treatment_code'] ??= $service->code;
                    if (! array_key_exists('proposed_unit_price', $payload) || $payload['proposed_unit_price'] === null || (float) $payload['proposed_unit_price'] <= 0) {
                        $payload['proposed_unit_price'] = $this->priceForTooth($service, $visit, $payload);
                    }
                }
            }

            if (! empty($payload['treatment_plan_item_id'])) {
                $planItem = TreatmentPlanItem::query()->find($payload['treatment_plan_item_id']);
                if (! $planItem || (int) $planItem->patient_id !== (int) $visit->patient_id) {
                    throw ValidationException::withMessages([
                        'teeth.*.treatment_plan_item_id' => ['The selected treatment plan item does not belong to this visit patient.'],
                    ]);
                }
                $planItem->loadMissing('plan');
                $this->assertExecutableTreatmentPlanItem($planItem);

                $payload['dental_chart_item_id'] ??= $planItem->dental_chart_item_id;
                $payload['service_id'] ??= $planItem->service_id;
                $payload['treatment_code'] ??= $planItem->treatment_code;
                $payload['surface'] ??= $planItem->surface;
                $payload['proposed_unit_price'] ??= $planItem->unit_price;
                $payload['is_emergency_override'] = false;
                $payload['emergency_override_reason'] = null;
                $payload['previous_treatment_plan_item_status'] = $this->previousStatusForPlanItem(
                    $planItem,
                    $visit,
                    $previousStatusByPlanItemId->get((int) $planItem->id),
                );

                if ($visit->status !== 'cancelled') {
                    $planItem->forceFill([
                        'visit_id' => $visit->id,
                        'status' => $planItem->status === 'completed' ? 'completed' : 'in_progress',
                        'sync_version' => $planItem->sync_version + 1,
                    ])->save();
                    $linkedPlanIds[] = $planItem->treatment_plan_id;

                    if ($planItem->dental_chart_item_id) {
                        DentalChartItem::query()
                            ->whereKey($planItem->dental_chart_item_id)
                            ->whereNotIn('status', ['completed', 'historical'])
                            ->update([
                                'status' => 'in_progress',
                                'visit_id' => $visit->id,
                                'updated_by' => $visit->updated_by,
                                'updated_at' => now(),
                            ]);
                    }
                }
            } else {
                $this->assertEmergencyOverrideIfTreatmentWithoutPlan($payload, $actor);
            }

            $service = empty($payload['service_id'])
                ? null
                : ServiceCatalogItem::query()->find((int) $payload['service_id']);
            $labCase = $this->labCaseForVisitToothPayload($payload, $visit, $service);
            if ($labCase) {
                $payload['clinical_lab_case_id'] = $labCase->id;
                $this->syncLabCaseVisitLink($labCase, $payload, $visit);
            }

            $createdTooth = $visit->teeth()->create($payload);
            if ($createdTooth->is_emergency_override) {
                $this->record('visits.emergency_override', $visit, $actor, [
                    'visit_tooth_id' => $createdTooth->id,
                    'tooth_number' => $createdTooth->tooth_number,
                    'service_id' => $createdTooth->service_id,
                    'treatment_code' => $createdTooth->treatment_code,
                    'reason' => $createdTooth->emergency_override_reason,
                ]);
            }
        }

        foreach (array_unique($linkedPlanIds) as $planId) {
            $this->recalculateTreatmentPlan($planId);
        }
    }

    private function priceForTooth(ServiceCatalogItem $service, Visit $visit, array $tooth): float
    {
        $context = [
            'tooth_type' => $this->toothTypeFromNumber((string) ($tooth['tooth_number'] ?? '')),
            'surface_count' => $tooth['surface_count'] ?? $this->surfaceCountFrom($tooth['surface'] ?? null),
            'severity' => $tooth['severity'] ?? null,
            'doctor_id' => $visit->doctor_id,
            'branch_id' => $visit->branch_id,
            'material_type' => isset($tooth['material_type']) && trim((string) $tooth['material_type']) !== ''
                ? mb_strtolower(trim((string) $tooth['material_type']))
                : null,
        ];

        $best = $service->pricingRules
            ->filter(fn ($rule): bool => $rule->is_active && $this->pricingRuleMatches($rule, $context))
            ->sort(fn ($a, $b): int => [
                $this->pricingRuleSpecificity($b),
                (int) $b->priority,
                (int) $b->id,
            ] <=> [
                $this->pricingRuleSpecificity($a),
                (int) $a->priority,
                (int) $a->id,
            ])
            ->first();

        return (float) ($best?->unit_price ?? $service->default_unit_price);
    }

    private function pricingRuleMatches(object $rule, array $context): bool
    {
        if ($rule->tooth_type && $rule->tooth_type !== 'general' && $rule->tooth_type !== $context['tooth_type']) {
            return false;
        }
        foreach (['surface_count', 'severity', 'doctor_id', 'branch_id'] as $field) {
            if ($rule->{$field} !== null && (string) $rule->{$field} !== (string) ($context[$field] ?? '')) {
                return false;
            }
        }
        if ($rule->material_type && mb_strtolower((string) $rule->material_type) !== ($context['material_type'] ?? null)) {
            return false;
        }

        return true;
    }

    private function pricingRuleSpecificity(object $rule): int
    {
        $score = 0;
        foreach (['surface_count', 'severity', 'doctor_id', 'branch_id', 'material_type'] as $field) {
            if ($rule->{$field} !== null && $rule->{$field} !== '') {
                $score++;
            }
        }
        if ($rule->tooth_type && $rule->tooth_type !== 'general') {
            $score++;
        }

        return $score;
    }

    private function toothTypeFromNumber(string $toothNumber): string
    {
        $number = preg_replace('/\D/', '', $toothNumber) ?: '';
        if ($number === '') {
            return 'general';
        }

        $position = (int) substr($number, -1);
        if (in_array($position, [1, 2, 3], true)) {
            return 'anterior';
        }
        if (in_array($position, [4, 5], true)) {
            return ((int) $number >= 50 && (int) $number <= 85) ? 'molar' : 'premolar';
        }
        if (in_array($position, [6, 7, 8], true)) {
            return 'molar';
        }

        return 'general';
    }

    private function surfaceCountFrom(?string $surface): int
    {
        if ($surface === null || trim($surface) === '') {
            return 1;
        }
        $parts = preg_split('/[,\s;|]+/', trim($surface)) ?: [];
        $count = count(array_filter($parts, fn (string $part): bool => $part !== ''));

        return max(1, min(6, $count));
    }

    private function assertExecutableTreatmentPlanItem(TreatmentPlanItem $item): void
    {
        if (! $item->service_id) {
            throw ValidationException::withMessages([
                'teeth.*.treatment_plan_item_id' => ['The selected treatment plan item has no treatment service.'],
            ]);
        }

        if (in_array($item->status, ['completed', 'cancelled'], true)) {
            throw ValidationException::withMessages([
                'teeth.*.treatment_plan_item_id' => ['The selected treatment plan item is not open for execution.'],
            ]);
        }

        $plan = $item->plan;
        if (! $plan
            || ! in_array($plan->status, ['approved', 'in_progress'], true)
            || ! in_array($plan->approval_status, ['approved', 'patient_approved'], true)
        ) {
            throw ValidationException::withMessages([
                'teeth.*.treatment_plan_item_id' => ['Treatment can only be executed from an approved or patient-approved treatment plan.'],
            ]);
        }
    }

    private function assertEmergencyOverrideIfTreatmentWithoutPlan(array $payload, ?User $actor): void
    {
        if (! $this->hasTreatmentPayload($payload)) {
            return;
        }

        if (! $actor?->hasPermission(PermissionKey::VISITS_EMERGENCY_OVERRIDE)) {
            throw new AuthorizationException('You do not have permission to perform emergency treatment without a treatment plan.');
        }

        $reason = trim((string) ($payload['emergency_override_reason'] ?? ''));
        if (! (bool) ($payload['is_emergency_override'] ?? false) || mb_strlen($reason) < 10) {
            throw ValidationException::withMessages([
                'teeth.*.emergency_override_reason' => ['Emergency treatment without a treatment plan requires a clear reason.'],
            ]);
        }
    }

    private function hasTreatmentPayload(array $payload): bool
    {
        if (! empty($payload['service_id'])) {
            return true;
        }

        if (isset($payload['treatment_code']) && trim((string) $payload['treatment_code']) !== '') {
            return true;
        }

        return false;
    }

    private function labCaseForVisitToothPayload(array $payload, Visit $visit, ?ServiceCatalogItem $service): ?ClinicalLabCase
    {
        $case = null;
        if (! empty($payload['clinical_lab_case_id'])) {
            $case = ClinicalLabCase::query()->with(['service', 'treatmentPlanItem'])->find((int) $payload['clinical_lab_case_id']);
        }

        if (! $case && $service?->requires_lab_work) {
            $case = $this->matchingLabCaseForVisitTooth($payload, $visit, $service);
        }

        if (! $case) {
            return null;
        }

        $this->assertLabCaseMatchesVisitTooth($case, $payload, $visit, $service);

        return $case;
    }

    private function matchingLabCaseForVisitTooth(array $payload, Visit $visit, ServiceCatalogItem $service): ?ClinicalLabCase
    {
        return ClinicalLabCase::query()
            ->where('patient_id', $visit->patient_id)
            ->where('service_id', $service->id)
            ->whereNotIn('status', ['cancelled'])
            ->where(function ($query) use ($visit): void {
                $query->whereNull('visit_id')->orWhere('visit_id', $visit->id);
            })
            ->when(! empty($payload['treatment_plan_item_id']), function ($query) use ($payload): void {
                $query->where(function ($nested) use ($payload): void {
                    $nested->whereNull('treatment_plan_item_id')
                        ->orWhere('treatment_plan_item_id', (int) $payload['treatment_plan_item_id']);
                });
            })
            ->when(! empty($payload['tooth_number']), function ($query) use ($payload): void {
                $toothNumber = (string) $payload['tooth_number'];
                $query->where(function ($nested) use ($toothNumber): void {
                    $nested->where('tooth_number', $toothNumber)
                        ->orWhereJsonContains('tooth_numbers', $toothNumber);
                });
            })
            ->when(! empty($payload['surface']), fn ($query) => $query->where(function ($nested) use ($payload): void {
                $nested->whereNull('surface')->orWhere('surface', $payload['surface']);
            }))
            ->latest()
            ->first();
    }

    private function assertLabCaseMatchesVisitTooth(ClinicalLabCase $case, array $payload, Visit $visit, ?ServiceCatalogItem $service): void
    {
        if ((int) $case->patient_id !== (int) $visit->patient_id) {
            throw ValidationException::withMessages([
                'teeth.*.clinical_lab_case_id' => ['The selected lab case belongs to a different patient.'],
            ]);
        }

        if ($case->visit_id && (int) $case->visit_id !== (int) $visit->id) {
            throw ValidationException::withMessages([
                'teeth.*.clinical_lab_case_id' => ['The selected lab case belongs to a different visit.'],
            ]);
        }

        if ($service && $case->service_id && (int) $case->service_id !== (int) $service->id) {
            throw ValidationException::withMessages([
                'teeth.*.clinical_lab_case_id' => ['The selected lab case service does not match the visit tooth service.'],
            ]);
        }

        if (! empty($payload['treatment_plan_item_id']) && $case->treatment_plan_item_id && (int) $case->treatment_plan_item_id !== (int) $payload['treatment_plan_item_id']) {
            throw ValidationException::withMessages([
                'teeth.*.clinical_lab_case_id' => ['The selected lab case belongs to a different treatment plan item.'],
            ]);
        }

        if (! empty($payload['tooth_number']) && ! $this->labCaseContainsTooth($case, (string) $payload['tooth_number'])) {
            throw ValidationException::withMessages([
                'teeth.*.clinical_lab_case_id' => ['The selected lab case is not linked to this tooth.'],
            ]);
        }

        if (! empty($payload['surface']) && $case->surface && (string) $case->surface !== (string) $payload['surface']) {
            throw ValidationException::withMessages([
                'teeth.*.clinical_lab_case_id' => ['The selected lab case surface does not match this tooth surface.'],
            ]);
        }
    }

    private function syncLabCaseVisitLink(ClinicalLabCase $case, array $payload, Visit $visit): void
    {
        $updates = [];
        foreach ([
            'visit_id' => $visit->id,
            'doctor_id' => $visit->doctor_id,
            'service_id' => $payload['service_id'] ?? null,
            'treatment_plan_item_id' => $payload['treatment_plan_item_id'] ?? null,
            'dental_chart_item_id' => $payload['dental_chart_item_id'] ?? null,
            'tooth_number' => $payload['tooth_number'] ?? null,
            'surface' => $payload['surface'] ?? null,
        ] as $field => $value) {
            if ($value !== null && empty($case->{$field})) {
                $updates[$field] = $value;
            }
        }

        if (($case->tooth_numbers === null || $case->tooth_numbers === []) && ! empty($payload['tooth_number'])) {
            $updates['tooth_numbers'] = [(string) $payload['tooth_number']];
        }

        if ($updates !== []) {
            $updates['sync_version'] = $case->sync_version + 1;
            $updates['updated_at'] = now();
            $case->forceFill($updates)->save();
        }
    }

    private function assertLabWorkReadyForVisitCompletion(Visit $visit): void
    {
        $visit->loadMissing(['teeth.service', 'teeth.clinicalLabCase']);

        foreach ($visit->teeth as $tooth) {
            if (! $tooth->service?->requires_lab_work) {
                continue;
            }

            $case = $tooth->clinicalLabCase
                ?: $this->matchingLabCaseForVisitTooth([
                    'tooth_number' => $tooth->tooth_number,
                    'surface' => $tooth->surface,
                    'treatment_plan_item_id' => $tooth->treatment_plan_item_id,
                ], $visit, $tooth->service);

            if (! $case) {
                throw ValidationException::withMessages([
                    'teeth.*.clinical_lab_case_id' => ['Lab work services require a linked clinical lab case before completing the visit.'],
                ]);
            }

            if (! $tooth->clinical_lab_case_id) {
                $tooth->forceFill(['clinical_lab_case_id' => $case->id])->save();
                $this->syncLabCaseVisitLink($case, [
                    'service_id' => $tooth->service_id,
                    'treatment_plan_item_id' => $tooth->treatment_plan_item_id,
                    'dental_chart_item_id' => $tooth->dental_chart_item_id,
                    'tooth_number' => $tooth->tooth_number,
                    'surface' => $tooth->surface,
                ], $visit);
            }

            if (! $this->labCaseIsReceived($case)) {
                throw ValidationException::withMessages([
                    'teeth.*.clinical_lab_case_id' => ['Lab work must be received before completing this treatment.'],
                ]);
            }
        }
    }

    private function labCaseIsReceived(ClinicalLabCase $case): bool
    {
        return $case->received_at !== null
            || $case->delivered_at !== null
            || $case->fitted_at !== null
            || in_array($case->status, ['received', 'delivered', 'fitted'], true);
    }

    private function labCaseContainsTooth(ClinicalLabCase $case, string $toothNumber): bool
    {
        if ($case->tooth_number && (string) $case->tooth_number === $toothNumber) {
            return true;
        }

        return in_array($toothNumber, array_map('strval', $case->tooth_numbers ?? []), true);
    }

    private function severityFromCondition(?string $condition): ?string
    {
        return match ($condition) {
            'deep_caries', 'pulpitis', 'abscess', 'fracture', 'retreatment_needed' => 'urgent',
            'caries', 'gingivitis', 'periodontal_pocket' => 'medium',
            'healthy' => 'low',
            default => null,
        };
    }

    private function linkAppointment(Visit $visit): void
    {
        if (! $visit->appointment_id) {
            return;
        }

        Appointment::query()
            ->whereKey($visit->appointment_id)
            ->update([
                'visit_id' => $visit->id,
                'status' => match ($visit->status) {
                    'completed' => 'completed',
                    'cancelled' => 'cancelled',
                    default => 'in_treatment',
                },
                'updated_by' => $visit->updated_by,
                'updated_at' => now(),
            ]);
    }

    private function completeAppointment(Visit $visit): void
    {
        if (! $visit->appointment_id) {
            return;
        }

        Appointment::query()
            ->whereKey($visit->appointment_id)
            ->update([
                'visit_id' => $visit->id,
                'status' => 'completed',
                'updated_by' => $visit->updated_by,
                'updated_at' => now(),
            ]);
    }

    private function recordToothEvents(Visit $visit, string $eventType, ?User $actor): void
    {
        foreach ($visit->teeth as $tooth) {
            ToothEvent::query()->create([
                'patient_id' => $visit->patient_id,
                'tooth_number' => $tooth->tooth_number,
                'event_type' => $eventType,
                'old_value' => [
                    'condition_before' => $tooth->condition_before,
                    'surface' => $tooth->surface,
                ],
                'new_value' => [
                    'condition_after' => $tooth->condition_after,
                    'treatment_code' => $tooth->treatment_code,
                    'visit_uuid' => $visit->uuid,
                ],
                'visit_id' => $visit->id,
                'doctor_id' => $visit->doctor_id,
                'notes' => $tooth->notes ?? $visit->clinical_notes,
                'created_by' => $actor?->id,
            ]);
        }
    }

    private function syncDentalChart(Visit $visit, ?User $actor): void
    {
        foreach ($visit->teeth as $tooth) {
            if ($tooth->dental_chart_item_id) {
                DentalChartItem::query()
                    ->whereKey($tooth->dental_chart_item_id)
                    ->update([
                        'status' => 'completed',
                        'visit_id' => $visit->id,
                        'updated_by' => $actor?->id,
                        'updated_at' => now(),
                    ]);
                continue;
            }

            $conditionCode = $this->conditionCodeFor($tooth->condition_after, $tooth->treatment_code);
            if ($conditionCode === null) {
                continue;
            }

            DentalChartItem::query()->create([
                'patient_id' => $visit->patient_id,
                'tooth_number' => $tooth->tooth_number,
                'dentition_type' => ((int) substr($tooth->tooth_number, 0, 1)) >= 5 ? 'deciduous' : 'permanent',
                'surface' => $tooth->surface,
                'condition_code' => $conditionCode,
                'status' => 'completed',
                'severity' => 'medium',
                'color' => config("dental_chart.conditions.{$conditionCode}.color", '#16a34a'),
                'notes' => $tooth->notes ?? $visit->treatment_done,
                'visit_id' => $visit->id,
                'doctor_id' => $visit->doctor_id,
                'created_by' => $actor?->id,
                'updated_by' => $actor?->id,
                'sync_version' => 1,
            ]);
        }
    }

    private function completeTreatmentPlanItems(Visit $visit, ?User $actor): void
    {
        $planIds = [];

        foreach ($visit->teeth as $tooth) {
            if (! $tooth->treatment_plan_item_id) {
                continue;
            }

            $item = TreatmentPlanItem::query()->find($tooth->treatment_plan_item_id);
            if (! $item) {
                continue;
            }

            $item->forceFill([
                'visit_id' => $visit->id,
                'status' => 'completed',
                'completed_at' => now(),
                'sync_version' => $item->sync_version + 1,
                'updated_at' => now(),
            ])->save();
            $planIds[] = $item->treatment_plan_id;
        }

        foreach (array_unique($planIds) as $planId) {
            $this->recalculateTreatmentPlan($planId);
        }
    }

    private function releaseVisitTreatmentPlanLinks(Visit $visit, ?User $actor): void
    {
        $this->releaseTreatmentPlanLinksFromTeeth(
            $visit,
            $visit->teeth()->whereNotNull('treatment_plan_item_id')->get(),
            $actor,
        );
    }

    private function releaseTreatmentPlanLinksFromTeeth(Visit $visit, $teeth, ?User $actor = null): void
    {
        $planIds = [];

        foreach ($teeth as $tooth) {
            if (! $tooth->treatment_plan_item_id) {
                continue;
            }

            $item = TreatmentPlanItem::query()
                ->with('plan')
                ->find($tooth->treatment_plan_item_id);
            if (! $item || (int) $item->visit_id !== (int) $visit->id) {
                continue;
            }

            if ($item->invoiceItems()->exists()) {
                throw ValidationException::withMessages([
                    'teeth' => ['A treatment plan item with invoice history cannot be removed from its visit.'],
                ]);
            }

            $restoredStatus = $this->restorablePlanItemStatus(
                $tooth->previous_treatment_plan_item_status,
                $item,
            );
            $item->forceFill([
                'visit_id' => null,
                'status' => $restoredStatus,
                'completed_at' => null,
                'sync_version' => $item->sync_version + 1,
                'updated_at' => now(),
            ])->save();

            $this->resetDentalChartItemAfterVisitRelease($item, $tooth, $visit, $actor);
            $planIds[] = $item->treatment_plan_id;
        }

        foreach (array_unique($planIds) as $planId) {
            $this->recalculateTreatmentPlan($planId);
        }
    }

    private function previousStatusForPlanItem(TreatmentPlanItem $item, Visit $visit, ?string $storedStatus): string
    {
        if (in_array($storedStatus, ['planned', 'accepted'], true)) {
            return $storedStatus;
        }

        if (in_array($item->status, ['planned', 'accepted'], true)) {
            return $item->status;
        }

        if ((int) $item->visit_id === (int) $visit->id && $item->status === 'in_progress') {
            return $this->fallbackOpenPlanItemStatus($item);
        }

        return $this->fallbackOpenPlanItemStatus($item);
    }

    private function restorablePlanItemStatus(?string $storedStatus, TreatmentPlanItem $item): string
    {
        if (in_array($storedStatus, ['planned', 'accepted'], true)) {
            return $storedStatus;
        }

        return $this->fallbackOpenPlanItemStatus($item);
    }

    private function fallbackOpenPlanItemStatus(TreatmentPlanItem $item): string
    {
        $approvalStatus = $item->plan?->approval_status;

        return $approvalStatus === 'patient_approved' ? 'accepted' : 'planned';
    }

    private function resetDentalChartItemAfterVisitRelease(
        TreatmentPlanItem $item,
        VisitTooth $tooth,
        Visit $visit,
        ?User $actor,
    ): void {
        $dentalChartItemId = $tooth->dental_chart_item_id ?: $item->dental_chart_item_id;
        if (! $dentalChartItemId) {
            return;
        }

        DentalChartItem::query()
            ->whereKey($dentalChartItemId)
            ->where('visit_id', $visit->id)
            ->where('status', 'in_progress')
            ->update([
                'status' => $item->dental_chart_item_id ? 'planned' : 'current',
                'visit_id' => null,
                'updated_by' => $actor?->id ?? $visit->updated_by,
                'updated_at' => now(),
            ]);
    }

    private function recalculateTreatmentPlan(?int $planId): void
    {
        if (! $planId) {
            return;
        }

        $plan = TreatmentPlan::query()->with(['items', 'stages.items'])->find($planId);
        if (! $plan) {
            return;
        }

        $items = $plan->items;
        $count = $items->count();
        $completed = $items->where('status', 'completed')->count();
        $hasActiveProgress = $items->contains(
            fn (TreatmentPlanItem $item): bool => in_array($item->status, ['in_progress', 'completed'], true),
        );
        $status = $plan->status;

        if ($count > 0 && $completed === $count) {
            $status = 'completed';
        } elseif ($hasActiveProgress) {
            $status = 'in_progress';
        } elseif (in_array($status, ['in_progress', 'completed'], true)) {
            $status = in_array($plan->approval_status, ['approved', 'patient_approved'], true)
                ? 'approved'
                : $status;
        }

        $plan->forceFill([
            'progress_percent' => $count === 0 ? 0 : (int) round(($completed / $count) * 100),
            'status' => $status,
            'completed_at' => $status === 'completed' ? ($plan->completed_at ?? now()) : null,
        ])->save();

        foreach ($plan->stages as $stage) {
            $stageItems = $stage->items;
            $stageStatus = match (true) {
                $stageItems->isNotEmpty() && $stageItems->every(fn ($item): bool => $item->status === 'completed') => 'completed',
                $stageItems->contains(fn ($item): bool => in_array($item->status, ['in_progress', 'completed'], true)) => 'in_progress',
                in_array($stage->status, ['in_progress', 'completed'], true) => 'planned',
                default => $stage->status,
            };
            $stage->forceFill([
                'status' => $stageStatus,
                'completed_at' => $stageStatus === 'completed' ? ($stage->completed_at ?? now()) : null,
            ])->save();
        }
    }

    private function conditionCodeFor(?string $conditionAfter, ?string $treatmentCode): ?string
    {
        $conditions = array_keys(config('dental_chart.conditions'));
        foreach ([$conditionAfter, $treatmentCode] as $candidate) {
            if ($candidate && in_array($candidate, $conditions, true)) {
                return $candidate;
            }
        }

        return null;
    }

    private function record(string $event, Visit $visit, ?User $actor, array $properties = []): void
    {
        $this->auditLogService->record(
            new AuditEvent($event, Visit::class, (string) $visit->id, [
                'patient_id' => $visit->patient_id,
                'doctor_id' => $visit->doctor_id,
                'status' => $visit->status,
                'sync_version' => $visit->sync_version,
                ...$properties,
            ]),
            $actor,
        );
    }
}
