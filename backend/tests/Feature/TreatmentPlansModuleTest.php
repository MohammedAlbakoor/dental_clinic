<?php

namespace Tests\Feature;

use App\Models\DentalChartItem;
use App\Models\Invoice;
use App\Models\Patient;
use App\Models\ServiceCatalogItem;
use App\Models\User;
use App\Models\Visit;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class TreatmentPlansModuleTest extends TestCase
{
    use RefreshDatabase;

    public function test_admin_can_manage_treatment_plan_workflow_links_finance_and_pdf(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $patient = Patient::query()->create([
            'uuid' => '00000000-0000-4000-8000-000000000501',
            'file_number' => 'TP-001',
            'full_name' => 'Treatment Patient',
            'phone' => '+966500000501',
            'status' => 'active',
            'sync_version' => 1,
        ]);
        $chartItem = DentalChartItem::query()->create([
            'uuid' => '00000000-0000-4000-8000-000000000502',
            'patient_id' => $patient->id,
            'tooth_number' => '16',
            'dentition_type' => 'permanent',
            'surface' => 'occlusal',
            'condition_code' => 'caries',
            'status' => 'current',
            'severity' => 'medium',
            'color' => '#f97316',
            'sync_version' => 1,
        ]);
        $visit = Visit::query()->create([
            'uuid' => '00000000-0000-4000-8000-000000000503',
            'patient_id' => $patient->id,
            'doctor_id' => 7,
            'visit_date' => now(),
            'status' => 'completed',
            'sync_version' => 1,
        ]);
        $rootCanal = ServiceCatalogItem::query()->create([
            'code' => 'ROOT-CANAL-TP',
            'name' => 'Root canal catalog service',
            'default_unit_price' => 900,
            'is_active' => true,
        ]);
        $crown = ServiceCatalogItem::query()->create([
            'code' => 'CROWN-TP',
            'name' => 'Crown catalog service',
            'default_unit_price' => 1200,
            'is_active' => true,
        ]);

        $response = $this->postJson('/api/treatment-plans', [
            'patient_uuid' => $patient->uuid,
            'doctor_id' => 7,
            'branch_id' => 1,
            'title' => 'Root canal and crown',
            'diagnosis' => 'Deep caries on upper molar',
            'summary' => 'Endodontic treatment followed by crown.',
            'priority' => 'high',
            'stages' => [
                ['name' => 'Endodontics', 'sequence' => 1],
                ['name' => 'Restoration', 'sequence' => 2],
            ],
            'items' => [[
                'stage_sequence' => 1,
                'dental_chart_item_uuid' => $chartItem->uuid,
                'service_id' => $rootCanal->id,
                'tooth_number' => '16',
                'surface' => 'occlusal',
                'description' => 'Root canal therapy',
                'quantity' => 1,
            ], [
                'stage_sequence' => 2,
                'service_id' => $crown->id,
                'tooth_number' => '16',
                'description' => 'Ceramic crown',
                'quantity' => 1,
            ]],
        ]);

        $response
            ->assertCreated()
            ->assertJsonPath('data.title', 'Root canal and crown')
            ->assertJsonPath('data.estimated_total', 2100)
            ->assertJsonPath('data.items.0.service_id', $rootCanal->id)
            ->assertJsonPath('data.items.0.service_code', 'ROOT-CANAL-TP')
            ->assertJsonPath('data.items.0.treatment_code', 'ROOT-CANAL-TP')
            ->assertJsonPath('data.items.0.dental_chart_item_uuid', $chartItem->uuid)
            ->assertJsonPath('data.items.0.dental_chart_condition_code', 'caries')
            ->assertJsonPath('data.items.0.unit_price', 900)
            ->assertJsonPath('data.progress_percent', 0);

        $this->assertDatabaseHas('dental_chart_items', [
            'id' => $chartItem->id,
            'status' => 'planned',
        ]);

        $planUuid = $response->json('data.uuid');
        $itemUuid = $response->json('data.items.0.uuid');

        $this->postJson("/api/treatment-plans/{$planUuid}/submit")
            ->assertOk()
            ->assertJsonPath('data.approval_status', 'pending');

        $this->postJson("/api/treatment-plans/{$planUuid}/approve", ['note' => 'Approved clinically.'])
            ->assertOk()
            ->assertJsonPath('data.status', 'approved');

        $this->postJson("/api/treatment-plans/{$planUuid}/patient-accept")
            ->assertOk()
            ->assertJsonPath('data.approval_status', 'patient_approved')
            ->assertJsonPath('data.status', 'in_progress');

        $this->postJson("/api/treatment-plans/{$planUuid}/items/{$itemUuid}/complete", [
            'visit_uuid' => $visit->uuid,
        ])
            ->assertOk()
            ->assertJsonPath('data.progress_percent', 50)
            ->assertJsonPath('data.items.0.visit_uuid', $visit->uuid);

        $this->assertDatabaseHas('visit_teeth', [
            'visit_id' => $visit->id,
            'service_id' => $rootCanal->id,
            'treatment_code' => 'ROOT-CANAL-TP',
            'proposed_unit_price' => 900,
        ]);

        $this->postJson("/api/treatment-plans/{$planUuid}/invoice")
            ->assertCreated()
            ->assertJsonPath('data.total', 900)
            ->assertJsonPath('data.items.0.service_id', $rootCanal->id)
            ->assertJsonPath('data.items.0.visit_uuid', $visit->uuid);

        $this->assertDatabaseMissing('invoice_items', [
            'service_id' => $crown->id,
        ]);

        $this->getJson("/api/treatment-plans/{$planUuid}/pdf")
            ->assertOk()
            ->assertJsonPath('data.mime_type', 'application/pdf')
            ->assertJsonPath('data.filename', $response->json('data.plan_number').'.pdf');

        $timeline = $this->getJson("/api/patients/{$patient->uuid}/timeline")
            ->assertOk()
            ->json('data');

        $this->assertTrue(collect($timeline)->contains(fn (array $event): bool => str_starts_with($event['event'], 'treatment_plans.')));
        $this->assertDatabaseHas('audit_logs', ['event' => 'treatment_plans.invoice_created']);
    }

    public function test_treatment_plan_invoice_rejects_planned_only_items(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $patient = Patient::query()->create([
            'file_number' => 'TP-BILLING-001',
            'full_name' => 'Planned Only Patient',
            'phone' => '+966500000531',
        ]);
        $service = ServiceCatalogItem::query()->create([
            'code' => 'PLANNED-ONLY',
            'name' => 'Planned only service',
            'default_unit_price' => 500,
            'is_active' => true,
        ]);

        $plan = $this->postJson('/api/treatment-plans', [
            'patient_uuid' => $patient->uuid,
            'title' => 'Planned only plan',
            'items' => [[
                'service_id' => $service->id,
                'description' => 'Not performed yet',
                'quantity' => 1,
                'unit_price' => 500,
            ]],
        ])
            ->assertCreated()
            ->json('data');

        $invoiceCount = Invoice::query()->count();

        $this->postJson("/api/treatment-plans/{$plan['uuid']}/invoice")
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['items']);

        $this->assertSame($invoiceCount, Invoice::query()->count());
    }

    public function test_treatment_plan_invoice_requires_completed_visit_link(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $patient = Patient::query()->create([
            'file_number' => 'TP-BILLING-002',
            'full_name' => 'Draft Visit Patient',
            'phone' => '+966500000532',
        ]);
        $visit = Visit::query()->create([
            'patient_id' => $patient->id,
            'doctor_id' => 7,
            'visit_date' => now(),
            'status' => 'draft',
            'sync_version' => 1,
        ]);
        $service = ServiceCatalogItem::query()->create([
            'code' => 'DRAFT-VISIT',
            'name' => 'Draft visit service',
            'default_unit_price' => 650,
            'is_active' => true,
        ]);

        $plan = $this->postJson('/api/treatment-plans', [
            'patient_uuid' => $patient->uuid,
            'title' => 'Draft visit plan',
            'items' => [[
                'service_id' => $service->id,
                'description' => 'Linked to an unfinished visit',
                'quantity' => 1,
                'unit_price' => 650,
            ]],
        ])
            ->assertCreated()
            ->json('data');
        $itemUuid = $plan['items'][0]['uuid'];

        $this->postJson("/api/treatment-plans/{$plan['uuid']}/items/{$itemUuid}/complete", [
            'visit_uuid' => $visit->uuid,
        ])->assertOk();

        $invoiceCount = Invoice::query()->count();

        $this->postJson("/api/treatment-plans/{$plan['uuid']}/invoice")
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['items']);

        $this->assertSame($invoiceCount, Invoice::query()->count());
    }

    public function test_treatment_plan_cannot_use_inactive_service_for_new_items(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $patient = Patient::query()->create([
            'file_number' => 'TP-INACTIVE-001',
            'full_name' => 'Inactive Service Patient',
            'phone' => '+966500000511',
        ]);
        $service = ServiceCatalogItem::query()->create([
            'code' => 'LEGACY-SVC',
            'name' => 'Legacy service',
            'default_unit_price' => 200,
            'is_active' => false,
        ]);

        $this->postJson('/api/treatment-plans', [
            'patient_uuid' => $patient->uuid,
            'title' => 'Inactive service plan',
            'items' => [[
                'service_id' => $service->id,
                'description' => 'Legacy service',
                'quantity' => 1,
                'unit_price' => 200,
            ]],
        ])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['items.0.service_id']);
    }

    public function test_treatment_plan_rejects_diagnosis_from_another_patient(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $patient = Patient::query()->create([
            'file_number' => 'TP-SCOPE-001',
            'full_name' => 'Scoped Plan Patient',
            'phone' => '+966500000521',
        ]);
        $otherPatient = Patient::query()->create([
            'file_number' => 'TP-SCOPE-002',
            'full_name' => 'Other Diagnosis Patient',
            'phone' => '+966500000522',
        ]);
        $otherDiagnosis = DentalChartItem::query()->create([
            'patient_id' => $otherPatient->id,
            'tooth_number' => '11',
            'dentition_type' => 'permanent',
            'surface' => 'mesial',
            'condition_code' => 'caries',
            'status' => 'current',
            'severity' => 'medium',
            'color' => '#f97316',
            'sync_version' => 1,
        ]);

        $response = $this->postJson('/api/treatment-plans', [
            'patient_uuid' => $patient->uuid,
            'title' => 'Invalid diagnosis link',
            'items' => [[
                'dental_chart_item_uuid' => $otherDiagnosis->uuid,
                'description' => 'Should be rejected',
                'quantity' => 1,
                'unit_price' => 0,
            ]],
        ]);

        $response->assertUnprocessable();
        $this->assertArrayHasKey('items.*.dental_chart_item_id', $response->json('errors'));
    }
}
