<?php

namespace App\Services\DentalChart;

use App\Http\Resources\DentalChartItemResource;
use App\Models\ClinicalAttachment;
use App\Models\ClinicalLabCase;
use App\Models\ClinicalNote;
use App\Models\ClinicalPrescription;
use App\Models\DentalChartItem;
use App\Models\DentalChartItemSurface;
use App\Models\InvoiceItem;
use App\Models\Patient;
use App\Models\Purchase;
use App\Models\ServiceCatalogItem;
use App\Models\Supplier;
use App\Models\ToothEvent;
use App\Models\TreatmentPlan;
use App\Models\TreatmentPlanItem;
use App\Models\User;
use App\Models\Visit;
use App\Models\VisitTooth;
use App\Rules\SafeAttachmentFile;
use App\Services\AuditLogService;
use App\Services\Inventory\InventoryService;
use App\Services\Security\DataAccessScope;
use App\Support\Audit\AuditEvent;
use App\Support\SafeStoragePath;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Arr;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Illuminate\Validation\ValidationException;

final class DentalChartService
{
    private const ITEM_FIELDS = [
        'tooth_number',
        'dentition_type',
        'surface',
        'condition_code',
        'status',
        'severity',
        'color',
        'notes',
        'visit_id',
        'treatment_plan_item_id',
        'doctor_id',
    ];

    public function __construct(
        private readonly AuditLogService $auditLogService,
        private readonly InventoryService $inventoryService,
        private readonly DataAccessScope $accessScope,
    ) {}

    public function createItem(Patient $patient, array $data, ?User $actor): DentalChartItem
    {
        return DB::transaction(function () use ($patient, $data, $actor): DentalChartItem {
            $payload = Arr::only($data, self::ITEM_FIELDS);
            $payload['patient_id'] = $patient->id;
            $payload['status'] ??= 'current';
            $payload['severity'] ??= 'medium';
            $payload['color'] ??= $this->conditionColor($payload['condition_code']);
            $payload['created_by'] = $actor?->id;
            $payload['updated_by'] = $actor?->id;
            $payload['sync_version'] = 1;

            $item = DentalChartItem::query()->create($payload);
            $this->syncSurfaces($item, $data['surfaces'] ?? null);

            $this->createEvent($patient, $item->tooth_number, [
                'event_type' => $this->eventTypeForItem($item),
                'new_value' => $item->toArray(),
                'visit_id' => $item->visit_id,
                'doctor_id' => $item->doctor_id,
                'notes' => $item->notes,
            ], $actor);

            $this->record('dental_chart.item_created', $item, $actor);

            return $item->load(['patient', 'surfaces']);
        });
    }

    public function updateItem(DentalChartItem $item, array $data, ?User $actor): DentalChartItem
    {
        return DB::transaction(function () use ($item, $data, $actor): DentalChartItem {
            $oldValue = $item->toArray();
            $payload = Arr::only($data, self::ITEM_FIELDS);

            if (array_key_exists('condition_code', $payload) && ! array_key_exists('color', $payload)) {
                $payload['color'] = $this->conditionColor($payload['condition_code']);
            }

            $payload['updated_by'] = $actor?->id;
            $payload['sync_version'] = $item->sync_version + 1;
            $item->fill($payload)->save();
            if (array_key_exists('surfaces', $data)) {
                $this->syncSurfaces($item->refresh(), $data['surfaces']);
            } elseif (array_key_exists('surface', $payload)) {
                $this->syncSurfaces($item->refresh(), null);
            }

            $this->createEvent($item->patient, $item->tooth_number, [
                'event_type' => 'status_change',
                'old_value' => $oldValue,
                'new_value' => $item->refresh()->toArray(),
                'visit_id' => $item->visit_id,
                'doctor_id' => $item->doctor_id,
                'notes' => $item->notes,
            ], $actor);

            $this->record('dental_chart.item_updated', $item, $actor);

            return $item->load(['patient', 'surfaces']);
        });
    }

    public function deleteItem(DentalChartItem $item, ?User $actor): void
    {
        DB::transaction(function () use ($item, $actor): void {
            $oldValue = $item->toArray();
            $patient = $item->patient;
            $toothNumber = $item->tooth_number;

            $item->delete();

            $this->createEvent($patient, $toothNumber, [
                'event_type' => 'status_change',
                'old_value' => $oldValue,
                'new_value' => ['deleted' => true],
                'notes' => 'Dental chart item deleted.',
            ], $actor);

            $this->record('dental_chart.item_deleted', $item, $actor);
        });
    }

    public function createEvent(Patient $patient, string $toothNumber, array $data, ?User $actor): ToothEvent
    {
        $event = ToothEvent::query()->create([
            'patient_id' => $patient->id,
            'tooth_number' => $toothNumber,
            'event_type' => $data['event_type'],
            'old_value' => $data['old_value'] ?? null,
            'new_value' => $data['new_value'] ?? null,
            'visit_id' => $data['visit_id'] ?? null,
            'doctor_id' => $data['doctor_id'] ?? null,
            'amount' => $data['amount'] ?? null,
            'notes' => $data['notes'] ?? null,
            'created_by' => $actor?->id,
        ]);

        $this->auditLogService->record(
            new AuditEvent('dental_chart.tooth_event_created', ToothEvent::class, (string) $event->id, [
                'patient_id' => $patient->id,
                'tooth_number' => $toothNumber,
                'event_type' => $event->event_type,
            ]),
            $actor,
        );

        return $event;
    }

