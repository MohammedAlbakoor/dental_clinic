<?php

namespace Tests\Feature;

use App\Models\Appointment;
use App\Models\Branch;
use App\Models\Invoice;
use App\Models\Patient;
use App\Models\Permission;
use App\Models\Role;
use App\Models\User;
use App\Models\Visit;
use App\Support\Permissions\PermissionKey;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class AppointmentsModuleTest extends TestCase
{
    use RefreshDatabase;

    public function test_admin_can_manage_appointments_calendar_and_status_flow(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $patient = Patient::query()->create([
            'file_number' => 'P-APT-001',
            'full_name' => 'Calendar Patient',
            'phone' => '+966500001001',
        ]);

        $created = $this->postJson('/api/appointments', [
            'patient_uuid' => $patient->uuid,
            'doctor_id' => 10,
            'chair_id' => 2,
            'branch_id' => 1,
            'title' => 'Initial consultation',
            'appointment_type' => 'consultation',
            'start_at' => '2026-05-15T09:00:00+03:00',
            'end_at' => '2026-05-15T09:30:00+03:00',
            'notes' => 'First appointment',
        ])
            ->assertCreated()
            ->assertJsonPath('data.patient_uuid', $patient->uuid)
            ->assertJsonPath('data.status', 'new')
            ->json('data');

        $this->getJson('/api/appointments?from=2026-05-15&to=2026-05-16&doctor_id=10')
            ->assertOk()
            ->assertJsonPath('data.0.uuid', $created['uuid'])
            ->assertJsonPath('meta.statuses.0', 'new');

        $this->postJson('/api/appointments', [
            'patient_uuid' => $patient->uuid,
            'doctor_id' => 10,
            'chair_id' => 3,
            'title' => 'Conflicting appointment',
            'start_at' => '2026-05-15T09:15:00+03:00',
            'end_at' => '2026-05-15T09:45:00+03:00',
        ])
            ->assertUnprocessable()
            ->assertJsonPath('success', false);

        $this->postJson('/api/appointments', [
            'patient_uuid' => $patient->uuid,
            'doctor_id' => 10,
            'title' => 'Outside hours',
            'start_at' => '2026-05-15T07:00:00+03:00',
            'end_at' => '2026-05-15T07:30:00+03:00',
        ])
            ->assertUnprocessable()
            ->assertJsonPath('success', false);

        $this->getJson('/api/calendar/availability?from=2026-05-15&to=2026-05-15&doctor_id=10')
            ->assertOk()
            ->assertJsonFragment(['uuid' => $created['uuid']])
            ->assertJsonPath('data.working_hours.start', '08:00');

        $confirmed = $this->postJson("/api/appointments/{$created['uuid']}/confirm")
            ->assertOk()
            ->assertJsonPath('data.status', 'confirmed')
            ->assertJsonPath('data.confirmation_status', 'confirmed')
            ->json('data');

        $rescheduled = $this->postJson("/api/appointments/{$created['uuid']}/reschedule", [
            'start_at' => '2026-05-15T10:00:00+03:00',
            'end_at' => '2026-05-15T10:45:00+03:00',
            'sync_version' => $confirmed['sync_version'],
        ])
            ->assertOk()
            ->assertJsonPath('data.status', 'postponed')
            ->json('data');

        $this->putJson("/api/appointments/{$created['uuid']}", [
            'title' => 'Stale update',
            'sync_version' => $confirmed['sync_version'],
        ])
            ->assertConflict()
            ->assertJsonPath('errors.type', 'sync_conflict');

        $this->postJson("/api/appointments/{$created['uuid']}/cancel", [
            'notes' => 'Patient requested cancellation',
        ])
            ->assertOk()
            ->assertJsonPath('data.status', 'cancelled')
            ->assertJsonPath('data.confirmation_status', 'declined');

        $this->deleteJson("/api/appointments/{$created['uuid']}")
            ->assertOk()
            ->assertJsonPath('message', 'Appointment archived.');

        $this->assertSoftDeleted('appointments', ['uuid' => $created['uuid']]);
        $this->assertDatabaseHas('appointment_status_logs', [
            'appointment_id' => $rescheduled['id'],
            'new_status' => 'cancelled',
        ]);
        $this->assertDatabaseHas('audit_logs', ['event' => 'appointments.deleted']);
    }

    public function test_appointment_create_requires_create_permission(): void
    {
        $this->seed();

        $role = Role::query()->create(['name' => 'Scheduler Viewer']);
        $permission = Permission::query()->where('key', PermissionKey::APPOINTMENTS_VIEW)->firstOrFail();
        $role->permissions()->sync([$permission->id]);

        $user = User::factory()->create(['role_id' => $role->id]);
        Sanctum::actingAs($user);

        $this->postJson('/api/appointments', [
            'doctor_id' => 10,
            'title' => 'No create',
            'start_at' => '2026-05-15T09:00:00+03:00',
            'end_at' => '2026-05-15T09:30:00+03:00',
        ])
            ->assertForbidden()
            ->assertJsonPath('success', false);
    }

    public function test_blocked_patient_appointment_requires_manager_override_and_inactive_vip_do_not_block(): void
    {
        $this->seed();

        $role = Role::query()->create(['name' => 'Scheduler Without Patient Override']);
        $role->permissions()->sync(Permission::query()
            ->whereIn('key', [
                PermissionKey::APPOINTMENTS_VIEW,
                PermissionKey::APPOINTMENTS_CREATE,
            ])
            ->pluck('id')
            ->all());
        $user = User::factory()->create(['role_id' => $role->id]);
        Sanctum::actingAs($user);

        $blocked = Patient::query()->create([
            'file_number' => 'P-BLOCKED-APT',
            'full_name' => 'Blocked Appointment Patient',
            'phone' => '+966500003001',
            'status' => 'blocked',
        ]);

        $payload = [
            'patient_uuid' => $blocked->uuid,
            'doctor_id' => 45,
            'branch_id' => 1,
            'title' => 'Blocked patient booking',
            'start_at' => '2026-05-20T09:00:00+03:00',
            'end_at' => '2026-05-20T09:30:00+03:00',
        ];

        $this->postJson('/api/appointments', $payload)
            ->assertForbidden();

        $role->permissions()->sync(Permission::query()
            ->whereIn('key', [
                PermissionKey::APPOINTMENTS_VIEW,
                PermissionKey::APPOINTMENTS_CREATE,
                PermissionKey::PATIENTS_STATUS_OVERRIDE,
            ])
            ->pluck('id')
            ->all());
        $user->refresh()->load('role.permissions');

        $this->postJson('/api/appointments', [
            ...$payload,
            'patient_status_override' => true,
        ])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['patient_status_override_reason']);

        $created = $this->postJson('/api/appointments', [
            ...$payload,
            'patient_status_override' => true,
            'patient_status_override_reason' => 'Manager approved urgent blocked patient review.',
        ])
            ->assertCreated()
            ->assertJsonPath('data.patient_status', 'blocked')
            ->json('data');

        $this->assertDatabaseHas('audit_logs', [
            'event' => 'patients.status_override',
            'auditable_type' => Appointment::class,
            'auditable_id' => (string) $created['id'],
        ]);

        $inactive = Patient::query()->create([
            'file_number' => 'P-INACTIVE-APT',
            'full_name' => 'Inactive Appointment Patient',
            'phone' => '+966500003002',
            'status' => 'inactive',
        ]);
        $vip = Patient::query()->create([
            'file_number' => 'P-VIP-APT',
            'full_name' => 'VIP Appointment Patient',
            'phone' => '+966500003003',
            'status' => 'vip',
        ]);

        $this->postJson('/api/appointments', [
            ...$payload,
            'patient_uuid' => $inactive->uuid,
            'doctor_id' => 46,
            'title' => 'Inactive patient booking',
        ])
            ->assertCreated()
            ->assertJsonPath('data.patient_status', 'inactive');

        $this->postJson('/api/appointments', [
            ...$payload,
            'patient_uuid' => $vip->uuid,
            'doctor_id' => 47,
            'title' => 'VIP patient booking',
        ])
            ->assertCreated()
            ->assertJsonPath('data.patient_status', 'vip');
    }

    public function test_recurring_appointments_are_created_from_repeat_rule(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $patient = Patient::query()->create([
            'file_number' => 'P-APT-REC-001',
            'full_name' => 'Recurring Patient',
            'phone' => '+966500001601',
        ]);

        $this->postJson('/api/appointments', [
            'patient_uuid' => $patient->uuid,
            'doctor_id' => 31,
            'chair_id' => 6,
            'branch_id' => 1,
            'title' => 'Weekly follow up series',
            'appointment_type' => 'follow_up',
            'start_at' => '2026-05-15T09:00:00Z',
            'end_at' => '2026-05-15T09:30:00Z',
            'reminder_at' => '2026-05-15T08:30:00Z',
            'repeat_rule' => 'FREQ=WEEKLY;COUNT=3',
        ])
            ->assertCreated()
            ->assertJsonPath('data.title', 'Weekly follow up series');

        $appointments = Appointment::query()
            ->where('title', 'Weekly follow up series')
            ->orderBy('start_at')
            ->get();

        $this->assertCount(3, $appointments);
        $this->assertSame('2026-05-15 09:00:00', $appointments[0]->start_at->format('Y-m-d H:i:s'));
        $this->assertSame('2026-05-22 09:00:00', $appointments[1]->start_at->format('Y-m-d H:i:s'));
        $this->assertSame('2026-05-29 09:00:00', $appointments[2]->start_at->format('Y-m-d H:i:s'));
        $this->assertSame('2026-05-22 08:30:00', $appointments[1]->reminder_at?->format('Y-m-d H:i:s'));
    }

    public function test_recurring_appointments_roll_back_when_an_occurrence_conflicts(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $patient = Patient::query()->create([
            'file_number' => 'P-APT-REC-002',
            'full_name' => 'Recurring Conflict Patient',
            'phone' => '+966500001602',
        ]);

        Appointment::query()->create([
            'patient_id' => $patient->id,
            'doctor_id' => 32,
            'chair_id' => 7,
            'branch_id' => 1,
            'title' => 'Existing second week booking',
            'start_at' => '2026-05-22T09:00:00Z',
            'end_at' => '2026-05-22T09:30:00Z',
            'status' => 'confirmed',
        ]);

        $this->postJson('/api/appointments', [
            'patient_uuid' => $patient->uuid,
            'doctor_id' => 32,
            'chair_id' => 8,
            'branch_id' => 1,
            'title' => 'Conflicting weekly series',
            'start_at' => '2026-05-15T09:00:00Z',
            'end_at' => '2026-05-15T09:30:00Z',
            'repeat_rule' => 'FREQ=WEEKLY;COUNT=3',
        ])
            ->assertUnprocessable()
            ->assertJsonPath('success', false);

        $this->assertDatabaseMissing('appointments', [
            'title' => 'Conflicting weekly series',
        ]);
    }

    public function test_cancel_permission_controls_cancel_route(): void
    {
        $this->seed();

        $role = Role::query()->create(['name' => 'Scheduler Editor']);
        $permissionIds = Permission::query()
            ->whereIn('key', [
                PermissionKey::APPOINTMENTS_VIEW,
                PermissionKey::APPOINTMENTS_CREATE,
                PermissionKey::APPOINTMENTS_UPDATE,
            ])
            ->pluck('id')
            ->all();
        $role->permissions()->sync($permissionIds);

        $user = User::factory()->create(['role_id' => $role->id]);
        Sanctum::actingAs($user);

        $created = $this->postJson('/api/appointments', [
            'doctor_id' => 11,
            'title' => 'Needs cancel permission',
            'start_at' => '2026-05-15T11:00:00+03:00',
            'end_at' => '2026-05-15T11:30:00+03:00',
        ])
            ->assertCreated()
            ->json('data');

        $this->postJson("/api/appointments/{$created['uuid']}/cancel")
            ->assertForbidden()
            ->assertJsonPath('success', false);
    }

    public function test_appointment_financial_summary_returns_linked_visit_invoices(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $patient = Patient::query()->create([
            'file_number' => 'P-APT-FIN-001',
            'full_name' => 'Appointment Finance',
            'phone' => '+966500001501',
            'branch_id' => 1,
        ]);
        $appointment = Appointment::query()->create([
            'patient_id' => $patient->id,
            'doctor_id' => 10,
            'branch_id' => 1,
            'title' => 'Finance linked visit',
            'start_at' => now()->addHour(),
            'end_at' => now()->addMinutes(90),
        ]);
        $visit = Visit::query()->create([
            'patient_id' => $patient->id,
            'doctor_id' => 10,
            'branch_id' => 1,
            'appointment_id' => $appointment->id,
            'visit_date' => now(),
            'status' => 'completed',
        ]);
        $appointment->update(['visit_id' => $visit->id]);

        $invoice = Invoice::query()->create([
            'patient_id' => $patient->id,
            'visit_id' => $visit->id,
            'doctor_id' => 10,
            'branch_id' => 1,
            'invoice_number' => 'INV-APT-FIN-001',
            'invoice_date' => now(),
            'subtotal' => 300,
            'discount_value' => 0,
            'tax_value' => 0,
            'total' => 300,
            'paid_amount' => 120,
            'remaining_amount' => 180,
            'status' => 'partially_paid',
        ]);
        Invoice::query()->create([
            'patient_id' => $patient->id,
            'visit_id' => $visit->id,
            'doctor_id' => 10,
            'branch_id' => 1,
            'invoice_number' => 'INV-APT-FIN-CANCELLED',
            'invoice_date' => now(),
            'subtotal' => 80,
            'discount_value' => 0,
            'tax_value' => 0,
            'total' => 80,
            'paid_amount' => 0,
            'remaining_amount' => 0,
            'status' => 'cancelled',
        ]);

        $this->getJson("/api/appointments/{$appointment->uuid}/financial-summary")
            ->assertOk()
            ->assertJsonPath('data.appointment_uuid', $appointment->uuid)
            ->assertJsonPath('data.invoice_total', 300)
            ->assertJsonPath('data.paid_amount', 120)
            ->assertJsonPath('data.remaining_amount', 180)
            ->assertJsonPath('data.visit_count', 1)
            ->assertJsonPath('data.invoice_count', 1)
            ->assertJsonPath('data.visits.0.uuid', $visit->uuid)
            ->assertJsonPath('data.invoices.0.uuid', $invoice->uuid)
            ->assertJsonPath('data.invoices.0.visit_uuid', $visit->uuid);
    }

    public function test_appointment_financial_summary_requires_finance_permission(): void
    {
        $this->seed();

        $role = Role::query()->create(['name' => 'Appointment Viewer Without Finance']);
        $permission = Permission::query()->where('key', PermissionKey::APPOINTMENTS_VIEW)->firstOrFail();
        $role->permissions()->sync([$permission->id]);

        $user = User::factory()->create(['role_id' => $role->id]);
        $appointment = Appointment::query()->create([
            'doctor_id' => 10,
            'branch_id' => 1,
            'title' => 'No finance permission',
            'start_at' => now()->addHour(),
            'end_at' => now()->addMinutes(90),
        ]);

        Sanctum::actingAs($user);

        $this->getJson("/api/appointments/{$appointment->uuid}/financial-summary")
            ->assertForbidden()
            ->assertJsonPath('success', false);
    }

    public function test_appointment_financial_summary_respects_branch_scope(): void
    {
        $this->seed();

        $north = Branch::query()->create(['name' => 'North', 'code' => 'NORTH']);
        $south = Branch::query()->create(['name' => 'South', 'code' => 'SOUTH']);
        $role = Role::query()->create(['name' => 'Scoped Finance Scheduler']);
        $permissionIds = Permission::query()
            ->whereIn('key', [
                PermissionKey::APPOINTMENTS_VIEW,
                PermissionKey::FINANCE_VIEW,
            ])
            ->pluck('id')
            ->all();
        $role->permissions()->sync($permissionIds);
        $user = User::factory()->create(['role_id' => $role->id]);
        $user->branches()->sync([$north->id]);

        $southAppointment = Appointment::query()->create([
            'doctor_id' => 10,
            'branch_id' => $south->id,
            'title' => 'South branch finance',
            'start_at' => now()->addHour(),
            'end_at' => now()->addMinutes(90),
        ]);

        Sanctum::actingAs($user);

        $this->getJson("/api/appointments/{$southAppointment->uuid}/financial-summary")
            ->assertNotFound();
    }
}
