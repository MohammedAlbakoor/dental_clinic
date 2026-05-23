<?php

namespace Tests\Feature;

use App\Models\AuditLog;
use App\Models\InventoryItem;
use App\Models\Payment;
use App\Models\ReportExport;
use App\Models\SupplierPayment;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Storage;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class FinancialAuditTrailTest extends TestCase
{
    use RefreshDatabase;

    public function test_invoice_and_payment_audit_contains_before_after_and_reason(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $patient = $this->postJson('/api/patients', [
            'file_number' => 'AUD-INV-001',
            'full_name' => 'Audit Patient',
            'phone' => '+966500088001',
            'status' => 'active',
        ])->assertCreated()->json('data');

        $invoice = $this->postJson('/api/invoices', [
            'patient_uuid' => $patient['uuid'],
            'invoice_date' => now()->toDateString(),
            'items' => [[
                'description' => 'Audit filling',
                'quantity' => 1,
                'unit_price' => 100,
            ]],
        ])->assertCreated()->json('data');

        $this->putJson('/api/invoices/'.$invoice['uuid'], [
            'discount_type' => 'fixed',
            'discount_value' => 10,
            'reason' => 'Financial audit correction',
            'sync_version' => $invoice['sync_version'],
        ])->assertOk();

        $payment = $this->postJson('/api/invoices/'.$invoice['uuid'].'/payments', [
            'amount' => 30,
            'payment_method' => 'cash',
            'payment_date' => now()->toDateString(),
        ])->assertCreated()->json('data');

        $this->putJson('/api/payments/'.$payment['uuid'], [
            'amount' => 40,
            'reason' => 'Receipt amount corrected',
            'sync_version' => $payment['sync_version'],
        ])->assertOk();

        $invoiceUpdate = AuditLog::query()->where('event', 'invoices.updated')->firstOrFail();
        $this->assertSame('Financial audit correction', $invoiceUpdate->properties['reason']);
        $this->assertEquals(100.0, $invoiceUpdate->properties['before']['total']);
        $this->assertEquals(90.0, $invoiceUpdate->properties['after']['total']);

        $paymentUpdate = AuditLog::query()->where('event', 'payments.updated')->firstOrFail();
        $this->assertSame('Receipt amount corrected', $paymentUpdate->properties['reason']);
        $this->assertEquals(30.0, $paymentUpdate->properties['before']['amount']);
        $this->assertEquals(40.0, $paymentUpdate->properties['after']['amount']);

        $this->getJson('/api/invoices/'.$invoice['uuid'].'/audit')
            ->assertOk()
            ->assertJsonFragment(['event' => 'invoices.created'])
            ->assertJsonFragment(['event' => 'invoices.updated'])
            ->assertJsonFragment(['event' => 'payments.updated'])
            ->assertJsonPath('data.0.user_id', User::query()->where('email', 'admin@example.com')->value('id'));
    }

    public function test_supplier_purchase_and_supplier_payment_audit_is_queryable(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $supplier = $this->postJson('/api/suppliers', [
            'name' => 'Audit Supplier',
            'phone' => '+966500088002',
            'opening_balance' => 0,
            'status' => 'active',
        ])->assertCreated()->json('data');

        $this->putJson('/api/suppliers/'.$supplier['uuid'], [
            'opening_balance' => 25,
            'reason' => 'Opening balance confirmed',
        ])->assertOk();

        $item = InventoryItem::query()->create([
            'name' => 'Audit Material',
            'unit' => 'box',
            'quantity_on_hand' => 0,
            'minimum_quantity' => 1,
            'purchase_price' => 10,
            'status' => 'active',
        ]);

        $purchase = $this->postJson('/api/purchases', [
            'supplier_uuid' => $supplier['uuid'],
            'supplier_invoice_number' => 'AUD-SUP-001',
            'purchase_date' => now()->toDateString(),
            'items' => [[
                'inventory_item_uuid' => $item->uuid,
                'description' => 'Audit Material',
                'quantity' => 2,
                'unit_price' => 15,
            ]],
        ])->assertCreated()->json('data');

        $supplierPayment = $this->postJson('/api/supplier-payments', [
            'supplier_uuid' => $supplier['uuid'],
            'purchase_uuid' => $purchase['uuid'],
            'payment_date' => now()->toDateString(),
            'payment_method' => 'cash',
            'amount' => 10,
        ])->assertCreated()->json('data');

        $this->putJson('/api/supplier-payments/'.$supplierPayment['uuid'], [
            'notes' => 'Voucher checked',
            'reason' => 'Voucher note added',
            'sync_version' => $supplierPayment['sync_version'],
        ])->assertOk();

        $this->deleteJson('/api/supplier-payments/'.$supplierPayment['uuid'], [
            'reason' => 'Duplicate supplier payment',
        ])->assertOk();

        $voided = AuditLog::query()->where('event', 'supplier_payments.voided')->firstOrFail();
        $this->assertSame('Duplicate supplier payment', $voided->properties['reason']);
        $this->assertEquals(10.0, $voided->properties['before']['amount']);
        $this->assertNotNull($voided->properties['after']['deleted_at']);

        $this->getJson('/api/suppliers/'.$supplier['uuid'].'/audit')
            ->assertOk()
            ->assertJsonFragment(['event' => 'suppliers.updated'])
            ->assertJsonFragment(['event' => 'purchases.created'])
            ->assertJsonFragment(['event' => 'supplier_payments.voided']);
    }

    public function test_financial_report_export_and_download_are_audited(): void
    {
        Storage::fake('local');
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $export = $this->postJson('/api/reports/export', [
            'report' => 'invoice_payment_reconciliation',
            'format' => 'xlsx',
            'filters' => ['group_by' => 'day'],
        ])->assertAccepted()->json('data');

        $completed = ReportExport::query()->where('uuid', $export['export_id'])->firstOrFail();
        $this->get('/api/reports/exports/'.$completed->uuid.'/download')->assertOk();

        $this->assertDatabaseHas('audit_logs', ['event' => 'report.export.queued']);
        $this->assertDatabaseHas('audit_logs', ['event' => 'report.export.completed']);
        $this->assertDatabaseHas('audit_logs', ['event' => 'report.export.downloaded']);
    }
}
