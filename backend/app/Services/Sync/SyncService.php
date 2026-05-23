<?php

namespace App\Services\Sync;

use App\Models\Appointment;
use App\Models\Doctor;
use App\Models\InventoryItem;
use App\Models\Invoice;
use App\Models\Patient;
use App\Models\Payment;
use App\Models\Purchase;
use App\Models\Supplier;
use App\Models\SupplierPayment;
use App\Models\User;
use App\Models\Visit;
use App\Services\Accounting\AccountingService;
use App\Services\Appointments\AppointmentService;
use App\Services\Inventory\InventoryService;
use App\Support\Permissions\PermissionKey;
use App\Support\Sync\SyncEntityRegistration;
use App\Support\Sync\SyncRegistry;
use Illuminate\Auth\Access\AuthorizationException;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\SoftDeletes;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Facades\Validator;
use Illuminate\Support\Str;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;
use Throwable;

final class SyncService
{
    public function __construct(
        private readonly SyncRegistry $registry,
        private readonly AccountingService $accountingService,
        private readonly AppointmentService $appointmentService,
        private readonly InventoryService $inventoryService,
    ) {}

    /**
     * @param  array<int, array<string, mixed>>  $operations
     * @return array{acknowledgements: array<int, array<string, mixed>>, checkpoint: string}
     */
    public function push(array $operations, ?User $user, ?string $deviceId): array
    {
        $acknowledgements = [];

        foreach ($operations as $operation) {
            $acknowledgements[] = $this->pushOperation($operation, $user, $deviceId);
        }

        return [
            'acknowledgements' => $acknowledgements,
            'checkpoint' => now()->toISOString(),
        ];
    }

    /**
     * @return array<string, mixed>
     */
    private function pushOperation(array $operation, ?User $user, ?string $deviceId): array
    {
        $operationUuid = (string) ($operation['operation_uuid'] ?? Str::uuid());
        $entityTable = (string) ($operation['entity_table'] ?? '');
        $entityUuid = (string) ($operation['entity_uuid'] ?? '');
        $operationName = (string) ($operation['operation'] ?? '');
        $payload = is_array($operation['payload'] ?? null) ? $operation['payload'] : [];
        $incomingVersion = (int) ($operation['version'] ?? ($payload['sync_version'] ?? 1));

        if ($entityTable === 'clinical_attachments') {
            return $this->ack(
                $operationUuid,
                $entityTable,
                $entityUuid,
                'failed',
                error: 'Clinical attachment sync requires multipart file upload.',
                retryable: false,
            );
        }

        $registration = $this->registry->get($entityTable);
        if (! $registration || ! $registration->pushEnabled) {
            return $this->ack($operationUuid, $entityTable, $entityUuid, 'failed', error: 'Unsupported sync entity.', retryable: false);
        }

        if ($entityTable === 'appointments') {
            return $this->pushAppointmentOperation(
                registration: $registration,
                operationName: $operationName,
                entityUuid: $entityUuid,
                payload: $payload,
                incomingVersion: $incomingVersion,
                user: $user,
                deviceId: $deviceId,
                operationUuid: $operationUuid,
                entityTable: $entityTable,
            );
        }

        if (in_array($entityTable, ['invoices', 'payments'], true)) {
            return $this->pushFinanceOperation(
                registration: $registration,
                operationName: $operationName,
                entityUuid: $entityUuid,
                payload: $payload,
                incomingVersion: $incomingVersion,
                user: $user,
                deviceId: $deviceId,
                operationUuid: $operationUuid,
                entityTable: $entityTable,
            );
        }

        if (in_array($entityTable, ['suppliers', 'purchases', 'supplier_payments'], true)) {
            return $this->pushInventoryFinancialOperation(
                registration: $registration,
                operationName: $operationName,
                entityUuid: $entityUuid,
                payload: $payload,
                incomingVersion: $incomingVersion,
                user: $user,
                deviceId: $deviceId,
                operationUuid: $operationUuid,
                entityTable: $entityTable,
            );
        }

        try {
            return DB::transaction(function () use ($registration, $operationName, $entityUuid, $payload, $incomingVersion, $user, $deviceId, $operationUuid, $entityTable): array {
                $model = $this->findModel($registration, $entityUuid);
                $isDelete = in_array($operationName, ['delete', 'pendingDelete'], true);

                if ($isDelete) {
                    if (! $model) {
                        $ack = $this->ack($operationUuid, $entityTable, $entityUuid, 'acknowledged', serverVersion: $incomingVersion);
                        $this->log($ack, $operationName, $user, $deviceId, $payload);

                        return $ack;
                    }
                    if ($this->hasVersionConflict($registration, $model, $incomingVersion)) {
                        $ack = $this->conflictAck($operationUuid, $entityTable, $entityUuid, $model, $registration);
                        $this->log($ack, $operationName, $user, $deviceId, $payload);

                        return $ack;
                    }
                    $this->bumpVersion($registration, $model, $incomingVersion);
                    $this->setActorColumns($model, $user, creating: false);
                    $model->save();
                    $model->delete();

                    $ack = $this->ack($operationUuid, $entityTable, $entityUuid, 'acknowledged', serverVersion: $this->versionOf($model));
                    $this->log($ack, $operationName, $user, $deviceId, $payload);

                    return $ack;
                }

                $creating = ! $model;
                if (! $model) {
                    $modelClass = $registration->modelClass;
                    $model = new $modelClass;
                    $model->forceFill(['uuid' => $entityUuid]);
                } elseif ($this->isTrashed($model)) {
                    $model->restore();
                }

                if (! $creating && $this->hasVersionConflict($registration, $model, $incomingVersion)) {
                    $ack = $this->conflictAck($operationUuid, $entityTable, $entityUuid, $model, $registration);
                    $this->log($ack, $operationName, $user, $deviceId, $payload);

                    return $ack;
                }

                $model->fill($this->payloadForFill($registration, $payload));
                $this->setActorColumns($model, $user, $creating);
                $this->bumpVersion($registration, $model, $incomingVersion, creating: $creating);
                $model->save();
                $model = $this->reload($registration, $model);

                $ack = $this->ack(
                    $operationUuid,
                    $entityTable,
                    $entityUuid,
                    'acknowledged',
                    serverVersion: $this->versionOf($model),
                    payload: $this->resourcePayload($registration, $model),
                );
                $this->log($ack, $operationName, $user, $deviceId, $payload);

                return $ack;
            });
        } catch (ValidationException|AuthorizationException $exception) {
            $ack = $this->ack($operationUuid, $entityTable, $entityUuid, 'failed', error: $exception->getMessage(), retryable: false);
            $this->log($ack, $operationName, $user, $deviceId, $payload);

            return $ack;
        } catch (Throwable $exception) {
            $ack = $this->ack($operationUuid, $entityTable, $entityUuid, 'failed', error: $exception->getMessage(), retryable: true);
            $this->log($ack, $operationName, $user, $deviceId, $payload);

            return $ack;
        }
    }

