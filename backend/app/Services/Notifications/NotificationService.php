<?php

namespace App\Services\Notifications;

use App\Models\Appointment;
use App\Models\ClinicalLabCase;
use App\Models\ClinicNotification;
use App\Models\InventoryItem;
use App\Models\Invoice;
use App\Models\NotificationDeliveryLog;
use App\Models\NotificationPreference;
use App\Models\User;
use App\Services\Security\DataAccessScope;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Support\Carbon;
use Illuminate\Support\Collection;
use Illuminate\Support\Facades\DB;

final class NotificationService
{
    public const CATEGORIES = [
        'appointments',
        'inventory',
        'lab',
        'payments',
        'system',
    ];

    public function __construct(private readonly DataAccessScope $accessScope) {}

    public function ensureDefaultPreferences(User $user): Collection
    {
        foreach (self::CATEGORIES as $category) {
            NotificationPreference::query()->firstOrCreate(
                ['user_id' => $user->id, 'category' => $category],
                [
                    'in_app_enabled' => true,
                    'push_enabled' => false,
                    'email_enabled' => false,
                    'reminder_minutes' => $category === 'appointments' ? 60 : 1440,
                ],
            );
        }

        return NotificationPreference::query()
            ->where('user_id', $user->id)
            ->orderBy('category')
            ->get();
    }

    public function updatePreferences(User $user, array $preferences): Collection
    {
        $this->ensureDefaultPreferences($user);

        foreach ($preferences as $item) {
            $category = (string) ($item['category'] ?? '');
            if (! in_array($category, self::CATEGORIES, true)) {
                continue;
            }

            NotificationPreference::query()->updateOrCreate(
                ['user_id' => $user->id, 'category' => $category],
                [
                    'in_app_enabled' => (bool) ($item['in_app_enabled'] ?? true),
                    'push_enabled' => (bool) ($item['push_enabled'] ?? false),
                    'email_enabled' => (bool) ($item['email_enabled'] ?? false),
                    'reminder_minutes' => (int) ($item['reminder_minutes'] ?? 60),
                    'quiet_hours_start' => $item['quiet_hours_start'] ?? null,
                    'quiet_hours_end' => $item['quiet_hours_end'] ?? null,
                    'metadata' => $item['metadata'] ?? null,
                ],
            );
        }

        return $this->ensureDefaultPreferences($user);
    }

    public function createForUser(User $user, array $payload): ClinicNotification
    {
        return DB::transaction(function () use ($user, $payload): ClinicNotification {
            $scheduledFor = isset($payload['scheduled_for'])
                ? Carbon::parse($payload['scheduled_for'])
                : null;
            $delivered = $scheduledFor === null || $scheduledFor->isPast();
            $status = $payload['status'] ?? ($delivered ? 'delivered' : 'scheduled');

            $identity = [
                'user_id' => $user->id,
                'type' => $payload['type'],
                'source_type' => $payload['source_type'] ?? null,
                'source_id' => $payload['source_id'] ?? null,
            ];
            $values = [
                'actor_id' => $payload['actor_id'] ?? null,
                'category' => $payload['category'],
                'priority' => $payload['priority'] ?? 'normal',
                'status' => $status,
                'channel' => $payload['channel'] ?? 'in_app',
                'title' => $payload['title'],
                'body' => $payload['body'] ?? null,
                'data' => $payload['data'] ?? null,
                'action_url' => $payload['action_url'] ?? null,
                'scheduled_for' => $scheduledFor,
                'delivered_at' => $delivered ? ($payload['delivered_at'] ?? now()) : null,
                'expires_at' => isset($payload['expires_at']) ? Carbon::parse($payload['expires_at']) : null,
                'push_ready' => (bool) ($payload['push_ready'] ?? false),
                'push_payload' => $payload['push_payload'] ?? null,
            ];

            if ($identity['source_type'] && $identity['source_id']) {
                $notification = ClinicNotification::query()->firstOrNew($identity);
                $notification->fill([
                    ...$values,
                    'sync_version' => $notification->exists
                        ? ((int) $notification->sync_version + 1)
                        : 1,
                ]);
                $notification->save();
            } else {
                $notification = ClinicNotification::query()->create([
                    'user_id' => $user->id,
                    'type' => $payload['type'],
                    'source_type' => $payload['source_type'] ?? null,
                    'source_id' => $payload['source_id'] ?? null,
                    'sync_version' => 1,
                    ...$values,
                ]);
            }

            NotificationDeliveryLog::query()->create([
                'notification_id' => $notification->id,
                'channel' => $notification->channel,
                'status' => $notification->status,
                'provider' => $notification->push_ready ? 'pending_push_provider' : 'in_app',
                'attempted_at' => now(),
            ]);

            return $notification->refresh()->load('actor');
        });
    }

