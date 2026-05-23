<?php

namespace Tests\Feature;

use App\Models\Appointment;
use App\Models\Invoice;
use App\Models\Patient;
use App\Models\PatientTag;
use App\Models\Payment;
use App\Models\Permission;
use App\Models\Role;
use App\Models\User;
use App\Models\Visit;
use App\Support\Permissions\PermissionKey;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class PatientsModuleTest extends TestCase
{
    use RefreshDatabase;

    public function test_admin_can_create_search_view_update_and_delete_patient(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $tag = $this->postJson('/api/patient-tags', [
            'name' => 'VIP',
            'color' => '#d97706',
        ])
            ->assertCreated()
            ->assertJsonPath('data.name', 'VIP')
            ->json('data');

        $created = $this->postJson('/api/patients', [
            'file_number' => 'P-TEST-001',
            'full_name' => 'Sara Ahmad',
            'phone' => '+966500000001',
            'whatsapp' => '+966500000001',
            'email' => 'sara@example.com',
            'gender' => 'female',
            'birth_date' => '1990-05-01',
            'status' => 'vip',
            'tag_ids' => [$tag['id']],
            'medical_history' => [
                'allergies' => ['Penicillin'],
                'has_diabetes' => true,
            ],
        ])
            ->assertCreated()
            ->assertJsonPath('data.file_number', 'P-TEST-001')
            ->assertJsonPath('data.status', 'vip')
            ->assertJsonCount(2, 'data.medical_alerts')
            ->json('data');

        $this->getJson('/api/patients?search=Sara&status=vip')
            ->assertOk()
            ->assertJsonPath('data.0.uuid', $created['uuid']);

        $this->getJson("/api/patients/{$created['uuid']}/summary")
            ->assertOk()
            ->assertJsonPath('data.patient.uuid', $created['uuid'])
            ->assertJsonPath('data.financial_summary.balance', 0);

        $this->getJson("/api/patients/{$created['uuid']}/summary/pdf")
            ->assertOk()
            ->assertJsonPath('data.mime_type', 'application/pdf')
            ->assertJsonPath('data.filename', 'patient-summary-'.$created['uuid'].'.pdf')
            ->assertJsonPath('data.content_base64', fn (string $content): bool => str_starts_with($content, 'JVBER'));

        $this->putJson("/api/patients/{$created['uuid']}/medical-history", [
            'allergies' => ['Latex'],
            'has_hypertension' => true,
        ])
            ->assertOk()
            ->assertJsonFragment(['Latex']);

        $this->getJson("/api/patients/{$created['uuid']}/timeline")
            ->assertOk()
            ->assertJsonFragment(['event' => 'patients.created'])
            ->assertJsonFragment(['event' => 'patients.medical_history_updated']);

        $this->putJson("/api/patients/{$created['uuid']}", [
            'full_name' => 'Sara Ahmad Updated',
            'phone' => '+966500000002',
            'status' => 'active',
        ])
            ->assertOk()
            ->assertJsonPath('data.full_name', 'Sara Ahmad Updated');

        $patient = Patient::query()->where('uuid', $created['uuid'])->firstOrFail();
        $appointment = Appointment::query()->create([
            'patient_id' => $patient->id,
            'doctor_id' => 1,
            'title' => 'Linked appointment',
            'start_at' => now()->addDay(),
            'end_at' => now()->addDay()->addMinutes(30),
            'status' => 'new',
        ]);
        $visit = Visit::query()->create([
            'patient_id' => $patient->id,
            'doctor_id' => 1,
            'appointment_id' => $appointment->id,
            'visit_date' => now(),
            'status' => 'draft',
        ]);
        $invoice = Invoice::query()->create([
            'patient_id' => $patient->id,
            'visit_id' => $visit->id,
            'invoice_number' => 'INV-PATIENT-ARCHIVE-001',
            'invoice_date' => now(),
            'subtotal' => 100,
            'total' => 100,
            'paid_amount' => 50,
            'remaining_amount' => 50,
            'status' => 'partially_paid',
        ]);
        $payment = Payment::query()->create([
            'patient_id' => $patient->id,
            'invoice_id' => $invoice->id,
            'amount' => 50,
            'payment_method' => 'cash',
            'payment_date' => now(),
            'reference_number' => 'PAY-PATIENT-ARCHIVE-001',
        ]);

        $this->deleteJson("/api/patients/{$created['uuid']}")
            ->assertOk()
            ->assertJsonPath('message', 'Patient archived.');

        $this->assertSoftDeleted('patients', ['uuid' => $created['uuid']]);
        $this->assertDatabaseHas('appointments', ['id' => $appointment->id, 'deleted_at' => null]);
        $this->assertDatabaseHas('visits', ['id' => $visit->id, 'deleted_at' => null]);
        $this->assertDatabaseHas('invoices', ['id' => $invoice->id, 'deleted_at' => null]);
        $this->assertDatabaseHas('payments', ['id' => $payment->id, 'deleted_at' => null]);
        $this->assertDatabaseHas('audit_logs', ['event' => 'patients.deleted']);
    }

    public function test_patient_create_requires_create_permission(): void
    {
        $this->seed();

        $role = Role::query()->create(['name' => 'Viewer']);
        $permission = Permission::query()->where('key', PermissionKey::PATIENTS_VIEW)->firstOrFail();
        $role->permissions()->sync([$permission->id]);

        $user = User::factory()->create(['role_id' => $role->id]);
        Sanctum::actingAs($user);

        $this->postJson('/api/patients', [
            'full_name' => 'No Create',
            'phone' => '+966500000003',
        ])
            ->assertForbidden()
            ->assertJsonPath('success', false);
    }

    public function test_patient_create_rejects_duplicate_phone_whatsapp_and_email(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $existing = $this->postJson('/api/patients', [
            'full_name' => 'Existing Patient',
            'phone' => '+966 50 000 0200',
            'whatsapp' => '+966 50 000 0201',
            'email' => 'Existing.Patient@Example.com',
        ])
            ->assertCreated()
            ->json('data');

        $this->postJson('/api/patients', [
            'full_name' => 'Duplicate Phone',
            'phone' => '00966500000200',
        ])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['phone']);

        $this->postJson('/api/patients', [
            'full_name' => 'Duplicate WhatsApp',
            'phone' => '+966500000202',
            'whatsapp' => '00966500000201',
        ])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['whatsapp']);

        $this->postJson('/api/patients', [
            'full_name' => 'Duplicate Email',
            'phone' => '+966500000203',
            'email' => 'existing.patient@example.com',
        ])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['email']);

        $this->putJson("/api/patients/{$existing['uuid']}", [
            'phone' => '+966 50 000 0200',
            'email' => 'Existing.Patient@Example.com',
        ])->assertOk();
    }

    public function test_patient_update_rejects_duplicate_contact_identity(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $first = $this->postJson('/api/patients', [
            'full_name' => 'First Patient',
            'phone' => '+966500000210',
            'email' => 'first.patient@example.com',
        ])->assertCreated()->json('data');
        $second = $this->postJson('/api/patients', [
            'full_name' => 'Second Patient',
            'phone' => '+966500000211',
            'email' => 'second.patient@example.com',
        ])->assertCreated()->json('data');

        $this->putJson("/api/patients/{$second['uuid']}", [
            'phone' => '00966500000210',
        ])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['phone']);

        $this->putJson("/api/patients/{$second['uuid']}", [
            'email' => 'FIRST.PATIENT@example.com',
        ])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['email']);

        $this->assertDatabaseHas('patients', [
            'uuid' => $first['uuid'],
            'phone_normalized' => '966500000210',
            'email_normalized' => 'first.patient@example.com',
        ]);
    }

    public function test_auto_file_numbers_use_locked_sequence_and_skip_existing_conflicts(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $period = now()->format('Ym');
        Patient::query()->create([
            'file_number' => "P-{$period}-0001",
            'full_name' => 'Existing Number',
            'phone' => '+966500000220',
        ]);

        $first = $this->postJson('/api/patients', [
            'full_name' => 'Auto Number One',
            'phone' => '+966500000221',
        ])
            ->assertCreated()
            ->json('data');
        $second = $this->postJson('/api/patients', [
            'full_name' => 'Auto Number Two',
            'phone' => '+966500000222',
        ])
            ->assertCreated()
            ->json('data');

        $this->assertSame("P-{$period}-0002", $first['file_number']);
        $this->assertSame("P-{$period}-0003", $second['file_number']);
        $this->assertDatabaseHas('document_sequences', [
            'sequence_key' => "p:{$period}",
            'current_value' => 3,
        ]);
    }

    public function test_financial_fields_are_hidden_without_financial_permission(): void
    {
        $this->seed();

        $role = Role::query()->create(['name' => 'Clinical']);
        $permissionIds = Permission::query()
            ->whereIn('key', [PermissionKey::PATIENTS_VIEW, PermissionKey::PATIENTS_MEDICAL_HISTORY_VIEW])
            ->pluck('id')
            ->all();
        $role->permissions()->sync($permissionIds);

        $user = User::factory()->create(['role_id' => $role->id]);
        $patient = Patient::query()->create([
            'file_number' => 'P-TEST-002',
            'full_name' => 'Financial Hidden',
            'phone' => '+966500000004',
        ]);

        Sanctum::actingAs($user);

        $this->getJson("/api/patients/{$patient->uuid}")
            ->assertOk()
            ->assertJsonPath('data.balance', null);

        $this->getJson("/api/patients/{$patient->uuid}/summary")
            ->assertOk()
            ->assertJsonPath('data.financial_summary', null);
    }

    public function test_has_debt_filter_uses_real_invoice_balances(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $debtor = Patient::query()->create([
            'file_number' => 'P-DEBT-001',
            'full_name' => 'Has Debt',
            'phone' => '+966500000011',
        ]);
        $paid = Patient::query()->create([
            'file_number' => 'P-DEBT-002',
            'full_name' => 'Paid Patient',
            'phone' => '+966500000012',
        ]);

        Invoice::query()->create([
            'patient_id' => $debtor->id,
            'invoice_number' => 'INV-DEBT-001',
            'invoice_date' => now(),
            'subtotal' => 200,
            'total' => 200,
            'paid_amount' => 50,
            'remaining_amount' => 150,
            'status' => 'partially_paid',
        ]);
        Invoice::query()->create([
            'patient_id' => $paid->id,
            'invoice_number' => 'INV-DEBT-002',
            'invoice_date' => now(),
            'subtotal' => 100,
            'total' => 100,
            'paid_amount' => 100,
            'remaining_amount' => 0,
            'status' => 'paid',
        ]);

        $this->getJson('/api/patients?has_debt=true')
            ->assertOk()
            ->assertJsonPath('data.0.uuid', $debtor->uuid)
            ->assertJsonMissing(['uuid' => $paid->uuid]);
    }

    public function test_patient_summary_returns_real_financial_visit_and_appointment_values(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $patient = Patient::query()->create([
            'file_number' => 'P-SUMMARY-001',
            'full_name' => 'Summary Patient',
            'phone' => '+966500000013',
            'branch_id' => 1,
        ]);

        Invoice::query()->create([
            'patient_id' => $patient->id,
            'branch_id' => 1,
            'doctor_id' => 10,
            'invoice_number' => 'INV-SUMMARY-001',
            'invoice_date' => now()->subDays(3),
            'subtotal' => 200,
            'total' => 200,
            'paid_amount' => 80,
            'remaining_amount' => 120,
            'status' => 'partially_paid',
        ]);
        Invoice::query()->create([
            'patient_id' => $patient->id,
            'branch_id' => 1,
            'doctor_id' => 10,
            'invoice_number' => 'INV-SUMMARY-002',
            'invoice_date' => now()->subDays(2),
            'subtotal' => 75,
            'total' => 75,
            'paid_amount' => 0,
            'remaining_amount' => 75,
            'status' => 'unpaid',
        ]);
        Invoice::query()->create([
            'patient_id' => $patient->id,
            'branch_id' => 1,
            'doctor_id' => 10,
            'invoice_number' => 'INV-SUMMARY-003',
            'invoice_date' => now()->subDay(),
            'subtotal' => 50,
            'total' => 50,
            'paid_amount' => 50,
            'remaining_amount' => 0,
            'status' => 'paid',
        ]);
        Payment::query()->create([
            'patient_id' => $patient->id,
            'branch_id' => 1,
            'amount' => 80,
            'payment_method' => 'cash',
            'payment_date' => now()->subDays(2),
            'reference_number' => 'RCT-SUMMARY-001',
        ]);
        Payment::query()->create([
            'patient_id' => $patient->id,
            'branch_id' => 1,
            'amount' => -10,
            'is_refund' => true,
            'payment_method' => 'cash',
            'payment_date' => now()->subDay(),
            'reference_number' => 'RFND-SUMMARY-001',
        ]);
        $oldVisit = Visit::query()->create([
            'patient_id' => $patient->id,
            'doctor_id' => 10,
            'branch_id' => 1,
            'visit_date' => now()->subDays(4),
            'status' => 'completed',
        ]);
        $lastVisit = Visit::query()->create([
            'patient_id' => $patient->id,
            'doctor_id' => 10,
            'branch_id' => 1,
            'visit_date' => now()->subDay(),
            'status' => 'draft',
        ]);
        $nextAppointment = Appointment::query()->create([
            'patient_id' => $patient->id,
            'doctor_id' => 10,
            'branch_id' => 1,
            'title' => 'Upcoming appointment',
            'start_at' => now()->addDay(),
            'end_at' => now()->addDay()->addHour(),
            'status' => 'new',
        ]);
        Appointment::query()->create([
            'patient_id' => $patient->id,
            'doctor_id' => 10,
            'branch_id' => 1,
            'title' => 'Cancelled appointment',
            'start_at' => now()->addHour(),
            'end_at' => now()->addHours(2),
            'status' => 'cancelled',
        ]);

        $this->getJson("/api/patients/{$patient->uuid}/summary")
            ->assertOk()
            ->assertJsonPath('data.financial_summary.balance', 195)
            ->assertJsonPath('data.financial_summary.paid_total', 70)
            ->assertJsonPath('data.financial_summary.outstanding_invoices', 2)
            ->assertJsonPath('data.financial_summary.open_invoice_count', 2)
            ->assertJsonPath('data.last_visit.uuid', $lastVisit->uuid)
            ->assertJsonMissing(['uuid' => $oldVisit->uuid])
            ->assertJsonPath('data.next_appointment.uuid', $nextAppointment->uuid)
            ->assertJsonPath('data.patient.balance', 195)
            ->assertJsonPath('data.patient.has_debt', true);
    }

    public function test_patient_list_filters_by_branch_tags_and_inactive_days(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $vipTag = PatientTag::query()->create(['name' => 'Priority', 'color' => '#dc2626']);
        $generalTag = PatientTag::query()->create(['name' => 'General', 'color' => '#64748b']);

        $matching = Patient::query()->create([
            'file_number' => 'P-FILTER-001',
            'full_name' => 'Branch Tagged Old',
            'phone' => '+966500000101',
            'branch_id' => 7,
        ]);
        $matching->forceFill(['updated_at' => now()->subDays(45)])->save();
        $matching->tags()->sync([$vipTag->id]);

        $other = Patient::query()->create([
            'file_number' => 'P-FILTER-002',
            'full_name' => 'Other Branch',
            'phone' => '+966500000102',
            'branch_id' => 8,
            'updated_at' => now(),
        ]);
        $other->tags()->sync([$generalTag->id]);

        $this->getJson("/api/patients?branch_id=7&tag_ids={$vipTag->id}&inactive_days=30")
            ->assertOk()
            ->assertJsonPath('data.0.uuid', $matching->uuid)
            ->assertJsonMissing(['uuid' => $other->uuid]);
    }
}