    private function pushAppointmentOperation(
        SyncEntityRegistration $registration,
        string $operationName,
        string $entityUuid,
        array $payload,
        int $incomingVersion,
        ?User $user,
        ?string $deviceId,
        string $operationUuid,
        string $entityTable,
    ): array {
        try {
            return DB::transaction(function () use ($registration, $operationName, $entityUuid, $payload, $incomingVersion, $user, $deviceId, $operationUuid, $entityTable): array {
                /** @var Appointment|null $model */
                $model = $this->findModel($registration, $entityUuid);
                $isDelete = in_array($operationName, ['delete', 'pendingDelete'], true);

                if ($isDelete) {
                    $this->assertUserPermission($user, PermissionKey::APPOINTMENTS_DELETE);

                    if (! $model) {
                        $ack = $this->ack($operationUuid, $entityTable, $entityUuid, 'acknowledged', serverVersion: $incomingVersion);
                        $this->log($ack, $operationName, $user, $deviceId, $payload);

                        return $ack;
                    }

                    if ($this->hasVersionConflict($registration, $model, $incomingVersion)) {
                        $ack = $this->conflictAck($operationUuid, $entityTable, $entityUuid, $model, $registration);
                        $this->log($ack, $operationName, $user, $deviceId, $payload);

                        return $ack;
                    }

                    if (! $this->isTrashed($model)) {
                        $model->forceFill([
                            'updated_by' => $user?->id,
                            'sync_version' => max($this->versionOf($model) + 1, $incomingVersion + 1, 1),
                        ])->save();
                        $this->appointmentService->delete($model, $user);
                    }

                    $model = $this->reload($registration, $model);
                    $ack = $this->ack($operationUuid, $entityTable, $entityUuid, 'acknowledged', serverVersion: $this->versionOf($model));
                    $this->log($ack, $operationName, $user, $deviceId, $payload);

                    return $ack;
                }

                $data = $this->validatedAppointmentSyncPayload($payload, creating: ! $model);

                if ($operationName === 'create' || str_starts_with($operationName, 'pendingCreate')) {
                    $this->assertUserPermission($user, PermissionKey::APPOINTMENTS_CREATE);

                    if ($model && $this->isTrashed($model)) {
                        $ack = $this->ack($operationUuid, $entityTable, $entityUuid, 'failed', error: 'Appointment was deleted on the server.', retryable: false);
                        $this->log($ack, $operationName, $user, $deviceId, $payload);

                        return $ack;
                    }

                    if ($model) {
                        $ack = $this->ack(
                            $operationUuid,
                            $entityTable,
                            $entityUuid,
                            'acknowledged',
                            serverVersion: $this->versionOf($model),
                            payload: $this->resourcePayload($registration, $this->reload($registration, $model)),
                        );
                        $this->log($ack, $operationName, $user, $deviceId, $payload);

                        return $ack;
                    }

                    $created = $this->appointmentService->create($data, $user);
                    $created->forceFill(['uuid' => $entityUuid])->save();
                    $created = $this->setCreatedSyncVersion($created, $incomingVersion);
                    $created = $this->reload($registration, $created);

                    $ack = $this->ack(
                        $operationUuid,
                        $entityTable,
                        $entityUuid,
                        'acknowledged',
                        serverVersion: $this->versionOf($created),
                        payload: $this->resourcePayload($registration, $created),
                    );
                    $this->log($ack, $operationName, $user, $deviceId, $payload);

                    return $ack;
                }

                $this->assertUserPermission($user, PermissionKey::APPOINTMENTS_UPDATE);

                if (! $model || $this->isTrashed($model)) {
                    $ack = $this->ack($operationUuid, $entityTable, $entityUuid, 'failed', error: 'Appointment was not found for sync update.', retryable: false);
                    $this->log($ack, $operationName, $user, $deviceId, $payload);

                    return $ack;
                }

                if ($this->hasVersionConflict($registration, $model, $incomingVersion)) {
                    $ack = $this->conflictAck($operationUuid, $entityTable, $entityUuid, $model, $registration);
                    $this->log($ack, $operationName, $user, $deviceId, $payload);

                    return $ack;
                }

                $updated = $this->appointmentService->update($model, $data, $user);
                if ($this->versionOf($updated) < $incomingVersion + 1) {
                    $updated->forceFill(['sync_version' => $incomingVersion + 1])->save();
                    $updated = $updated->refresh();
                }
                $updated = $this->reload($registration, $updated);

                $ack = $this->ack(
                    $operationUuid,
                    $entityTable,
                    $entityUuid,
                    'acknowledged',
                    serverVersion: $this->versionOf($updated),
                    payload: $this->resourcePayload($registration, $updated),
                );
                $this->log($ack, $operationName, $user, $deviceId, $payload);

                return $ack;
            });
        } catch (ValidationException|AuthorizationException $exception) {
            $ack = $this->ack($operationUuid, $entityTable, $entityUuid, 'failed', error: $exception->getMessage(), retryable: false);
            $this->log($ack, $operationName, $user, $deviceId, $payload);

            return $ack;
        } catch (Throwable $exception) {
            $ack = $this->ack($operationUuid, $entityTable, $entityUuid, 'failed', error: $exception->getMessage(), retryable: true);
            $this->log($ack, $operationName, $user, $deviceId, $payload);

            return $ack;
        }
    }

