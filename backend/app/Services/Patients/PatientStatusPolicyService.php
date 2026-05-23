<?php

namespace App\Services\Patients;

use App\Enums\PatientStatus;
use App\Models\Patient;
use App\Models\User;
use App\Services\AuditLogService;
use App\Support\Audit\AuditEvent;
use App\Support\Permissions\PermissionKey;
use Illuminate\Auth\Access\AuthorizationException;
use Illuminate\Validation\ValidationException;

final class PatientStatusPolicyService
{
    public function __construct(private readonly AuditLogService $auditLogService) {}

    public function assertCareAllowed(Patient $patient, ?User $actor, array $data): void
    {
        if ($patient->status !== PatientStatus::Blocked->value) {
            return;
        }

        if (! $actor?->hasPermission(PermissionKey::PATIENTS_STATUS_OVERRIDE)) {
            throw new AuthorizationException('Blocked patient requires manager override permission.');
        }

        $reason = $this->overrideReason($data);
        if (! (bool) ($data['patient_status_override'] ?? false) || mb_strlen($reason) < 10) {
            throw ValidationException::withMessages([
                'patient_status_override_reason' => ['Blocked patient requires a documented manager override reason.'],
            ]);
        }
    }

    public function recordCareOverride(
        Patient $patient,
        string $operation,
        string $auditableType,
        string $auditableId,
        ?User $actor,
        array $data,
        array $properties = [],
    ): void {
        if ($patient->status !== PatientStatus::Blocked->value) {
            return;
        }

        $reason = $this->overrideReason($data);
        if (! (bool) ($data['patient_status_override'] ?? false) || $reason === '') {
            return;
        }

        $this->auditLogService->record(
            new AuditEvent(
                'patients.status_override',
                $auditableType,
                $auditableId,
                [
                    ...$properties,
                    'operation' => $operation,
                    'patient_id' => $patient->id,
                    'patient_uuid' => $patient->uuid,
                    'patient_status' => $patient->status,
                    'reason' => $reason,
                ],
            ),
            $actor,
        );
    }

    public function overrideReason(array $data): string
    {
        return trim((string) ($data['patient_status_override_reason'] ?? ''));
    }
}
