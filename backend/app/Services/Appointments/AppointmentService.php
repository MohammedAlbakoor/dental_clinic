<?php

namespace App\Services\Appointments;

use App\Models\Appointment;
use App\Models\Patient;
use App\Models\User;
use App\Services\AuditLogService;
use App\Services\Patients\PatientStatusPolicyService;
use App\Support\Audit\AuditEvent;
use Carbon\CarbonInterface;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Support\Arr;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

final class AppointmentService
{
    private const APPOINTMENT_FIELDS = [
        'clinic_id',
        'branch_id',
        'patient_id',
        'doctor_id',
        'chair_id',
        'visit_id',
        'title',
        'appointment_type',
        'start_at',
        'end_at',
        'status',
        'confirmation_status',
        'color',
        'notes',
        'internal_notes',
        'reminder_at',
        'is_waiting_list',
        'is_emergency',
        'repeat_rule',
    ];

    public function __construct(
        private readonly AuditLogService $auditLogService,
        private readonly PatientStatusPolicyService $patientStatusPolicy,
    ) {}

    public function create(array $data, ?User $actor): Appointment
    {
        return DB::transaction(function () use ($data, $actor): Appointment {
            $payload = $this->normalize($data);
            $payload['created_by'] = $actor?->id;
            $payload['updated_by'] = $actor?->id;

            $patient = $this->patientForPayload($payload);
            if ($patient) {
                $this->patientStatusPolicy->assertCareAllowed($patient, $actor, $data);
            }

            $this->assertBookable($payload);

            $appointment = Appointment::query()->create($payload);
            $this->recordStatus($appointment, null, $appointment->status, $actor, $data['notes'] ?? null);
            $this->record('appointments.created', $appointment, $actor);
            if ($patient) {
                $this->patientStatusPolicy->recordCareOverride(
                    $patient,
                    'appointments.create',
                    Appointment::class,
                    (string) $appointment->id,
                    $actor,
                    $data,
                    ['appointment_uuid' => $appointment->uuid],
                );
            }
            $this->createRepeatOccurrences($appointment, $payload, $actor, $data, $patient, $data['notes'] ?? null);

            return $appointment->load(['patient', 'doctor']);
        });
    }

    public function update(Appointment $appointment, array $data, ?User $actor): Appointment
    {
        return DB::transaction(function () use ($appointment, $data, $actor): Appointment {
            $payload = $this->normalize($data, $appointment);
            $oldStatus = $appointment->status;

            if ($payload !== []) {
                $payload['updated_by'] = $actor?->id;
                $payload['sync_version'] = $appointment->sync_version + 1;
                $patient = $this->patientForPayload($payload, $appointment);
                if ($patient) {
                    $this->patientStatusPolicy->assertCareAllowed($patient, $actor, $data);
                }
                $this->assertBookable($payload, $appointment);
                $appointment->fill($payload)->save();
                if ($patient) {
                    $this->patientStatusPolicy->recordCareOverride(
                        $patient,
                        'appointments.update',
                        Appointment::class,
                        (string) $appointment->id,
                        $actor,
                        $data,
                        ['appointment_uuid' => $appointment->uuid],
                    );
                }
            }

            if (isset($payload['status']) && $payload['status'] !== $oldStatus) {
                $this->recordStatus($appointment, $oldStatus, $payload['status'], $actor, $data['notes'] ?? null);
            }

            $this->record('appointments.updated', $appointment, $actor, ['changed' => array_keys($payload)]);

            return $appointment->refresh()->load(['patient', 'doctor']);
        });
    }

    public function confirm(Appointment $appointment, ?User $actor): Appointment
    {
        return $this->changeStatus(
            appointment: $appointment,
            status: 'confirmed',
            confirmationStatus: 'confirmed',
            actor: $actor,
            event: 'appointments.confirmed',
        );
    }

    public function cancel(Appointment $appointment, ?User $actor, ?string $notes = null): Appointment
    {
        return $this->changeStatus(
            appointment: $appointment,
            status: 'cancelled',
            confirmationStatus: 'declined',
            actor: $actor,
            event: 'appointments.cancelled',
            notes: $notes,
        );
    }