    /**
     * @return array<string, mixed>
     */
    private function validatedAppointmentSyncPayload(array $payload, bool $creating): array
    {
        $data = $payload;

        foreach ([
            'patient_name',
            'patient_phone',
            'doctor_name',
            'branch_name',
            'chair_name',
            'created_at',
            'updated_at',
            'deleted_at',
        ] as $clientOnlyField) {
            unset($data[$clientOnlyField]);
        }

        $this->resolveAppointmentRelation($data, 'patient_uuid', Patient::class, 'patient_id');
        $this->resolveAppointmentRelation($data, 'doctor_uuid', Doctor::class, 'doctor_id');
        $this->resolveAppointmentRelation($data, 'visit_uuid', Visit::class, 'visit_id');

        $rules = [
            'clinic_id' => ['nullable', 'integer', 'min:1'],
            'branch_id' => ['nullable', 'integer', 'min:1'],
            'patient_id' => ['nullable', 'integer', 'exists:patients,id'],
            'patient_uuid' => ['nullable', 'uuid', 'exists:patients,uuid'],
            'doctor_id' => [$creating ? 'required_without:doctor_uuid' : 'sometimes', 'integer', 'min:1'],
            'doctor_uuid' => [$creating ? 'required_without:doctor_id' : 'sometimes', 'uuid', 'exists:doctors,uuid'],
            'chair_id' => ['nullable', 'integer', 'min:1'],
            'visit_id' => ['nullable', 'integer', 'min:1'],
            'visit_uuid' => ['nullable', 'uuid', 'exists:visits,uuid'],
            'title' => [$creating ? 'required' : 'sometimes', 'string', 'max:255'],
            'appointment_type' => ['sometimes', Rule::in(config('appointments.appointment_types'))],
            'start_at' => [$creating ? 'required' : 'sometimes', 'date'],
            'end_at' => [$creating ? 'required' : 'sometimes', 'date'],
            'status' => ['sometimes', Rule::in(config('appointments.statuses'))],
            'confirmation_status' => ['sometimes', Rule::in(config('appointments.confirmation_statuses'))],
            'color' => ['nullable', 'string', 'max:24'],
            'notes' => ['nullable', 'string', 'max:5000'],
            'internal_notes' => ['nullable', 'string', 'max:5000'],
            'reminder_at' => ['nullable', 'date'],
            'is_waiting_list' => ['sometimes', 'boolean'],
            'is_emergency' => ['sometimes', 'boolean'],
            'repeat_rule' => ['nullable', 'string', 'max:255'],
            'patient_status_override' => ['sometimes', 'boolean'],
            'patient_status_override_reason' => ['nullable', 'string', 'max:2000'],
            'sync_version' => ['sometimes', 'integer', 'min:1'],
        ];

        if ($creating) {
            $rules['end_at'][] = 'after:start_at';
        }

        return Validator::make($data, $rules)->validate();
    }

    /**
     * @param  class-string<Model>  $modelClass
     */
    private function resolveAppointmentRelation(array &$data, string $uuidKey, string $modelClass, string $idKey): void
    {
        if (! isset($data[$uuidKey]) || isset($data[$idKey])) {
            return;
        }

        $id = $modelClass::query()
            ->where('uuid', (string) $data[$uuidKey])
            ->value('id');

        if ($id !== null) {
            $data[$idKey] = $id;
        }
    }

    private function assertUserPermission(?User $user, string $permission): void
    {
        if (! $user || ! method_exists($user, 'hasPermission') || ! $user->hasPermission($permission)) {
            throw new AuthorizationException('Missing required permission.');
        }
    }

