<?php

namespace Tests\Feature;

use App\Models\Appointment;
use App\Models\Cashbox;
use App\Models\ClinicalPrescription;
use App\Models\ClinicalPrescriptionItem;
use App\Models\Doctor;
use App\Models\Invoice;
use App\Models\Patient;
use App\Models\Payment;
use App\Models\PortalToken;
use App\Models\TreatmentPlan;
use App\Models\User;
use App\Models\Visit;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class PatientPortalFoundationTest extends TestCase
{
    use RefreshDatabase;

    public function test_admin_can_generate_manage_and_revoke_patient_portal_token(): void
    {
        $this->seed();
        $admin = User::query()->where('email', 'admin@example.com')->firstOrFail();
        Sanctum::actingAs($admin);
        $patient = $this->patient('00000000-0000-4000-8000-00000000b001', 'PORTAL-001');

        $response = $this->postJson("/api/patients/{$patient->uuid}/portal-token/regenerate", [
            'visibility' => [
                'prescriptions' => true,
                'payments' => false,
            ],
            'expires_at' => now()->addDays(10)->toISOString(),
        ]);

        $response
            ->assertCreated()
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.token.patient_uuid', $patient->uuid)
            ->assertJsonPath('data.token.visibility.prescriptions', true)
            ->assertJsonPath('data.token.visibility.payments', false);

        $plainToken = $response->json('data.plain_token');
        $this->assertNotEmpty($plainToken);
        $this->assertDatabaseMissing('portal_tokens', ['token_hash' => $plainToken]);

        $this->putJson("/api/patients/{$patient->uuid}/portal-token/settings", [
            'visibility' => ['appointments' => false],
        ])
            ->assertOk()
            ->assertJsonPath('data.token.visibility.appointments', false);

        $this->postJson("/api/patients/{$patient->uuid}/portal-token/revoke")
            ->assertOk();

        $this->getJson("/api/portal/{$plainToken}")
            ->assertUnauthorized();
    }

    public function test_portal_token_returns_patient_scoped_summaries_without_internal_notes(): void
    {
        $this->seed();
        $patient = $this->patient('00000000-0000-4000-8000-00000000b011', 'PORTAL-011');
        $otherPatient = $this->patient('00000000-0000-4000-8000-00000000b012', 'PORTAL-012');
        $appointment = Appointment::query()->create([
            'uuid' => '00000000-0000-4000-8000-00000000b013',
            'patient_id' => $patient->id,
            'doctor_id' => 1,
            'title' => 'Portal appointment',
            'appointment_type' => 'checkup',
            'start_at' => now()->addDays(2),
            'end_at' => now()->addDays(2)->addMinutes(30),
            'status' => 'scheduled',
            'confirmation_status' => 'pending',
            'internal_notes' => 'Never expose this appointment note',
        ]);
        Appointment::query()->create([
            'uuid' => '00000000-0000-4000-8000-00000000b014',
            'patient_id' => $otherPatient->id,
            'doctor_id' => 1,
            'title' => 'Other patient appointment',
            'start_at' => now()->addDays(3),
            'end_at' => now()->addDays(3)->addMinutes(30),
            'status' => 'scheduled',
        ]);
        Visit::query()->create([
            'uuid' => '00000000-0000-4000-8000-00000000b015',
            'patient_id' => $patient->id,
            'doctor_id' => 1,
            'visit_date' => now()->subDay(),
            'chief_complaint' => 'Sensitivity',
            'diagnosis' => 'Caries',
            'treatment_done' => 'Filling',
            'clinical_notes' => 'Internal clinical note must stay hidden',
            'status' => 'completed',
        ]);
        TreatmentPlan::query()->create([
            'uuid' => '00000000-0000-4000-8000-00000000b016',
            'patient_id' => $patient->id,
            'title' => 'Portal treatment',
            'summary' => 'Patient-facing treatment summary',
            'status' => 'approved',
            'approval_status' => 'approved',
            'estimated_total' => 400,
            'progress_percent' => 25,
            'notes' => 'Internal treatment note must stay hidden',
        ]);
        $invoice = Invoice::query()->create([
            'uuid' => '00000000-0000-4000-8000-00000000b017',
            'patient_id' => $patient->id,
            'invoice_number' => 'INV-PORTAL-001',
            'invoice_date' => now(),
            'subtotal' => 400,
            'total' => 400,
            'paid_amount' => 100,
            'remaining_amount' => 300,
            'status' => 'partially_paid',
            'notes' => 'Internal invoice note must stay hidden',
        ]);
        $cashbox = Cashbox::query()->create([
            'uuid' => '00000000-0000-4000-8000-00000000b018',
            'name' => 'Portal Cashbox',
            'opening_balance' => 0,
            'current_balance' => 100,
            'status' => 'active',
        ]);
        Payment::query()->create([
            'uuid' => '00000000-0000-4000-8000-00000000b019',
            'patient_id' => $patient->id,
            'invoice_id' => $invoice->id,
            'cashbox_id' => $cashbox->id,
            'amount' => 100,
            'payment_method' => 'cash',
            'payment_date' => now(),
            'reference_number' => 'RCT-PORTAL-001',
            'notes' => 'Internal payment note must stay hidden',
        ]);
        $prescription = ClinicalPrescription::query()->create([
            'uuid' => '00000000-0000-4000-8000-00000000b020',
            'patient_id' => $patient->id,
            'prescription_number' => 'RX-PORTAL-001',
            'diagnosis' => 'Inflammation',
            'instructions' => 'After meals',
            'status' => 'active',
            'issued_at' => now(),
            'notes' => 'Internal prescription note must stay hidden',
        ]);
        ClinicalPrescriptionItem::query()->forceCreate([
            'uuid' => '00000000-0000-4000-8000-00000000b021',
            'clinical_prescription_id' => $prescription->id,
            'medication_name' => 'Ibuprofen',
            'dosage' => '200mg',
            'frequency' => 'Twice daily',
            'duration' => '3 days',
        ]);

        [$portalToken, $plainToken] = PortalToken::issueForPatient(
            patient: $patient,
            visibility: ['prescriptions' => true],
        );

        $payload = $this->getJson("/api/portal/{$plainToken}")
            ->assertOk()
            ->assertJsonPath('data.patient.uuid', $patient->uuid)
            ->assertJsonPath('data.appointments.0.uuid', $appointment->uuid)
            ->assertJsonPath('data.prescriptions.0.items.0.medication_name', 'Ibuprofen')
            ->json('data');

        $encoded = json_encode($payload, JSON_THROW_ON_ERROR);
        $this->assertStringNotContainsString($otherPatient->uuid, $encoded);
        $this->assertStringNotContainsString('Other patient appointment', $encoded);
        $this->assertStringNotContainsString('Never expose', $encoded);
        $this->assertStringNotContainsString('Internal clinical note', $encoded);
        $this->assertStringNotContainsString('Internal treatment note', $encoded);
        $this->assertStringNotContainsString('Internal invoice note', $encoded);
        $this->assertStringNotContainsString('Internal payment note', $encoded);
        $this->assertStringNotContainsString('Internal prescription note', $encoded);

        $this->assertDatabaseHas('portal_access_logs', [
            'portal_token_id' => $portalToken->id,
            'patient_id' => $patient->id,
            'event' => 'viewed',
        ]);
    }

    public function test_portal_visibility_and_expiration_are_enforced(): void
    {
        $this->seed();
        $patient = $this->patient('00000000-0000-4000-8000-00000000b031', 'PORTAL-031');
        $prescription = ClinicalPrescription::query()->create([
            'uuid' => '00000000-0000-4000-8000-00000000b032',
            'patient_id' => $patient->id,
            'prescription_number' => 'RX-PORTAL-002',
            'diagnosis' => 'Hidden by default',
            'status' => 'active',
            'issued_at' => now(),
        ]);
        ClinicalPrescriptionItem::query()->forceCreate([
            'uuid' => '00000000-0000-4000-8000-00000000b033',
            'clinical_prescription_id' => $prescription->id,
            'medication_name' => 'Hidden Medicine',
        ]);

        [, $plainToken] = PortalToken::issueForPatient($patient);

        $this->getJson("/api/portal/{$plainToken}")
            ->assertOk()
            ->assertJsonCount(0, 'data.prescriptions');

        $expiredToken = 'expired-patient-portal-token';
        PortalToken::query()->create([
            'patient_id' => $patient->id,
            'token_hash' => PortalToken::hashToken($expiredToken),
            'visibility' => PortalToken::DEFAULT_VISIBILITY,
            'expires_at' => now()->subMinute(),
        ]);

        $this->getJson("/api/portal/{$expiredToken}")
            ->assertUnauthorized();
    }

    public function test_revoked_portal_token_is_denied(): void
    {
        $this->seed();
        $patient = $this->patient('00000000-0000-4000-8000-00000000b041', 'PORTAL-041');
        [$token, $plainToken] = PortalToken::issueForPatient($patient);
        $token->update(['revoked_at' => now()]);

        $this->getJson("/api/portal/{$plainToken}")
            ->assertUnauthorized()
            ->assertJsonPath('success', false)
            ->assertJsonPath('message', 'Portal token is invalid, expired, or revoked.');
    }

    public function test_portal_status_documents_otp_as_not_supported(): void
    {
        $this->getJson('/api/portal/status')
            ->assertOk()
            ->assertJsonPath('data.capabilities.read_summary', true)
            ->assertJsonPath('data.capabilities.appointment_request', true)
            ->assertJsonPath('data.capabilities.appointment_confirmation', true)
            ->assertJsonPath('data.capabilities.otp_verification.supported', false)
            ->assertJsonPath('data.capabilities.otp_verification.decision', 'deferred')
            ->assertJsonPath('data.security_model.token_based_links', true)
            ->assertJsonPath('data.security_model.controls.manual_revoke_supported', true)
            ->assertJsonPath('data.security_model.controls.visibility_sections_enforced', true)
            ->assertJsonPath('data.security_model.controls.rate_limited', true)
            ->assertJsonPath('data.security_model.controls.internal_notes_excluded', true);
    }

    public function test_portal_patient_can_request_appointment(): void
    {
        $this->seed();
        $patient = $this->patient('00000000-0000-4000-8000-00000000b051', 'PORTAL-051');
        $doctor = Doctor::query()->create(['name' => 'Portal Request Doctor', 'status' => 'active']);
        [, $plainToken] = PortalToken::issueForPatient($patient);

        $this->postJson("/api/portal/{$plainToken}/appointments/request", [
            'branch_id' => 1,
            'doctor_id' => $doctor->id,
            'appointment_type' => 'consultation',
            'start_at' => now()->addDays(3)->setTime(9, 0)->toISOString(),
            'end_at' => now()->addDays(3)->setTime(9, 30)->toISOString(),
            'notes' => 'Requested from portal',
        ])
            ->assertCreated()
            ->assertJsonPath('data.appointment.status', 'new')
            ->assertJsonPath('data.appointment.confirmation_status', 'pending')
            ->assertJsonPath('data.appointment.can_confirm', true)
            ->assertJsonPath('data.appointment.can_cancel', true);

        $this->assertDatabaseHas('appointments', [
            'patient_id' => $patient->id,
            'branch_id' => 1,
            'doctor_id' => $doctor->id,
            'is_waiting_list' => true,
            'notes' => 'Requested from portal',
        ]);
        $this->assertDatabaseHas('portal_access_logs', [
            'patient_id' => $patient->id,
            'event' => 'appointment_request',
        ]);
    }

    public function test_portal_appointment_request_validation_failure(): void
    {
        $this->seed();
        $patient = $this->patient('00000000-0000-4000-8000-00000000b061', 'PORTAL-061');
        [, $plainToken] = PortalToken::issueForPatient($patient);

        $this->postJson("/api/portal/{$plainToken}/appointments/request", [
            'doctor_id' => 7,
            'start_at' => now()->addDays(3)->setTime(9, 30)->toISOString(),
            'end_at' => now()->addDays(3)->setTime(9, 0)->toISOString(),
        ])
            ->assertUnprocessable()
            ->assertJsonPath('success', false);

        $this->assertDatabaseMissing('appointments', [
            'patient_id' => $patient->id,
            'doctor_id' => 7,
        ]);
    }

    public function test_portal_appointment_request_requires_active_token_visibility_and_future_start(): void
    {
        $this->seed();
        $patient = $this->patient('00000000-0000-4000-8000-00000000b062', 'PORTAL-062');
        $doctor = Doctor::query()->create(['name' => 'Portal Guard Doctor', 'status' => 'active']);
        [, $plainToken] = PortalToken::issueForPatient(
            patient: $patient,
            visibility: ['appointments' => false],
        );

        $payload = [
            'branch_id' => 1,
            'doctor_id' => $doctor->id,
            'appointment_type' => 'consultation',
            'start_at' => now()->addDays(3)->setTime(9, 0)->toISOString(),
            'end_at' => now()->addDays(3)->setTime(9, 30)->toISOString(),
        ];

        $this->postJson("/api/portal/{$plainToken}/appointments/request", $payload)
            ->assertForbidden()
            ->assertJsonPath('success', false);

        [, $futureToken] = PortalToken::issueForPatient($patient);
        $this->postJson("/api/portal/{$futureToken}/appointments/request", [
            ...$payload,
            'start_at' => now()->subHour()->toISOString(),
            'end_at' => now()->subMinutes(30)->toISOString(),
        ])
            ->assertUnprocessable()
            ->assertJsonPath('success', false);

        $expiredToken = 'expired-portal-request-token';
        PortalToken::query()->create([
            'patient_id' => $patient->id,
            'token_hash' => PortalToken::hashToken($expiredToken),
            'visibility' => PortalToken::DEFAULT_VISIBILITY,
            'expires_at' => now()->subMinute(),
        ]);

        $this->postJson("/api/portal/{$expiredToken}/appointments/request", $payload)
            ->assertUnauthorized()
            ->assertJsonPath('success', false);

        [$revoked, $revokedPlainToken] = PortalToken::issueForPatient($patient);
        $revoked->update(['revoked_at' => now()]);

        $this->postJson("/api/portal/{$revokedPlainToken}/appointments/request", $payload)
            ->assertUnauthorized()
            ->assertJsonPath('success', false);
    }

    public function test_portal_visibility_hides_disabled_sections_and_request_options(): void
    {
        $this->seed();
        $patient = $this->patient('00000000-0000-4000-8000-00000000b063', 'PORTAL-063');
        Appointment::query()->create([
            'uuid' => '00000000-0000-4000-8000-00000000b064',
            'patient_id' => $patient->id,
            'doctor_id' => 7,
            'branch_id' => 1,
            'title' => 'Hidden portal appointment',
            'appointment_type' => 'consultation',
            'start_at' => now()->addDays(2)->setTime(10, 0),
            'end_at' => now()->addDays(2)->setTime(10, 30),
            'status' => 'new',
            'confirmation_status' => 'pending',
        ]);
        Invoice::query()->create([
            'uuid' => '00000000-0000-4000-8000-00000000b065',
            'patient_id' => $patient->id,
            'invoice_number' => 'INV-PORTAL-HIDDEN',
            'invoice_date' => now(),
            'subtotal' => 120,
            'total' => 120,
            'paid_amount' => 0,
            'remaining_amount' => 120,
            'status' => 'unpaid',
        ]);
        Visit::query()->create([
            'uuid' => '00000000-0000-4000-8000-00000000b066',
            'patient_id' => $patient->id,
            'doctor_id' => 7,
            'visit_date' => now()->subDay(),
            'chief_complaint' => 'Hidden visit',
            'status' => 'completed',
        ]);

        [, $plainToken] = PortalToken::issueForPatient(
            patient: $patient,
            visibility: [
                'appointments' => false,
                'visits' => false,
                'invoices' => false,
                'payments' => false,
                'treatment_plans' => false,
                'prescriptions' => false,
            ],
        );

        $this->getJson("/api/portal/{$plainToken}")
            ->assertOk()
            ->assertJsonCount(0, 'data.appointments')
            ->assertJsonCount(0, 'data.appointment_request_options.branches')
            ->assertJsonCount(0, 'data.appointment_request_options.doctors')
            ->assertJsonCount(0, 'data.visits')
            ->assertJsonCount(0, 'data.treatment_plans')
            ->assertJsonCount(0, 'data.invoices')
            ->assertJsonCount(0, 'data.payments')
            ->assertJsonCount(0, 'data.prescriptions');
    }

    public function test_portal_patient_can_confirm_and_cancel_own_future_appointment(): void
    {
        $this->seed();
        $patient = $this->patient('00000000-0000-4000-8000-00000000b071', 'PORTAL-071');
        [, $plainToken] = PortalToken::issueForPatient($patient);
        $appointment = Appointment::query()->create([
            'uuid' => '00000000-0000-4000-8000-00000000b072',
            'patient_id' => $patient->id,
            'doctor_id' => 9,
            'branch_id' => 1,
            'title' => 'Portal confirmable appointment',
            'appointment_type' => 'consultation',
            'start_at' => now()->addDays(2)->setTime(10, 0),
            'end_at' => now()->addDays(2)->setTime(10, 30),
            'status' => 'new',
            'confirmation_status' => 'pending',
        ]);

        $this->postJson("/api/portal/{$plainToken}/appointments/{$appointment->uuid}/confirm")
            ->assertOk()
            ->assertJsonPath('data.appointment.status', 'confirmed')
            ->assertJsonPath('data.appointment.confirmation_status', 'confirmed')
            ->assertJsonPath('data.appointment.can_confirm', false)
            ->assertJsonPath('data.appointment.can_cancel', true);

        $this->postJson("/api/portal/{$plainToken}/appointments/{$appointment->uuid}/cancel", [
            'notes' => 'Cannot attend',
        ])
            ->assertOk()
            ->assertJsonPath('data.appointment.status', 'cancelled')
            ->assertJsonPath('data.appointment.confirmation_status', 'declined')
            ->assertJsonPath('data.appointment.can_confirm', false)
            ->assertJsonPath('data.appointment.can_cancel', false);

        $this->assertDatabaseHas('appointment_status_logs', [
            'appointment_id' => $appointment->id,
            'new_status' => 'confirmed',
        ]);
        $this->assertDatabaseHas('appointment_status_logs', [
            'appointment_id' => $appointment->id,
            'new_status' => 'cancelled',
        ]);
    }

    public function test_portal_appointment_confirmation_is_denied_for_other_patient_or_past_appointment(): void
    {
        $this->seed();
        $patient = $this->patient('00000000-0000-4000-8000-00000000b081', 'PORTAL-081');
        $otherPatient = $this->patient('00000000-0000-4000-8000-00000000b082', 'PORTAL-082');
        [, $plainToken] = PortalToken::issueForPatient($patient);

        $otherAppointment = Appointment::query()->create([
            'uuid' => '00000000-0000-4000-8000-00000000b083',
            'patient_id' => $otherPatient->id,
            'doctor_id' => 9,
            'branch_id' => 1,
            'title' => 'Other patient appointment',
            'appointment_type' => 'consultation',
            'start_at' => now()->addDays(2)->setTime(11, 0),
            'end_at' => now()->addDays(2)->setTime(11, 30),
            'status' => 'new',
            'confirmation_status' => 'pending',
        ]);
        $pastAppointment = Appointment::query()->create([
            'uuid' => '00000000-0000-4000-8000-00000000b084',
            'patient_id' => $patient->id,
            'doctor_id' => 9,
            'branch_id' => 1,
            'title' => 'Past appointment',
            'appointment_type' => 'consultation',
            'start_at' => now()->subDays(2)->setTime(11, 0),
            'end_at' => now()->subDays(2)->setTime(11, 30),
            'status' => 'new',
            'confirmation_status' => 'pending',
        ]);

        $this->postJson("/api/portal/{$plainToken}/appointments/{$otherAppointment->uuid}/confirm")
            ->assertUnprocessable()
            ->assertJsonPath('success', false);

        $this->postJson("/api/portal/{$plainToken}/appointments/{$pastAppointment->uuid}/confirm")
            ->assertUnprocessable()
            ->assertJsonPath('success', false);

        $this->assertDatabaseHas('appointments', [
            'uuid' => $otherAppointment->uuid,
            'confirmation_status' => 'pending',
        ]);
        $this->assertDatabaseHas('appointments', [
            'uuid' => $pastAppointment->uuid,
            'confirmation_status' => 'pending',
        ]);
    }

    private function patient(string $uuid, string $fileNumber): Patient
    {
        return Patient::query()->create([
            'uuid' => $uuid,
            'file_number' => $fileNumber,
            'full_name' => 'Portal Patient '.$fileNumber,
            'phone' => '+9665'.substr(preg_replace('/\D/', '', $fileNumber), -8),
            'status' => 'active',
            'notes' => 'Internal patient note must stay hidden',
        ]);
    }
}
