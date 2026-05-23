<?php

namespace Tests\Feature;

use App\Models\AuditLog;
use App\Models\Branch;
use App\Models\ClinicalLabCase;
use App\Models\Doctor;
use App\Models\Patient;
use App\Models\Permission;
use App\Models\Role;
use App\Models\ServiceCatalogItem;
use App\Models\Supplier;
use App\Models\User;
use App\Models\Visit;
use App\Support\Permissions\PermissionKey;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class LabFinancialSecurityTest extends TestCase
{
    use RefreshDatabase;

    public function test_lab_costs_and_profit_are_hidden_without_financial_permissions(): void
    {
        $this->seed();
        $admin = User::query()->where('email', 'admin@example.com')->firstOrFail();
        Sanctum::actingAs($admin);

        [$patient, $labCase] = $this->createLabCaseFixture();

        Sanctum::actingAs($this->userWithPermissions([
            PermissionKey::DENTAL_CHART_VIEW,
        ]));

        $response = $this->getJson("/api/patients/{$patient->uuid}/clinical-lab-cases")
            ->assertOk();

        $row = $response->json('data.0');
        $this->assertSame($labCase->uuid, $row['uuid']);
        $this->assertSame('A2', $row['shade']);
        $this->assertArrayNotHasKey('expected_lab_cost', $row);
        $this->assertArrayNotHasKey('actual_lab_cost', $row);
        $this->assertArrayNotHasKey('lab_supplier_invoice_number', $row);
        $this->assertArrayNotHasKey('lab_purchase_id', $row);
        $this->assertArrayNotHasKey('patient_sale_amount', $row);
        $this->assertArrayNotHasKey('lab_profit_margin', $row);

        $this->getJson('/api/reports/profitability')->assertForbidden();
    }

    public function test_lab_financial_fields_are_visible_with_financial_permission(): void
    {
        $this->seed();
        $admin = User::query()->where('email', 'admin@example.com')->firstOrFail();
        Sanctum::actingAs($admin);

        [$patient] = $this->createLabCaseFixture();

        Sanctum::actingAs($this->userWithPermissions([
            PermissionKey::DENTAL_CHART_VIEW,
            PermissionKey::FINANCE_PROFIT_VIEW,
        ]));

        $this->getJson("/api/patients/{$patient->uuid}/clinical-lab-cases")
            ->assertOk()
            ->assertJsonPath('data.0.expected_lab_cost', 250)
            ->assertJsonPath('data.0.actual_lab_cost', 300)
            ->assertJsonPath('data.0.lab_supplier_invoice_number', 'SEC-LAB-001')
            ->assertJsonPath('data.0.lab_profit_margin', -300);
    }

    public function test_branch_scoped_lab_case_endpoints_do_not_expose_other_branch_cases(): void
    {
        $this->seed();
        $admin = User::query()->where('email', 'admin@example.com')->firstOrFail();
        Sanctum::actingAs($admin);

        [$visiblePatient, $visibleLabCase] = $this->createLabCaseFixture(fileNumber: 'SEC-P-003', branchCode: 'SEC-BRANCH-A');
        [$hiddenPatient] = $this->createLabCaseFixture(fileNumber: 'SEC-P-004', branchCode: 'SEC-BRANCH-B');

        $scopedUser = $this->userWithPermissions([
            PermissionKey::DENTAL_CHART_VIEW,
            PermissionKey::FINANCE_PROFIT_VIEW,
        ], branchIds: [$visiblePatient->branch_id]);
        Sanctum::actingAs($scopedUser);

        $this->getJson('/api/clinical-lab-cases')
            ->assertOk()
            ->assertJsonPath('data.0.uuid', $visibleLabCase->uuid)
            ->assertJsonMissing(['patient_uuid' => $hiddenPatient->uuid]);

        $this->getJson("/api/patients/{$hiddenPatient->uuid}/clinical-lab-cases")
            ->assertNotFound();
    }

    public function test_lab_cost_updates_are_audited_with_before_and_after_values(): void
    {
        $this->seed();
        $admin = User::query()->where('email', 'admin@example.com')->firstOrFail();
        Sanctum::actingAs($admin);

        [, $labCase] = $this->createLabCaseFixture();

        $this->putJson("/api/clinical-lab-cases/{$labCase->uuid}", [
            'work_type' => 'Security Crown Updated',
            'actual_lab_cost' => 325,
            'expected_lab_cost' => 275,
            'lab_supplier_invoice_number' => 'SEC-LAB-002',
        ])
            ->assertOk()
            ->assertJsonPath('data.actual_lab_cost', 325)
            ->assertJsonPath('data.expected_lab_cost', 275);

        $audit = AuditLog::query()
            ->where('event', 'dental_chart.lab_case_updated')
            ->latest('id')
            ->firstOrFail();

        $this->assertSame(300.0, (float) $audit->properties['before_financial']['actual_lab_cost']);
        $this->assertSame(325.0, (float) $audit->properties['after_financial']['actual_lab_cost']);
        $this->assertSame('SEC-LAB-001', $audit->properties['before_financial']['lab_supplier_invoice_number']);
        $this->assertSame('SEC-LAB-002', $audit->properties['after_financial']['lab_supplier_invoice_number']);
    }

    private function createLabCaseFixture(string $fileNumber = 'SEC-P-001', string $branchCode = 'SEC-BRANCH'): array
    {
        $branch = Branch::query()->firstOrCreate(
            ['code' => $branchCode],
            ['name' => $branchCode, 'status' => 'active'],
        );
        $doctor = Doctor::query()->create([
            'name' => 'Security Doctor '.$fileNumber,
            'status' => 'active',
        ]);
        $patient = Patient::query()->create([
            'file_number' => $fileNumber,
            'full_name' => 'Security Patient '.$fileNumber,
            'phone' => '+9665'.substr(preg_replace('/\D/', '', $fileNumber), -8),
            'branch_id' => $branch->id,
        ]);
        $visit = Visit::query()->create([
            'patient_id' => $patient->id,
            'doctor_id' => $doctor->id,
            'branch_id' => $branch->id,
            'visit_date' => now(),
            'status' => 'completed',
            'sync_version' => 1,
        ]);
        $service = ServiceCatalogItem::query()->create([
            'code' => 'SEC-CROWN-'.$fileNumber,
            'name' => 'Security Crown '.$fileNumber,
            'default_unit_price' => 700,
            'requires_lab_work' => true,
        ]);
        $supplier = Supplier::query()->create([
            'name' => 'Security Lab '.$fileNumber,
            'status' => 'active',
        ]);

        $labCase = ClinicalLabCase::query()->create([
            'patient_id' => $patient->id,
            'doctor_id' => $doctor->id,
            'visit_id' => $visit->id,
            'service_id' => $service->id,
            'lab_supplier_id' => $supplier->id,
            'tooth_number' => '14',
            'work_type' => 'Security Crown',
            'shade' => 'A2',
            'expected_lab_cost' => 250,
            'actual_lab_cost' => 300,
            'lab_supplier_invoice_number' => 'SEC-LAB-001',
            'status' => 'sent',
            'sync_version' => 1,
        ]);

        return [$patient, $labCase];
    }

    private function userWithPermissions(array $permissionKeys, ?array $branchIds = null): User
    {
        $role = Role::query()->create([
            'name' => 'Security role '.str()->random(8),
            'branch_scope_mode' => $branchIds === null ? Role::SCOPE_UNRESTRICTED : Role::SCOPE_SCOPED,
        ]);
        $role->permissions()->sync(
            Permission::query()->whereIn('key', $permissionKeys)->pluck('id')->all(),
        );
        $user = User::factory()->create(['role_id' => $role->id]);
        if ($branchIds !== null) {
            $user->branches()->sync($branchIds);
        }

        return $user;
    }
}
