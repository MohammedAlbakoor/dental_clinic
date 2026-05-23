<?php

namespace Tests\Feature;

use App\Models\Invoice;
use App\Models\Patient;
use App\Models\Purchase;
use App\Models\Supplier;
use App\Models\User;
use App\Services\Accounting\AccountingService;
use App\Services\Inventory\InventoryService;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;
use Tests\TestCase;

class FinancialConcurrencyRegressionTest extends TestCase
{
    use RefreshDatabase;

    public function test_document_numbers_remain_unique_during_burst_creation(): void
    {
        $this->seed();

        $accounting = app(AccountingService::class);
        $inventory = app(InventoryService::class);
        $admin = $this->admin();
        $patient = $this->patient('CONC-BURST-001');
        $supplier = $this->supplier('Concurrency Burst Supplier');

        for ($i = 0; $i < 15; $i++) {
            $invoice = $accounting->createInvoice([
                'patient_id' => $patient->id,
                'items' => [[
                    'description' => 'Concurrent service '.$i,
                    'quantity' => 1,
                    'unit_price' => 100,
                ]],
            ], $admin);

            $accounting->createPayment([
                'invoice_id' => $invoice->id,
                'patient_id' => $patient->id,
                'amount' => 1,
                'payment_method' => 'cash',
            ], $admin);

            $inventory->createPurchase([
                'supplier_id' => $supplier->id,
                'supplier_invoice_number' => 'CONC-SUP-'.$i,
                'items' => [[
                    'description' => 'Concurrent material '.$i,
                    'quantity' => 1,
                    'unit_price' => 10,
                ]],
            ], $admin);
        }

        $this->assertSame(
            DB::table('invoices')->count(),
            DB::table('invoices')->distinct()->count('invoice_number'),
        );
        $this->assertSame(
            DB::table('payments')->count(),
            DB::table('payments')->distinct()->count('reference_number'),
        );
        $this->assertSame(
            DB::table('purchases')->count(),
            DB::table('purchases')->distinct()->count('purchase_number'),
        );
        $this->assertSame(
            DB::table('journal_entries')->count(),
            DB::table('journal_entries')->distinct()->count('entry_number'),
        );
    }

    public function test_invoice_payment_rechecks_locked_balance_and_rejects_overpayment(): void
    {
        $this->seed();

        $accounting = app(AccountingService::class);
        $admin = $this->admin();
        $patient = $this->patient('CONC-PAY-001');
        $invoice = $accounting->createInvoice([
            'patient_id' => $patient->id,
            'items' => [['description' => 'Concurrency filling', 'quantity' => 1, 'unit_price' => 100]],
        ], $admin);

        $accounting->createPayment([
            'invoice_id' => $invoice->id,
            'patient_id' => $patient->id,
            'amount' => 70,
            'payment_method' => 'cash',
        ], $admin);

        try {
            $accounting->createPayment([
                'invoice_id' => $invoice->id,
                'patient_id' => $patient->id,
                'amount' => 40,
                'payment_method' => 'cash',
            ], $admin);
            $this->fail('The second payment should have been rejected as an overpayment.');
        } catch (ValidationException $exception) {
            $this->assertArrayHasKey('amount', $exception->errors());
        }

        $invoice->refresh();
        $this->assertSame(70.0, (float) $invoice->paid_amount);
        $this->assertSame(30.0, (float) $invoice->remaining_amount);
        $this->assertSame(1, $invoice->payments()->count());
    }

    public function test_supplier_payment_rechecks_locked_purchase_balance_and_rejects_overpayment(): void
    {
        $this->seed();

        $inventory = app(InventoryService::class);
        $admin = $this->admin();
        $supplier = $this->supplier('Concurrency Payment Supplier');
        $purchase = $inventory->createPurchase([
            'supplier_id' => $supplier->id,
            'supplier_invoice_number' => 'CONC-PURCHASE-PAY',
            'items' => [['description' => 'Concurrency implant stock', 'quantity' => 1, 'unit_price' => 100]],
        ], $admin);

        $inventory->createSupplierPayment([
            'purchase_id' => $purchase->id,
            'supplier_id' => $supplier->id,
            'amount' => 60,
            'payment_method' => 'cash',
        ], $admin);

        try {
            $inventory->createSupplierPayment([
                'purchase_id' => $purchase->id,
                'supplier_id' => $supplier->id,
                'amount' => 50,
                'payment_method' => 'cash',
            ], $admin);
            $this->fail('The second supplier payment should have been rejected as an overpayment.');
        } catch (ValidationException $exception) {
            $this->assertArrayHasKey('amount', $exception->errors());
        }

        $purchase->refresh();
        $this->assertSame(60.0, (float) $purchase->paid_amount);
        $this->assertSame(40.0, (float) $purchase->remaining_amount);
        $this->assertSame(1, $purchase->supplierPayments()->count());
    }

    public function test_supplier_invoice_number_is_unique_per_supplier(): void
    {
        $this->seed();

        $inventory = app(InventoryService::class);
        $admin = $this->admin();
        $supplier = $this->supplier('Duplicate Supplier Invoice Guard');
        $payload = [
            'supplier_id' => $supplier->id,
            'supplier_invoice_number' => 'SUP-INV-CONC-001',
            'items' => [['description' => 'Duplicate guard material', 'quantity' => 1, 'unit_price' => 20]],
        ];

        $inventory->createPurchase($payload, $admin);

        try {
            $inventory->createPurchase($payload, $admin);
            $this->fail('Duplicate supplier invoice number should have been rejected.');
        } catch (ValidationException $exception) {
            $this->assertArrayHasKey('supplier_invoice_number', $exception->errors());
        }

        $this->assertSame(1, Purchase::query()
            ->where('supplier_id', $supplier->id)
            ->where('supplier_invoice_number', 'SUP-INV-CONC-001')
            ->count());
    }

    private function admin(): User
    {
        return User::query()->where('email', 'admin@example.com')->firstOrFail();
    }

    private function patient(string $fileNumber): Patient
    {
        return Patient::query()->create([
            'file_number' => $fileNumber,
            'full_name' => 'Concurrency Patient '.$fileNumber,
            'phone' => '+9665'.substr(preg_replace('/\D/', '', $fileNumber), -8),
            'status' => 'active',
        ]);
    }

    private function supplier(string $name): Supplier
    {
        return Supplier::query()->create([
            'name' => $name,
            'opening_balance' => 0,
            'current_balance' => 0,
            'status' => 'active',
            'sync_version' => 1,
        ]);
    }
}
