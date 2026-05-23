<?php

namespace Tests\Feature;

use App\Models\Appointment;
use App\Models\Branch;
use App\Models\ClinicalLabCase;
use App\Models\Doctor;
use App\Models\Expense;
use App\Models\ExpenseCategory;
use App\Models\InventoryCategory;
use App\Models\InventoryItem;
use App\Models\Invoice;
use App\Models\Patient;
use App\Models\Payment;
use App\Models\Permission;
use App\Models\ReportExport;
use App\Models\Role;
use App\Models\ScheduledReport;
use App\Models\ServiceCatalogItem;
use App\Models\Supplier;
use App\Models\User;
use App\Models\Visit;
use App\Support\Permissions\PermissionKey;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Storage;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class EnterpriseReportsModuleTest extends TestCase
{
    use RefreshDatabase;

    public function test_enterprise_reporting_engine_returns_kpis_charts_and_filtered_analytics(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $doctor = Doctor::query()->create(['name' => 'Report Doctor']);
        $patient = Patient::query()->create([
            'file_number' => 'ER-001',
            'full_name' => 'Enterprise Reports Patient',
            'phone' => '+966500008001',
            'branch_id' => 2,
        ]);
        Appointment::query()->create([
            'patient_id' => $patient->id,
            'doctor_id' => $doctor->id,
            'branch_id' => 2,
            'title' => 'Analytics appointment',
            'start_at' => now(),
            'end_at' => now()->addHour(),
            'status' => 'completed',
            'confirmation_status' => 'confirmed',
        ]);
        $invoice = Invoice::query()->create([
            'patient_id' => $patient->id,
            'doctor_id' => $doctor->id,
            'branch_id' => 2,
            'invoice_number' => 'INV-ER-001',
            'invoice_date' => now(),
            'subtotal' => 1000,
            'total' => 1000,
            'paid_amount' => 800,
            'remaining_amount' => 200,
            'status' => 'partially_paid',
        ]);
        Payment::query()->create([
            'patient_id' => $patient->id,
            'invoice_id' => $invoice->id,
            'branch_id' => 2,
            'amount' => 800,
            'payment_method' => 'cash',
            'payment_date' => now(),
        ]);
        Expense::query()->create([
            'expense_category_id' => ExpenseCategory::query()->firstOrFail()->id,
            'branch_id' => 2,
            'amount' => 150,
            'expense_date' => now(),
            'payment_method' => 'cash',
            'description' => 'Analytics expense',
        ]);
        $category = InventoryCategory::query()->create([
            'code' => 'analytics-materials',
            'name' => 'Analytics Materials',
        ]);
        InventoryItem::query()->create([
            'branch_id' => 2,
            'category_id' => $category->id,
            'name' => 'Analytics composite',
            'quantity_on_hand' => 1,
            'minimum_quantity' => 5,
            'purchase_price' => 20,
        ]);
        InventoryItem::query()->create([
            'branch_id' => 2,
            'category_id' => null,
            'name' => 'Uncategorized analytics material',
            'quantity_on_hand' => 4,
            'minimum_quantity' => 1,
            'purchase_price' => 10,
        ]);

        $this->getJson('/api/reports/enterprise?branch_id=2')
            ->assertOk()
            ->assertJsonPath('data.filters.branch_id', 2)
            ->assertJsonPath('data.summary.revenue', 800)
            ->assertJsonPath('data.summary.net_profit', 650)
            ->assertJsonPath('data.summary.collection_rate', 80)
            ->assertJsonPath('data.kpis.0.label', 'Revenue')
            ->assertJsonStructure(['data' => ['charts' => ['revenue_trend', 'appointments_by_status']]]);

        $this->getJson('/api/reports/doctor-analytics?doctor_id='.$doctor->id)
            ->assertOk()
            ->assertJsonPath('data.doctor_rows.0.name', 'Report Doctor')
            ->assertJsonPath('data.doctor_rows.0.revenue', 1000);

        $this->getJson('/api/reports/inventory-analytics?branch_id=2')
            ->assertOk()
            ->assertJsonPath('data.low_stock_count', 1)
            ->assertJsonPath('data.stock_value', 60)
            ->assertJsonFragment(['label' => 'Analytics Materials', 'value' => 1])
            ->assertJsonFragment(['label' => 'Uncategorized', 'value' => 4]);

        $this->getJson('/api/reports/inventory?branch_id=2')
            ->assertOk()
            ->assertJsonPath('data.items_count', 2)
            ->assertJsonFragment(['label' => 'Analytics Materials', 'value' => 1])
            ->assertJsonFragment(['label' => 'Uncategorized', 'value' => 4]);

        $export = $this->postJson('/api/reports/export', [
            'report' => 'inventory_analytics',
            'format' => 'xlsx',
            'filters' => ['branch_id' => 2],
        ])
            ->assertAccepted()
            ->assertJsonPath('data.status', 'queued')
            ->json('data');

        $completed = ReportExport::query()->where('uuid', $export['export_id'])->firstOrFail();
        $this->assertSame('completed', $completed->status);
        $this->assertNull($completed->error_message);
    }

    public function test_profitability_report_links_services_doctors_labs_and_scope(): void
    {
        $this->seed();
        $admin = User::query()->where('email', 'admin@example.com')->firstOrFail();
        Sanctum::actingAs($admin);

        $branch = Branch::query()->firstOrFail();
        $otherBranch = Branch::query()->create([
            'name' => 'Other Profit Branch',
            'code' => 'OTHER-PROFIT',
            'status' => 'active',
        ]);
        $doctor = Doctor::query()->create(['name' => 'Profit Doctor']);
        $otherDoctor = Doctor::query()->create(['name' => 'Other Profit Doctor']);
        $supplier = Supplier::query()->create(['name' => 'Profit Lab', 'status' => 'active']);
        $service = ServiceCatalogItem::query()->create([
            'code' => 'CROWN-PROFIT',
            'name' => 'Crown profitability',
            'default_unit_price' => 450,
            'requires_lab_work' => true,
            'is_active' => true,
        ]);
        ServiceCatalogItem::query()->create([
            'code' => 'NO-PRICE-PROFIT',
            'name' => 'No price profitability',
            'default_unit_price' => 0,
            'is_active' => true,
        ]);

        $patient = Patient::query()->create([
            'file_number' => 'PROFIT-001',
            'full_name' => 'Profit Patient',
            'phone' => '+966500009101',
            'branch_id' => $branch->id,
        ]);
        $visit = Visit::query()->create([
            'patient_id' => $patient->id,
            'doctor_id' => $doctor->id,
            'branch_id' => $branch->id,
            'visit_date' => now(),
            'status' => 'completed',
        ]);
        $labCase = ClinicalLabCase::query()->create([
            'patient_id' => $patient->id,
            'doctor_id' => $doctor->id,
            'visit_id' => $visit->id,
            'service_id' => $service->id,
            'lab_supplier_id' => $supplier->id,
            'lab_name' => 'Profit Lab',
            'work_type' => 'crown',
            'actual_lab_cost' => 120,
            'sent_at' => now(),
            'received_at' => now(),
            'status' => 'received',
        ]);
        $invoice = Invoice::query()->create([
            'patient_id' => $patient->id,
            'visit_id' => $visit->id,
            'doctor_id' => $doctor->id,
            'branch_id' => $branch->id,
            'invoice_number' => 'INV-PROFIT-001',
            'invoice_date' => now(),
            'subtotal' => 500,
            'discount_type' => 'fixed',
            'discount_value' => 20,
            'total' => 430,
            'paid_amount' => 430,
            'remaining_amount' => 0,
            'status' => 'paid',
        ]);
        $invoice->items()->create([
            'service_id' => $service->id,
            'visit_id' => $visit->id,
            'clinical_lab_case_id' => $labCase->id,
            'description' => 'Crown profitability',
            'quantity' => 1,
            'unit_price' => 500,
            'catalog_unit_price' => 450,
            'price_override_reason' => 'Approved premium material',
            'discount_value' => 50,
            'tax_value' => 0,
            'total' => 450,
        ]);

        $otherPatient = Patient::query()->create([
            'file_number' => 'PROFIT-002',
            'full_name' => 'Other Profit Patient',
            'phone' => '+966500009102',
            'branch_id' => $otherBranch->id,
        ]);
        $otherInvoice = Invoice::query()->create([
            'patient_id' => $otherPatient->id,
            'doctor_id' => $otherDoctor->id,
            'branch_id' => $otherBranch->id,
            'invoice_number' => 'INV-PROFIT-002',
            'invoice_date' => now(),
            'subtotal' => 900,
            'total' => 900,
            'paid_amount' => 900,
            'remaining_amount' => 0,
            'status' => 'paid',
        ]);
        $otherInvoice->items()->create([
            'description' => 'Other branch service',
            'quantity' => 1,
            'unit_price' => 900,
            'discount_value' => 0,
            'tax_value' => 0,
            'total' => 900,
        ]);

        $this->getJson('/api/reports/profitability?branch_id='.$branch->id)
            ->assertOk()
            ->assertJsonPath('data.service_profitability.summary.gross_sales', 500)
            ->assertJsonPath('data.service_profitability.summary.discounts', 70)
            ->assertJsonPath('data.service_profitability.summary.net_sales', 430)
            ->assertJsonPath('data.service_profitability.summary.lab_cost', 120)
            ->assertJsonPath('data.service_profitability.summary.net_profit', 310)
            ->assertJsonPath('data.doctor_profitability.rows.0.doctor_id', $doctor->id)
            ->assertJsonPath('data.lab_supplier_profitability.rows.0.supplier_id', $supplier->id)
            ->assertJsonPath('data.manual_price_overrides.count', 1)
            ->assertJsonPath('data.unpaid_lab_cases.count', 1)
            ->assertJsonFragment(['code' => 'NO-PRICE-PROFIT']);

        $role = Role::query()->create([
            'name' => 'Branch Profit Reporter',
            'branch_scope_mode' => Role::SCOPE_SCOPED,
        ]);
        $role->permissions()->sync(Permission::query()
            ->whereIn('key', [PermissionKey::FINANCE_PROFIT_VIEW])
            ->pluck('id')
            ->all());
        $scopedUser = User::factory()->create(['role_id' => $role->id]);
        $scopedUser->branches()->sync([$branch->id]);
        Sanctum::actingAs($scopedUser);

        $this->getJson('/api/reports/profitability')
            ->assertOk()
            ->assertJsonPath('data.service_profitability.summary.gross_sales', 500)
            ->assertJsonMissing(['description' => 'Other branch service']);
    }

    public function test_report_exports_and_scheduled_reports_generate_files_and_notifications(): void
    {
        Storage::fake('local');
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $export = $this->postJson('/api/reports/export', [
            'report' => 'enterprise',
            'format' => 'pdf',
            'filters' => ['group_by' => 'day', 'branch_id' => 2],
        ])
            ->assertAccepted()
            ->assertJsonPath('data.status', 'queued')
            ->assertJsonPath('data.filters.branch_id', 2)
            ->json('data');

        $completed = ReportExport::query()->where('uuid', $export['export_id'])->firstOrFail();
        $this->assertSame('completed', $completed->status);
        Storage::disk('local')->assertExists($completed->storage_path);

        $this->getJson('/api/reports/exports')
            ->assertOk()
            ->assertJsonPath('data.0.status', 'completed');

        $this->get('/api/reports/exports/'.$completed->uuid.'/download')
            ->assertOk()
            ->assertHeader('Content-Type', 'application/pdf');

        $schedule = $this->postJson('/api/reports/schedules', [
            'name' => 'Weekly enterprise report',
            'report' => 'enterprise',
            'format' => 'xlsx',
            'frequency' => 'weekly',
            'time_of_day' => '07:00',
            'timezone' => 'UTC',
            'filters' => ['group_by' => 'week'],
        ])
            ->assertOk()
            ->assertJsonPath('data.report', 'enterprise')
            ->json('data');

        ScheduledReport::query()
            ->where('uuid', $schedule['uuid'])
            ->update(['next_run_at' => now()->subMinute()]);

        $this->postJson('/api/reports/schedules/process-due')
            ->assertOk()
            ->assertJsonPath('data.processed', 1);

        $this->assertDatabaseHas('app_notifications', [
            'type' => 'report.export.completed',
            'source_type' => 'report_export',
        ]);
    }

    public function test_report_exports_reject_invalid_filter_ranges(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $this->getJson('/api/reports/enterprise?from=2026-05-17&to=2026-05-01')
            ->assertUnprocessable();

        $this->postJson('/api/reports/export', [
            'report' => 'enterprise',
            'format' => 'pdf',
            'filters' => [
                'from' => '2026-05-17',
                'to' => '2026-05-01',
            ],
        ])->assertUnprocessable();

        $this->postJson('/api/reports/export', [
            'report' => 'enterprise',
            'format' => 'xlsx',
            'filters' => [
                'from' => '2025-01-01',
                'to' => '2026-12-31',
            ],
        ])->assertUnprocessable();
    }

    public function test_branch_scoped_reports_and_exports_do_not_include_other_branch_data(): void
    {
        Storage::fake('local');
        $this->seed();

        $allowedBranch = Branch::query()->create(['name' => 'Scoped Reports Branch', 'code' => 'SR-A', 'status' => 'active']);
        $hiddenBranch = Branch::query()->create(['name' => 'Hidden Reports Branch', 'code' => 'SR-B', 'status' => 'active']);
        $doctor = Doctor::query()->create(['name' => 'Scoped Reports Doctor']);

        $allowedPatient = $this->createReportPatient('RS-A-001', 'Allowed Branch Patient', $allowedBranch->id);
        $hiddenPatient = $this->createReportPatient('RS-B-001', 'Hidden Branch Patient', $hiddenBranch->id);

        $this->createPaidInvoice($allowedPatient, $doctor, $allowedBranch->id, 'INV-SCOPE-ALLOWED', 120);
        $this->createPaidInvoice($hiddenPatient, $doctor, $hiddenBranch->id, 'INV-SCOPE-HIDDEN', 900);

        Appointment::query()->create([
            'patient_id' => $allowedPatient->id,
            'doctor_id' => $doctor->id,
            'branch_id' => $allowedBranch->id,
            'title' => 'Allowed appointment',
            'start_at' => now(),
            'end_at' => now()->addHour(),
            'status' => 'completed',
            'confirmation_status' => 'confirmed',
        ]);
        Appointment::query()->create([
            'patient_id' => $hiddenPatient->id,
            'doctor_id' => $doctor->id,
            'branch_id' => $hiddenBranch->id,
            'title' => 'Hidden appointment',
            'start_at' => now(),
            'end_at' => now()->addHour(),
            'status' => 'completed',
            'confirmation_status' => 'confirmed',
        ]);

        InventoryItem::query()->create([
            'branch_id' => $allowedBranch->id,
            'name' => 'Allowed scoped material',
            'quantity_on_hand' => 1,
            'minimum_quantity' => 5,
            'purchase_price' => 10,
        ]);
        InventoryItem::query()->create([
            'branch_id' => $hiddenBranch->id,
            'name' => 'Hidden scoped material',
            'quantity_on_hand' => 1,
            'minimum_quantity' => 5,
            'purchase_price' => 100,
        ]);

        $user = $this->reportUser(
            permissions: [
                PermissionKey::REPORTS_VIEW,
                PermissionKey::REPORTS_MEDICAL_VIEW,
                PermissionKey::REPORTS_FINANCIAL_VIEW,
                PermissionKey::REPORTS_INVENTORY_VIEW,
                PermissionKey::REPORTS_EXPORT,
                PermissionKey::FINANCE_REPORTS_EXPORT,
            ],
            branchIds: [$allowedBranch->id],
            branchScopeMode: Role::SCOPE_SCOPED,
        );
        Sanctum::actingAs($user);

        $this->getJson('/api/reports/enterprise')
            ->assertOk()
            ->assertJsonPath('data.summary.revenue', 120)
            ->assertJsonPath('data.summary.patients', 1)
            ->assertJsonPath('data.summary.low_stock_items', 1);

        $this->getJson('/api/reports/inventory')
            ->assertOk()
            ->assertJsonPath('data.items_count', 1)
            ->assertJsonPath('data.stock_value', 10);

        $this->getJson('/api/reports/branch-analytics')
            ->assertOk()
            ->assertJsonMissing(['label' => (string) $hiddenBranch->id]);

        $export = $this->postJson('/api/reports/export', [
            'report' => 'invoice_payment_reconciliation',
            'format' => 'csv',
        ])
            ->assertAccepted()
            ->json('data');

        $completed = ReportExport::query()->where('uuid', $export['export_id'])->firstOrFail();
        $contents = Storage::disk('local')->get($completed->storage_path);
        $this->assertStringContainsString('INV-SCOPE-ALLOWED', $contents);
        $this->assertStringNotContainsString('INV-SCOPE-HIDDEN', $contents);
    }

    public function test_doctor_scoped_reports_use_invoice_doctor_scope_for_revenue_and_performance(): void
    {
        $this->seed();

        $branch = Branch::query()->create(['name' => 'Doctor Scope Branch', 'code' => 'DR-S', 'status' => 'active']);
        $allowedDoctor = Doctor::query()->create(['name' => 'Allowed Doctor']);
        $hiddenDoctor = Doctor::query()->create(['name' => 'Hidden Doctor']);
        $allowedPatient = $this->createReportPatient('DR-A-001', 'Allowed Doctor Patient', $branch->id);
        $hiddenPatient = $this->createReportPatient('DR-B-001', 'Hidden Doctor Patient', $branch->id);

        $this->createPaidInvoice($allowedPatient, $allowedDoctor, $branch->id, 'INV-DOCTOR-ALLOWED', 200);
        $this->createPaidInvoice($hiddenPatient, $hiddenDoctor, $branch->id, 'INV-DOCTOR-HIDDEN', 700);

        $user = $this->reportUser(
            permissions: [
                PermissionKey::REPORTS_VIEW,
                PermissionKey::REPORTS_FINANCIAL_VIEW,
                PermissionKey::REPORTS_HR_VIEW,
            ],
            doctorIds: [$allowedDoctor->id],
            doctorScopeMode: Role::SCOPE_SCOPED,
        );
        Sanctum::actingAs($user);

        $revenue = $this->getJson('/api/reports/revenue-analytics')
            ->assertOk()
            ->assertJsonPath('data.revenue', 200);

        $this->assertSame([
            ['label' => (string) $allowedDoctor->id, 'value' => 200],
        ], $revenue->json('data.charts.revenue_by_doctor'));

        $this->getJson('/api/reports/doctor-analytics')
            ->assertOk()
            ->assertJsonPath('data.doctors_count', 1)
            ->assertJsonPath('data.doctor_rows.0.name', 'Allowed Doctor')
            ->assertJsonPath('data.doctor_rows.0.revenue', 200)
            ->assertJsonMissing(['name' => 'Hidden Doctor']);
    }

    private function createReportPatient(string $fileNumber, string $name, int $branchId): Patient
    {
        return Patient::query()->create([
            'file_number' => $fileNumber,
            'full_name' => $name,
            'phone' => '+9665'.fake()->unique()->numerify('########'),
            'branch_id' => $branchId,
        ]);
    }

    private function createPaidInvoice(Patient $patient, Doctor $doctor, int $branchId, string $number, float $amount): Invoice
    {
        $invoice = Invoice::query()->create([
            'patient_id' => $patient->id,
            'doctor_id' => $doctor->id,
            'branch_id' => $branchId,
            'invoice_number' => $number,
            'invoice_date' => now(),
            'subtotal' => $amount,
            'total' => $amount,
            'paid_amount' => $amount,
            'remaining_amount' => 0,
            'status' => 'paid',
        ]);

        Payment::query()->create([
            'patient_id' => $patient->id,
            'invoice_id' => $invoice->id,
            'branch_id' => $branchId,
            'amount' => $amount,
            'payment_method' => 'cash',
            'payment_date' => now(),
        ]);

        return $invoice;
    }

    /**
     * @param  array<int, string>  $permissions
     * @param  array<int>  $branchIds
     * @param  array<int>  $doctorIds
     */
    private function reportUser(
        array $permissions,
        array $branchIds = [],
        array $doctorIds = [],
        string $branchScopeMode = Role::SCOPE_UNRESTRICTED,
        string $doctorScopeMode = Role::SCOPE_UNRESTRICTED,
    ): User {
        $role = Role::query()->create([
            'name' => 'Scoped report role '.uniqid(),
            'branch_scope_mode' => $branchScopeMode,
            'doctor_scope_mode' => $doctorScopeMode,
        ]);
        $role->permissions()->sync(
            Permission::query()
                ->whereIn('key', $permissions)
                ->pluck('id')
                ->all(),
        );
        $user = User::factory()->create(['role_id' => $role->id]);
        $user->branches()->sync($branchIds);
        $user->doctorAccess()->sync($doctorIds);

        return $user;
    }
}