    public function dispatchDueScheduled(): int
    {
        $due = ClinicNotification::query()
            ->where('status', 'scheduled')
            ->whereNotNull('scheduled_for')
            ->where('scheduled_for', '<=', now())
            ->get();

        foreach ($due as $notification) {
            $notification->forceFill([
                'status' => 'delivered',
                'delivered_at' => now(),
                'sync_version' => (int) $notification->sync_version + 1,
            ])->save();
            NotificationDeliveryLog::query()->create([
                'notification_id' => $notification->id,
                'channel' => $notification->channel,
                'status' => 'delivered',
                'provider' => $notification->push_ready ? 'pending_push_provider' : 'in_app',
                'attempted_at' => now(),
            ]);
        }

        return $due->count();
    }

    public function processAppointmentReminders(?User $user = null): int
    {
        if ($user) {
            $this->ensureDefaultPreferences($user);

            return $this->generateAppointmentReminders($user);
        }

        $created = 0;
        User::query()
            ->cursor()
            ->each(function (User $user) use (&$created): void {
                $this->ensureDefaultPreferences($user);
                $created += $this->generateAppointmentReminders($user);
            });

        return $created;
    }

    public function generateOperationalAlerts(User $user): void
    {
        $this->ensureDefaultPreferences($user);
        $this->dispatchDueScheduled();
        $this->generateAppointmentReminders($user);
        $this->generateInventoryAlerts($user);
        $this->generateLabAlerts($user);
        $this->generatePaymentAlerts($user);
    }

    public function markRead(ClinicNotification $notification): ClinicNotification
    {
        $notification->forceFill([
            'status' => 'read',
            'read_at' => $notification->read_at ?? now(),
            'sync_version' => (int) $notification->sync_version + 1,
        ])->save();

        return $notification->refresh()->load('actor');
    }

    public function dismiss(ClinicNotification $notification): ClinicNotification
    {
        $notification->forceFill([
            'status' => 'dismissed',
            'dismissed_at' => now(),
            'sync_version' => (int) $notification->sync_version + 1,
        ])->save();

        return $notification->refresh()->load('actor');
    }

    public function markAllRead(User $user): int
    {
        return ClinicNotification::query()
            ->where('user_id', $user->id)
            ->whereNull('read_at')
            ->whereIn('status', ['delivered', 'queued'])
            ->update([
                'status' => 'read',
                'read_at' => now(),
                'sync_version' => DB::raw('sync_version + 1'),
                'updated_at' => now(),
            ]);
    }

    public function stats(User $user): array
    {
        $this->generateOperationalAlerts($user);

        $base = ClinicNotification::query()
            ->where('user_id', $user->id)
            ->whereNull('dismissed_at')
            ->where(function (Builder $query): void {
                $query->whereNull('expires_at')->orWhere('expires_at', '>', now());
            });

        $unread = (clone $base)->whereNull('read_at')->where('status', 'delivered')->count();
        $scheduled = (clone $base)->where('status', 'scheduled')->count();
        $byCategory = (clone $base)
            ->selectRaw('category, COUNT(*) as total')
            ->whereNull('read_at')
            ->where('status', 'delivered')
            ->groupBy('category')
            ->pluck('total', 'category')
            ->map(fn ($value): int => (int) $value)
            ->all();

        return [
            'unread' => $unread,
            'scheduled' => $scheduled,
            'by_category' => $byCategory,
            'push_ready' => (clone $base)->where('push_ready', true)->count(),
        ];
    }

    private function generateAppointmentReminders(User $user): int
    {
        if (! $this->inAppEnabled($user, 'appointments')) {
            return 0;
        }

        $minutes = $this->preference($user, 'appointments')?->reminder_minutes ?? 60;
        $now = Carbon::now();
        $windowEnd = $now->copy()->addMinutes(max(0, (int) $minutes));
        $created = 0;

        Appointment::query()
            ->with('patient')
            ->tap(fn (Builder $query) => $this->accessScope->applyAppointment($query, $user))
            ->where('start_at', '>', $now)
            ->whereNotIn('status', ['cancelled', 'completed', 'no_show'])
            ->where(function (Builder $query) use ($now, $windowEnd): void {
                $query
                    ->where(function (Builder $query) use ($now): void {
                        $query->whereNotNull('reminder_at')
                            ->where('reminder_at', '<=', $now);
                    })
                    ->orWhere(function (Builder $query) use ($now, $windowEnd): void {
                        $query->whereNull('reminder_at')
                            ->whereBetween('start_at', [$now, $windowEnd]);
                    });
            })
            ->limit(50)
            ->get()
            ->each(function (Appointment $appointment) use ($user, &$created): void {
                if ($this->appointmentReminderExists($user, $appointment)) {
                    return;
                }

                $patient = $appointment->patient?->full_name ?? 'Patient';
                $this->createForUser($user, [
                    'type' => 'appointment.reminder',
                    'category' => 'appointments',
                    'priority' => $appointment->is_emergency ? 'urgent' : 'high',
                    'title' => 'Upcoming appointment',
                    'body' => $patient.' at '.$appointment->start_at?->format('H:i'),
                    'action_url' => '/appointments',
                    'source_type' => 'appointment',
                    'source_id' => $appointment->uuid,
                    'data' => [
                        'appointment_uuid' => $appointment->uuid,
                        'patient_name' => $patient,
                        'start_at' => $appointment->start_at?->toISOString(),
                    ],
                    'push_ready' => true,
                    'push_payload' => ['route' => '/appointments', 'appointment_uuid' => $appointment->uuid],
                ]);
                $created++;
            });

        return $created;
    }