    private function pushFinanceOperation(
        SyncEntityRegistration $registration,
        string $operationName,
        string $entityUuid,
        array $payload,
        int $incomingVersion,
        ?User $user,
        ?string $deviceId,
        string $operationUuid,
        string $entityTable,
    ): array {
        try {
            return DB::transaction(function () use ($registration, $operationName, $entityUuid, $payload, $incomingVersion, $user, $deviceId, $operationUuid, $entityTable): array {
                $model = $this->findModel($registration, $entityUuid);
                $isDelete = in_array($operationName, ['delete', 'pendingDelete'], true);

                if ($isDelete) {
                    $this->assertFinanceSyncPermission($entityTable, 'delete', $payload, $user);

                    if (! $model) {
                        $ack = $this->ack($operationUuid, $entityTable, $entityUuid, 'acknowledged', serverVersion: $incomingVersion);
                        $this->log($ack, $operationName, $user, $deviceId, $payload);

                        return $ack;
                    }

                    if ($this->hasVersionConflict($registration, $model, $incomingVersion)) {
                        $ack = $this->conflictAck($operationUuid, $entityTable, $entityUuid, $model, $registration);
                        $this->log($ack, $operationName, $user, $deviceId, $payload);

                        return $ack;
                    }

                    if ($entityTable === 'invoices') {
                        /** @var Invoice $model */
                        $this->accountingService->deleteInvoice($model, $user);
                    } else {
                        /** @var Payment $model */
                        $this->accountingService->deletePayment($model, $user);
                    }
                    $model = $this->reload($registration, $model);
                    $ack = $this->ack($operationUuid, $entityTable, $entityUuid, 'acknowledged', serverVersion: $this->versionOf($model));
                    $this->log($ack, $operationName, $user, $deviceId, $payload);

                    return $ack;
                }

                if ($operationName === 'create' || str_starts_with($operationName, 'pendingCreate')) {
                    $this->assertFinanceSyncPermission($entityTable, 'create', $payload, $user);

                    if ($model) {
                        $ack = $this->ack(
                            $operationUuid,
                            $entityTable,
                            $entityUuid,
                            'acknowledged',
                            serverVersion: $this->versionOf($model),
                            payload: $this->resourcePayload($registration, $this->reload($registration, $model)),
                        );
                        $this->log($ack, $operationName, $user, $deviceId, $payload);

                        return $ack;
                    }

                    $model = $entityTable === 'invoices'
                        ? $this->createInvoiceFromSync($entityUuid, $payload, $incomingVersion, $user)
                        : $this->createPaymentFromSync($entityUuid, $payload, $incomingVersion, $user);

                    $model = $this->reload($registration, $model);
                    $ack = $this->ack(
                        $operationUuid,
                        $entityTable,
                        $entityUuid,
                        'acknowledged',
                        serverVersion: $this->versionOf($model),
                        payload: $this->resourcePayload($registration, $model),
                    );
                    $this->log($ack, $operationName, $user, $deviceId, $payload);

                    return $ack;
                }

                $this->assertFinanceSyncPermission($entityTable, 'update', $payload, $user);

                if (! $model) {
                    $label = $entityTable === 'payments' ? 'Payment' : 'Invoice';
                    $ack = $this->ack($operationUuid, $entityTable, $entityUuid, 'failed', error: "{$label} was not found for sync update.", retryable: false);
                    $this->log($ack, $operationName, $user, $deviceId, $payload);

                    return $ack;
                }

                if ($this->hasVersionConflict($registration, $model, $incomingVersion)) {
                    $ack = $this->conflictAck($operationUuid, $entityTable, $entityUuid, $model, $registration);
                    $this->log($ack, $operationName, $user, $deviceId, $payload);

                    return $ack;
                }

                $updated = $entityTable === 'invoices'
                    ? $this->accountingService->updateInvoice($model, $payload, $user)
                    : $this->accountingService->updatePayment($model, $payload, $user);
                $ack = $this->ack(
                    $operationUuid,
                    $entityTable,
                    $entityUuid,
                    'acknowledged',
                    serverVersion: $this->versionOf($updated),
                    payload: $this->resourcePayload($registration, $this->reload($registration, $updated)),
                );
                $this->log($ack, $operationName, $user, $deviceId, $payload);

                return $ack;
            });
        } catch (ValidationException|AuthorizationException $exception) {
            $ack = $this->ack($operationUuid, $entityTable, $entityUuid, 'failed', error: $exception->getMessage(), retryable: false);
            $this->log($ack, $operationName, $user, $deviceId, $payload);

            return $ack;
        } catch (Throwable $exception) {
            $ack = $this->ack($operationUuid, $entityTable, $entityUuid, 'failed', error: $exception->getMessage(), retryable: true);
            $this->log($ack, $operationName, $user, $deviceId, $payload);

            return $ack;
        }
    }

    private function assertFinanceSyncPermission(string $entityTable, string $action, array $payload, ?User $user): void
    {
        $permission = match ($entityTable.'.'.$action) {
            'invoices.create' => PermissionKey::FINANCE_INVOICES_CREATE,
            'invoices.update' => PermissionKey::FINANCE_INVOICES_UPDATE,
            'invoices.delete' => PermissionKey::FINANCE_INVOICES_VOID,
            'payments.create' => ($payload['is_refund'] ?? false)
                ? PermissionKey::FINANCE_PAYMENTS_REFUND
                : PermissionKey::FINANCE_PAYMENTS_CREATE,
            'payments.update' => PermissionKey::FINANCE_PAYMENTS_UPDATE,
            'payments.delete' => PermissionKey::FINANCE_PAYMENTS_DELETE,
            default => throw ValidationException::withMessages(['entity_table' => ['Unsupported finance sync action.']]),
        };

        $this->assertUserPermission($user, $permission);
    }