    public function createAttachment(Patient $patient, array $data, UploadedFile $file, ?User $actor): ClinicalAttachment
    {
        return DB::transaction(function () use ($patient, $data, $file, $actor): ClinicalAttachment {
            $path = $file->store("clinical_attachments/{$patient->uuid}", 'local');
            $attachment = ClinicalAttachment::query()->create([
                ...$this->clinicalPayload($patient, $data),
                'uuid' => $data['uuid'] ?? null,
                'type' => $data['type'],
                'category' => $data['category'] ?? null,
                'title' => $data['title'] ?? SafeAttachmentFile::cleanOriginalName($file),
                'notes' => $data['notes'] ?? null,
                'original_filename' => SafeAttachmentFile::cleanOriginalName($file),
                'stored_filename' => basename($path),
                'mime_type' => $file->getMimeType(),
                'file_size' => $file->getSize() ?: 0,
                'storage_disk' => 'local',
                'storage_path' => $path,
                'taken_at' => isset($data['taken_at']) ? Carbon::parse($data['taken_at']) : null,
                'created_by' => $actor?->id,
                'updated_by' => $actor?->id,
                'sync_version' => 1,
            ]);

            if ($attachment->tooth_number) {
                $this->createEvent($patient, $attachment->tooth_number, [
                    'event_type' => $attachment->type === 'xray' ? 'xray' : 'image',
                    'new_value' => ['attachment_uuid' => $attachment->uuid, 'title' => $attachment->title],
                    'visit_id' => $attachment->visit_id,
                    'notes' => $attachment->notes,
                ], $actor);
            }

            $this->recordClinical('dental_chart.attachment_created', $attachment, $patient, $actor);

            return $attachment->load(['patient', 'dentalChartItem', 'visit', 'treatmentPlan', 'treatmentPlanItem']);
        });
    }

    public function updateAttachment(ClinicalAttachment $attachment, array $data, ?UploadedFile $file, ?User $actor): ClinicalAttachment
    {
        return DB::transaction(function () use ($attachment, $data, $file, $actor): ClinicalAttachment {
            $payload = Arr::only($data, [
                'tooth_number', 'dentition_type', 'surface', 'dental_chart_item_id',
                'visit_id', 'treatment_plan_id', 'treatment_plan_item_id', 'type',
                'category', 'title', 'notes',
            ]);
            $links = $this->resolvedClinicalLinkIds($data, includeNulls: false);
            $this->validateClinicalVisitLink($attachment->patient, $data, $links);
            $payload += $links;
            if (isset($data['taken_at'])) {
                $payload['taken_at'] = Carbon::parse($data['taken_at']);
            }
            if ($file) {
                if (SafeStoragePath::isPrivateArtifactPath(
                    $attachment->storage_disk,
                    $attachment->storage_path,
                    ['clinical_attachments/'],
                )) {
                    Storage::disk($attachment->storage_disk)->delete($attachment->storage_path);
                }
                $path = $file->store("clinical_attachments/{$attachment->patient->uuid}", 'local');
                $payload += [
                    'original_filename' => SafeAttachmentFile::cleanOriginalName($file),
                    'stored_filename' => basename($path),
                    'mime_type' => $file->getMimeType(),
                    'file_size' => $file->getSize() ?: 0,
                    'storage_disk' => 'local',
                    'storage_path' => $path,
                ];
            }
            $payload['updated_by'] = $actor?->id;
            $payload['sync_version'] = $attachment->sync_version + 1;
            $attachment->fill($payload)->save();
            $this->recordClinical('dental_chart.attachment_updated', $attachment->refresh(), $attachment->patient, $actor);

            return $attachment->load(['patient', 'dentalChartItem', 'visit', 'treatmentPlan', 'treatmentPlanItem']);
        });
    }

    public function deleteAttachment(ClinicalAttachment $attachment, ?User $actor): void
    {
        DB::transaction(function () use ($attachment, $actor): void {
            if (SafeStoragePath::isPrivateArtifactPath(
                $attachment->storage_disk,
                $attachment->storage_path,
                ['clinical_attachments/'],
            )) {
                Storage::disk($attachment->storage_disk)->delete($attachment->storage_path);
            }
            $attachment->delete();
            $this->recordClinical('dental_chart.attachment_deleted', $attachment, $attachment->patient, $actor);
        });
    }

    public function createLabCase(Patient $patient, array $data, ?User $actor): ClinicalLabCase
    {
        return DB::transaction(function () use ($patient, $data, $actor): ClinicalLabCase {
            $this->assertLabCaseCanBeFitted($data);
            $clinicalPayload = $this->labCaseClinicalPayload($patient, $data);
            $serviceId = $this->labCaseServiceId($data, $clinicalPayload);
            $labSupplierId = $this->labSupplierId($data);
            $this->assertLabCaseSupplierForService($serviceId, $labSupplierId);

            $case = ClinicalLabCase::query()->create([
                ...$clinicalPayload,
                'doctor_id' => $this->labCaseDoctorId($data),
                'service_id' => $serviceId,
                'lab_supplier_id' => $labSupplierId,
                'tooth_numbers' => $this->labCaseToothNumbers([
                    ...$data,
                    'tooth_number' => $data['tooth_number'] ?? $clinicalPayload['tooth_number'] ?? null,
                ]),
                'lab_name' => $data['lab_name'] ?? null,
                'work_type' => $data['work_type'],
                'shade' => $data['shade'] ?? null,
                'measurements' => $data['measurements'] ?? null,
                'expected_lab_cost' => round((float) ($data['expected_lab_cost'] ?? 0), 2),
                'actual_lab_cost' => round((float) ($data['actual_lab_cost'] ?? 0), 2),
                'lab_supplier_invoice_number' => $data['lab_supplier_invoice_number'] ?? null,
                'sent_at' => isset($data['sent_at']) ? Carbon::parse($data['sent_at']) : null,
                'due_at' => isset($data['due_at']) ? Carbon::parse($data['due_at']) : null,
                'delivered_at' => isset($data['delivered_at']) ? Carbon::parse($data['delivered_at']) : null,
                'received_at' => isset($data['received_at']) ? Carbon::parse($data['received_at']) : null,
                'fitted_at' => isset($data['fitted_at']) ? Carbon::parse($data['fitted_at']) : null,
                'status' => $data['status'] ?? 'requested',
                'cost' => round((float) ($data['cost'] ?? 0), 2),
                'doctor_notes' => $data['doctor_notes'] ?? null,
                'lab_notes' => $data['lab_notes'] ?? null,
                'notes' => $data['notes'] ?? null,
                'created_by' => $actor?->id,
                'updated_by' => $actor?->id,
                'sync_version' => 1,
            ]);
            $this->syncLabPurchase($case, $data, $actor);

            if ($case->tooth_number) {
                $this->createEvent($patient, $case->tooth_number, [
                    'event_type' => 'lab',
                    'new_value' => ['lab_case_uuid' => $case->uuid, 'work_type' => $case->work_type, 'status' => $case->status],
                    'visit_id' => $case->visit_id,
                    'amount' => $case->cost,
                    'notes' => $case->notes,
                ], $actor);
            }
            $this->recordClinical('dental_chart.lab_case_created', $case, $patient, $actor, [
                'financial' => $this->labCaseFinancialSnapshot($case),
            ]);

            return $case->refresh()->load(['patient', 'doctor', 'service', 'labSupplier', 'labPurchase', 'dentalChartItem', 'visit', 'treatmentPlan', 'treatmentPlanItem']);
        });
    }