    private function generateInventoryAlerts(User $user): void
    {
        if (! $this->inAppEnabled($user, 'inventory')) {
            return;
        }

        InventoryItem::query()
            ->whereColumn('quantity_on_hand', '<=', 'minimum_quantity')
            ->where('status', 'active')
            ->limit(50)
            ->get()
            ->each(function (InventoryItem $item) use ($user): void {
                $this->createForUser($user, [
                    'type' => 'inventory.low_stock',
                    'category' => 'inventory',
                    'priority' => 'high',
                    'title' => 'Low stock: '.$item->name,
                    'body' => 'On hand '.$item->quantity_on_hand.' / minimum '.$item->minimum_quantity,
                    'action_url' => '/inventory/items',
                    'source_type' => 'inventory_item',
                    'source_id' => $item->uuid,
                    'data' => [
                        'inventory_item_uuid' => $item->uuid,
                        'quantity_on_hand' => (float) $item->quantity_on_hand,
                        'minimum_quantity' => (float) $item->minimum_quantity,
                    ],
                ]);
            });
    }

    private function generateLabAlerts(User $user): void
    {
        if (! $this->inAppEnabled($user, 'lab')) {
            return;
        }

        ClinicalLabCase::query()
            ->with('patient')
            ->whereNotNull('due_at')
            ->where('due_at', '<=', now()->addDay())
            ->whereNotIn('status', ['delivered', 'fitted', 'cancelled'])
            ->limit(50)
            ->get()
            ->each(function (ClinicalLabCase $case) use ($user): void {
                $this->createForUser($user, [
                    'type' => 'lab.due',
                    'category' => 'lab',
                    'priority' => $case->due_at?->isPast() ? 'urgent' : 'high',
                    'title' => 'Lab case due',
                    'body' => trim($case->work_type.' - '.($case->patient?->full_name ?? 'Patient')),
                    'action_url' => '/lab-works',
                    'source_type' => 'clinical_lab_case',
                    'source_id' => $case->uuid,
                    'data' => [
                        'lab_case_uuid' => $case->uuid,
                        'patient_name' => $case->patient?->full_name,
                        'due_at' => $case->due_at?->toISOString(),
                    ],
                ]);
            });
    }

    private function generatePaymentAlerts(User $user): void
    {
        if (! $this->inAppEnabled($user, 'payments')) {
            return;
        }

        Invoice::query()
            ->with('patient')
            ->whereNotNull('due_date')
            ->where('due_date', '<=', now()->addDay())
            ->where('remaining_amount', '>', 0)
            ->whereIn('status', ['unpaid', 'partially_paid', 'overdue'])
            ->limit(50)
            ->get()
            ->each(function (Invoice $invoice) use ($user): void {
                $this->createForUser($user, [
                    'type' => 'payment.due',
                    'category' => 'payments',
                    'priority' => $invoice->due_date?->isPast() ? 'urgent' : 'high',
                    'title' => 'Payment due',
                    'body' => ($invoice->patient?->full_name ?? 'Patient').' owes '.$invoice->remaining_amount,
                    'action_url' => '/invoices/'.$invoice->uuid,
                    'source_type' => 'invoice',
                    'source_id' => $invoice->uuid,
                    'data' => [
                        'invoice_uuid' => $invoice->uuid,
                        'patient_name' => $invoice->patient?->full_name,
                        'remaining_amount' => (float) $invoice->remaining_amount,
                        'due_date' => $invoice->due_date?->toISOString(),
                    ],
                ]);
            });
    }

    private function inAppEnabled(User $user, string $category): bool
    {
        return (bool) ($this->preference($user, $category)?->in_app_enabled ?? true);
    }

    private function preference(User $user, string $category): ?NotificationPreference
    {
        return NotificationPreference::query()
            ->where('user_id', $user->id)
            ->where('category', $category)
            ->first();
    }

    private function appointmentReminderExists(User $user, Appointment $appointment): bool
    {
        return ClinicNotification::query()
            ->where('user_id', $user->id)
            ->where('type', 'appointment.reminder')
            ->where('source_type', 'appointment')
            ->where('source_id', $appointment->uuid)
            ->exists();
    }
}