    private function createInvoiceFromSync(string $entityUuid, array $payload, int $incomingVersion, ?User $user): Invoice
    {
        $invoice = $this->accountingService->createInvoice([
            ...$payload,
            'uuid' => $entityUuid,
        ], $user);

        return $this->setCreatedSyncVersion($invoice, $incomingVersion);
    }

    private function createPaymentFromSync(string $entityUuid, array $payload, int $incomingVersion, ?User $user): Payment
    {
        if (($payload['is_refund'] ?? false) && isset($payload['refunded_payment_uuid'])) {
            $original = Payment::query()
                ->where('uuid', (string) $payload['refunded_payment_uuid'])
                ->first();

            if (! $original) {
                throw ValidationException::withMessages([
                    'refunded_payment_uuid' => ['The original payment to refund was not found.'],
                ]);
            }

            $payment = $this->accountingService->refundPayment($original, [
                ...$payload,
                'uuid' => $entityUuid,
                'amount' => abs((float) ($payload['amount'] ?? 0)),
            ], $user);

            return $this->setCreatedSyncVersion($payment, $incomingVersion);
        }

        $payment = $this->accountingService->createPayment([
            ...$payload,
            'uuid' => $entityUuid,
        ], $user);

        return $this->setCreatedSyncVersion($payment, $incomingVersion);
    }

    private function pushInventoryFinancialOperation(
        SyncEntityRegistration $registration,
        string $operationName,
        string $entityUuid,
        array $payload,
        int $incomingVersion,
        ?User $user,
        ?string $deviceId,
        string $operationUuid,
        string $entityTable,
    ): array {
        try {
            return DB::transaction(function () use ($registration, $operationName, $entityUuid, $payload, $incomingVersion, $user, $deviceId, $operationUuid, $entityTable): array {
                $model = $this->findModel($registration, $entityUuid);
                $isDelete = in_array($operationName, ['delete', 'pendingDelete'], true);

                if ($isDelete) {
                    $this->assertInventoryFinancialPermission($entityTable, 'delete', $user);

                    if (! $model) {
                        $ack = $this->ack($operationUuid, $entityTable, $entityUuid, 'acknowledged', serverVersion: $incomingVersion);
                        $this->log($ack, $operationName, $user, $deviceId, $payload);

                        return $ack;
                    }

                    if ($this->hasVersionConflict($registration, $model, $incomingVersion)) {
                        $ack = $this->conflictAck($operationUuid, $entityTable, $entityUuid, $model, $registration);
                        $this->log($ack, $operationName, $user, $deviceId, $payload);

                        return $ack;
                    }

                    $this->deleteInventoryFinancialModel($entityTable, $model, $user);
                    $model = $this->reload($registration, $model);
                    $ack = $this->ack($operationUuid, $entityTable, $entityUuid, 'acknowledged', serverVersion: $this->versionOf($model));
                    $this->log($ack, $operationName, $user, $deviceId, $payload);

                    return $ack;
                }

                if ($operationName === 'create' || str_starts_with($operationName, 'pendingCreate')) {
                    $this->assertInventoryFinancialPermission($entityTable, 'create', $user);

                    if ($model) {
                        $ack = $this->ack(
                            $operationUuid,
                            $entityTable,
                            $entityUuid,
                            'acknowledged',
                            serverVersion: $this->versionOf($model),
                            payload: $this->resourcePayload($registration, $this->reload($registration, $model)),
                        );
                        $this->log($ack, $operationName, $user, $deviceId, $payload);

                        return $ack;
                    }

                    $created = $this->createInventoryFinancialModel($entityTable, $entityUuid, $payload, $incomingVersion, $user);
                    $created = $this->reload($registration, $created);
                    $ack = $this->ack(
                        $operationUuid,
                        $entityTable,
                        $entityUuid,
                        'acknowledged',
                        serverVersion: $this->versionOf($created),
                        payload: $this->resourcePayload($registration, $created),
                    );
                    $this->log($ack, $operationName, $user, $deviceId, $payload);

                    return $ack;
                }

                $this->assertInventoryFinancialPermission($entityTable, 'update', $user);

                if (! $model || $this->isTrashed($model)) {
                    $ack = $this->ack($operationUuid, $entityTable, $entityUuid, 'failed', error: $this->syncLabel($entityTable).' was not found for sync update.', retryable: false);
                    $this->log($ack, $operationName, $user, $deviceId, $payload);

                    return $ack;
                }

                if ($this->hasVersionConflict($registration, $model, $incomingVersion)) {
                    $ack = $this->conflictAck($operationUuid, $entityTable, $entityUuid, $model, $registration);
                    $this->log($ack, $operationName, $user, $deviceId, $payload);

                    return $ack;
                }

                $updated = $this->updateInventoryFinancialModel($entityTable, $model, $payload, $user);
                $ack = $this->ack(
                    $operationUuid,
                    $entityTable,
                    $entityUuid,
                    'acknowledged',
                    serverVersion: $this->versionOf($updated),
                    payload: $this->resourcePayload($registration, $this->reload($registration, $updated)),
                );
                $this->log($ack, $operationName, $user, $deviceId, $payload);

                return $ack;
            });
        } catch (ValidationException|AuthorizationException $exception) {
            $ack = $this->ack($operationUuid, $entityTable, $entityUuid, 'failed', error: $exception->getMessage(), retryable: false);
            $this->log($ack, $operationName, $user, $deviceId, $payload);

            return $ack;
        } catch (Throwable $exception) {
            $ack = $this->ack($operationUuid, $entityTable, $entityUuid, 'failed', error: $exception->getMessage(), retryable: true);
            $this->log($ack, $operationName, $user, $deviceId, $payload);

            return $ack;
        }
    }