    public function updateLabCase(ClinicalLabCase $case, array $data, ?User $actor): ClinicalLabCase
    {
        return DB::transaction(function () use ($case, $data, $actor): ClinicalLabCase {
            $beforeFinancial = $this->labCaseFinancialSnapshot($case);
            $payload = Arr::only($data, [
                'doctor_id', 'tooth_number', 'tooth_numbers', 'dentition_type', 'surface', 'dental_chart_item_id',
                'visit_id', 'treatment_plan_id', 'treatment_plan_item_id', 'service_id', 'lab_supplier_id',
                'lab_name', 'work_type', 'shade', 'measurements', 'expected_lab_cost', 'actual_lab_cost',
                'lab_supplier_invoice_number', 'status', 'cost', 'doctor_notes', 'lab_notes', 'notes',
            ]);
            $links = $this->resolvedClinicalLinkIds($data, includeNulls: false);
            $this->validateClinicalVisitLink($case->patient, $data, $links);
            $payload += $links;
            if (array_key_exists('doctor_id', $data) && $data['doctor_id'] === null && ! empty($links['visit_id'])) {
                $payload['doctor_id'] = Visit::query()->whereKey($links['visit_id'])->value('doctor_id');
            }
            if (array_key_exists('tooth_numbers', $data)) {
                $payload['tooth_numbers'] = $this->labCaseToothNumbers($data);
            }
            if (array_key_exists('lab_supplier_uuid', $data)) {
                $payload['lab_supplier_id'] = $this->labSupplierId($data);
            }
            if (empty($payload['service_id']) && ! empty($payload['treatment_plan_item_id'])) {
                $payload['service_id'] = TreatmentPlanItem::query()
                    ->whereKey($payload['treatment_plan_item_id'])
                    ->value('service_id');
            }
            $this->assertLabCaseSupplierForService(
                $payload['service_id'] ?? $case->service_id,
                $payload['lab_supplier_id'] ?? $case->lab_supplier_id,
            );
            foreach (['sent_at', 'due_at', 'delivered_at', 'received_at', 'fitted_at'] as $dateField) {
                if (array_key_exists($dateField, $data)) {
                    $payload[$dateField] = $data[$dateField] ? Carbon::parse($data[$dateField]) : null;
                }
            }
            $this->assertLabCaseCanBeFitted($payload, $case);
            $payload['updated_by'] = $actor?->id;
            $payload['sync_version'] = $case->sync_version + 1;
            $case->fill($payload)->save();
            $this->syncLabPurchase($case->refresh(), $data, $actor);
            $this->recordClinical('dental_chart.lab_case_updated', $case->refresh(), $case->patient, $actor, [
                'before_financial' => $beforeFinancial,
                'after_financial' => $this->labCaseFinancialSnapshot($case->refresh()),
            ]);

            return $case->load(['patient', 'doctor', 'service', 'labSupplier', 'labPurchase', 'dentalChartItem', 'visit', 'treatmentPlan', 'treatmentPlanItem']);
        });
    }

    private function assertLabCaseCanBeFitted(array $payload, ?ClinicalLabCase $existing = null): void
    {
        $status = $payload['status'] ?? $existing?->status;
        $fittedAt = array_key_exists('fitted_at', $payload) ? $payload['fitted_at'] : $existing?->fitted_at;
        if ($status !== 'fitted' && ! $fittedAt) {
            return;
        }

        $receivedAt = array_key_exists('received_at', $payload) ? $payload['received_at'] : $existing?->received_at;
        $deliveredAt = array_key_exists('delivered_at', $payload) ? $payload['delivered_at'] : $existing?->delivered_at;
        if ($receivedAt || $deliveredAt) {
            return;
        }

        throw ValidationException::withMessages([
            'status' => ['A lab case cannot be marked as fitted before it is received.'],
        ]);
    }

    private function labSupplierId(array $data): ?int
    {
        if (isset($data['lab_supplier_id'])) {
            return (int) $data['lab_supplier_id'];
        }
        if (isset($data['lab_supplier_uuid'])) {
            return Supplier::query()->where('uuid', $data['lab_supplier_uuid'])->value('id');
        }

        return null;
    }