    public function reschedule(Appointment $appointment, array $data, ?User $actor): Appointment
    {
        return DB::transaction(function () use ($appointment, $data, $actor): Appointment {
            $payload = $this->normalize([
                ...$data,
                'status' => 'postponed',
            ], $appointment);
            $oldStatus = $appointment->status;
            $payload['updated_by'] = $actor?->id;
            $payload['sync_version'] = $appointment->sync_version + 1;

            if ($appointment->patient) {
                $this->patientStatusPolicy->assertCareAllowed($appointment->patient, $actor, $data);
            }

            $this->assertBookable($payload, $appointment);
            $appointment->fill($payload)->save();
            if ($appointment->patient) {
                $this->patientStatusPolicy->recordCareOverride(
                    $appointment->patient,
                    'appointments.reschedule',
                    Appointment::class,
                    (string) $appointment->id,
                    $actor,
                    $data,
                    ['appointment_uuid' => $appointment->uuid],
                );
            }

            if ($oldStatus !== 'postponed') {
                $this->recordStatus($appointment, $oldStatus, 'postponed', $actor, $data['notes'] ?? null);
            }

            $this->record('appointments.rescheduled', $appointment, $actor, [
                'start_at' => $appointment->start_at?->toISOString(),
                'end_at' => $appointment->end_at?->toISOString(),
            ]);

            return $appointment->refresh()->load(['patient', 'doctor']);
        });
    }

    public function delete(Appointment $appointment, ?User $actor): void
    {
        $appointment->delete();
        $this->record('appointments.deleted', $appointment, $actor);
    }

    public function availability(array $filters): array
    {
        $from = Carbon::parse($filters['from'])->startOfDay();
        $to = Carbon::parse($filters['to'])->endOfDay();
        $working = config('appointments.working_hours');
        $slotMinutes = (int) ($working['slot_minutes'] ?? 30);
        $busy = Appointment::query()
            ->with('patient')
            ->whereBetween('start_at', [$from, $to])
            ->when(is_array($filters['_allowed_doctor_ids'] ?? null), fn (Builder $query) => $query->whereIn('doctor_id', $filters['_allowed_doctor_ids']))
            ->when(is_array($filters['_allowed_branch_ids'] ?? null), fn (Builder $query) => $query->whereIn('branch_id', $filters['_allowed_branch_ids']))
            ->when($filters['doctor_id'] ?? null, fn (Builder $query, int $doctorId) => $query->where('doctor_id', $doctorId))
            ->when($filters['chair_id'] ?? null, fn (Builder $query, int $chairId) => $query->where('chair_id', $chairId))
            ->when($filters['branch_id'] ?? null, fn (Builder $query, int $branchId) => $query->where('branch_id', $branchId))
            ->whereIn('status', config('appointments.conflict_blocking_statuses'))
            ->where('is_waiting_list', false)
            ->orderBy('start_at')
            ->get();

        $slots = [];
        for ($day = $from->copy(); $day->lte($to); $day->addDay()) {
            $cursor = Carbon::parse($day->toDateString().' '.$working['start']);
            $dayEnd = Carbon::parse($day->toDateString().' '.$working['end']);

            while ($cursor->lt($dayEnd)) {
                $slotEnd = $cursor->copy()->addMinutes($slotMinutes);
                $slots[] = [
                    'start_at' => $cursor->toISOString(),
                    'end_at' => $slotEnd->toISOString(),
                    'available' => ! $this->hasConflict([
                        'doctor_id' => $filters['doctor_id'] ?? null,
                        'chair_id' => $filters['chair_id'] ?? null,
                        'start_at' => $cursor,
                        'end_at' => $slotEnd,
                        'is_waiting_list' => false,
                    ]),
                ];
                $cursor = $slotEnd;
            }
        }

        return [
            'working_hours' => $working,
            'slots' => $slots,
            'busy' => $busy->map(fn (Appointment $appointment): array => [
                'uuid' => $appointment->uuid,
                'title' => $appointment->title,
                'doctor_id' => $appointment->doctor_id,
                'chair_id' => $appointment->chair_id,
                'start_at' => $appointment->start_at?->toISOString(),
                'end_at' => $appointment->end_at?->toISOString(),
                'status' => $appointment->status,
            ])->values(),
        ];
    }

    private function normalize(array $data, ?Appointment $appointment = null): array
    {
        if (isset($data['patient_uuid'])) {
            $patient = Patient::query()->where('uuid', $data['patient_uuid'])->first();
            if ($patient) {
                $data['patient_id'] = $patient->id;
            }
        }

        $payload = Arr::only($data, self::APPOINTMENT_FIELDS);

        foreach (['start_at', 'end_at', 'reminder_at'] as $dateField) {
            if (array_key_exists($dateField, $payload) && $payload[$dateField] !== null) {
                $payload[$dateField] = $payload[$dateField] instanceof CarbonInterface
                    ? $payload[$dateField]
                    : Carbon::parse($payload[$dateField]);
            }
        }

        if (array_key_exists('start_at', $payload) || array_key_exists('end_at', $payload)) {
            $start = $payload['start_at'] ?? $appointment?->start_at;
            $end = $payload['end_at'] ?? $appointment?->end_at;
            if ($start && $end && $end->lessThanOrEqualTo($start)) {
                throw ValidationException::withMessages([
                    'end_at' => ['The appointment end time must be after the start time.'],
                ]);
            }
        }

        if (! $appointment) {
            $payload['appointment_type'] ??= 'consultation';
            $payload['status'] ??= 'new';
            $payload['confirmation_status'] ??= 'pending';
            $payload['color'] ??= config('appointments.status_colors.'.$payload['status']);
        }

        return $payload;
    }

