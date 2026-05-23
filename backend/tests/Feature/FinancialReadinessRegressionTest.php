<?php

namespace Tests\Feature;

use App\Models\InventoryItem;
use App\Models\Invoice;
use App\Models\Payment;
use App\Models\Permission;
use App\Models\Purchase;
use App\Models\Role;
use App\Models\Supplier;
use App\Models\User;
use App\Support\Permissions\PermissionKey;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Storage;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class FinancialReadinessRegressionTest extends TestCase
{
    use RefreshDatabase;

    public function test_patient_invoice_payment_lifecycle_enforces_balances_and_exports(): void
    {
        $this->seed();
        Sanctum::actingAs($this->admin());

        $patient = $this->patient('FIN-READY-001');

        $invoice = $this->postJson('/api/invoices', [
            'patient_uuid' => $patient->uuid,
            'invoice_date' => now()->toDateString(),
            'discount_type' => 'fixed',
            'discount_value' => 10,
            'tax_value' => 5,
            'items' => [
                ['description' => 'Exam', 'quantity' => 1, 'unit_price' => 50],
                ['description' => 'Filling', 'quantity' => 2, 'unit_price' => 30],
            ],
        ])
            ->assertCreated()
            ->assertJsonPath('data.subtotal', 110)
            ->assertJsonPath('data.total', 105)
            ->assertJsonPath('data.paid_amount', 0)
            ->assertJsonPath('data.remaining_amount', 105)
            ->assertJsonPath('data.status', 'unpaid')
            ->json('data');

        $partial = $this->postJson("/api/invoices/{$invoice['uuid']}/payments", [
            'amount' => 45,
            'payment_method' => 'cash',
            'payment_date' => now()->toDateString(),
            'reference_number' => 'RCT-READY-001',
        ])
            ->assertCreated()
            ->assertJsonPath('data.amount', 45)
            ->json('data');

        $this->assertDatabaseHas('invoices', [
            'uuid' => $invoice['uuid'],
            'paid_amount' => 45,
            'remaining_amount' => 60,
            'status' => 'partially_paid',
        ]);

        $full = $this->postJson("/api/invoices/{$invoice['uuid']}/payments", [
            'amount' => 60,
            'payment_method' => 'cash',
            'payment_date' => now()->toDateString(),
            'reference_number' => 'RCT-READY-002',
        ])
            ->assertCreated()
            ->json('data');

        $this->assertDatabaseHas('invoices', [
            'uuid' => $invoice['uuid'],
            'paid_amount' => 105,
            'remaining_amount' => 0,
            'status' => 'paid',
        ]);

        $this->postJson("/api/invoices/{$invoice['uuid']}/payments", [
            'amount' => 1,
            'payment_method' => 'cash',
            'payment_date' => now()->toDateString(),
        ])->assertUnprocessable();

        $this->deleteJson("/api/payments/{$full['uuid']}", [
            'reason' => 'Regression check rollback to partial balance',
        ])->assertOk();

        $this->assertSoftDeleted('payments', ['uuid' => $full['uuid']]);
        $this->assertDatabaseHas('invoices', [
            'uuid' => $invoice['uuid'],
            'paid_amount' => 45,
            'remaining_amount' => 60,
            'status' => 'partially_paid',
        ]);

        $this->putJson("/api/invoices/{$invoice['uuid']}", [
            'discount_type' => 'fixed',
            'discount_value' => 20,
            'sync_version' => Invoice::query()->where('uuid', $invoice['uuid'])->value('sync_version'),
        ])->assertUnprocessable();

        $pdf = $this->getJson("/api/invoices/{$invoice['uuid']}/pdf")
            ->assertOk()
            ->assertJsonPath('data.mime_type', 'application/pdf')
            ->json('data');

        $this->assertNotEmpty(base64_decode($pdf['content_base64'], true));
        $this->assertDatabaseHas('journal_entries', ['type' => 'invoice']);
        $this->assertDatabaseHas('journal_entries', ['type' => 'payment']);
        $this->assertDatabaseHas('audit_logs', ['event' => 'payments.deleted']);
        $this->assertDatabaseHas('payments', ['uuid' => $partial['uuid'], 'amount' => 45]);
    }

    public function test_invoice_validation_and_unpaid_invoice_update_policy_are_enforced(): void
    {
        $this->seed();
        Sanctum::actingAs($this->admin());

        $patient = $this->patient('FIN-READY-002');

        $this->postJson('/api/invoices', [
            'patient_uuid' => $patient->uuid,
            'discount_type' => 'fixed',
            'discount_value' => 200,
            'items' => [['description' => 'Invalid discount', 'quantity' => 1, 'unit_price' => 100]],
        ])->assertUnprocessable();

        $this->postJson('/api/invoices', [
            'patient_uuid' => $patient->uuid,
            'items' => [['description' => 'Negative price', 'quantity' => 1, 'unit_price' => -1]],
        ])->assertUnprocessable();

        $invoice = $this->postJson('/api/invoices', [
            'patient_uuid' => $patient->uuid,
            'items' => [['description' => 'Unpaid editable', 'quantity' => 1, 'unit_price' => 100]],
        ])->assertCreated()->json('data');

        $updated = $this->putJson("/api/invoices/{$invoice['uuid']}", [
            'discount_type' => 'fixed',
            'discount_value' => 15,
            'items' => [['description' => 'Unpaid editable', 'quantity' => 2, 'unit_price' => 80]],
            'reason' => 'Unpaid invoice correction',
            'sync_version' => $invoice['sync_version'],
        ])
            ->assertOk()
            ->assertJsonPath('data.subtotal', 160)
            ->assertJsonPath('data.total', 145)
            ->assertJsonPath('data.remaining_amount', 145)
            ->json('data');

        $this->assertDatabaseHas('audit_logs', ['event' => 'invoices.updated']);
        $this->assertDatabaseHas('journal_entries', ['type' => 'invoice_update_reversal']);
        $this->assertDatabaseHas('journal_entries', ['type' => 'invoice_update']);

        $payment = $this->postJson("/api/invoices/{$updated['uuid']}/payments", [
            'amount' => 10,
            'payment_method' => 'cash',
            'payment_date' => now()->toDateString(),
        ])->assertCreated()->json('data');

        $this->postJson('/api/payments', [
            'patient_uuid' => $patient->uuid,
            'invoice_uuid' => $updated['uuid'],
            'amount' => -5,
            'payment_method' => 'cash',
        ])->assertUnprocessable();

        $this->putJson("/api/invoices/{$updated['uuid']}", [
            'items' => [['description' => 'Should be blocked', 'quantity' => 1, 'unit_price' => 20]],
            'sync_version' => Invoice::query()->where('uuid', $updated['uuid'])->value('sync_version'),
        ])->assertUnprocessable();

        $this->assertDatabaseHas('payments', ['uuid' => $payment['uuid'], 'amount' => 10]);
    }

    public function test_purchase_supplier_payment_supplier_balance_and_transaction_rollbacks(): void
    {
        $this->seed();
        Sanctum::actingAs($this->admin());

        $supplier = $this->postJson('/api/suppliers', [
            'name' => 'Readiness Supplier',
            'opening_balance' => 20,
            'status' => 'active',
        ])
            ->assertCreated()
            ->assertJsonPath('data.current_balance', 20)
            ->json('data');

        $item = InventoryItem::query()->create([
            'name' => 'Readiness Material',
            'unit' => 'box',
            'quantity_on_hand' => 5,
            'minimum_quantity' => 1,
            'purchase_price' => 10,
            'status' => 'active',
        ]);

        $purchase = $this->postJson('/api/purchases', [
            'supplier_uuid' => $supplier['uuid'],
            'supplier_invoice_number' => 'SUP-READY-001',
            'purchase_date' => now()->toDateString(),
            'due_date' => now()->addDays(10)->toDateString(),
            'tax_value' => 5,
            'items' => [[
                'inventory_item_uuid' => $item->uuid,
                'description' => 'Readiness Material',
                'quantity' => 4,
                'unit_price' => 25,
            ]],
        ])
            ->assertCreated()
            ->assertJsonPath('data.subtotal', 100)
            ->assertJsonPath('data.total', 105)
            ->assertJsonPath('data.paid_amount', 0)
            ->assertJsonPath('data.remaining_amount', 105)
            ->assertJsonPath('data.status', 'unpaid')
            ->json('data');

        $this->assertDatabaseHas('inventory_items', ['id' => $item->id, 'quantity_on_hand' => 9]);
        $this->assertDatabaseHas('suppliers', ['uuid' => $supplier['uuid'], 'current_balance' => 125]);
        $this->assertDatabaseHas('journal_entries', ['type' => 'purchase', 'source_id' => $purchase['id']]);

        $this->postJson('/api/supplier-payments', [
            'supplier_uuid' => $supplier['uuid'],
            'purchase_uuid' => $purchase['uuid'],
            'payment_date' => now()->toDateString(),
            'payment_method' => 'cash',
            'reference_number' => 'SPAY-READY-001',
            'amount' => 40,
        ])
            ->assertCreated()
            ->assertJsonPath('data.amount', 40);

        $this->assertDatabaseHas('purchases', [
            'uuid' => $purchase['uuid'],
            'paid_amount' => 40,
            'remaining_amount' => 65,
            'status' => 'partially_paid',
        ]);
        $this->assertDatabaseHas('suppliers', ['uuid' => $supplier['uuid'], 'current_balance' => 85]);

        $this->deleteJson("/api/suppliers/{$supplier['uuid']}")->assertUnprocessable();

        $this->postJson('/api/purchases', [
            'supplier_uuid' => $supplier['uuid'],
            'supplier_invoice_number' => 'SUP-READY-001',
            'purchase_date' => now()->toDateString(),
            'items' => [[
                'inventory_item_uuid' => $item->uuid,
                'description' => 'Duplicate supplier invoice',
                'quantity' => 1,
                'unit_price' => 25,
            ]],
        ])->assertUnprocessable();

        $quantityBeforeFailedPurchase = InventoryItem::query()->whereKey($item->id)->value('quantity_on_hand');
        $balanceBeforeFailedPurchase = Supplier::query()->where('uuid', $supplier['uuid'])->value('current_balance');

        $this->postJson('/api/purchases', [
            'supplier_uuid' => $supplier['uuid'],
            'supplier_invoice_number' => 'SUP-READY-ROLLBACK',
            'purchase_date' => now()->toDateString(),
            'paid_amount' => 999,
            'items' => [[
                'inventory_item_uuid' => $item->uuid,
                'description' => 'Rollback material',
                'quantity' => 3,
                'unit_price' => 10,
            ]],
        ])->assertUnprocessable();

        $this->assertDatabaseMissing('purchases', ['supplier_invoice_number' => 'SUP-READY-ROLLBACK']);
        $this->assertDatabaseHas('inventory_items', ['id' => $item->id, 'quantity_on_hand' => $quantityBeforeFailedPurchase]);
        $this->assertDatabaseHas('suppliers', ['uuid' => $supplier['uuid'], 'current_balance' => $balanceBeforeFailedPurchase]);
        $this->assertDatabaseMissing('inventory_movements', ['inventory_item_id' => $item->id, 'quantity' => 3, 'type' => 'purchase']);
    }

    public function test_financial_permissions_reports_exports_and_reconciliation_are_enforced(): void
    {
        Storage::fake('local');
        $this->seed();
        Sanctum::actingAs($this->admin());

        $patient = $this->patient('FIN-READY-003');
        $invoice = $this->postJson('/api/invoices', [
            'patient_uuid' => $patient->uuid,
            'invoice_date' => now()->toDateString(),
            'items' => [['description' => 'Report reconciled service', 'quantity' => 1, 'unit_price' => 150]],
        ])->assertCreated()->json('data');

        $this->postJson("/api/invoices/{$invoice['uuid']}/payments", [
            'amount' => 100,
            'payment_method' => 'cash',
            'payment_date' => now()->toDateString(),
        ])->assertCreated();

        $reconciliation = $this->getJson('/api/reports/invoice-payment-reconciliation')
            ->assertOk()
            ->assertJsonPath('data.summary.invoice_total', 150)
            ->assertJsonPath('data.summary.payment_total', 100)
            ->assertJsonPath('data.summary.stored_remaining_amount', 50)
            ->assertJsonPath('data.summary.calculated_remaining_amount', 50)
            ->assertJsonPath('data.summary.remaining_variance', 0)
            ->assertJsonPath('data.summary.mismatch_count', 0)
            ->json('data');

        $this->assertCount(1, $reconciliation['rows']);

        $export = $this->postJson('/api/reports/export', [
            'report' => 'invoice_payment_reconciliation',
            'format' => 'xlsx',
            'filters' => ['group_by' => 'day'],
        ])
            ->assertAccepted()
            ->assertJsonPath('data.status', 'queued')
            ->json('data');

        $this->get("/api/reports/exports/{$export['export_id']}/download")
            ->assertOk()
            ->assertHeader('Content-Type', 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet');

        $this->deleteJson("/api/invoices/{$invoice['uuid']}")->assertUnprocessable();

        Sanctum::actingAs($this->userWithPermissions('Financial Readiness Limited', [
            PermissionKey::FINANCE_VIEW,
            PermissionKey::REPORTS_VIEW,
        ]));

        $this->deleteJson("/api/invoices/{$invoice['uuid']}")->assertForbidden();
        $this->getJson('/api/reports/financial-summary')->assertForbidden();
        $this->postJson('/api/reports/export', [
            'report' => 'invoice_payment_reconciliation',
            'format' => 'xlsx',
        ])->assertForbidden();
    }

    private function admin(): User
    {
        return User::query()->where('email', 'admin@example.com')->firstOrFail();
    }

    private function patient(string $fileNumber)
    {
        return \App\Models\Patient::query()->create([
            'file_number' => $fileNumber,
            'full_name' => 'Readiness Patient '.$fileNumber,
            'phone' => '+9665'.substr(preg_replace('/\D/', '', $fileNumber), -8),
            'status' => 'active',
        ]);
    }

    private function userWithPermissions(string $roleName, array $permissionKeys): User
    {
        $role = Role::query()->create(['name' => $roleName]);
        $role->permissions()->sync(
            Permission::query()
                ->whereIn('key', $permissionKeys)
                ->pluck('id')
                ->all(),
        );

        return User::factory()->create(['role_id' => $role->id]);
    }
}