    private function syncLabPurchase(ClinicalLabCase $case, array $data, ?User $actor): void
    {
        $actualCost = round((float) ($case->actual_lab_cost ?? 0), 2);
        $paidAmount = round((float) ($data['lab_invoice_paid_amount'] ?? 0), 2);

        if ($actualCost <= 0 && $paidAmount <= 0) {
            return;
        }

        if ($actualCost <= 0 && $paidAmount > 0 && ! $case->lab_purchase_id) {
            throw ValidationException::withMessages([
                'actual_lab_cost' => ['Actual lab cost is required before recording a lab payment.'],
            ]);
        }

        if (! $case->lab_supplier_id) {
            throw ValidationException::withMessages([
                'lab_supplier_id' => ['A lab supplier is required before recording lab invoice cost or payment.'],
            ]);
        }

        $purchaseDate = $case->received_at ?? $case->sent_at ?? now();
        $description = trim($case->work_type.' '.$case->tooth_number);
        $purchasePayload = [
            'supplier_id' => $case->lab_supplier_id,
            'branch_id' => $case->visit?->branch_id,
            'supplier_invoice_number' => $case->lab_supplier_invoice_number,
            'purchase_date' => $purchaseDate->toISOString(),
            'due_date' => $case->due_at?->toISOString(),
            'notes' => "Lab case {$case->uuid}",
            'items' => [[
                'description' => $description === '' ? 'Clinical lab work' : $description,
                'quantity' => 1,
                'unit_price' => $actualCost,
            ]],
        ];

        if (! $case->lab_purchase_id && $actualCost > 0) {
            $purchase = $this->inventoryService->createPurchase([
                ...$purchasePayload,
                'paid_amount' => $paidAmount,
                'payment_method' => $data['lab_invoice_payment_method'] ?? 'other',
                'cashbox_id' => $data['cashbox_id'] ?? null,
                'cashbox_uuid' => $data['cashbox_uuid'] ?? null,
                'bank_account_id' => $data['bank_account_id'] ?? null,
                'bank_account_uuid' => $data['bank_account_uuid'] ?? null,
            ], $actor);
            $case->forceFill(['lab_purchase_id' => $purchase->id])->save();

            return;
        }

        if ($case->lab_purchase_id && $actualCost > 0) {
            $case->loadMissing('labPurchase');
            $purchase = $case->labPurchase;
            if ($purchase && $this->labPurchaseNeedsUpdate($purchase, $case, $actualCost)) {
                $this->inventoryService->updatePurchase($purchase, $purchasePayload, $actor);
            }
        }

        if ($case->lab_purchase_id && $paidAmount > 0) {
            $this->inventoryService->createSupplierPayment([
                'supplier_id' => $case->lab_supplier_id,
                'purchase_id' => $case->lab_purchase_id,
                'branch_id' => $case->visit?->branch_id,
                'payment_method' => $data['lab_invoice_payment_method'] ?? 'other',
                'amount' => $paidAmount,
                'cashbox_id' => $data['cashbox_id'] ?? null,
                'cashbox_uuid' => $data['cashbox_uuid'] ?? null,
                'bank_account_id' => $data['bank_account_id'] ?? null,
                'bank_account_uuid' => $data['bank_account_uuid'] ?? null,
                'notes' => "Payment for lab case {$case->uuid}",
            ], $actor);
        }
    }

    private function labPurchaseNeedsUpdate(Purchase $purchase, ClinicalLabCase $case, float $actualCost): bool
    {
        return (int) $purchase->supplier_id !== (int) $case->lab_supplier_id
            || (string) ($purchase->supplier_invoice_number ?? '') !== (string) ($case->lab_supplier_invoice_number ?? '')
            || round((float) $purchase->total, 2) !== round($actualCost, 2)
            || $purchase->due_date?->toDateString() !== $case->due_at?->toDateString();
    }

    private function labCaseDoctorId(array $data): ?int
    {
        if (array_key_exists('doctor_id', $data)) {
            return $data['doctor_id'] === null ? null : (int) $data['doctor_id'];
        }

        $links = $this->resolvedClinicalLinkIds($data, includeNulls: false);
        if (! empty($links['visit_id'])) {
            $doctorId = Visit::query()->whereKey($links['visit_id'])->value('doctor_id');

            return $doctorId === null ? null : (int) $doctorId;
        }

        return null;
    }

    /**
     * @return array<int, string>|null
     */
    private function labCaseToothNumbers(array $data): ?array
    {
        $numbers = collect($data['tooth_numbers'] ?? [])
            ->map(fn ($value): string => trim((string) $value))
            ->filter()
            ->values();

        if ($numbers->isEmpty() && ! empty($data['tooth_number'])) {
            $numbers = collect([(string) $data['tooth_number']]);
        }

        return $numbers->isEmpty() ? null : $numbers->all();
    }

    public function deleteLabCase(ClinicalLabCase $case, ?User $actor): void
    {
        DB::transaction(function () use ($case, $actor): void {
            $case->delete();
            $this->recordClinical('dental_chart.lab_case_deleted', $case, $case->patient, $actor);
        });
    }

    public function createPrescription(Patient $patient, array $data, ?User $actor): ClinicalPrescription
    {
        return DB::transaction(function () use ($patient, $data, $actor): ClinicalPrescription {
            $prescription = ClinicalPrescription::query()->create([
                ...$this->clinicalPayload($patient, $data),
                'doctor_id' => $data['doctor_id'] ?? null,
                'prescription_number' => $data['prescription_number'] ?? $this->prescriptionNumber(),
                'diagnosis' => $data['diagnosis'] ?? null,
                'instructions' => $data['instructions'] ?? null,
                'status' => $data['status'] ?? 'active',
                'issued_at' => isset($data['issued_at']) ? Carbon::parse($data['issued_at']) : now(),
                'expires_at' => isset($data['expires_at']) ? Carbon::parse($data['expires_at']) : null,
                'notes' => $data['notes'] ?? null,
                'created_by' => $actor?->id,
                'updated_by' => $actor?->id,
                'sync_version' => 1,
            ]);
            $this->syncPrescriptionItems($prescription, $data['items'] ?? []);
            if ($prescription->tooth_number) {
                $this->createEvent($patient, $prescription->tooth_number, [
                    'event_type' => 'prescription',
                    'new_value' => ['prescription_uuid' => $prescription->uuid, 'number' => $prescription->prescription_number],
                    'visit_id' => $prescription->visit_id,
                    'doctor_id' => $prescription->doctor_id,
                    'notes' => $prescription->instructions ?? $prescription->notes,
                ], $actor);
            }
            $this->recordClinical('dental_chart.prescription_created', $prescription, $patient, $actor);

            return $prescription->load(['patient', 'items', 'dentalChartItem', 'visit', 'treatmentPlan', 'treatmentPlanItem']);
        });
    }

