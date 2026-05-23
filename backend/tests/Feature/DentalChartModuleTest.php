<?php

namespace Tests\Feature;

use App\Models\ClinicalAttachment;
use App\Models\ClinicalLabCase;
use App\Models\ClinicalPrescription;
use App\Models\DentalChartItem;
use App\Models\Doctor;
use App\Models\Appointment;
use App\Models\Invoice;
use App\Models\InvoiceItem;
use App\Models\Patient;
use App\Models\Permission;
use App\Models\Purchase;
use App\Models\Role;
use App\Models\ServiceCatalogItem;
use App\Models\Supplier;
use App\Models\SupplierPayment;
use App\Models\TreatmentPlan;
use App\Models\TreatmentPlanItem;
use App\Models\User;
use App\Models\Visit;
use App\Models\VisitTooth;
use App\Support\Permissions\PermissionKey;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class DentalChartModuleTest extends TestCase
{
    use RefreshDatabase;

    public function test_admin_can_manage_interactive_dental_chart_items_and_timeline(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $patient = Patient::query()->create([
            'file_number' => 'P-CHART-001',
            'full_name' => 'Chart Patient',
            'phone' => '+966500001001',
        ]);

        $this->getJson('/api/dental-chart/conditions')
            ->assertOk()
            ->assertJsonFragment(['code' => 'deep_caries'])
            ->assertJsonFragment(['occlusal']);

        $item = $this->postJson("/api/patients/{$patient->uuid}/dental-chart/items", [
            'tooth_number' => '16',
            'dentition_type' => 'permanent',
            'surface' => 'occlusal',
            'condition_code' => 'deep_caries',
            'status' => 'current',
            'severity' => 'urgent',
            'notes' => 'Large occlusal lesion.',
        ])
            ->assertCreated()
            ->assertJsonPath('data.tooth_number', '16')
            ->assertJsonPath('data.color', '#dc2626')
            ->assertJsonPath('data.sync_version', 1)
            ->json('data');

        $this->getJson("/api/patients/{$patient->uuid}/dental-chart?dentition_type=permanent")
            ->assertOk()
            ->assertJsonPath('data.items.0.uuid', $item['uuid'])
            ->assertJsonPath('data.items.0.condition_code', 'deep_caries');

        $this->putJson("/api/dental-chart/items/{$item['uuid']}", [
            'condition_code' => 'filling',
            'status' => 'completed',
            'severity' => 'low',
            'sync_version' => 1,
        ])
            ->assertOk()
            ->assertJsonPath('data.condition_code', 'filling')
            ->assertJsonPath('data.sync_version', 2);

        $this->putJson("/api/dental-chart/items/{$item['uuid']}", [
            'condition_code' => 'crown',
            'sync_version' => 1,
        ])
            ->assertStatus(409)
            ->assertJsonPath('errors.type', 'sync_conflict')
            ->assertJsonPath('errors.server_item.sync_version', 2);

        $this->postJson("/api/patients/{$patient->uuid}/teeth/16/events", [
            'event_type' => 'note',
            'notes' => 'Patient reports reduced sensitivity.',
        ])
            ->assertCreated()
            ->assertJsonPath('data.event_type', 'note');

        $this->getJson("/api/patients/{$patient->uuid}/teeth/16/timeline")
            ->assertOk()
            ->assertJsonFragment(['event_type' => 'diagnosis'])
            ->assertJsonFragment(['event_type' => 'status_change'])
            ->assertJsonFragment(['event_type' => 'note']);

        $this->getJson("/api/patients/{$patient->uuid}/timeline")
            ->assertOk()
            ->assertJsonFragment(['event' => 'dental_chart.diagnosis'])
            ->assertJsonFragment(['event' => 'dental_chart.note']);

        $this->deleteJson("/api/dental-chart/items/{$item['uuid']}")
            ->assertOk()
            ->assertJsonPath('message', 'Dental chart item archived.');

        $this->assertSoftDeleted('dental_chart_items', ['uuid' => $item['uuid']]);
        $this->assertDatabaseHas('audit_logs', ['event' => 'dental_chart.item_deleted']);
    }

    public function test_dental_chart_create_requires_create_permission(): void
    {
        $this->seed();

        $role = Role::query()->create(['name' => 'Chart Viewer']);
        $permission = Permission::query()
            ->where('key', PermissionKey::DENTAL_CHART_VIEW)
            ->firstOrFail();
        $role->permissions()->sync([$permission->id]);

        $user = User::factory()->create(['role_id' => $role->id]);
        $patient = Patient::query()->create([
            'file_number' => 'P-CHART-002',
            'full_name' => 'Viewer Patient',
            'phone' => '+966500001002',
        ]);

        Sanctum::actingAs($user);

        $this->postJson("/api/patients/{$patient->uuid}/dental-chart/items", [
            'tooth_number' => '11',
            'dentition_type' => 'permanent',
            'condition_code' => 'caries',
        ])
            ->assertForbidden()
            ->assertJsonPath('success', false);
    }

    public function test_tooth_context_returns_real_related_records_and_respects_financial_permission(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $patient = Patient::query()->create([
            'file_number' => 'P-TOOTH-CONTEXT-001',
            'full_name' => 'Tooth Context Patient',
            'phone' => '+966500001501',
        ]);
        $doctor = Doctor::query()->create([
            'name' => 'Tooth Context Doctor',
            'status' => 'active',
        ]);
        $appointment = Appointment::query()->create([
            'patient_id' => $patient->id,
            'doctor_id' => $doctor->id,
            'branch_id' => 1,
            'title' => 'Tooth follow up',
            'start_at' => now()->addDay(),
            'end_at' => now()->addDay()->addHour(),
            'status' => 'new',
        ]);
        $visit = Visit::query()->create([
            'patient_id' => $patient->id,
            'doctor_id' => $doctor->id,
            'branch_id' => 1,
            'appointment_id' => $appointment->id,
            'visit_date' => now()->subDay(),
            'diagnosis' => 'Deep caries',
            'treatment_done' => 'Composite restoration',
            'status' => 'completed',
        ]);
        $service = ServiceCatalogItem::query()->create([
            'code' => 'FILL-CTX',
            'name' => 'Composite filling context',
            'category' => 'restorative',
            'default_unit_price' => 200,
            'currency' => 'SAR',
            'is_active' => true,
        ]);
        VisitTooth::query()->create([
            'visit_id' => $visit->id,
            'tooth_number' => '16',
            'surface' => 'occlusal',
            'condition_before' => 'deep_caries',
            'condition_after' => 'filling',
            'treatment_code' => 'filling',
            'service_id' => $service->id,
            'proposed_unit_price' => 200,
        ]);
        DentalChartItem::query()->create([
            'patient_id' => $patient->id,
            'doctor_id' => $doctor->id,
            'tooth_number' => '16',
            'dentition_type' => 'permanent',
            'surface' => 'occlusal',
            'condition_code' => 'deep_caries',
            'status' => 'current',
            'severity' => 'high',
            'color' => '#dc2626',
            'notes' => 'Previous caries diagnosis.',
        ]);
        ClinicalLabCase::query()->create([
            'patient_id' => $patient->id,
            'doctor_id' => $doctor->id,
            'visit_id' => $visit->id,
            'service_id' => $service->id,
            'tooth_number' => '15',
            'tooth_numbers' => ['16', '15'],
            'work_type' => 'Bridge context',
            'status' => 'sent',
        ]);
        $invoice = Invoice::query()->create([
            'patient_id' => $patient->id,
            'branch_id' => 1,
            'doctor_id' => $doctor->id,
            'invoice_number' => 'INV-TOOTH-CONTEXT-001',
            'invoice_date' => now(),
            'subtotal' => 200,
            'total' => 200,
            'paid_amount' => 80,
            'remaining_amount' => 120,
            'status' => 'partially_paid',
        ]);
        InvoiceItem::query()->create([
            'invoice_id' => $invoice->id,
            'visit_id' => $visit->id,
            'service_id' => $service->id,
            'tooth_number' => '16',
            'description' => 'Tooth filling',
            'quantity' => 1,
            'unit_price' => 200,
            'total' => 200,
        ]);
        $plan = TreatmentPlan::query()->create([
            'patient_id' => $patient->id,
            'doctor_id' => $doctor->id,
            'branch_id' => 1,
            'title' => 'Tooth plan',
            'status' => 'approved',
            'approval_status' => 'approved',
            'estimated_total' => 350,
        ]);
        TreatmentPlanItem::query()->create([
            'treatment_plan_id' => $plan->id,
            'patient_id' => $patient->id,
            'visit_id' => $visit->id,
            'tooth_number' => '16',
            'surface' => 'occlusal',
            'description' => 'Crown preparation',
            'status' => 'planned',
            'quantity' => 1,
            'unit_price' => 350,
            'estimated_total' => 350,
        ]);

        $this->getJson("/api/patients/{$patient->uuid}/teeth/16/context")
            ->assertOk()
            ->assertJsonPath('data.financial_summary.estimated_total', 200)
            ->assertJsonPath('data.financial_summary.paid_total', 80)
            ->assertJsonPath('data.financial_summary.invoice_items.0.service_name', 'Composite filling context')
            ->assertJsonPath('data.diagnoses.0.condition_code', 'deep_caries')
            ->assertJsonPath('data.procedures.0.service_name', 'Composite filling context')
            ->assertJsonPath('data.procedures.0.proposed_unit_price', 200)
            ->assertJsonPath('data.lab_cases.0.work_type', 'Bridge context')
            ->assertJsonPath('data.visits.0.uuid', $visit->uuid)
            ->assertJsonPath('data.appointments.0.uuid', $appointment->uuid)
            ->assertJsonPath('data.treatment_plan_items.0.description', 'Crown preparation');

        $role = Role::query()->create(['name' => 'Chart Only Context']);
        $permission = Permission::query()
            ->where('key', PermissionKey::DENTAL_CHART_VIEW)
            ->firstOrFail();
        $role->permissions()->sync([$permission->id]);
        $viewer = User::factory()->create(['role_id' => $role->id]);

        Sanctum::actingAs($viewer);

        $this->getJson("/api/patients/{$patient->uuid}/teeth/16/context")
            ->assertOk()
            ->assertJsonPath('data.financial_summary', null)
            ->assertJsonPath('data.diagnoses.0.condition_code', 'deep_caries')
            ->assertJsonPath('data.procedures', [])
            ->assertJsonPath('data.visits', [])
            ->assertJsonPath('data.appointments', [])
            ->assertJsonPath('data.treatment_plan_items', []);
    }

    public function test_clinical_attachment_upload_preserves_uuid_and_uuid_links(): void
    {
        Storage::fake('local');
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $patient = Patient::query()->create([
            'uuid' => '00000000-0000-4000-8000-000000000601',
            'file_number' => 'P-ATT-001',
            'full_name' => 'Attachment Patient',
            'phone' => '+966500001601',
        ]);
        $visit = Visit::query()->create([
            'uuid' => '00000000-0000-4000-8000-000000000602',
            'patient_id' => $patient->id,
            'doctor_id' => 1,
            'visit_date' => now(),
            'status' => 'open',
        ]);
        $chartItem = DentalChartItem::query()->create([
            'uuid' => '00000000-0000-4000-8000-000000000603',
            'patient_id' => $patient->id,
            'tooth_number' => '16',
            'dentition_type' => 'permanent',
            'condition_code' => 'caries',
            'status' => 'current',
            'severity' => 'medium',
            'color' => '#f97316',
        ]);
        $attachmentUuid = '00000000-0000-4000-8000-000000000604';

        $response = $this->post("/api/patients/{$patient->uuid}/clinical-attachments", [
            'uuid' => $attachmentUuid,
            'tooth_number' => '16',
            'surface' => 'occlusal',
            'dental_chart_item_uuid' => $chartItem->uuid,
            'visit_uuid' => $visit->uuid,
            'type' => 'xray',
            'title' => 'Offline bitewing',
            'file' => UploadedFile::fake()->createWithContent('bitewing.png', base64_decode(
                'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+/p9sAAAAASUVORK5CYII='
            )),
        ], ['Accept' => 'application/json']);

        $response
            ->assertCreated()
            ->assertJsonPath('data.uuid', $attachmentUuid)
            ->assertJsonPath('data.patient_uuid', $patient->uuid)
            ->assertJsonPath('data.visit_uuid', $visit->uuid)
            ->assertJsonPath('data.dental_chart_item_uuid', $chartItem->uuid)
            ->assertJsonPath('data.sync_version', 1);

        $attachment = ClinicalAttachment::query()->where('uuid', $attachmentUuid)->firstOrFail();
        Storage::disk('local')->assertExists($attachment->storage_path);
        $this->assertSame($visit->id, $attachment->visit_id);
        $this->assertSame($chartItem->id, $attachment->dental_chart_item_id);
    }

    public function test_clinical_lab_case_can_link_to_visit_by_uuid(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $patient = Patient::query()->create([
            'file_number' => 'P-LAB-UUID-001',
            'full_name' => 'Lab Link Patient',
            'phone' => '+966500001701',
        ]);
        $doctor = Doctor::query()->create([
            'name' => 'Lab Case Doctor',
            'status' => 'active',
        ]);
        $visit = Visit::query()->create([
            'patient_id' => $patient->id,
            'doctor_id' => $doctor->id,
            'visit_date' => now(),
            'status' => 'open',
        ]);
        $service = ServiceCatalogItem::query()->create([
            'code' => 'LAB-CROWN',
            'name' => 'Zircon Crown',
            'category' => 'prosthodontics',
            'default_unit_price' => 500,
            'currency' => 'SAR',
            'price_editable' => true,
            'requires_lab_work' => true,
        ]);
        $supplier = Supplier::query()->create([
            'name' => 'Precision Lab Supplier',
            'status' => 'active',
        ]);
        $this->postJson("/api/patients/{$patient->uuid}/clinical-lab-cases", [
            'tooth_number' => '25',
            'visit_uuid' => $visit->uuid,
            'doctor_id' => $doctor->id,
            'service_id' => $service->id,
            'work_type' => 'Crown',
            'status' => 'fitted',
        ])->assertStatus(422)
            ->assertJsonValidationErrors(['status']);

        $invoice = Invoice::query()->create([
            'patient_id' => $patient->id,
            'doctor_id' => $doctor->id,
            'invoice_number' => 'INV-LAB-001',
            'invoice_date' => '2026-05-22T10:00:00+03:00',
            'subtotal' => 800,
            'total' => 800,
            'paid_amount' => 800,
            'remaining_amount' => 0,
            'status' => 'paid',
        ]);
        InvoiceItem::query()->create([
            'invoice_id' => $invoice->id,
            'service_id' => $service->id,
            'visit_id' => $visit->id,
            'tooth_number' => '26',
            'description' => 'Zircon Crown 26',
            'quantity' => 1,
            'unit_price' => 800,
            'total' => 800,
        ]);

        $response = $this->postJson("/api/patients/{$patient->uuid}/clinical-lab-cases", [
            'tooth_number' => '26',
            'tooth_numbers' => ['26', '27'],
            'visit_uuid' => $visit->uuid,
            'doctor_id' => $doctor->id,
            'service_id' => $service->id,
            'lab_supplier_id' => $supplier->id,
            'expected_lab_cost' => 300,
            'actual_lab_cost' => 350,
            'lab_supplier_invoice_number' => 'LAB-INV-001',
            'lab_invoice_paid_amount' => 50,
            'lab_invoice_payment_method' => 'cash',
            'work_type' => 'Crown',
            'lab_name' => 'Precision Lab',
            'shade' => 'A2',
            'measurements' => 'Margin and bite registration included.',
            'sent_at' => '2026-05-22T09:00:00+03:00',
            'due_at' => '2026-05-28T09:00:00+03:00',
            'received_at' => '2026-05-27T15:00:00+03:00',
            'fitted_at' => '2026-05-29T11:30:00+03:00',
            'status' => 'sent',
            'cost' => 150,
            'doctor_notes' => 'Check occlusion before fitting.',
            'lab_notes' => 'Use zirconia multilayer.',
        ]);

        $response
            ->assertCreated()
            ->assertJsonPath('data.patient_uuid', $patient->uuid)
            ->assertJsonPath('data.visit_uuid', $visit->uuid)
            ->assertJsonPath('data.doctor_id', $doctor->id)
            ->assertJsonPath('data.service_id', $service->id)
            ->assertJsonPath('data.lab_supplier_id', $supplier->id)
            ->assertJsonPath('data.expected_lab_cost', 300)
            ->assertJsonPath('data.actual_lab_cost', 350)
            ->assertJsonPath('data.lab_supplier_invoice_number', 'LAB-INV-001')
            ->assertJsonPath('data.lab_payment_status', 'partially_paid')
            ->assertJsonPath('data.patient_sale_amount', 800)
            ->assertJsonPath('data.lab_profit_margin', 450)
            ->assertJsonPath('data.tooth_numbers.0', '26')
            ->assertJsonPath('data.tooth_numbers.1', '27')
            ->assertJsonPath('data.work_type', 'Crown')
            ->assertJsonPath('data.lab_name', 'Precision Lab')
            ->assertJsonPath('data.status', 'sent')
            ->assertJsonPath('data.measurements', 'Margin and bite registration included.')
            ->assertJsonPath('data.doctor_notes', 'Check occlusion before fitting.')
            ->assertJsonPath('data.lab_notes', 'Use zirconia multilayer.');

        $labCase = ClinicalLabCase::query()->where('work_type', 'Crown')->firstOrFail();
        $this->assertSame($visit->id, $labCase->visit_id);
        $this->assertSame($service->id, $labCase->service_id);
        $this->assertSame($supplier->id, $labCase->lab_supplier_id);
        $this->assertSame(['26', '27'], $labCase->tooth_numbers);
        $this->assertSame(1, Purchase::query()->whereKey($labCase->lab_purchase_id)->count());
        $this->assertSame(1, SupplierPayment::query()->where('purchase_id', $labCase->lab_purchase_id)->count());

        $patientInvoice = $this->postJson('/api/invoices', [
            'patient_uuid' => $patient->uuid,
            'doctor_id' => $doctor->id,
            'invoice_date' => '2026-05-30T10:00:00+03:00',
            'items' => [[
                'service_id' => $service->id,
                'visit_uuid' => $visit->uuid,
                'tooth_number' => '26',
                'description' => 'Zircon Crown 26',
                'quantity' => 1,
                'unit_price' => 500,
            ]],
        ])->assertCreated()
            ->assertJsonPath('data.items.0.clinical_lab_case_id', $labCase->id)
            ->assertJsonPath('data.items.0.clinical_lab_case_uuid', $labCase->uuid)
            ->assertJsonPath('data.items.0.has_lab_work', true)
            ->assertJsonMissing(['actual_lab_cost' => 350]);

        $this->assertDatabaseHas('invoice_items', [
            'invoice_id' => $patientInvoice->json('data.id'),
            'clinical_lab_case_id' => $labCase->id,
        ]);

        ClinicalLabCase::query()->create([
            'patient_id' => $patient->id,
            'visit_id' => $visit->id,
            'tooth_number' => '24',
            'work_type' => 'Bridge',
            'status' => 'sent',
        ]);
        ClinicalLabCase::query()->create([
            'patient_id' => $patient->id,
            'visit_id' => $visit->id,
            'tooth_number' => '23',
            'work_type' => 'Veneer',
            'received_at' => '2026-05-26T10:00:00+03:00',
            'status' => 'received',
        ]);
        ClinicalLabCase::query()->create([
            'patient_id' => $patient->id,
            'visit_id' => $visit->id,
            'tooth_number' => '22',
            'work_type' => 'Crown',
            'received_at' => '2026-05-26T10:00:00+03:00',
            'fitted_at' => '2026-05-27T10:00:00+03:00',
            'status' => 'fitted',
        ]);

        $this->getJson('/api/clinical-lab-cases/summary')
            ->assertOk()
            ->assertJsonPath('data.unreceived.count', 1)
            ->assertJsonPath('data.received_unfitted.count', 1)
            ->assertJsonPath('data.fitted_uninvoiced.count', 1);

        $this->getJson("/api/clinical-lab-cases?status=sent&lab_name=Precision&doctor_id={$doctor->id}&from_date=2026-05-27&to_date=2026-05-29")
            ->assertOk()
            ->assertJsonPath('data.0.uuid', $labCase->uuid)
            ->assertJsonPath('data.0.patient_uuid', $patient->uuid)
            ->assertJsonPath('data.0.service_id', $service->id);

        $this->getJson('/api/reports/profit-loss?from=2026-05-01&to=2026-05-31&basis=accrual')
            ->assertOk()
            ->assertJsonPath('data.lab_costs', 350)
            ->assertJsonPath('data.net_profit', 950);
    }

    public function test_lab_work_service_requires_lab_case_supplier_and_link_before_invoice_or_completion(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $patient = Patient::query()->create([
            'file_number' => 'P-LAB-GUARD-001',
            'full_name' => 'Lab Guard Patient',
            'phone' => '+966500001711',
        ]);
        $doctor = Doctor::query()->create([
            'name' => 'Lab Guard Doctor',
            'status' => 'active',
        ]);
        $service = ServiceCatalogItem::query()->create([
            'code' => 'LAB-GUARD-CROWN',
            'name' => 'Guarded lab crown',
            'category' => 'prosthodontics',
            'default_unit_price' => 600,
            'currency' => 'SAR',
            'price_editable' => true,
            'requires_lab_work' => true,
        ]);

        $visit = $this->postJson('/api/visits', [
            'patient_uuid' => $patient->uuid,
            'doctor_id' => $doctor->id,
            'visit_date' => '2026-05-24T10:00:00+03:00',
            'teeth' => [[
                'tooth_number' => '14',
                'surface' => 'occlusal',
                'service_id' => $service->id,
                'is_emergency_override' => true,
                'emergency_override_reason' => 'Emergency crown preparation before approved plan.',
            ]],
        ])
            ->assertCreated()
            ->assertJsonPath('data.teeth.0.service_requires_lab_work', true)
            ->json('data');

        $this->postJson('/api/invoices', [
            'patient_uuid' => $patient->uuid,
            'visit_uuid' => $visit['uuid'],
            'items' => [[
                'service_id' => $service->id,
                'visit_uuid' => $visit['uuid'],
                'tooth_number' => '14',
                'surface' => 'occlusal',
                'description' => 'Guarded lab crown 14',
                'quantity' => 1,
                'unit_price' => 600,
            ]],
        ])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['items.*.clinical_lab_case_id']);

        $this->postJson("/api/visits/{$visit['uuid']}/complete", [
            'sync_version' => $visit['sync_version'],
        ])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['teeth.*.clinical_lab_case_id']);

        $this->postJson("/api/patients/{$patient->uuid}/clinical-lab-cases", [
            'visit_uuid' => $visit['uuid'],
            'doctor_id' => $doctor->id,
            'service_id' => $service->id,
            'tooth_number' => '14',
            'work_type' => 'Guarded crown',
            'status' => 'sent',
        ])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['lab_supplier_id']);

        $supplier = Supplier::query()->create([
            'name' => 'Guarded Dental Lab',
            'status' => 'active',
        ]);

        $labCase = $this->postJson("/api/patients/{$patient->uuid}/clinical-lab-cases", [
            'visit_uuid' => $visit['uuid'],
            'doctor_id' => $doctor->id,
            'service_id' => $service->id,
            'lab_supplier_id' => $supplier->id,
            'tooth_number' => '14',
            'tooth_numbers' => ['14'],
            'surface' => 'occlusal',
            'work_type' => 'Guarded crown',
            'status' => 'sent',
        ])
            ->assertCreated()
            ->assertJsonPath('data.lab_supplier_id', $supplier->id)
            ->json('data');

        $this->postJson("/api/visits/{$visit['uuid']}/complete", [
            'sync_version' => $visit['sync_version'],
        ])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['teeth.*.clinical_lab_case_id']);

        $this->putJson("/api/clinical-lab-cases/{$labCase['uuid']}", [
            'received_at' => '2026-05-25T12:00:00+03:00',
            'status' => 'received',
        ])
            ->assertOk()
            ->assertJsonPath('data.status', 'received');

        $completed = $this->postJson("/api/visits/{$visit['uuid']}/complete", [
            'sync_version' => $visit['sync_version'],
        ])
            ->assertOk()
            ->assertJsonPath('data.status', 'completed')
            ->assertJsonPath('data.teeth.0.clinical_lab_case_id', $labCase['id'])
            ->json('data');

        $invoice = $this->postJson('/api/invoices', [
            'patient_uuid' => $patient->uuid,
            'visit_uuid' => $completed['uuid'],
            'items' => [[
                'service_id' => $service->id,
                'visit_uuid' => $completed['uuid'],
                'clinical_lab_case_id' => $labCase['id'],
                'tooth_number' => '14',
                'surface' => 'occlusal',
                'description' => 'Guarded lab crown 14',
                'quantity' => 1,
                'unit_price' => 600,
            ]],
        ])
            ->assertCreated()
            ->assertJsonPath('data.items.0.clinical_lab_case_id', $labCase['id'])
            ->assertJsonPath('data.items.0.has_lab_work', true)
            ->assertJsonMissing(['actual_lab_cost' => 0])
            ->json('data');

        $this->assertDatabaseHas('invoice_items', [
            'invoice_id' => $invoice['id'],
            'clinical_lab_case_id' => $labCase['id'],
        ]);
        $this->assertDatabaseHas('visit_teeth', [
            'visit_id' => $completed['id'],
            'clinical_lab_case_id' => $labCase['id'],
        ]);
    }

    public function test_clinical_prescription_can_link_to_visit_by_uuid(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $patient = Patient::query()->create([
            'file_number' => 'P-RX-UUID-001',
            'full_name' => 'Prescription Link Patient',
            'phone' => '+966500001702',
        ]);
        $visit = Visit::query()->create([
            'patient_id' => $patient->id,
            'doctor_id' => 1,
            'visit_date' => now(),
            'status' => 'open',
        ]);

        $response = $this->postJson("/api/patients/{$patient->uuid}/clinical-prescriptions", [
            'tooth_number' => '36',
            'visit_uuid' => $visit->uuid,
            'doctor_id' => 1,
            'diagnosis' => 'Post-operative pain',
            'items' => [
                [
                    'medication_name' => 'Ibuprofen',
                    'dosage' => '400mg',
                    'frequency' => 'TID',
                    'duration' => '3 days',
                ],
            ],
        ]);

        $response
            ->assertCreated()
            ->assertJsonPath('data.patient_uuid', $patient->uuid)
            ->assertJsonPath('data.visit_uuid', $visit->uuid)
            ->assertJsonPath('data.items.0.medication_name', 'Ibuprofen');

        $prescription = ClinicalPrescription::query()->where('diagnosis', 'Post-operative pain')->firstOrFail();
        $this->assertSame($visit->id, $prescription->visit_id);
    }

    public function test_clinical_visit_uuid_link_rejects_visit_for_different_patient(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $patient = Patient::query()->create([
            'file_number' => 'P-MISMATCH-001',
            'full_name' => 'Mismatch Patient',
            'phone' => '+966500001703',
        ]);
        $otherPatient = Patient::query()->create([
            'file_number' => 'P-MISMATCH-002',
            'full_name' => 'Other Mismatch Patient',
            'phone' => '+966500001704',
        ]);
        $otherVisit = Visit::query()->create([
            'patient_id' => $otherPatient->id,
            'doctor_id' => 1,
            'visit_date' => now(),
            'status' => 'open',
        ]);

        $this->postJson("/api/patients/{$patient->uuid}/clinical-lab-cases", [
            'visit_uuid' => $otherVisit->uuid,
            'work_type' => 'Bridge',
        ])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['visit_uuid']);

        $this->assertDatabaseMissing('clinical_lab_cases', [
            'patient_id' => $patient->id,
            'visit_id' => $otherVisit->id,
            'work_type' => 'Bridge',
        ]);
    }

    public function test_history_permission_controls_tooth_timeline(): void
    {
        $this->seed();

        $role = Role::query()->create(['name' => 'Chart No History']);
        $permission = Permission::query()
            ->where('key', PermissionKey::DENTAL_CHART_VIEW)
            ->firstOrFail();
        $role->permissions()->sync([$permission->id]);

        $user = User::factory()->create(['role_id' => $role->id]);
        $patient = Patient::query()->create([
            'file_number' => 'P-CHART-003',
            'full_name' => 'No History Patient',
            'phone' => '+966500001003',
        ]);
        DentalChartItem::query()->create([
            'patient_id' => $patient->id,
            'tooth_number' => '21',
            'dentition_type' => 'permanent',
            'condition_code' => 'healthy',
            'status' => 'current',
            'severity' => 'low',
            'color' => '#22c55e',
        ]);

        Sanctum::actingAs($user);

        $this->getJson("/api/patients/{$patient->uuid}/dental-chart")
            ->assertOk()
            ->assertJsonPath('data.items.0.tooth_number', '21');

        $this->getJson("/api/patients/{$patient->uuid}/teeth/21/timeline")
            ->assertForbidden();
    }
}