    private function assertBookable(array $payload, ?Appointment $except = null): void
    {
        if ((bool) ($payload['is_waiting_list'] ?? $except?->is_waiting_list ?? false)) {
            return;
        }

        $start = $payload['start_at'] ?? $except?->start_at;
        $end = $payload['end_at'] ?? $except?->end_at;

        if (! $start || ! $end) {
            return;
        }

        $doctorId = $payload['doctor_id'] ?? $except?->doctor_id;
        if (! $doctorId) {
            return;
        }

        $this->assertWithinWorkingHours($start, $end);

        if ($this->hasConflict($payload, $except)) {
            throw ValidationException::withMessages([
                'start_at' => ['Appointment conflicts with an existing booking for this doctor or chair.'],
            ]);
        }
    }

    private function patientForPayload(array $payload, ?Appointment $appointment = null): ?Patient
    {
        $patientId = $payload['patient_id'] ?? $appointment?->patient_id;
        if (! $patientId) {
            return null;
        }

        if ($appointment?->relationLoaded('patient') && (int) $appointment->patient_id === (int) $patientId) {
            return $appointment->patient;
        }

        return Patient::query()->find((int) $patientId);
    }

    private function createRepeatOccurrences(
        Appointment $source,
        array $payload,
        ?User $actor,
        array $statusOverrideData,
        ?Patient $patient,
        ?string $notes = null,
    ): void
    {
        $rule = $payload['repeat_rule'] ?? null;
        if (! is_string($rule) || trim($rule) === '') {
            return;
        }

        $occurrences = $this->repeatOccurrences($source, $rule);
        foreach ($occurrences as $dates) {
            $next = [
                ...$payload,
                'start_at' => $dates['start_at'],
                'end_at' => $dates['end_at'],
                'reminder_at' => $dates['reminder_at'],
                'visit_id' => null,
                'created_by' => $actor?->id,
                'updated_by' => $actor?->id,
                'sync_version' => 1,
            ];

            $this->assertBookable($next);
            $appointment = Appointment::query()->create($next);
            $this->recordStatus($appointment, null, $appointment->status, $actor, $notes);
            $this->record('appointments.created', $appointment, $actor, [
                'repeat_source_uuid' => $source->uuid,
            ]);
            if ($patient) {
                $this->patientStatusPolicy->recordCareOverride(
                    $patient,
                    'appointments.repeat_create',
                    Appointment::class,
                    (string) $appointment->id,
                    $actor,
                    $statusOverrideData,
                    [
                        'appointment_uuid' => $appointment->uuid,
                        'repeat_source_uuid' => $source->uuid,
                    ],
                );
            }
        }
    }

    /**
     * @return array<int, array{start_at: Carbon, end_at: Carbon, reminder_at: Carbon|null}>
     */
    private function repeatOccurrences(Appointment $source, string $rule): array
    {
        $parts = $this->parseRepeatRule($rule);
        $frequency = $parts['FREQ'] ?? null;
        if (! in_array($frequency, ['DAILY', 'WEEKLY', 'MONTHLY'], true)) {
            throw ValidationException::withMessages([
                'repeat_rule' => ['Repeat rule must include FREQ=DAILY, FREQ=WEEKLY, or FREQ=MONTHLY.'],
            ]);
        }

        $interval = (int) ($parts['INTERVAL'] ?? 1);
        if ($interval < 1 || $interval > 52) {
            throw ValidationException::withMessages([
                'repeat_rule' => ['Repeat interval must be between 1 and 52.'],
            ]);
        }

        $count = isset($parts['COUNT']) ? (int) $parts['COUNT'] : null;
        $until = isset($parts['UNTIL']) ? Carbon::parse($parts['UNTIL'])->endOfDay() : null;
        if ($count === null && $until === null) {
            throw ValidationException::withMessages([
                'repeat_rule' => ['Repeat rule must include COUNT or UNTIL.'],
            ]);
        }
        if ($count !== null && ($count < 1 || $count > 52)) {
            throw ValidationException::withMessages([
                'repeat_rule' => ['Repeat count must be between 1 and 52.'],
            ]);
        }

        $durationSeconds = $source->start_at->diffInSeconds($source->end_at);
        $reminderOffsetSeconds = $source->reminder_at
            ? $source->start_at->diffInSeconds($source->reminder_at, false)
            : null;
        $maxOccurrences = min($count ?? 52, 52);
        $occurrences = [];
        $cursor = $source->start_at->copy();

        while (count($occurrences) < $maxOccurrences - 1) {
            $cursor = match ($frequency) {
                'DAILY' => $cursor->copy()->addDays($interval),
                'WEEKLY' => $cursor->copy()->addWeeks($interval),
                'MONTHLY' => $cursor->copy()->addMonthsNoOverflow($interval),
            };

            if ($until && $cursor->greaterThan($until)) {
                break;
            }

            $occurrences[] = [
                'start_at' => $cursor->copy(),
                'end_at' => $cursor->copy()->addSeconds($durationSeconds),
                'reminder_at' => $reminderOffsetSeconds === null
                    ? null
                    : $cursor->copy()->addSeconds($reminderOffsetSeconds),
            ];

            if ($count === null && count($occurrences) >= 52) {
                break;
            }
        }

        return $occurrences;
    }