    public function updatePrescription(ClinicalPrescription $prescription, array $data, ?User $actor): ClinicalPrescription
    {
        return DB::transaction(function () use ($prescription, $data, $actor): ClinicalPrescription {
            $payload = Arr::only($data, [
                'tooth_number', 'dentition_type', 'surface', 'dental_chart_item_id',
                'visit_id', 'treatment_plan_id', 'treatment_plan_item_id', 'doctor_id',
                'prescription_number', 'diagnosis', 'instructions', 'status', 'notes',
            ]);
            $links = $this->resolvedClinicalLinkIds($data, includeNulls: false);
            $this->validateClinicalVisitLink($prescription->patient, $data, $links);
            $payload += $links;
            foreach (['issued_at', 'expires_at'] as $dateField) {
                if (array_key_exists($dateField, $data)) {
                    $payload[$dateField] = $data[$dateField] ? Carbon::parse($data[$dateField]) : null;
                }
            }
            $payload['updated_by'] = $actor?->id;
            $payload['sync_version'] = $prescription->sync_version + 1;
            $prescription->fill($payload)->save();
            if (array_key_exists('items', $data)) {
                $this->syncPrescriptionItems($prescription, $data['items'] ?? []);
            }
            $this->recordClinical('dental_chart.prescription_updated', $prescription->refresh(), $prescription->patient, $actor);

            return $prescription->load(['patient', 'items', 'dentalChartItem', 'visit', 'treatmentPlan', 'treatmentPlanItem']);
        });
    }

    public function deletePrescription(ClinicalPrescription $prescription, ?User $actor): void
    {
        DB::transaction(function () use ($prescription, $actor): void {
            $prescription->items()->delete();
            $prescription->delete();
            $this->recordClinical('dental_chart.prescription_deleted', $prescription, $prescription->patient, $actor);
        });
    }

    public function createClinicalNote(Patient $patient, array $data, ?User $actor): ClinicalNote
    {
        return DB::transaction(function () use ($patient, $data, $actor): ClinicalNote {
            $note = ClinicalNote::query()->create([
                ...$this->clinicalPayload($patient, $data),
                'note_type' => $data['note_type'] ?? 'clinical',
                'title' => $data['title'] ?? null,
                'body' => $data['body'],
                'visibility' => $data['visibility'] ?? 'clinical',
                'created_by' => $actor?->id,
                'updated_by' => $actor?->id,
                'sync_version' => 1,
            ]);
            if ($note->tooth_number) {
                $this->createEvent($patient, $note->tooth_number, [
                    'event_type' => 'clinical_note',
                    'new_value' => ['note_uuid' => $note->uuid, 'title' => $note->title],
                    'visit_id' => $note->visit_id,
                    'notes' => $note->body,
                ], $actor);
            }
            $this->recordClinical('dental_chart.clinical_note_created', $note, $patient, $actor);

            return $note->load(['patient', 'dentalChartItem', 'visit', 'treatmentPlan', 'treatmentPlanItem']);
        });
    }

    public function updateClinicalNote(ClinicalNote $note, array $data, ?User $actor): ClinicalNote
    {
        return DB::transaction(function () use ($note, $data, $actor): ClinicalNote {
            $payload = Arr::only($data, [
                'tooth_number', 'dentition_type', 'surface', 'dental_chart_item_id',
                'visit_id', 'treatment_plan_id', 'treatment_plan_item_id',
                'note_type', 'title', 'body', 'visibility',
            ]);
            $links = $this->resolvedClinicalLinkIds($data, includeNulls: false);
            $this->validateClinicalVisitLink($note->patient, $data, $links);
            $payload += $links;
            $payload['updated_by'] = $actor?->id;
            $payload['sync_version'] = $note->sync_version + 1;
            $note->fill($payload)->save();
            $this->recordClinical('dental_chart.clinical_note_updated', $note->refresh(), $note->patient, $actor);

            return $note->load(['patient', 'dentalChartItem', 'visit', 'treatmentPlan', 'treatmentPlanItem']);
        });
    }

    public function deleteClinicalNote(ClinicalNote $note, ?User $actor): void
    {
        DB::transaction(function () use ($note, $actor): void {
            $note->delete();
            $this->recordClinical('dental_chart.clinical_note_deleted', $note, $note->patient, $actor);
        });
    }

    public function toothFinancialSummary(Patient $patient, string $toothNumber, ?User $user = null): array
    {
        $items = InvoiceItem::query()
            ->with(['invoice.payments', 'service', 'clinicalLabCase'])
            ->where('tooth_number', $toothNumber)
            ->whereHas('invoice', fn ($query) => $this->accessScope
                ->applyInvoice($query->where('patient_id', $patient->id), $user))
            ->get();

        $estimated = 0.0;
        $paid = 0.0;
        $remaining = 0.0;
        foreach ($items as $item) {
            $lineTotal = (float) $item->total;
            $invoiceTotal = max((float) $item->invoice->total, 0.01);
            $ratio = $lineTotal / $invoiceTotal;
            $linePaid = round((float) $item->invoice->paid_amount * $ratio, 2);
            $estimated += $lineTotal;
            $paid += $linePaid;
            $remaining += max(0, $lineTotal - $linePaid);
        }

        return [
            'estimated_total' => round($estimated, 2),
            'paid_total' => round($paid, 2),
            'remaining_total' => round($remaining, 2),
            'invoice_count' => $items->pluck('invoice_id')->unique()->count(),
            'invoice_items' => $items->map(fn (InvoiceItem $item): array => [
                'invoice_id' => $item->invoice_id,
                'invoice_uuid' => $item->invoice?->uuid,
                'invoice_number' => $item->invoice?->invoice_number,
                'service_id' => $item->service_id,
                'service_uuid' => $item->service?->uuid,
                'service_code' => $item->service?->code,
                'service_name' => $item->service?->name,
                'clinical_lab_case_uuid' => $item->clinicalLabCase?->uuid,
                'tooth_number' => $item->tooth_number,
                'surface' => $item->surface,
                'description' => $item->description,
                'total' => (float) $item->total,
                'paid_amount' => $linePaid,
                'remaining_amount' => max(0, $lineTotal - $linePaid),
                'status' => $item->invoice?->status,
            ])->values()->all(),
        ];
    }

