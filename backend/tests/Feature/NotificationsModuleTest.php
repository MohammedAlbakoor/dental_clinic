<?php

namespace Tests\Feature;

use App\Jobs\ProcessAppointmentRemindersJob;
use App\Models\Appointment;
use App\Models\ClinicalLabCase;
use App\Models\ClinicNotification;
use App\Models\InventoryItem;
use App\Models\Invoice;
use App\Models\Patient;
use App\Models\Permission;
use App\Models\Role;
use App\Models\User;
use App\Services\Notifications\NotificationService;
use App\Support\Permissions\PermissionKey;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Carbon;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class NotificationsModuleTest extends TestCase
{
    use RefreshDatabase;

    public function test_notification_center_generates_operational_alerts_and_tracks_read_state(): void
    {
        $this->seed();
        $user = User::query()->where('email', 'admin@example.com')->firstOrFail();
        Sanctum::actingAs($user);

        $patient = Patient::query()->create([
            'file_number' => 'P-NOTIF-001',
            'full_name' => 'Notification Patient',
            'phone' => '+966500009001',
        ]);

        Appointment::query()->create([
            'patient_id' => $patient->id,
            'doctor_id' => 1,
            'title' => 'Reminder visit',
            'appointment_type' => 'consultation',
            'start_at' => now()->addMinutes(30),
            'end_at' => now()->addMinutes(60),
            'status' => 'scheduled',
            'confirmation_status' => 'confirmed',
        ]);

        InventoryItem::query()->create([
            'name' => 'Composite A2',
            'sku' => 'COMP-A2',
            'unit' => 'box',
            'quantity_on_hand' => 1,
            'minimum_quantity' => 2,
            'purchase_price' => 30,
            'selling_price' => 50,
            'status' => 'active',
        ]);

        ClinicalLabCase::query()->create([
            'patient_id' => $patient->id,
            'work_type' => 'Crown',
            'status' => 'sent',
            'due_at' => now()->addHours(12),
        ]);

        Invoice::query()->create([
            'patient_id' => $patient->id,
            'invoice_number' => 'INV-NOTIF-001',
            'invoice_date' => now(),
            'due_date' => now()->addHours(8),
            'subtotal' => 100,
            'total' => 100,
            'remaining_amount' => 100,
            'status' => 'unpaid',
        ]);

        $response = $this->getJson('/api/notifications?status=unread')
            ->assertOk()
            ->assertJsonPath('meta.stats.unread', 4)
            ->assertJsonFragment(['type' => 'appointment.reminder'])
            ->assertJsonFragment(['type' => 'inventory.low_stock'])
            ->assertJsonFragment(['type' => 'lab.due'])
            ->assertJsonFragment(['type' => 'payment.due'])
            ->json('data');

        $this->postJson('/api/notifications/'.$response[0]['uuid'].'/read')
            ->assertOk()
            ->assertJsonPath('data.status', 'read');

        $this->getJson('/api/notifications/stats')
            ->assertOk()
            ->assertJsonPath('data.unread', 3);
    }

    public function test_user_can_manage_preferences_and_admin_can_schedule_notifications(): void
    {
        $this->seed();
        $user = User::query()->where('email', 'admin@example.com')->firstOrFail();
        Sanctum::actingAs($user);

        $preferences = $this->getJson('/api/notification-preferences')
            ->assertOk()
            ->assertJsonCount(5, 'data')
            ->json('data');

        $preferences[0]['in_app_enabled'] = false;
        $preferences[0]['push_enabled'] = true;
        $preferences[0]['reminder_minutes'] = 30;

        $this->putJson('/api/notification-preferences', [
            'preferences' => $preferences,
        ])
            ->assertOk()
            ->assertJsonPath('data.0.push_enabled', true)
            ->assertJsonPath('data.0.reminder_minutes', 30);

        $notification = $this->postJson('/api/notifications', [
            'type' => 'system.scheduled',
            'category' => 'system',
            'priority' => 'normal',
            'title' => 'Daily close review',
            'body' => 'Review cashbox and pending invoices.',
            'scheduled_for' => now()->addHour()->toISOString(),
            'push_ready' => true,
        ])
            ->assertCreated()
            ->assertJsonPath('data.status', 'scheduled')
            ->assertJsonPath('data.push_ready', true)
            ->json('data');

        $this->getJson('/api/notifications?status=scheduled')
            ->assertOk()
            ->assertJsonFragment(['uuid' => $notification['uuid']]);
    }

    public function test_appointment_reminder_job_uses_reminder_at_and_avoids_duplicates(): void
    {
        Carbon::setTestNow(Carbon::parse('2026-05-20 10:00:00'));

        try {
            $this->seed();
            $user = User::query()->where('email', 'admin@example.com')->firstOrFail();

            $patient = Patient::query()->create([
                'file_number' => 'P-NOTIF-REM-001',
                'full_name' => 'Reminder At Patient',
                'phone' => '+966500009101',
            ]);

            $appointment = Appointment::query()->create([
                'patient_id' => $patient->id,
                'doctor_id' => 1,
                'branch_id' => 1,
                'title' => 'Reminder at appointment',
                'appointment_type' => 'consultation',
                'start_at' => now()->addHours(2),
                'end_at' => now()->addMinutes(150),
                'reminder_at' => now()->subMinute(),
                'status' => 'scheduled',
                'confirmation_status' => 'confirmed',
            ]);

            (new ProcessAppointmentRemindersJob())->handle(app(NotificationService::class));

            $this->assertDatabaseHas('app_notifications', [
                'user_id' => $user->id,
                'type' => 'appointment.reminder',
                'source_type' => 'appointment',
                'source_id' => $appointment->uuid,
                'status' => 'delivered',
            ]);

            (new ProcessAppointmentRemindersJob())->handle(app(NotificationService::class));

            $this->assertSame(1, ClinicNotification::query()
                ->where('user_id', $user->id)
                ->where('type', 'appointment.reminder')
                ->where('source_type', 'appointment')
                ->where('source_id', $appointment->uuid)
                ->count());
        } finally {
            Carbon::setTestNow();
        }
    }

    public function test_notification_templates_can_render_notifications_and_are_permission_protected(): void
    {
        $this->seed();
        $admin = User::query()->where('email', 'admin@example.com')->firstOrFail();
        Sanctum::actingAs($admin);

        $template = $this->postJson('/api/notification-templates', [
            'key' => 'payment.due.basic',
            'category' => 'payments',
            'type' => 'payment.due',
            'priority' => 'high',
            'title' => 'Payment due for {{ patient }}',
            'body' => 'Invoice {{ invoice }} has {{ amount }} remaining.',
            'data' => ['amount' => '100.00'],
        ])
            ->assertCreated()
            ->assertJsonPath('data.key', 'payment.due.basic')
            ->json('data');

        $this->getJson('/api/notification-templates?search=payment')
            ->assertOk()
            ->assertJsonFragment(['uuid' => $template['uuid']]);

        $notification = $this->postJson('/api/notifications', [
            'template_key' => 'payment.due.basic',
            'data' => [
                'patient' => 'Template Patient',
                'invoice' => 'INV-TPL-001',
            ],
        ])
            ->assertCreated()
            ->assertJsonPath('data.category', 'payments')
            ->assertJsonPath('data.type', 'payment.due')
            ->assertJsonPath('data.title', 'Payment due for Template Patient')
            ->assertJsonPath('data.body', 'Invoice INV-TPL-001 has 100.00 remaining.')
            ->json('data');

        $this->assertDatabaseHas('app_notifications', [
            'uuid' => $notification['uuid'],
            'type' => 'payment.due',
        ]);

        $this->putJson("/api/notification-templates/{$template['uuid']}", [
            'enabled' => false,
            'sync_version' => $template['sync_version'],
        ])
            ->assertOk()
            ->assertJsonPath('data.enabled', false);

        $this->postJson('/api/notifications', [
            'template_key' => 'payment.due.basic',
        ])->assertUnprocessable();

        $role = Role::query()->create(['name' => 'Notification Viewer']);
        $permission = Permission::query()->where('key', PermissionKey::NOTIFICATIONS_VIEW)->firstOrFail();
        $role->permissions()->sync([$permission->id]);
        $viewer = User::factory()->create(['role_id' => $role->id]);
        Sanctum::actingAs($viewer);

        $this->getJson('/api/notification-templates')->assertOk();
        $this->postJson('/api/notification-templates', [
            'key' => 'system.viewer',
            'category' => 'system',
            'type' => 'system.viewer',
            'title' => 'Viewer template',
        ])->assertForbidden();
    }
}
