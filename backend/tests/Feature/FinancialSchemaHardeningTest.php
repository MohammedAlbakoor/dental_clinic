<?php

namespace Tests\Feature;

use App\Models\Patient;
use App\Models\Supplier;
use Illuminate\Database\QueryException;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Str;
use Tests\TestCase;

class FinancialSchemaHardeningTest extends TestCase
{
    use RefreshDatabase;

    public function test_financial_schema_has_audit_columns_and_reporting_indexes(): void
    {
        $this->assertTrue(Schema::hasColumns('suppliers', ['created_by', 'updated_by', 'deleted_by']));
        $this->assertTrue(Schema::hasColumn('invoices', 'deleted_by'));
        $this->assertTrue(Schema::hasColumn('payments', 'deleted_by'));
        $this->assertTrue(Schema::hasColumn('purchases', 'deleted_by'));
        $this->assertTrue(Schema::hasColumn('inventory_items', 'deleted_by'));

        $this->assertHasIndex('payments', 'payments_reference_number_unique');
        $this->assertHasIndex('payments', 'payments_invoice_payment_date_index');
        $this->assertHasIndex('invoices', 'invoices_status_invoice_date_index');
        $this->assertHasIndex('purchases', 'purchases_supplier_status_index');
        $this->assertHasIndex('inventory_movements', 'inventory_movements_item_occurred_index');
        $this->assertHasIndex('audit_logs', 'audit_logs_auditable_created_at_index');
    }

    public function test_clinical_operational_schema_has_scope_and_reporting_indexes(): void
    {
        $this->assertHasIndex('appointments', 'appt_doctor_status_start_idx');
        $this->assertHasIndex('appointments', 'appt_branch_status_start_idx');
        $this->assertHasIndex('visits', 'visits_branch_status_date_idx');
        $this->assertHasIndex('invoices', 'invoices_doctor_date_status_idx');
        $this->assertHasIndex('payments', 'payments_branch_method_date_idx');
        $this->assertHasIndex('dental_chart_items', 'dci_doctor_status_idx');
        $this->assertHasIndex('treatment_plans', 'plans_branch_status_idx');
        $this->assertHasIndex('inventory_items', 'inventory_branch_low_stock_idx');
        $this->assertHasIndex('purchases', 'purchases_branch_status_date_idx');
        $this->assertHasIndex('treatment_stock_usages', 'stock_usage_branch_date_idx');
        $this->assertHasIndex('clinical_prescriptions', 'clinical_rx_doctor_issued_idx');

        $this->assertFalse(Schema::hasTable('chairs'), 'chair_id remains a scalar setting because no chairs table exists yet.');
    }