    public function toothContext(Patient $patient, string $toothNumber, ?User $user = null): array
    {
        $attachments = ClinicalAttachment::query()
            ->with(['patient', 'dentalChartItem', 'visit', 'treatmentPlan', 'treatmentPlanItem'])
            ->whereBelongsTo($patient)
            ->where('tooth_number', $toothNumber)
            ->latest()
            ->limit(25)
            ->get();
        $labCases = ClinicalLabCase::query()
            ->with(['patient', 'doctor', 'service', 'labSupplier', 'labPurchase', 'dentalChartItem', 'visit', 'treatmentPlan', 'treatmentPlanItem'])
            ->whereBelongsTo($patient)
            ->where(function ($query) use ($toothNumber): void {
                $query->where('tooth_number', $toothNumber)
                    ->orWhereJsonContains('tooth_numbers', $toothNumber);
            })
            ->tap(fn ($query) => $this->applyClinicalScope($query, $user))
            ->latest()
            ->limit(25)
            ->get();
        $prescriptions = ClinicalPrescription::query()->with('items')->whereBelongsTo($patient)->where('tooth_number', $toothNumber)->latest()->limit(25)->get();
        $notes = ClinicalNote::query()->whereBelongsTo($patient)->where('tooth_number', $toothNumber)->latest()->limit(25)->get();
        $diagnoses = DentalChartItem::query()
            ->with(['doctor', 'surfaces'])
            ->whereBelongsTo($patient)
            ->where('tooth_number', $toothNumber)
            ->latest()
            ->limit(25)
            ->get();
        $procedures = $this->toothProcedureRows($patient, $toothNumber, $user);

        $history = collect()
            ->concat($diagnoses->map(fn (DentalChartItem $item): array => $this->historyEntry('diagnosis', $item->condition_code, $item->updated_at, $item->uuid, $item->notes)))
            ->concat($procedures->map(fn (array $item): array => $this->historyEntry(
                'procedure',
                $item['service_name'] ?? $item['treatment_code'] ?? 'Procedure',
                isset($item['visit_date']) ? Carbon::parse($item['visit_date']) : null,
                $item['visit_uuid'] ?? '',
                $item['condition_after'] ?? null,
            )))
            ->concat($attachments->map(fn ($item): array => $this->historyEntry('attachment', $item->title, $item->created_at, $item->uuid, $item->notes)))
            ->concat($labCases->map(fn ($item): array => $this->historyEntry('lab', $item->work_type, $item->updated_at, $item->uuid, $item->status)))
            ->concat($prescriptions->map(fn ($item): array => $this->historyEntry('prescription', $item->prescription_number, $item->issued_at, $item->uuid, $item->diagnosis)))
            ->concat($notes->map(fn ($item): array => $this->historyEntry('clinical_note', $item->title ?? $item->note_type, $item->created_at, $item->uuid, $item->body)))
            ->sortByDesc('occurred_at')
            ->values()
            ->all();

        return [
            'financial_summary' => $this->toothFinancialSummary($patient, $toothNumber, $user),
            'diagnoses' => $diagnoses->map(fn (DentalChartItem $item): array => $this->toothDiagnosisRow($item))->values()->all(),
            'procedures' => $procedures->values()->all(),
            'attachments' => $attachments,
            'lab_cases' => $labCases,
            'prescriptions' => $prescriptions,
            'notes' => $notes,
            'history' => $history,
        ];
    }

    public function exportPayload(Patient $patient, array $filters): array
    {
        $toothNumber = $filters['tooth_number'] ?? null;
        $items = DentalChartItem::query()
            ->with(['patient', 'surfaces'])
            ->whereBelongsTo($patient)
            ->when($toothNumber, fn ($query) => $query->where('tooth_number', $toothNumber))
            ->latest()
            ->get();

        return [
            'patient_uuid' => $patient->uuid,
            'generated_at' => now()->toISOString(),
            'filters' => $filters,
            'items' => $items->map(fn (DentalChartItem $item): array => (new DentalChartItemResource($item))->resolve())->all(),
            'financial_summary' => $toothNumber ? $this->toothFinancialSummary($patient, $toothNumber) : null,
        ];
    }

    private function toothDiagnosisRow(DentalChartItem $item): array
    {
        return [
            'uuid' => $item->uuid,
            'tooth_number' => $item->tooth_number,
            'surface' => $item->surface,
            'condition_code' => $item->condition_code,
            'condition_label' => config("dental_chart.conditions.{$item->condition_code}.label", $item->condition_code),
            'status' => $item->status,
            'severity' => $item->severity,
            'doctor_id' => $item->doctor_id,
            'doctor_name' => $item->doctor?->name,
            'notes' => $item->notes,
            'updated_at' => $item->updated_at?->toISOString(),
            'surfaces' => $item->surfaces->map(fn (DentalChartItemSurface $surface): array => [
                'surface' => $surface->surface,
                'condition_code' => $surface->condition_code,
                'condition_label' => config("dental_chart.conditions.{$surface->condition_code}.label", $surface->condition_code),
                'status' => $surface->status,
                'severity' => $surface->severity,
                'notes' => $surface->notes,
            ])->values()->all(),
        ];
    }