    private function createInventoryFinancialModel(string $entityTable, string $entityUuid, array $payload, int $incomingVersion, ?User $user): Model
    {
        if ($entityTable === 'purchases') {
            $this->assertPurchaseInventoryVersionsFresh($payload);
        }

        $model = match ($entityTable) {
            'suppliers' => $this->inventoryService->createSupplier($payload, $user),
            'purchases' => $this->inventoryService->createPurchase($payload, $user),
            'supplier_payments' => $this->inventoryService->createSupplierPayment([
                ...$payload,
                'uuid' => $entityUuid,
            ], $user),
            default => throw ValidationException::withMessages(['entity_table' => ['Unsupported inventory sync entity.']]),
        };

        $model->forceFill(['uuid' => $entityUuid])->save();

        return $this->setCreatedSyncVersion($model, $incomingVersion);
    }

    private function updateInventoryFinancialModel(string $entityTable, Model $model, array $payload, ?User $user): Model
    {
        if ($entityTable === 'purchases') {
            $this->assertPurchaseInventoryVersionsFresh($payload);
        }

        return match ($entityTable) {
            'suppliers' => $this->inventoryService->updateSupplier($model, $payload, $user),
            'purchases' => $this->inventoryService->updatePurchase($model, $payload, $user),
            'supplier_payments' => $this->inventoryService->updateSupplierPayment($model, $payload, $user),
            default => throw ValidationException::withMessages(['entity_table' => ['Unsupported inventory sync entity.']]),
        };
    }

    private function deleteInventoryFinancialModel(string $entityTable, Model $model, ?User $user): void
    {
        match ($entityTable) {
            'suppliers' => $this->inventoryService->deleteSupplier($model, $user),
            'purchases' => $this->inventoryService->deletePurchase($model, $user, 'Offline sync cancellation'),
            'supplier_payments' => $this->inventoryService->deleteSupplierPayment($model, $user),
            default => throw ValidationException::withMessages(['entity_table' => ['Unsupported inventory sync entity.']]),
        };
    }

    private function assertInventoryFinancialPermission(string $entityTable, string $action, ?User $user): void
    {
        $permission = match ($entityTable.'.'.$action) {
            'suppliers.create' => PermissionKey::SUPPLIERS_CREATE,
            'suppliers.update' => PermissionKey::SUPPLIERS_UPDATE,
            'suppliers.delete' => PermissionKey::SUPPLIERS_DELETE,
            'purchases.create' => PermissionKey::PURCHASES_CREATE,
            'purchases.update' => PermissionKey::PURCHASES_UPDATE,
            'purchases.delete' => PermissionKey::PURCHASES_VOID,
            'supplier_payments.create' => PermissionKey::SUPPLIER_PAYMENTS_CREATE,
            'supplier_payments.update' => PermissionKey::SUPPLIER_PAYMENTS_UPDATE,
            'supplier_payments.delete' => PermissionKey::SUPPLIER_PAYMENTS_VOID,
            default => throw ValidationException::withMessages(['entity_table' => ['Unsupported inventory sync action.']]),
        };

        $this->assertUserPermission($user, $permission);
    }

    private function assertPurchaseInventoryVersionsFresh(array $payload): void
    {
        foreach (($payload['items'] ?? []) as $item) {
            if (! is_array($item) || empty($item['inventory_item_uuid'])) {
                continue;
            }

            $clientVersion = (int) ($item['inventory_item_sync_version'] ?? $item['stock_sync_version'] ?? 0);
            if ($clientVersion <= 0) {
                continue;
            }

            $serverVersion = (int) InventoryItem::query()
                ->where('uuid', (string) $item['inventory_item_uuid'])
                ->value('sync_version');

            if ($serverVersion > $clientVersion) {
                throw ValidationException::withMessages([
                    'items' => ['Inventory stock changed on the server. Refresh inventory before syncing this purchase.'],
                ]);
            }
        }
    }

    private function syncLabel(string $entityTable): string
    {
        return match ($entityTable) {
            'suppliers' => 'Supplier',
            'purchases' => 'Purchase',
            'supplier_payments' => 'Supplier payment',
            default => 'Record',
        };
    }

    /**
     * @template TModel of Model
     *
     * @param  TModel  $model
     * @return TModel
     */
    private function setCreatedSyncVersion(Model $model, int $incomingVersion): Model
    {
        $model->forceFill([
            'sync_version' => max($this->versionOf($model), $incomingVersion + 1, 1),
        ])->save();

        return $model->refresh();
    }

