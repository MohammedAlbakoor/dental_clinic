<?php

namespace Tests\Feature;

use App\Models\Appointment;
use App\Models\Asset;
use App\Models\AssetMaintenance;
use App\Models\DentalChartItem;
use App\Models\Doctor;
use App\Models\DoctorCommission;
use App\Models\Employee;
use App\Models\EmployeeAttendance;
use App\Models\Expense;
use App\Models\ExpenseCategory;
use App\Models\InventoryItem;
use App\Models\Invoice;
use App\Models\Patient;
use App\Models\Payment;
use App\Models\Payroll;
use App\Models\Permission;
use App\Models\ReportExport;
use App\Models\Purchase;
use App\Models\Role;
use App\Models\Supplier;
use App\Models\SupplierPayment;
use App\Models\User;
use App\Models\Visit;
use App\Support\Permissions\PermissionKey;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Storage;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class ReportsModuleTest extends TestCase
{
    use RefreshDatabase;

    public function test_admin_can_view_global_reports_and_queue_export(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $patient = Patient::query()->create([
            'file_number' => 'R-001',
            'full_name' => 'Reports Patient',
            'phone' => '+966500009001',
            'status' => 'active',
        ]);
        $doctor = Doctor::query()->create([
            'name' => 'Reports Doctor',
            'commission_value' => 30,
        ]);
        $employee = Employee::query()->create([
            'name' => 'Reports Employee',
            'salary' => 5000,
            'hire_date' => now()->subMonth(),
        ]);
        $supplier = Supplier::query()->create([
            'name' => 'Reports Supplier',
            'current_balance' => 250,
        ]);

        Appointment::query()->create([
            'patient_id' => $patient->id,
            'doctor_id' => $doctor->id,
            'title' => 'Reports appointment',
            'start_at' => now()->addHour(),
            'end_at' => now()->addHours(2),
            'status' => 'scheduled',
            'confirmation_status' => 'confirmed',
            'is_emergency' => true,
        ]);
        Visit::query()->create([
            'patient_id' => $patient->id,
            'doctor_id' => $doctor->id,
            'visit_date' => now(),
            'diagnosis' => 'Caries',
            'status' => 'completed',
        ]);
        DentalChartItem::query()->create([
            'patient_id' => $patient->id,
            'tooth_number' => '11',
            'dentition_type' => 'permanent',
            'condition_code' => 'caries',
            'status' => 'active',
            'color' => '#d13438',
        ]);

        $invoice = Invoice::query()->create([
            'patient_id' => $patient->id,
            'doctor_id' => $doctor->id,
            'invoice_number' => 'INV-R-001',
            'invoice_date' => now(),
            'subtotal' => 1000,
            'total' => 1000,
            'paid_amount' => 700,
            'remaining_amount' => 300,
            'status' => 'partially_paid',
        ]);
        Payment::query()->create([
            'patient_id' => $patient->id,
            'invoice_id' => $invoice->id,
            'amount' => 700,
            'payment_method' => 'cash',
            'payment_date' => now(),
        ]);
        Expense::query()->create([
            'expense_category_id' => ExpenseCategory::query()->firstOrFail()->id,
            'amount' => 100,
            'expense_date' => now(),
            'payment_method' => 'cash',
            'description' => 'Reports expense',
        ]);

        InventoryItem::query()->create([
            'supplier_id' => $supplier->id,
            'name' => 'Reports Material',
            'quantity_on_hand' => 2,
            'minimum_quantity' => 5,
            'purchase_price' => 25,
        ]);
        Purchase::query()->create([
            'supplier_id' => $supplier->id,
            'purchase_number' => 'PUR-R-001',
            'purchase_date' => now(),
            'subtotal' => 300,
            'total' => 300,
        ]);

        $asset = Asset::query()->create([
            'name' => 'Reports Chair',
            'purchase_date' => now(),
            'purchase_price' => 8000,
            'status' => 'active',
        ]);
        AssetMaintenance::query()->create([
            'asset_id' => $asset->id,
            'scheduled_date' => now()->addWeek(),
            'cost' => 450,
            'status' => 'scheduled',
        ]);

        EmployeeAttendance::query()->create([
            'employee_id' => $employee->id,
            'attendance_date' => now()->toDateString(),
            'status' => 'present',
        ]);
        Payroll::query()->create([
            'year' => (int) now()->format('Y'),
            'month' => (int) now()->format('m'),
            'payroll_date' => now(),
            'gross_total' => 5000,
            'net_total' => 5000,
        ]);
        DoctorCommission::query()->create([
            'doctor_id' => $doctor->id,
            'invoice_id' => $invoice->id,
            'revenue_amount' => 700,
            'commission_amount' => 210,
            'commission_date' => now(),
            'status' => 'due',
        ]);

        $this->getJson('/api/reports/dashboard')
            ->assertOk()
            ->assertJsonPath('data.summary.patients', 1)
            ->assertJsonPath('data.summary.low_stock_items', 1);

        $this->getJson('/api/reports/medical')
            ->assertOk()
            ->assertJsonFragment(['label' => 'completed'])
            ->assertJsonFragment(['label' => 'caries']);

        $this->getJson('/api/reports/appointments')
            ->assertOk()
            ->assertJsonPath('data.emergency_count', 1)
            ->assertJsonFragment(['label' => 'scheduled']);

        $this->getJson('/api/reports/financial')
            ->assertOk()
            ->assertJsonPath('data.revenue', 700)
            ->assertJsonPath('data.net_profit', 600);

        $this->getJson('/api/reports/inventory')
            ->assertOk()
            ->assertJsonPath('data.low_stock_count', 1)
            ->assertJsonPath('data.stock_value', 50);

        $this->getJson('/api/reports/hr')
            ->assertOk()
            ->assertJsonPath('data.commission_due', 210)
            ->assertJsonFragment(['label' => 'present']);

        $this->getJson('/api/reports/assets')
            ->assertOk()
            ->assertJsonPath('data.maintenance_due_count', 1)
            ->assertJsonPath('data.purchase_value', 8000);

        $this->postJson('/api/reports/export', [
            'report' => 'financial',
            'format' => 'pdf',
            'filters' => ['from' => now()->startOfMonth()->toDateString()],
        ])
            ->assertAccepted()
            ->assertJsonPath('data.status', 'queued');
    }

    public function test_report_section_permissions_are_enforced(): void
    {
        $this->seed();
        $role = Role::query()->create(['name' => 'Reports Dashboard Only']);
        $role->permissions()->sync(
            Permission::query()
                ->where('key', PermissionKey::REPORTS_VIEW)
                ->pluck('id')
                ->all(),
        );
        $user = User::factory()->create(['role_id' => $role->id]);
        Sanctum::actingAs($user);

        $this->getJson('/api/reports/dashboard')->assertOk();
        $this->getJson('/api/reports/medical')->assertForbidden();
        $this->postJson('/api/reports/export', [
            'report' => 'medical',
            'format' => 'xlsx',
        ])->assertForbidden();
    }

    public function test_financial_reports_reconcile_invoices_payments_supplier_balances_and_download_xlsx(): void
    {
        Storage::fake('local');
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $patient = Patient::query()->create([
            'file_number' => 'R-REC-001',
            'full_name' => 'Reconciliation Patient',
            'phone' => '+966500009901',
            'status' => 'active',
        ]);

        $invoice = Invoice::query()->create([
            'patient_id' => $patient->id,
            'invoice_number' => 'INV-REC-001',
            'invoice_date' => now(),
            'subtotal' => 250,
            'total' => 250,
            'paid_amount' => 100,
            'remaining_amount' => 150,
            'status' => 'partially_paid',
        ]);

        Payment::query()->create([
            'patient_id' => $patient->id,
            'invoice_id' => $invoice->id,
            'amount' => 100,
            'payment_method' => 'cash',
            'payment_date' => now(),
            'reference_number' => 'REC-ALLOC-001',
        ]);

        Payment::query()->create([
            'patient_id' => $patient->id,
            'invoice_id' => null,
            'amount' => 40,
            'payment_method' => 'cash',
            'payment_date' => now(),
            'reference_number' => 'REC-UNALLOC-001',
        ]);

        $supplier = Supplier::query()->create([
            'name' => 'Reconciliation Supplier',
            'opening_balance' => 0,
            'current_balance' => 180,
        ]);

        $purchase = Purchase::query()->create([
            'supplier_id' => $supplier->id,
            'purchase_number' => 'PUR-REC-001',
            'supplier_invoice_number' => 'SUP-REC-001',
            'purchase_date' => now(),
            'due_date' => now()->addDays(15),
            'subtotal' => 300,
            'total' => 300,
            'paid_amount' => 120,
            'remaining_amount' => 180,
            'status' => 'partially_paid',
        ]);

        SupplierPayment::query()->create([
            'supplier_id' => $supplier->id,
            'purchase_id' => $purchase->id,
            'payment_date' => now(),
            'payment_method' => 'cash',
            'reference_number' => 'SP-REC-001',
            'amount' => 120,
        ]);

        $this->getJson('/api/reports/financial')
            ->assertOk()
            ->assertJsonPath('data.revenue', 100)
            ->assertJsonPath('data.accrual_revenue', 250)
            ->assertJsonPath('data.unallocated_payments', 40);

        $this->getJson('/api/reports/profit-loss')
            ->assertOk()
            ->assertJsonPath('data.basis', 'cash_basis_allocated_invoice_payments')
            ->assertJsonPath('data.revenue', 100)
            ->assertJsonPath('data.unallocated_payments_excluded', 40);

        $this->getJson('/api/reports/invoice-payment-reconciliation')
            ->assertOk()
            ->assertJsonPath('data.summary.invoice_total', 250)
            ->assertJsonPath('data.summary.payment_total', 100)
            ->assertJsonPath('data.summary.calculated_remaining_amount', 150)
            ->assertJsonPath('data.summary.mismatch_count', 0);

        $this->getJson('/api/reports/supplier-balances')
            ->assertOk()
            ->assertJsonPath('data.rows.0.purchase_total', 300)
            ->assertJsonPath('data.rows.0.payment_total', 120)
            ->assertJsonPath('data.rows.0.calculated_balance', 180)
            ->assertJsonPath('data.rows.0.current_balance', 180)
            ->assertJsonPath('data.rows.0.variance', 0);

        $this->getJson('/api/reports/purchase-invoices')
            ->assertOk()
            ->assertJsonPath('data.total', 300)
            ->assertJsonPath('data.remaining_amount', 180);

        $this->getJson('/api/reports/supplier-payments')
            ->assertOk()
            ->assertJsonPath('data.total', 120);

        $this->getJson('/api/reports/accounts-payable-aging')
            ->assertOk()
            ->assertJsonPath('data.total', 180);

        $export = $this->postJson('/api/reports/export', [
            'report' => 'invoice_payment_reconciliation',
            'format' => 'xlsx',
            'filters' => ['group_by' => 'day'],
        ])
            ->assertAccepted()
            ->assertJsonPath('data.status', 'queued')
            ->json('data');

        $completed = ReportExport::query()->where('uuid', $export['export_id'])->firstOrFail();
        $this->assertSame('completed', $completed->status);
        $this->assertSame('xlsx', $completed->format);
        $this->assertStringEndsWith('.xlsx', $completed->filename);
        Storage::disk('local')->assertExists($completed->storage_path);

        $download = $this->get('/api/reports/exports/'.$completed->uuid.'/download')
            ->assertOk()
            ->assertHeader('Content-Type', 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet');

        $this->assertStringStartsWith('PK', $download->streamedContent());
    }

    public function test_large_pdf_report_export_includes_rows_beyond_first_page_and_streams_download(): void
    {
        Storage::fake('local');
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $patient = Patient::query()->create([
            'file_number' => 'R-LARGE-001',
            'full_name' => 'Large Export Patient',
            'phone' => '+966500009902',
            'status' => 'active',
        ]);

        for ($i = 1; $i <= 60; $i++) {
            Invoice::query()->create([
                'patient_id' => $patient->id,
                'invoice_number' => 'INV-LARGE-'.str_pad((string) $i, 3, '0', STR_PAD_LEFT),
                'invoice_date' => now(),
                'subtotal' => 100 + $i,
                'total' => 100 + $i,
                'paid_amount' => 0,
                'remaining_amount' => 100 + $i,
                'status' => 'unpaid',
            ]);
        }

        $export = $this->postJson('/api/reports/export', [
            'report' => 'invoice_payment_reconciliation',
            'format' => 'pdf',
            'filters' => ['from' => now()->startOfMonth()->toDateString(), 'to' => now()->endOfMonth()->toDateString()],
        ])
            ->assertAccepted()
            ->json('data');

        $completed = ReportExport::query()->where('uuid', $export['export_id'])->firstOrFail();
        $this->assertSame('completed', $completed->status);
        $this->assertSame(false, $completed->metadata['pdf_truncated']);
        $this->assertGreaterThan(42, $completed->metadata['row_count']);

        $contents = Storage::disk('local')->get($completed->storage_path);
        $this->assertStringContainsString('INV-LARGE-060', $contents);

        $download = $this->get('/api/reports/exports/'.$completed->uuid.'/download')
            ->assertOk()
            ->assertHeader('Content-Type', 'application/pdf');

        $this->assertStringContainsString('INV-LARGE-060', $download->streamedContent());
    }
}