    private function toothProcedureRows(Patient $patient, string $toothNumber, ?User $user)
    {
        $visits = Visit::query()
            ->with(['doctor', 'appointment', 'teeth.service'])
            ->whereBelongsTo($patient)
            ->whereHas('teeth', fn ($query) => $query->where('tooth_number', $toothNumber))
            ->tap(fn ($query) => $this->accessScope->applyVisit($query, $user))
            ->latest('visit_date')
            ->limit(25)
            ->get();

        return $visits
            ->flatMap(function (Visit $visit) use ($toothNumber) {
                return $visit->teeth
                    ->where('tooth_number', $toothNumber)
                    ->map(fn (VisitTooth $tooth): array => [
                        'visit_id' => $visit->id,
                        'visit_uuid' => $visit->uuid,
                        'visit_date' => $visit->visit_date?->toISOString(),
                        'visit_status' => $visit->status,
                        'doctor_id' => $visit->doctor_id,
                        'doctor_name' => $visit->doctor?->name,
                        'appointment_uuid' => $visit->appointment?->uuid,
                        'tooth_number' => $tooth->tooth_number,
                        'surface' => $tooth->surface,
                        'surface_count' => $tooth->surface_count,
                        'condition_before' => $tooth->condition_before,
                        'condition_after' => $tooth->condition_after,
                        'severity' => $tooth->severity,
                        'material_type' => $tooth->material_type,
                        'treatment_code' => $tooth->treatment_code,
                        'service_id' => $tooth->service_id,
                        'service_uuid' => $tooth->service?->uuid,
                        'service_code' => $tooth->service?->code,
                        'service_name' => $tooth->service?->name,
                        'service_requires_lab_work' => (bool) $tooth->service?->requires_lab_work,
                        'proposed_unit_price' => $tooth->proposed_unit_price === null
                            ? null
                            : (float) $tooth->proposed_unit_price,
                        'notes' => $tooth->notes,
                    ]);
            })
            ->values();
    }

    private function applyClinicalScope($query, ?User $user): void
    {
        $doctorIds = $this->accessScope->doctorIds($user);
        if ($doctorIds !== null) {
            $doctorIds === []
                ? $query->whereRaw('1 = 0')
                : $query->where(function ($nested) use ($doctorIds): void {
                    $nested->whereIn('doctor_id', $doctorIds)
                        ->orWhereHas('visit', fn ($visit) => $visit->whereIn('doctor_id', $doctorIds));
                });
        }

        $branchIds = $this->accessScope->branchIds($user);
        if ($branchIds !== null) {
            $branchIds === []
                ? $query->whereRaw('1 = 0')
                : $query->where(function ($nested) use ($branchIds): void {
                    $nested->whereHas('visit', fn ($visit) => $visit->whereIn('branch_id', $branchIds))
                        ->orWhereHas('patient', fn ($patient) => $patient->whereIn('branch_id', $branchIds));
                });
        }
    }

    public function conditionDefinitions(): array
    {
        return collect(config('dental_chart.conditions'))
            ->map(fn (array $condition, string $code): array => [
                'code' => $code,
                'label' => $condition['label'],
                'group' => $condition['group'],
                'color' => $condition['color'],
            ])
            ->values()
            ->all();
    }

    private function syncSurfaces(DentalChartItem $item, ?array $surfaces): void
    {
        if ($surfaces === null) {
            $surfaces = $item->surface ? [[
                'surface' => $item->surface,
                'condition_code' => $item->condition_code,
                'status' => $item->status,
                'severity' => $item->severity,
                'notes' => $item->notes,
            ]] : [];
        }

        $seen = [];
        foreach ($surfaces as $surface) {
            $surfaceName = $surface['surface'] ?? null;
            if (! $surfaceName || in_array($surfaceName, $seen, true)) {
                continue;
            }

            DentalChartItemSurface::query()->updateOrCreate(
                [
                    'dental_chart_item_id' => $item->id,
                    'surface' => $surfaceName,
                ],
                [
                    'condition_code' => $surface['condition_code'] ?? $item->condition_code,
                    'status' => $surface['status'] ?? $item->status,
                    'severity' => $surface['severity'] ?? $item->severity,
                    'notes' => $surface['notes'] ?? null,
                    'sync_version' => $item->sync_version,
                ],
            );
            $seen[] = $surfaceName;
        }

        $item->surfaces()
            ->whereNotIn('surface', $seen === [] ? ['__none__'] : $seen)
            ->delete();
    }

    private function clinicalPayload(Patient $patient, array $data): array
    {
        $links = $this->resolvedClinicalLinkIds($data);
        $this->validateClinicalVisitLink($patient, $data, $links);

        return [
            'patient_id' => $patient->id,
            'tooth_number' => $data['tooth_number'] ?? null,
            'dentition_type' => $data['dentition_type'] ?? $this->dentitionFor($data['tooth_number'] ?? null),
            'surface' => $data['surface'] ?? null,
            ...$links,
        ];
    }

    private function labCaseClinicalPayload(Patient $patient, array $data): array
    {
        $payload = $this->clinicalPayload($patient, $data);

        if (! empty($payload['treatment_plan_item_id'])) {
            $item = TreatmentPlanItem::query()
                ->with('plan')
                ->find($payload['treatment_plan_item_id']);
            if (! $item || (int) $item->patient_id !== (int) $patient->id) {
                throw ValidationException::withMessages([
                    'treatment_plan_item_id' => ['The selected treatment plan item belongs to a different patient.'],
                ]);
            }

            $payload['treatment_plan_id'] ??= $item->treatment_plan_id;
            $payload['dental_chart_item_id'] ??= $item->dental_chart_item_id;
            $payload['tooth_number'] ??= $item->tooth_number;
            $payload['surface'] ??= $item->surface;
            $payload['dentition_type'] ??= $this->dentitionFor($payload['tooth_number'] ?? null);
        }

        return $payload;
    }

    private function labCaseServiceId(array $data, array $clinicalPayload): ?int
    {
        if (! empty($data['service_id'])) {
            return (int) $data['service_id'];
        }

        if (! empty($clinicalPayload['treatment_plan_item_id'])) {
            $serviceId = TreatmentPlanItem::query()
                ->whereKey($clinicalPayload['treatment_plan_item_id'])
                ->value('service_id');

            return $serviceId === null ? null : (int) $serviceId;
        }

        return null;
    }

    private function assertLabCaseSupplierForService(mixed $serviceId, mixed $labSupplierId): void
    {
        if (! $serviceId) {
            return;
        }

        $requiresLab = ServiceCatalogItem::query()
            ->whereKey((int) $serviceId)
            ->value('requires_lab_work');
        if (! $requiresLab || $labSupplierId) {
            return;
        }

        throw ValidationException::withMessages([
            'lab_supplier_id' => ['A lab supplier is required for services that require lab work.'],
        ]);
    }