    public function test_financial_check_constraints_reject_invalid_money_values(): void
    {
        $patient = Patient::query()->create([
            'file_number' => 'SCH-001',
            'full_name' => 'Schema Patient',
            'phone' => '+966500001111',
            'status' => 'active',
        ]);
        $supplier = Supplier::query()->create(['name' => 'Schema Supplier']);
        $now = now();

        $this->assertInvalidInsertFails(fn () => DB::table('invoices')->insert([
            'uuid' => (string) Str::uuid(),
            'patient_id' => $patient->id,
            'invoice_number' => 'INV-SCH-NEG',
            'invoice_date' => $now,
            'subtotal' => -1,
            'total' => -1,
            'created_at' => $now,
            'updated_at' => $now,
        ]));

        $this->assertInvalidInsertFails(fn () => DB::table('invoice_items')->insert([
            'invoice_id' => DB::table('invoices')->insertGetId([
                'uuid' => (string) Str::uuid(),
                'patient_id' => $patient->id,
                'invoice_number' => 'INV-SCH-LINE',
                'invoice_date' => $now,
                'subtotal' => 100,
                'total' => 100,
                'remaining_amount' => 100,
                'created_at' => $now,
                'updated_at' => $now,
            ]),
            'description' => 'Invalid discount line',
            'quantity' => 1,
            'unit_price' => 25,
            'discount_value' => 30,
            'tax_value' => 0,
            'total' => 0,
            'created_at' => $now,
            'updated_at' => $now,
        ]));

        $this->assertInvalidInsertFails(fn () => DB::table('payments')->insert([
            'uuid' => (string) Str::uuid(),
            'patient_id' => $patient->id,
            'amount' => -10,
            'is_refund' => false,
            'payment_method' => 'cash',
            'payment_date' => $now,
            'reference_number' => 'PAY-SCH-NEG',
            'created_at' => $now,
            'updated_at' => $now,
        ]));

        $this->assertInvalidInsertFails(fn () => DB::table('payments')->insert([
            'uuid' => (string) Str::uuid(),
            'patient_id' => $patient->id,
            'cashbox_id' => DB::table('cashboxes')->insertGetId([
                'uuid' => (string) Str::uuid(),
                'name' => 'Schema Cashbox',
                'created_at' => $now,
                'updated_at' => $now,
            ]),
            'bank_account_id' => DB::table('bank_accounts')->insertGetId([
                'uuid' => (string) Str::uuid(),
                'bank_name' => 'Schema Bank',
                'account_name' => 'Schema Account',
                'created_at' => $now,
                'updated_at' => $now,
            ]),
            'amount' => 10,
            'is_refund' => false,
            'payment_method' => 'cash',
            'payment_date' => $now,
            'reference_number' => 'PAY-SCH-BOTH',
            'created_at' => $now,
            'updated_at' => $now,
        ]));

        $this->assertInvalidInsertFails(fn () => DB::table('supplier_payments')->insert([
            'uuid' => (string) Str::uuid(),
            'supplier_id' => $supplier->id,
            'payment_date' => $now,
            'payment_method' => 'cash',
            'reference_number' => 'SP-SCH-NEG',
            'amount' => -5,
            'created_at' => $now,
            'updated_at' => $now,
        ]));

        $journalId = DB::table('journal_entries')->insertGetId([
            'uuid' => (string) Str::uuid(),
            'entry_number' => 'JE-SCH-001',
            'type' => 'schema_test',
            'entry_date' => $now,
            'created_at' => $now,
            'updated_at' => $now,
        ]);

        $this->assertInvalidInsertFails(fn () => DB::table('journal_entry_lines')->insert([
            'journal_entry_id' => $journalId,
            'account_code' => '1000',
            'account_name' => 'Invalid both sides',
            'debit' => 10,
            'credit' => 10,
            'created_at' => $now,
            'updated_at' => $now,
        ]));
    }

    public function test_payment_reference_number_is_database_unique_when_present(): void
    {
        $patient = Patient::query()->create([
            'file_number' => 'SCH-002',
            'full_name' => 'Schema Payment Patient',
            'phone' => '+966500002222',
            'status' => 'active',
        ]);
        $now = now();

        DB::table('payments')->insert([
            'uuid' => (string) Str::uuid(),
            'patient_id' => $patient->id,
            'amount' => 10,
            'payment_method' => 'cash',
            'payment_date' => $now,
            'reference_number' => 'PAY-SCH-UNIQUE',
            'created_at' => $now,
            'updated_at' => $now,
        ]);

        $this->assertInvalidInsertFails(fn () => DB::table('payments')->insert([
            'uuid' => (string) Str::uuid(),
            'patient_id' => $patient->id,
            'amount' => 12,
            'payment_method' => 'cash',
            'payment_date' => $now,
            'reference_number' => 'PAY-SCH-UNIQUE',
            'created_at' => $now,
            'updated_at' => $now,
        ]));
    }

    private function assertHasIndex(string $table, string $index): void
    {
        $indexes = collect(DB::select("PRAGMA index_list('{$table}')"))
            ->pluck('name')
            ->all();

        $this->assertContains($index, $indexes, "Missing index {$index} on {$table}.");
    }

    private function assertInvalidInsertFails(callable $callback): void
    {
        try {
            $callback();
        } catch (QueryException) {
            $this->assertTrue(true);

            return;
        }

        $this->fail('The database accepted an invalid financial row.');
    }
}