    /**
     * @param  array<int, string>  $entityTables
     * @return array{changes: array<int, array<string, mixed>>, checkpoint: string, has_more: bool}
     */
    public function pull(?string $checkpoint, array $entityTables, int $limit, ?User $user = null): array
    {
        $tables = $entityTables === [] ? $this->registry->tables() : $entityTables;
        $changes = [];
        $since = $checkpoint ? Carbon::parse($checkpoint) : Carbon::createFromTimestamp(0);

        foreach ($tables as $table) {
            $registration = $this->registry->get($table);
            if (! $registration || ! $registration->pullEnabled) {
                continue;
            }

            $query = $this->queryFor($registration);
            if ($registration->entityTable === 'notifications' && $user) {
                $query->where('user_id', $user->id);
            }
            $modelClass = $registration->modelClass;
            $columns = Schema::getColumnListing((new $modelClass)->getTable());
            $query->where(function ($nested) use ($since, $columns): void {
                $hasPredicate = false;
                foreach (['created_at', 'updated_at', 'deleted_at'] as $column) {
                    if (in_array($column, $columns, true)) {
                        $hasPredicate
                            ? $nested->orWhere($column, '>', $since)
                            : $nested->where($column, '>', $since);
                        $hasPredicate = true;
                    }
                }
            });
            foreach ($query->limit($limit)->get() as $model) {
                $changes[] = $this->changeForModel($registration, $model);
            }
        }

        usort($changes, fn (array $a, array $b): int => strcmp($a['changed_at'], $b['changed_at']));
        $changes = array_slice($changes, 0, $limit);

        return [
            'changes' => $changes,
            'checkpoint' => $changes === [] ? now()->toISOString() : end($changes)['changed_at'],
            'has_more' => count($changes) >= $limit,
        ];
    }

    public function saveCheckpoint(?User $user, string $deviceId, string $checkpoint, string $scope = 'default'): void
    {
        DB::table('sync_client_checkpoints')->updateOrInsert(
            ['user_id' => $user?->id, 'device_id' => $deviceId, 'scope' => $scope],
            ['checkpoint' => $checkpoint, 'updated_at' => now(), 'created_at' => now()],
        );
    }

    public function checkpoint(?User $user, string $deviceId, string $scope = 'default'): ?string
    {
        return DB::table('sync_client_checkpoints')
            ->where('user_id', $user?->id)
            ->where('device_id', $deviceId)
            ->where('scope', $scope)
            ->value('checkpoint');
    }

    /**
     * @param  array<string, mixed>  $resolution
     * @return array{acknowledgement: array<string, mixed>, checkpoint: string}
     */
    public function resolveConflict(array $resolution, ?User $user, ?string $deviceId): array
    {
        $operationUuid = (string) ($resolution['operation_uuid'] ?? Str::uuid());
        $entityTable = (string) ($resolution['entity_table'] ?? '');
        $entityUuid = (string) ($resolution['entity_uuid'] ?? '');
        $operationName = (string) ($resolution['operation'] ?? 'update');
        $strategy = (string) ($resolution['strategy'] ?? 'manual_merge');
        $payload = is_array($resolution['resolved_payload'] ?? null)
            ? $resolution['resolved_payload']
            : [];
        $incomingVersion = (int) ($resolution['version'] ?? ($payload['sync_version'] ?? 1));
        $registration = $this->registry->get($entityTable);

        if (! $registration || ! $registration->pushEnabled) {
            $ack = $this->ack($operationUuid, $entityTable, $entityUuid, 'failed', error: 'Unsupported sync entity.', retryable: false);
            $this->log($ack, 'resolve_conflict:'.$strategy, $user, $deviceId, $payload);

            return [
                'acknowledgement' => $ack,
                'checkpoint' => now()->toISOString(),
            ];
        }

        if ($strategy === 'server_wins') {
            $model = $this->findModel($registration, $entityUuid);
            $ack = $model
                ? $this->ack(
                    $operationUuid,
                    $entityTable,
                    $entityUuid,
                    'acknowledged',
                    serverVersion: $this->versionOf($model),
                    payload: $this->resourcePayload($registration, $this->reload($registration, $model)),
                )
                : $this->ack($operationUuid, $entityTable, $entityUuid, 'failed', error: 'Server record no longer exists.', retryable: false);
            $this->log($ack, 'resolve_conflict:'.$strategy, $user, $deviceId, $payload);

            return [
                'acknowledgement' => $ack,
                'checkpoint' => now()->toISOString(),
            ];
        }

        $result = $this->push([[
            'operation_uuid' => $operationUuid,
            'entity_table' => $entityTable,
            'entity_uuid' => $entityUuid,
            'operation' => $operationName,
            'payload' => $payload,
            'version' => $incomingVersion,
        ]], $user, $deviceId);
        $ack = $result['acknowledgements'][0]
            ?? $this->ack($operationUuid, $entityTable, $entityUuid, 'failed', error: 'Conflict resolution was not acknowledged.', retryable: true);
        $this->log($ack, 'resolve_conflict:'.$strategy, $user, $deviceId, $payload);

        return [
            'acknowledgement' => $ack,
            'checkpoint' => $result['checkpoint'],
        ];
    }

    /**
     * @return array<string, mixed>
     */
    public function status(?User $user, ?string $deviceId): array
    {
        return [
            'registered_entities' => $this->registry->tables(),
            'checkpoint' => $deviceId ? $this->checkpoint($user, $deviceId) : null,
            'last_operations' => DB::table('sync_operation_logs')
                ->when($deviceId, fn ($query) => $query->where('device_id', $deviceId))
                ->latest()
                ->limit(25)
                ->get(),
        ];
    }