    /**
     * @return array<string, string>
     */
    private function parseRepeatRule(string $rule): array
    {
        $parts = [];
        foreach (explode(';', strtoupper(trim($rule))) as $segment) {
            if (! str_contains($segment, '=')) {
                throw ValidationException::withMessages([
                    'repeat_rule' => ['Repeat rule segments must use KEY=VALUE format.'],
                ]);
            }

            [$key, $value] = array_map('trim', explode('=', $segment, 2));
            if ($key === '' || $value === '') {
                throw ValidationException::withMessages([
                    'repeat_rule' => ['Repeat rule contains an empty key or value.'],
                ]);
            }
            $parts[$key] = $value;
        }

        return $parts;
    }

    private function assertWithinWorkingHours(CarbonInterface $start, CarbonInterface $end): void
    {
        $working = config('appointments.working_hours');
        $dayStart = Carbon::parse($start->toDateString().' '.$working['start'], $start->timezone);
        $dayEnd = Carbon::parse($start->toDateString().' '.$working['end'], $start->timezone);

        if ($start->lt($dayStart) || $end->gt($dayEnd) || ! $start->isSameDay($end)) {
            throw ValidationException::withMessages([
                'start_at' => ['Appointment must be inside doctor working hours.'],
            ]);
        }
    }

    private function hasConflict(array $payload, ?Appointment $except = null): bool
    {
        $start = $payload['start_at'] ?? $except?->start_at;
        $end = $payload['end_at'] ?? $except?->end_at;
        $doctorId = $payload['doctor_id'] ?? $except?->doctor_id;
        $chairId = $payload['chair_id'] ?? $except?->chair_id;

        if (! $start || ! $end || ! $doctorId) {
            return false;
        }

        return Appointment::query()
            ->when($except, fn (Builder $query) => $query->whereKeyNot($except->getKey()))
            ->where('is_waiting_list', false)
            ->whereIn('status', config('appointments.conflict_blocking_statuses'))
            ->where('start_at', '<', $end)
            ->where('end_at', '>', $start)
            ->where(function (Builder $query) use ($doctorId, $chairId): void {
                $query->where('doctor_id', $doctorId);
                if ($chairId) {
                    $query->orWhere('chair_id', $chairId);
                }
            })
            ->exists();
    }

    private function changeStatus(
        Appointment $appointment,
        string $status,
        string $confirmationStatus,
        ?User $actor,
        string $event,
        ?string $notes = null,
    ): Appointment {
        return DB::transaction(function () use ($appointment, $status, $confirmationStatus, $actor, $event, $notes): Appointment {
            $oldStatus = $appointment->status;
            $appointment->forceFill([
                'status' => $status,
                'confirmation_status' => $confirmationStatus,
                'updated_by' => $actor?->id,
                'sync_version' => $appointment->sync_version + 1,
            ])->save();

            $this->recordStatus($appointment, $oldStatus, $status, $actor, $notes);
            $this->record($event, $appointment, $actor, $notes ? ['notes' => $notes] : []);

            return $appointment->refresh()->load(['patient', 'doctor']);
        });
    }

    private function recordStatus(Appointment $appointment, ?string $oldStatus, string $newStatus, ?User $actor, ?string $notes = null): void
    {
        $appointment->statusLogs()->create([
            'old_status' => $oldStatus,
            'new_status' => $newStatus,
            'changed_by' => $actor?->id,
            'notes' => $notes,
        ]);
    }

    private function record(string $event, Appointment $appointment, ?User $actor, array $properties = []): void
    {
        $this->auditLogService->record(
            new AuditEvent($event, Appointment::class, (string) $appointment->id, $properties),
            $actor,
        );
    }
}
