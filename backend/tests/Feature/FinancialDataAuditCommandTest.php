<?php

namespace Tests\Feature;

use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Artisan;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Tests\TestCase;

class FinancialDataAuditCommandTest extends TestCase
{
    use RefreshDatabase;

    public function test_financial_data_audit_reports_clean_seeded_database(): void
    {
        $this->seed();

        $exitCode = Artisan::call('finance:audit-data');
        $output = Artisan::output();

        $this->assertSame(0, $exitCode);
        $this->assertStringContainsString('DRY_RUN_NO_CHANGES', $output);
        $this->assertStringContainsString('Financial data audit found no potential issues.', $output);
    }

    public function test_financial_data_audit_detects_existing_data_violations_without_modifying(): void
    {
        $this->seed();
        $now = now();

        $patientId = DB::table('patients')->insertGetId([
            'uuid' => (string) Str::uuid(),
            'file_number' => 'AUDIT-P-001',
            'full_name' => 'Audit Patient',
            'phone' => '500000001',
            'status' => 'active',
            'sync_version' => 1,
            'created_at' => $now,
            'updated_at' => $now,
        ]);

        $supplierId = DB::table('suppliers')->insertGetId([
            'uuid' => (string) Str::uuid(),
            'name' => 'Audit Supplier',
            'opening_balance' => 0,
            'current_balance' => 0,
            'status' => 'active',
            'sync_version' => 1,
            'created_at' => $now,
            'updated_at' => $now,
        ]);

        DB::table('invoices')->insert([
            'uuid' => (string) Str::uuid(),
            'patient_id' => $patientId,
            'invoice_number' => 'AUDIT-INV-001',
            'invoice_date' => $now,
            'subtotal' => 100,
            'discount_value' => 0,
            'tax_value' => 0,
            'total' => 100,
            'paid_amount' => 0,
            'remaining_amount' => 100,
            'status' => 'unpaid',
            'sync_version' => 1,
            'created_at' => $now,
            'updated_at' => $now,
        ]);

        DB::table('payments')->insert([
            'uuid' => (string) Str::uuid(),
            'patient_id' => $patientId,
            'invoice_id' => null,
            'amount' => 25,
            'is_refund' => false,
            'payment_method' => 'cash',
            'payment_date' => $now,
            'reference_number' => 'AUDIT-PAY-001',
            'sync_version' => 1,
            'created_at' => $now,
            'updated_at' => $now,
        ]);

        DB::table('purchases')->insert([
            'uuid' => (string) Str::uuid(),
            'supplier_id' => null,
            'purchase_number' => 'AUDIT-PO-001',
            'purchase_date' => $now,
            'subtotal' => 50,
            'discount_value' => 0,
            'tax_value' => 0,
            'total' => 50,
            'paid_amount' => 0,
            'remaining_amount' => 50,
            'status' => 'unpaid',
            'sync_version' => 1,
            'created_at' => $now,
            'updated_at' => $now,
        ]);

        DB::table('supplier_payments')->insert([
            'uuid' => (string) Str::uuid(),
            'supplier_id' => $supplierId,
            'purchase_id' => null,
            'payment_date' => $now,
            'payment_method' => 'cash',
            'reference_number' => 'AUDIT-SP-001',
            'amount' => 10,
            'sync_version' => 1,
            'created_at' => $now,
            'updated_at' => $now,
        ]);

        $journalId = DB::table('journal_entries')->insertGetId([
            'uuid' => (string) Str::uuid(),
            'entry_number' => 'AUDIT-J-001',
            'type' => 'audit',
            'entry_date' => $now,
            'created_at' => $now,
            'updated_at' => $now,
        ]);

        DB::table('journal_entry_lines')->insert([
            'journal_entry_id' => $journalId,
            'account_code' => '1000',
            'account_name' => 'Audit Cash',
            'debit' => 20,
            'credit' => 0,
            'created_at' => $now,
            'updated_at' => $now,
        ]);

        $exitCode = Artisan::call('finance:audit-data');
        $output = Artisan::output();

        $this->assertSame(0, $exitCode);
        $this->assertStringContainsString('invoices_without_items', $output);
        $this->assertStringContainsString('payments_missing_invoice', $output);
        $this->assertStringContainsString('purchases_without_supplier', $output);
        $this->assertStringContainsString('unbalanced_journal_entries', $output);
        $this->assertStringContainsString('supplier_payments_without_journal_entries', $output);
        $this->assertDatabaseHas('invoices', ['invoice_number' => 'AUDIT-INV-001']);
    }

    public function test_financial_data_audit_refuses_fix_without_explicit_confirmation(): void
    {
        $exitCode = Artisan::call('finance:audit-data', ['--fix' => true]);

        $this->assertSame(1, $exitCode);
        $this->assertStringContainsString('Refusing to modify data', Artisan::output());
    }
}