    private function findModel(SyncEntityRegistration $registration, string $uuid): ?Model
    {
        return $this->queryFor($registration)->where('uuid', $uuid)->first();
    }

    private function queryFor(SyncEntityRegistration $registration)
    {
        $modelClass = $registration->modelClass;
        $query = $modelClass::query();
        if (in_array(SoftDeletes::class, class_uses_recursive($modelClass), true)) {
            $query->withTrashed();
        }

        return $query->with($registration->eagerLoad);
    }

    private function payloadForFill(SyncEntityRegistration $registration, array $payload): array
    {
        $data = [];
        foreach ($registration->fillable as $field) {
            if (array_key_exists($field, $payload)) {
                $data[$field] = $payload[$field];
            }
        }

        foreach ($registration->uuidRelations as $payloadKey => $relation) {
            if (! array_key_exists($payloadKey, $payload) || $payload[$payloadKey] === null) {
                continue;
            }
            $related = $relation['model']::query()
                ->where('uuid', (string) $payload[$payloadKey])
                ->first();
            if ($related) {
                $data[$relation['column']] = $related->id;
            }
        }

        return $data;
    }

    private function setActorColumns(Model $model, ?User $user, bool $creating): void
    {
        if ($creating && in_array('created_by', $model->getFillable(), true)) {
            $model->setAttribute('created_by', $user?->id);
        }
        if (in_array('updated_by', $model->getFillable(), true)) {
            $model->setAttribute('updated_by', $user?->id);
        }
    }

    private function hasVersionConflict(SyncEntityRegistration $registration, Model $model, int $incomingVersion): bool
    {
        return $registration->versioned &&
            $incomingVersion > 0 &&
            $this->versionOf($model) > $incomingVersion;
    }

    private function bumpVersion(SyncEntityRegistration $registration, Model $model, int $incomingVersion, bool $creating = false): void
    {
        if (! $registration->versioned) {
            return;
        }
        $current = $creating ? 0 : $this->versionOf($model);
        $model->setAttribute('sync_version', max($current + 1, $incomingVersion + 1, 1));
    }

    private function versionOf(Model $model): int
    {
        return (int) ($model->getAttribute('sync_version') ?? 1);
    }

    private function isTrashed(Model $model): bool
    {
        return method_exists($model, 'trashed') && $model->trashed();
    }

    private function reload(SyncEntityRegistration $registration, Model $model): Model
    {
        return $this->queryFor($registration)->whereKey($model->getKey())->first() ?? $model;
    }

    /**
     * @return array<string, mixed>
     */
    private function resourcePayload(SyncEntityRegistration $registration, Model $model): array
    {
        if (! $registration->resourceClass) {
            return $model->toArray();
        }

        $resource = new $registration->resourceClass($model);

        return $resource->resolve(request());
    }

    /**
     * @return array<string, mixed>
     */
    private function changeForModel(SyncEntityRegistration $registration, Model $model): array
    {
        $deletedAt = $model->getAttribute('deleted_at');
        $updatedAt = $model->getAttribute('updated_at') ?? $model->getAttribute('created_at') ?? now();
        $changedAt = $deletedAt ?: $updatedAt;

        return [
            'entity_table' => $registration->entityTable,
            'entity_uuid' => $model->getAttribute('uuid'),
            'operation' => $deletedAt ? 'delete' : 'upsert',
            'payload' => $deletedAt ? ['uuid' => $model->getAttribute('uuid')] : $this->resourcePayload($registration, $model),
            'version' => $this->versionOf($model),
            'changed_at' => $changedAt->toISOString(),
            'deleted_at' => $deletedAt?->toISOString(),
        ];
    }

    /**
     * @return array<string, mixed>
     */
    private function ack(
        string $operationUuid,
        string $entityTable,
        string $entityUuid,
        string $status,
        ?int $serverVersion = null,
        ?string $error = null,
        bool $retryable = false,
        ?array $payload = null,
    ): array {
        return [
            'operation_uuid' => $operationUuid,
            'entity_table' => $entityTable,
            'entity_uuid' => $entityUuid,
            'status' => $status,
            'server_version' => $serverVersion,
            'error' => $error,
            'retryable' => $retryable,
            'payload' => $payload,
        ];
    }

    private function conflictAck(string $operationUuid, string $entityTable, string $entityUuid, Model $model, SyncEntityRegistration $registration): array
    {
        return $this->ack(
            $operationUuid,
            $entityTable,
            $entityUuid,
            'conflict',
            serverVersion: $this->versionOf($model),
            error: 'Server version is newer than client version.',
            retryable: false,
            payload: $this->resourcePayload($registration, $this->reload($registration, $model)),
        );
    }

    private function log(array $ack, string $operation, ?User $user, ?string $deviceId, array $payload): void
    {
        DB::table('sync_operation_logs')->insert([
            'user_id' => $user?->id,
            'device_id' => $deviceId,
            'operation_uuid' => $ack['operation_uuid'],
            'entity_table' => $ack['entity_table'],
            'entity_uuid' => $ack['entity_uuid'],
            'operation' => $operation,
            'status' => $ack['status'],
            'server_version' => $ack['server_version'],
            'error' => $ack['error'],
            'payload' => json_encode($payload),
            'created_at' => now(),
            'updated_at' => now(),
        ]);
    }
}
