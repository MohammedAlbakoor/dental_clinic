<?php

namespace App\Services\Accounting;

use App\Models\AccountingPeriod;
use App\Models\User;
use App\Services\AuditLogService;
use App\Support\Audit\AuditEvent;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

final class AccountingPeriodService
{
    public function __construct(private readonly AuditLogService $auditLogService) {}

    public function create(array $data, ?User $actor): AccountingPeriod
    {
        return DB::transaction(function () use ($data, $actor): AccountingPeriod {
            $startsOn = Carbon::parse($data['starts_on'])->startOfDay();
            $endsOn = Carbon::parse($data['ends_on'])->startOfDay();
            $this->ensureValidRange($startsOn, $endsOn);
            $this->ensureNoOverlap($startsOn, $endsOn);

            $period = AccountingPeriod::query()->create([
                'name' => $data['name'],
                'starts_on' => $startsOn,
                'ends_on' => $endsOn,
                'status' => $data['status'] ?? AccountingPeriod::STATUS_OPEN,
                'notes' => $data['notes'] ?? null,
            ]);

            $this->auditLogService->record(new AuditEvent(
                'accounting_periods.created',
                AccountingPeriod::class,
                (string) $period->id,
                ['status' => $period->status, 'starts_on' => $period->starts_on?->toDateString(), 'ends_on' => $period->ends_on?->toDateString()],
            ), $actor);

            return $period->refresh();
        });
    }

    public function close(AccountingPeriod $period, ?User $actor, ?string $notes = null): AccountingPeriod
    {
        return DB::transaction(function () use ($period, $actor, $notes): AccountingPeriod {
            if ($period->status === AccountingPeriod::STATUS_CLOSED) {
                return $period->refresh();
            }

            $period->forceFill([
                'status' => AccountingPeriod::STATUS_CLOSED,
                'closed_at' => now(),
                'closed_by' => $actor?->id,
                'notes' => $notes ?? $period->notes,
            ])->save();

            $this->auditLogService->record(new AuditEvent(
                'accounting_periods.closed',
                AccountingPeriod::class,
                (string) $period->id,
                ['starts_on' => $period->starts_on?->toDateString(), 'ends_on' => $period->ends_on?->toDateString()],
            ), $actor);

            return $period->refresh();
        });
    }

    public function reopen(AccountingPeriod $period, ?User $actor, ?string $notes = null): AccountingPeriod
    {
        return DB::transaction(function () use ($period, $actor, $notes): AccountingPeriod {
            if ($period->status === AccountingPeriod::STATUS_OPEN) {
                return $period->refresh();
            }

            $period->forceFill([
                'status' => AccountingPeriod::STATUS_OPEN,
                'reopened_at' => now(),
                'reopened_by' => $actor?->id,
                'notes' => $notes ?? $period->notes,
            ])->save();

            $this->auditLogService->record(new AuditEvent(
                'accounting_periods.reopened',
                AccountingPeriod::class,
                (string) $period->id,
                ['starts_on' => $period->starts_on?->toDateString(), 'ends_on' => $period->ends_on?->toDateString()],
            ), $actor);

            return $period->refresh();
        });
    }

    public function assertOpenFor(Carbon|string|null $date, string $operation): void
    {
        if ($date === null) {
            return;
        }

        $businessDate = $date instanceof Carbon ? $date->copy() : Carbon::parse($date);
        $closedPeriod = AccountingPeriod::query()
            ->where('status', AccountingPeriod::STATUS_CLOSED)
            ->whereDate('starts_on', '<=', $businessDate->toDateString())
            ->whereDate('ends_on', '>=', $businessDate->toDateString())
            ->first();

        if (! $closedPeriod) {
            return;
        }

        throw ValidationException::withMessages([
            'accounting_period' => [
                sprintf(
                    'Cannot %s on %s because accounting period "%s" (%s to %s) is closed. Record a reversal or adjustment dated in an open period instead.',
                    $operation,
                    $businessDate->toDateString(),
                    $closedPeriod->name,
                    $closedPeriod->starts_on?->toDateString(),
                    $closedPeriod->ends_on?->toDateString(),
                ),
            ],
        ]);
    }

    private function ensureValidRange(Carbon $startsOn, Carbon $endsOn): void
    {
        if ($endsOn->lt($startsOn)) {
            throw ValidationException::withMessages([
                'ends_on' => ['The accounting period end date must be on or after the start date.'],
            ]);
        }
    }

    private function ensureNoOverlap(Carbon $startsOn, Carbon $endsOn): void
    {
        $overlap = AccountingPeriod::query()
            ->whereDate('starts_on', '<=', $endsOn->toDateString())
            ->whereDate('ends_on', '>=', $startsOn->toDateString())
            ->exists();

        if ($overlap) {
            throw ValidationException::withMessages([
                'starts_on' => ['Accounting periods cannot overlap.'],
            ]);
        }
    }
}