    private function validateClinicalVisitLink(Patient $patient, array $data, array $links): void
    {
        if (empty($links['visit_id'])) {
            return;
        }

        $visit = Visit::query()->find($links['visit_id']);
        if (! $visit) {
            return;
        }

        $key = array_key_exists('visit_uuid', $data) ? 'visit_uuid' : 'visit_id';
        if ((int) $visit->patient_id !== (int) $patient->id) {
            throw ValidationException::withMessages([
                $key => ['The selected visit belongs to a different patient.'],
            ]);
        }

        if (array_key_exists('doctor_id', $data) && $data['doctor_id'] !== null && $visit->doctor_id !== null && (int) $data['doctor_id'] !== (int) $visit->doctor_id) {
            throw ValidationException::withMessages([
                'doctor_id' => ['The selected doctor does not match the linked visit.'],
            ]);
        }

        if (array_key_exists('branch_id', $data) && $data['branch_id'] !== null && $visit->branch_id !== null && (int) $data['branch_id'] !== (int) $visit->branch_id) {
            throw ValidationException::withMessages([
                'branch_id' => ['The selected branch does not match the linked visit.'],
            ]);
        }
    }

    private function resolvedClinicalLinkIds(array $data, bool $includeNulls = true): array
    {
        $links = [
            'dental_chart_item_id' => ['id' => 'dental_chart_item_id', 'uuid' => 'dental_chart_item_uuid', 'model' => DentalChartItem::class],
            'visit_id' => ['id' => 'visit_id', 'uuid' => 'visit_uuid', 'model' => Visit::class],
            'treatment_plan_id' => ['id' => 'treatment_plan_id', 'uuid' => 'treatment_plan_uuid', 'model' => TreatmentPlan::class],
            'treatment_plan_item_id' => ['id' => 'treatment_plan_item_id', 'uuid' => 'treatment_plan_item_uuid', 'model' => TreatmentPlanItem::class],
        ];
        $resolved = [];
        foreach ($links as $column => $link) {
            if (array_key_exists($link['id'], $data)) {
                $resolved[$column] = $data[$link['id']];

                continue;
            }
            if (array_key_exists($link['uuid'], $data)) {
                $resolved[$column] = $this->idForUuid($link['model'], $data[$link['uuid']] ?? null);

                continue;
            }
            if ($includeNulls) {
                $resolved[$column] = null;
            }
        }

        return $resolved;
    }

    private function idForUuid(string $modelClass, ?string $uuid): ?int
    {
        if (! $uuid) {
            return null;
        }

        $id = $modelClass::query()->where('uuid', $uuid)->value('id');

        return $id === null ? null : (int) $id;
    }

    private function syncPrescriptionItems(ClinicalPrescription $prescription, array $items): void
    {
        $prescription->items()->delete();
        foreach ($items as $item) {
            if (empty($item['medication_name'])) {
                continue;
            }
            $payload = Arr::only($item, [
                'uuid',
                'medication_name',
                'dosage',
                'frequency',
                'duration',
                'quantity',
                'instructions',
                'sync_version',
            ]);
            $payload['sync_version'] = (int) ($payload['sync_version'] ?? 1);
            $prescription->items()->create($payload);
        }
    }

    private function prescriptionNumber(): string
    {
        return 'RX-'.now()->format('Ymd').'-'.str_pad((string) (ClinicalPrescription::query()->withTrashed()->count() + 1), 5, '0', STR_PAD_LEFT);
    }

    private function dentitionFor(?string $toothNumber): ?string
    {
        if (! $toothNumber) {
            return null;
        }

        $first = (int) substr($toothNumber, 0, 1);

        return $first >= 5 ? 'deciduous' : 'permanent';
    }

    private function historyEntry(string $type, string $title, $occurredAt, string $uuid, ?string $description = null): array
    {
        return [
            'type' => $type,
            'uuid' => $uuid,
            'title' => $title,
            'description' => $description,
            'occurred_at' => $occurredAt?->toISOString(),
        ];
    }

    private function eventTypeForItem(DentalChartItem $item): string
    {
        if ($item->status === 'planned') {
            return 'plan';
        }

        if (in_array($item->status, ['in_progress', 'completed'], true)) {
            return 'treatment';
        }

        return 'diagnosis';
    }

    private function conditionColor(string $conditionCode): string
    {
        return config("dental_chart.conditions.{$conditionCode}.color", '#f97316');
    }

    private function record(string $event, DentalChartItem $item, ?User $actor): void
    {
        $this->auditLogService->record(
            new AuditEvent($event, DentalChartItem::class, (string) $item->id, [
                'patient_id' => $item->patient_id,
                'tooth_number' => $item->tooth_number,
                'condition_code' => $item->condition_code,
                'status' => $item->status,
                'sync_version' => $item->sync_version,
            ]),
            $actor,
        );
    }

    private function labCaseFinancialSnapshot(ClinicalLabCase $case): array
    {
        return [
            'expected_lab_cost' => round((float) ($case->expected_lab_cost ?? 0), 2),
            'actual_lab_cost' => round((float) ($case->actual_lab_cost ?? 0), 2),
            'cost' => round((float) ($case->cost ?? 0), 2),
            'lab_supplier_id' => $case->lab_supplier_id,
            'lab_purchase_id' => $case->lab_purchase_id,
            'lab_supplier_invoice_number' => $case->lab_supplier_invoice_number,
        ];
    }

    private function recordClinical(string $event, object $model, Patient $patient, ?User $actor, array $properties = []): void
    {
        $this->auditLogService->record(
            new AuditEvent($event, $model::class, (string) $model->id, [
                'patient_id' => $patient->id,
                'patient_uuid' => $patient->uuid,
                'tooth_number' => $model->tooth_number ?? null,
                'surface' => $model->surface ?? null,
                'sync_version' => $model->sync_version ?? null,
                ...$properties,
            ]),
            $actor,
        );
    }
}
