<?php

namespace App\Services\Patients;

use App\Models\Patient;
use App\Models\User;
use App\Services\AuditLogService;
use App\Services\Support\DocumentNumberService;
use App\Support\Audit\AuditEvent;
use Carbon\CarbonInterface;
use Illuminate\Database\QueryException;
use Illuminate\Support\Arr;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

final class PatientService
{
    private const FILE_NUMBER_ATTEMPTS = 5;

    private const PATIENT_FIELDS = [
        'clinic_id',
        'branch_id',
        'file_number',
        'full_name',
        'phone',
        'whatsapp',
        'email',
        'gender',
        'birth_date',
        'address',
        'city',
        'occupation',
        'marital_status',
        'referral_source',
        'avatar_file_id',
        'status',
        'notes',
    ];

    public function __construct(
        private readonly AuditLogService $auditLogService,
        private readonly DocumentNumberService $documentNumberService,
    ) {}

    public function create(array $data, ?User $actor): Patient
    {
        $autoFileNumber = blank($data['file_number'] ?? null);

        for ($attempt = 1; $attempt <= self::FILE_NUMBER_ATTEMPTS; $attempt++) {
            try {
                return DB::transaction(function () use ($data, $actor, $autoFileNumber): Patient {
                    $patientData = Arr::only($data, self::PATIENT_FIELDS);
                    if ($autoFileNumber) {
                        $patientData['file_number'] = $this->nextFileNumber();
                    }
                    $patientData['age_cached'] = $this->ageFromBirthDate($patientData['birth_date'] ?? null);
                    $patientData['created_by'] = $actor?->id;
                    $patientData['updated_by'] = $actor?->id;

                    $this->assertNoDuplicatePatient($patientData);

                    $patient = Patient::query()->create($patientData);

                    if (array_key_exists('medical_history', $data)) {
                        $patient->medicalHistory()->create($this->normalizeMedicalHistory($data['medical_history']));
                        $this->record('patients.medical_history_updated', $patient, $actor);
                    }

                    if (array_key_exists('tag_ids', $data)) {
                        $patient->tags()->sync($data['tag_ids']);
                        $this->record('patient_tags.changed', $patient, $actor, ['tag_ids' => $data['tag_ids']]);
                    }

                    $this->record('patients.created', $patient, $actor);

                    return $patient->load(['medicalHistory', 'tags']);
                });
            } catch (QueryException $exception) {
                if ($this->isFileNumberConflict($exception) && $autoFileNumber) {
                    continue;
                }

                if ($this->isFileNumberConflict($exception)) {
                    throw ValidationException::withMessages([
                        'file_number' => ['A patient with this file number already exists.'],
                    ]);
                }

                throw $exception;
            }
        }

        throw ValidationException::withMessages([
            'file_number' => ['Unable to generate a unique file number. Please try again.'],
        ]);
    }

    public function update(Patient $patient, array $data, ?User $actor): Patient
    {
        return DB::transaction(function () use ($patient, $data, $actor): Patient {
            $patientData = Arr::only($data, self::PATIENT_FIELDS);

            if (array_key_exists('birth_date', $patientData)) {
                $patientData['age_cached'] = $this->ageFromBirthDate($patientData['birth_date']);
            }

            if ($patientData !== []) {
                $this->assertNoDuplicatePatient($patientData, $patient);
                $patientData['updated_by'] = $actor?->id;
                $patientData['sync_version'] = $patient->sync_version + 1;
                $patient->fill($patientData)->save();
                $this->record('patients.updated', $patient, $actor, ['changed' => array_keys($patientData)]);
            }

            if (array_key_exists('medical_history', $data)) {
                $this->updateMedicalHistory($patient, $data['medical_history'], $actor);
            }

            if (array_key_exists('tag_ids', $data)) {
                $patient->tags()->sync($data['tag_ids']);
                $this->record('patient_tags.changed', $patient, $actor, ['tag_ids' => $data['tag_ids']]);
            }

            return $patient->refresh()->load(['medicalHistory', 'tags']);
        });
    }

