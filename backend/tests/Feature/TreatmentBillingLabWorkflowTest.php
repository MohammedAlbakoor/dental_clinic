<?php

namespace Tests\Feature;

use App\Models\Branch;
use App\Models\ClinicalLabCase;
use App\Models\Doctor;
use App\Models\InvoiceItem;
use App\Models\Patient;
use App\Models\Permission;
use App\Models\Role;
use App\Models\ServiceCatalogItem;
use App\Models\Supplier;
use App\Models\User;
use App\Support\Permissions\PermissionKey;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class TreatmentBillingLabWorkflowTest extends TestCase
{
    use RefreshDatabase;

    public function test_complete_service_visit_invoice_lab_and_profitability_workflow(): void
    {
        $this->seed();
        $admin = User::query()->where('email', 'admin@example.com')->firstOrFail();
        Sanctum::actingAs($admin);

        $branch = Branch::query()->firstOrFail();
        $doctor = Doctor::query()->create([
            'name' => 'Workflow Doctor',
            'status' => 'active',
        ]);
        $patient = Patient::query()->create([
            'file_number' => 'FLOW-P-001',
            'full_name' => 'Workflow Patient',
            'phone' => '+966500008801',
            'branch_id' => $branch->id,
        ]);
        $lab = Supplier::query()->create([
            'name' => 'Workflow Dental Lab',
            'status' => 'active',
        ]);

        $service = $this->postJson('/api/services', [
            'code' => 'FLOW-ZIRC-CROWN',
            'name' => 'Zircon crown workflow',
            'category' => 'prosthodontics',
            'default_unit_price' => 650,
            'currency' => 'SAR',
            'requires_lab_work' => true,
            'price_editable' => true,
            'is_active' => true,
        ])
            ->assertCreated()
            ->assertJsonPath('data.default_unit_price', 650)
            ->assertJsonPath('data.requires_lab_work', true)
            ->json('data');

        $visit = $this->postJson('/api/visits', [
            'patient_uuid' => $patient->uuid,
            'doctor_id' => $doctor->id,
            'branch_id' => $branch->id,
            'visit_date' => '2026-05-22T10:00:00+03:00',
            'chief_complaint' => 'Broken upper premolar crown',
            'diagnosis' => 'Fractured crown on tooth 14',
            'treatment_done' => 'Prepared tooth for zircon crown',
            'teeth' => [[
                'tooth_number' => '14',
                'surface' => 'occlusal',
                'condition_before' => 'fracture',
                'condition_after' => 'crown',
                'service_id' => $service['id'],
                'is_emergency_override' => true,
                'emergency_override_reason' => 'Emergency crown preparation before approved plan.',
                'notes' => 'Shade A2 and final impression taken.',
            ]],
        ])
            ->assertCreated()
            ->assertJsonPath('data.teeth.0.service_id', $service['id'])
            ->assertJsonPath('data.teeth.0.service_name', 'Zircon crown workflow')
            ->assertJsonPath('data.teeth.0.service_requires_lab_work', true)
            ->assertJsonPath('data.teeth.0.proposed_unit_price', 650)
            ->json('data');

        $pricePolicyLabCase = $this->postJson("/api/patients/{$patient->uuid}/clinical-lab-cases", [
            'visit_uuid' => $visit['uuid'],
            'doctor_id' => $doctor->id,
            'service_id' => $service['id'],
            'lab_supplier_id' => $lab->id,
            'tooth_number' => '14',
            'tooth_numbers' => ['14'],
            'work_type' => 'Zircon crown',
            'lab_name' => 'Workflow Dental Lab',
            'status' => 'sent',
        ])
            ->assertCreated()
            ->json('data');

        $limitedBiller = $this->userWithPermissions([
            PermissionKey::FINANCE_INVOICES_CREATE,
            PermissionKey::FINANCE_VIEW,
        ]);
        Sanctum::actingAs($limitedBiller);

        $this->postJson('/api/invoices', [
            'patient_uuid' => $patient->uuid,
            'visit_uuid' => $visit['uuid'],
            'invoice_date' => '2026-05-22T11:00:00+03:00',
            'items' => [[
                'service_id' => $service['id'],
                'visit_uuid' => $visit['uuid'],
                'clinical_lab_case_id' => $pricePolicyLabCase['id'],
                'tooth_number' => '14',
                'surface' => 'occlusal',
                'description' => 'Zircon crown workflow tooth 14',
                'quantity' => 1,
                'unit_price' => 700,
            ]],
        ])
            ->assertStatus(422)
            ->assertJsonValidationErrors(['items.*.unit_price']);

        Sanctum::actingAs($admin);

        $labCase = $this->postJson("/api/patients/{$patient->uuid}/clinical-lab-cases", [
            'visit_uuid' => $visit['uuid'],
            'doctor_id' => $doctor->id,
            'service_id' => $service['id'],
            'lab_supplier_id' => $lab->id,
            'lab_supplier_invoice_number' => 'FLOW-LAB-001',
            'expected_lab_cost' => 240,
            'actual_lab_cost' => 250,
            'tooth_number' => '14',
            'tooth_numbers' => ['14'],
            'work_type' => 'Zircon crown',
            'lab_name' => 'Workflow Dental Lab',
            'shade' => 'A2',
            'measurements' => 'Digital scan and bite registration.',
            'sent_at' => '2026-05-22T12:00:00+03:00',
            'due_at' => '2026-05-26T12:00:00+03:00',
            'status' => 'sent',
            'doctor_notes' => 'Verify proximal contacts.',
            'lab_notes' => 'Use multilayer zirconia.',
        ])
            ->assertCreated()
            ->assertJsonPath('data.service_id', $service['id'])
            ->assertJsonPath('data.lab_supplier_id', $lab->id)
            ->assertJsonPath('data.expected_lab_cost', 240)
            ->assertJsonPath('data.actual_lab_cost', 250)
            ->assertJsonPath('data.lab_supplier_invoice_number', 'FLOW-LAB-001')
            ->json('data');

        $invoice = $this->postJson('/api/invoices', [
            'patient_uuid' => $patient->uuid,
            'visit_uuid' => $visit['uuid'],
            'invoice_date' => '2026-05-22T13:00:00+03:00',
            'items' => [[
                'service_id' => $service['id'],
                'visit_uuid' => $visit['uuid'],
                'clinical_lab_case_id' => $labCase['id'],
                'tooth_number' => '14',
                'surface' => 'occlusal',
                'description' => 'Zircon crown workflow tooth 14',
                'quantity' => 1,
                'unit_price' => 700,
                'price_override_reason' => 'Manager approved premium material.',
            ]],
        ])
            ->assertCreated()
            ->assertJsonPath('data.visit_uuid', $visit['uuid'])
            ->assertJsonPath('data.items.0.service_id', $service['id'])
            ->assertJsonPath('data.items.0.service_name', 'Zircon crown workflow')
            ->assertJsonPath('data.items.0.catalog_unit_price', 650)
            ->assertJsonPath('data.items.0.unit_price', 700)
            ->assertJsonPath('data.items.0.quantity', 1)
            ->assertJsonPath('data.items.0.clinical_lab_case_id', $labCase['id'])
            ->assertJsonPath('data.items.0.has_lab_work', true)
            ->assertJsonPath('data.total', 700)
            ->json('data');

        $this->assertDatabaseHas('invoice_items', [
            'invoice_id' => $invoice['id'],
            'service_id' => $service['id'],
            'clinical_lab_case_id' => $labCase['id'],
            'tooth_number' => '14',
            'catalog_unit_price' => 650,
            'unit_price' => 700,
        ]);
        $this->assertDatabaseHas('clinical_lab_cases', [
            'id' => $labCase['id'],
            'actual_lab_cost' => 250,
            'lab_supplier_id' => $lab->id,
        ]);

        $this->getJson('/api/reports/profitability?branch_id='.$branch->id)
            ->assertOk()
            ->assertJsonPath('data.service_profitability.summary.gross_sales', 700)
            ->assertJsonPath('data.service_profitability.summary.discounts', 0)
            ->assertJsonPath('data.service_profitability.summary.net_sales', 700)
            ->assertJsonPath('data.service_profitability.summary.lab_cost', 250)
            ->assertJsonPath('data.service_profitability.summary.net_profit', 450)
            ->assertJsonPath('data.doctor_profitability.rows.0.doctor_id', $doctor->id)
            ->assertJsonPath('data.lab_supplier_profitability.rows.0.supplier_id', $lab->id)
            ->assertJsonPath('data.manual_price_overrides.count', 1)
            ->assertJsonFragment(['service_name' => 'Zircon crown workflow']);

        $this->assertSame(1, ClinicalLabCase::query()->whereKey($labCase['id'])->count());
        $this->assertSame(1, InvoiceItem::query()->where('clinical_lab_case_id', $labCase['id'])->count());
        $this->assertSame($service['id'], ServiceCatalogItem::query()->where('code', 'FLOW-ZIRC-CROWN')->value('id'));
    }

    private function userWithPermissions(array $permissionKeys): User
    {
        $role = Role::query()->create([
            'name' => 'Workflow Limited Biller',
            'branch_scope_mode' => Role::SCOPE_UNRESTRICTED,
        ]);
        $role->permissions()->sync(
            Permission::query()->whereIn('key', $permissionKeys)->pluck('id')->all(),
        );

        return User::factory()->create(['role_id' => $role->id]);
    }
}