    public function updateMedicalHistory(Patient $patient, array $data, ?User $actor): Patient
    {
        $patient->medicalHistory()->updateOrCreate(
            ['patient_id' => $patient->id],
            $this->normalizeMedicalHistory($data),
        );

        $patient->forceFill([
            'updated_by' => $actor?->id,
            'sync_version' => $patient->sync_version + 1,
        ])->save();

        $this->record('patients.medical_history_updated', $patient, $actor);

        return $patient->refresh()->load(['medicalHistory', 'tags']);
    }

    public function delete(Patient $patient, ?User $actor): void
    {
        $patient->delete();
        $this->record('patients.deleted', $patient, $actor);
    }

    private function normalizeMedicalHistory(array $data): array
    {
        return [
            'chronic_diseases' => array_values($data['chronic_diseases'] ?? []),
            'allergies' => array_values($data['allergies'] ?? []),
            'current_medications' => array_values($data['current_medications'] ?? []),
            'previous_surgeries' => $data['previous_surgeries'] ?? null,
            'pregnancy_status' => $data['pregnancy_status'] ?? null,
            'has_diabetes' => (bool) ($data['has_diabetes'] ?? false),
            'has_hypertension' => (bool) ($data['has_hypertension'] ?? false),
            'has_heart_disease' => (bool) ($data['has_heart_disease'] ?? false),
            'is_smoker' => (bool) ($data['is_smoker'] ?? false),
            'medical_notes' => $data['medical_notes'] ?? null,
        ];
    }

    private function assertNoDuplicatePatient(array $data, ?Patient $except = null): void
    {
        $phone = Patient::normalizePhone($data['phone'] ?? null);
        if ($phone !== null) {
            $duplicate = Patient::query()
                ->when($except, fn ($query) => $query->whereKeyNot($except->id))
                ->where(function ($query) use ($phone): void {
                    $query->where('phone_normalized', $phone)
                        ->orWhere('whatsapp_normalized', $phone);
                })
                ->lockForUpdate()
                ->first();

            if ($duplicate instanceof Patient) {
                throw ValidationException::withMessages([
                    'phone' => ['A patient with this phone number already exists.'],
                ]);
            }
        }

        $whatsapp = Patient::normalizePhone($data['whatsapp'] ?? null);
        if ($whatsapp !== null) {
            $duplicate = Patient::query()
                ->when($except, fn ($query) => $query->whereKeyNot($except->id))
                ->where(function ($query) use ($whatsapp): void {
                    $query->where('phone_normalized', $whatsapp)
                        ->orWhere('whatsapp_normalized', $whatsapp);
                })
                ->lockForUpdate()
                ->first();

            if ($duplicate instanceof Patient) {
                throw ValidationException::withMessages([
                    'whatsapp' => ['A patient with this WhatsApp number already exists.'],
                ]);
            }
        }

        $email = Patient::normalizeEmail($data['email'] ?? null);
        if ($email !== null) {
            $duplicate = Patient::query()
                ->when($except, fn ($query) => $query->whereKeyNot($except->id))
                ->where('email_normalized', $email)
                ->lockForUpdate()
                ->first();

            if ($duplicate instanceof Patient) {
                throw ValidationException::withMessages([
                    'email' => ['A patient with this email already exists.'],
                ]);
            }
        }
    }

    private function nextFileNumber(): string
    {
        do {
            $number = $this->documentNumberService->next('P', padding: 4, periodFormat: 'Ym');
        } while (Patient::query()->withTrashed()->where('file_number', $number)->exists());

        return $number;
    }

    private function isFileNumberConflict(QueryException $exception): bool
    {
        $message = $exception->getMessage();

        return str_contains($message, 'patients_file_number_unique')
            || str_contains($message, 'patients.file_number')
            || str_contains($message, 'file_number');
    }

    private function ageFromBirthDate(mixed $birthDate): ?int
    {
        if (! $birthDate) {
            return null;
        }

        $date = $birthDate instanceof CarbonInterface
            ? $birthDate
            : Carbon::parse($birthDate);

        return $date->age;
    }

    private function record(string $event, Patient $patient, ?User $actor, array $properties = []): void
    {
        $this->auditLogService->record(
            new AuditEvent($event, Patient::class, (string) $patient->id, $properties),
            $actor,
        );
    }
}
