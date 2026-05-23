<?php

namespace Tests\Feature;

use App\Models\Cashbox;
use App\Models\InventoryCategory;
use App\Models\InventoryItem;
use App\Models\Permission;
use App\Models\Role;
use App\Models\Supplier;
use App\Models\User;
use App\Support\Permissions\PermissionKey;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class InventoryPurchasesModuleTest extends TestCase
{
    use RefreshDatabase;

    public function test_admin_can_manage_inventory_suppliers_purchases_movements_and_reports(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $supplier = $this->postJson('/api/suppliers', [
            'name' => 'Dental Supplies Co.',
            'contact_name' => 'Supply Manager',
            'phone' => '+966500004001',
            'email' => 'supplies@example.com',
            'opening_balance' => 25,
        ])
            ->assertCreated()
            ->assertJsonPath('data.current_balance', 25)
            ->json('data');

        $this->assertDatabaseHas('audit_logs', ['event' => 'suppliers.created']);
        $category = InventoryCategory::query()->where('code', 'restoratives')->firstOrFail();

        $item = $this->postJson('/api/inventory-items', [
            'name' => 'Composite A2',
            'category_code' => $category->code,
            'supplier_uuid' => $supplier['uuid'],
            'sku' => 'COMP-A2',
            'barcode' => '628100000001',
            'unit' => 'syringe',
            'quantity_on_hand' => 3,
            'minimum_quantity' => 8,
            'expiry_date' => now()->addDays(20)->toISOString(),
            'purchase_price' => 45,
            'selling_price' => 80,
            'storage_location' => 'Cabinet 2',
            'branch_id' => 1,
        ])
            ->assertCreated()
            ->assertJsonPath('data.name', 'Composite A2')
            ->assertJsonPath('data.is_low_stock', true)
            ->assertJsonPath('data.is_expiring_soon', true)
            ->json('data');

        $this->assertDatabaseHas('inventory_movements', ['type' => 'opening', 'quantity' => 3]);
        $this->assertDatabaseHas('audit_logs', ['event' => 'inventory_items.created']);

        $purchase = $this->postJson('/api/purchases', [
            'supplier_uuid' => $supplier['uuid'],
            'branch_id' => 1,
            'supplier_invoice_number' => 'SUP-INV-1',
            'due_date' => now()->addDays(30)->toISOString(),
            'tax_value' => 5,
            'paid_amount' => 40,
            'items' => [
                [
                    'inventory_item_uuid' => $item['uuid'],
                    'description' => 'Composite A2 refill',
                    'quantity' => 10,
                    'unit_price' => 45,
                    'expiry_date' => now()->addDays(20)->toISOString(),
                ],
            ],
        ])
            ->assertCreated()
            ->assertJsonPath('data.subtotal', 450)
            ->assertJsonPath('data.total_amount', 455)
            ->assertJsonPath('data.total', 455)
            ->assertJsonPath('data.paid_amount', 40)
            ->assertJsonPath('data.remaining_amount', 415)
            ->assertJsonPath('data.status', 'partially_paid')
            ->json('data');

        $this->assertStringStartsWith('PUR-', $purchase['purchase_number']);
        $this->assertDatabaseHas('inventory_items', [
            'uuid' => $item['uuid'],
            'quantity_on_hand' => 13,
            'purchase_price' => 45,
        ]);
        $this->assertDatabaseHas('suppliers', [
            'uuid' => $supplier['uuid'],
            'current_balance' => 440,
        ]);
        $this->assertDatabaseHas('inventory_movements', ['type' => 'purchase', 'quantity' => 10]);
        $this->assertDatabaseHas('supplier_payments', [
            'purchase_id' => $purchase['id'],
            'amount' => 40,
        ]);
        $this->assertDatabaseHas('journal_entries', ['source_id' => $purchase['id'], 'type' => 'purchase']);

        $this->postJson("/api/inventory-items/{$item['uuid']}/adjustments", [
            'quantity_change' => -2,
            'reason' => 'damage',
            'notes' => 'Damaged package',
        ])
            ->assertOk()
            ->assertJsonPath('data.quantity_on_hand', 11);

        $this->postJson("/api/inventory-items/{$item['uuid']}/transfers", [
            'from_branch_id' => 1,
            'to_branch_id' => 2,
            'quantity' => 4,
            'notes' => 'Branch request',
        ])
            ->assertOk()
            ->assertJsonPath('data.quantity_on_hand', 7);

        $destinationItem = InventoryItem::query()
            ->where('branch_id', 2)
            ->where('sku', 'COMP-A2-B2')
            ->firstOrFail();
        $this->assertSame(4.0, (float) $destinationItem->quantity_on_hand);
        $this->assertDatabaseHas('inventory_movements', [
            'inventory_item_id' => $destinationItem->id,
            'branch_id' => 2,
            'type' => 'transfer_in',
            'quantity' => 4,
            'balance_after' => 4,
        ]);

        $this->getJson("/api/inventory-items/{$item['uuid']}/movements")
            ->assertOk()
            ->assertJsonFragment(['type' => 'transfer_out'])
            ->assertJsonFragment(['type' => 'adjustment']);

        $this->getJson('/api/inventory-dashboard')
            ->assertOk()
            ->assertJsonPath('data.total_items', 2)
            ->assertJsonPath('data.stock_value', 495);

        $this->getJson('/api/inventory-reports/low-stock')
            ->assertOk()
            ->assertJsonFragment(['uuid' => $item['uuid']]);

        $this->getJson('/api/inventory-reports/expiring-soon')
            ->assertOk()
            ->assertJsonFragment(['uuid' => $item['uuid']]);

        $this->getJson('/api/inventory-reports/purchase-summary')
            ->assertOk()
            ->assertJsonPath('data.total', 455);

        $this->getJson('/api/inventory-reports/supplier-balances')
            ->assertOk()
            ->assertJsonFragment(['supplier_uuid' => $supplier['uuid']])
            ->assertJsonFragment(['balance' => 440]);

        $this->getJson('/api/inventory-reports/stock-valuation')
            ->assertOk()
            ->assertJsonPath('data.total_value', 495);

        $this->deleteJson("/api/inventory-items/{$item['uuid']}")
            ->assertOk()
            ->assertJsonPath('message', 'Inventory item archived.');

        $this->assertSoftDeleted('inventory_items', ['uuid' => $item['uuid']]);
    }

    public function test_branch_transfer_moves_stock_to_existing_destination_item(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $source = InventoryItem::query()->create([
            'name' => 'Endo File',
            'sku' => 'ENDO-FILE',
            'unit' => 'pack',
            'quantity_on_hand' => 6,
            'minimum_quantity' => 1,
            'purchase_price' => 20,
            'branch_id' => 1,
        ]);
        $destination = InventoryItem::query()->create([
            'name' => 'Endo File',
            'sku' => 'ENDO-FILE-B2',
            'unit' => 'pack',
            'quantity_on_hand' => 2,
            'minimum_quantity' => 1,
            'purchase_price' => 20,
            'branch_id' => 2,
        ]);

        $this->postJson("/api/inventory-items/{$source->uuid}/transfers", [
            'from_branch_id' => 1,
            'to_branch_id' => 2,
            'quantity' => 3,
            'notes' => 'Move existing stock',
        ])
            ->assertOk()
            ->assertJsonPath('data.quantity_on_hand', 3);

        $this->assertDatabaseHas('inventory_items', [
            'id' => $source->id,
            'quantity_on_hand' => 3,
        ]);
        $this->assertDatabaseHas('inventory_items', [
            'id' => $destination->id,
            'quantity_on_hand' => 5,
        ]);
        $this->assertDatabaseCount('branch_transfers', 1);
        $this->assertDatabaseHas('inventory_movements', [
            'inventory_item_id' => $source->id,
            'branch_id' => 1,
            'type' => 'transfer_out',
            'quantity' => -3,
            'balance_after' => 3,
        ]);
        $this->assertDatabaseHas('inventory_movements', [
            'inventory_item_id' => $destination->id,
            'branch_id' => 2,
            'type' => 'transfer_in',
            'quantity' => 3,
            'balance_after' => 5,
        ]);
    }

    public function test_branch_transfer_rejects_insufficient_quantity_same_branch_and_source_mismatch(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $item = InventoryItem::query()->create([
            'name' => 'Suture',
            'sku' => 'SUTURE-TEST',
            'unit' => 'box',
            'quantity_on_hand' => 2,
            'minimum_quantity' => 1,
            'purchase_price' => 8,
            'branch_id' => 1,
        ]);

        $this->postJson("/api/inventory-items/{$item->uuid}/transfers", [
            'from_branch_id' => 1,
            'to_branch_id' => 2,
            'quantity' => 3,
        ])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['quantity']);

        $this->postJson("/api/inventory-items/{$item->uuid}/transfers", [
            'from_branch_id' => 1,
            'to_branch_id' => 1,
            'quantity' => 1,
        ])
            ->assertUnprocessable();

        $this->postJson("/api/inventory-items/{$item->uuid}/transfers", [
            'from_branch_id' => 2,
            'to_branch_id' => 3,
            'quantity' => 1,
        ])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['from_branch_id']);

        $this->assertDatabaseMissing('branch_transfers', ['inventory_item_id' => $item->id]);
        $this->assertDatabaseMissing('inventory_movements', ['type' => 'transfer_in']);
        $this->assertDatabaseHas('inventory_items', [
            'id' => $item->id,
            'quantity_on_hand' => 2,
        ]);
    }

    public function test_inventory_permissions_control_write_routes(): void
    {
        $this->seed();

        $role = Role::query()->create(['name' => 'Inventory Viewer']);
        $permissionIds = Permission::query()
            ->whereIn('key', [
                PermissionKey::INVENTORY_VIEW,
                PermissionKey::PURCHASES_VIEW,
                PermissionKey::SUPPLIERS_VIEW,
            ])
            ->pluck('id')
            ->all();
        $role->permissions()->sync($permissionIds);
        $user = User::factory()->create(['role_id' => $role->id]);
        $item = InventoryItem::query()->create([
            'name' => 'Gloves',
            'unit' => 'box',
            'quantity_on_hand' => 1,
            'minimum_quantity' => 10,
            'purchase_price' => 20,
        ]);
        $purchase = \App\Models\Purchase::query()->create([
            'purchase_number' => 'PUR-PERM-001',
            'purchase_date' => now(),
            'subtotal' => 10,
            'total' => 10,
            'remaining_amount' => 10,
            'status' => 'unpaid',
        ]);

        Sanctum::actingAs($user);

        $this->getJson('/api/inventory-items')->assertOk();
        $this->postJson('/api/inventory-items', [
            'name' => 'Mask',
            'unit' => 'box',
        ])->assertForbidden();
        $this->postJson("/api/inventory-items/{$item->uuid}/adjustments", [
            'quantity_change' => 1,
            'reason' => 'other',
        ])->assertForbidden();
        $this->postJson('/api/suppliers', [
            'name' => 'Blocked Supplier',
        ])->assertForbidden();
        $this->postJson('/api/purchases', [
            'items' => [
                [
                    'description' => 'Blocked',
                    'quantity' => 1,
                    'unit_price' => 1,
                ],
            ],
        ])->assertForbidden();
        $this->putJson("/api/purchases/{$purchase->uuid}", [
            'notes' => 'Blocked update',
        ])->assertForbidden();
        $this->deleteJson("/api/purchases/{$purchase->uuid}")->assertForbidden();
    }

    public function test_supplier_update_requires_supplier_update_permission(): void
    {
        $this->seed();

        $supplier = Supplier::query()->create([
            'name' => 'Original Supplier',
            'opening_balance' => 0,
            'current_balance' => 0,
        ]);
        $createOnlyRole = Role::query()->create(['name' => 'Supplier Creator']);
        $createPermission = Permission::query()->where('key', PermissionKey::SUPPLIERS_CREATE)->firstOrFail();
        $createOnlyRole->permissions()->sync([$createPermission->id]);
        $createOnlyUser = User::factory()->create(['role_id' => $createOnlyRole->id]);
        Sanctum::actingAs($createOnlyUser);

        $this->putJson("/api/suppliers/{$supplier->uuid}", [
            'name' => 'Blocked Rename',
        ])->assertForbidden();

        $updateRole = Role::query()->create(['name' => 'Supplier Updater']);
        $updatePermission = Permission::query()->where('key', PermissionKey::SUPPLIERS_UPDATE)->firstOrFail();
        $updateRole->permissions()->sync([$updatePermission->id]);
        $updateUser = User::factory()->create(['role_id' => $updateRole->id]);
        Sanctum::actingAs($updateUser);

        $this->putJson("/api/suppliers/{$supplier->uuid}", [
            'name' => 'Updated Supplier',
        ])
            ->assertOk()
            ->assertJsonPath('data.name', 'Updated Supplier');
    }

    public function test_purchase_numbers_are_sequence_backed_and_unique(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $supplier = $this->postJson('/api/suppliers', [
            'name' => 'Purchase Sequence Supplier',
        ])->assertCreated()->json('data');
        $period = now()->format('Ymd');

        $firstPurchase = $this->postJson('/api/purchases', [
            'supplier_uuid' => $supplier['uuid'],
            'items' => [[
                'description' => 'First sequence purchase',
                'quantity' => 1,
                'unit_price' => 10,
            ]],
        ])->assertCreated()->json('data');

        $secondPurchase = $this->postJson('/api/purchases', [
            'supplier_uuid' => $supplier['uuid'],
            'items' => [[
                'description' => 'Second sequence purchase',
                'quantity' => 1,
                'unit_price' => 20,
            ]],
        ])->assertCreated()->json('data');

        $this->assertSame("PUR-{$period}-00001", $firstPurchase['purchase_number']);
        $this->assertSame("PUR-{$period}-00002", $secondPurchase['purchase_number']);
        $this->assertSame(2, DB::table('purchases')->distinct()->count('purchase_number'));
        $this->assertDatabaseHas('document_sequences', [
            'sequence_key' => "pur:{$period}",
            'current_value' => 2,
        ]);
    }

    public function test_supplier_payments_update_purchase_supplier_balance_cash_and_statement(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $cashbox = Cashbox::query()->where('name', 'Main Cashbox')->firstOrFail();
        $supplier = $this->postJson('/api/suppliers', [
            'name' => 'Supplier Payment Co.',
        ])->assertCreated()->json('data');

        $purchase = $this->postJson('/api/purchases', [
            'supplier_uuid' => $supplier['uuid'],
            'items' => [[
                'description' => 'Dental materials',
                'quantity' => 1,
                'unit_price' => 100,
            ]],
        ])
            ->assertCreated()
            ->assertJsonPath('data.total', 100)
            ->assertJsonPath('data.paid_amount', 0)
            ->assertJsonPath('data.remaining_amount', 100)
            ->assertJsonPath('data.status', 'unpaid')
            ->json('data');

        $partialPayment = $this->postJson('/api/supplier-payments', [
            'supplier_uuid' => $supplier['uuid'],
            'purchase_uuid' => $purchase['uuid'],
            'amount' => 40,
            'payment_method' => 'cash',
            'cashbox_uuid' => $cashbox->uuid,
            'payment_date' => now()->toISOString(),
        ])
            ->assertCreated()
            ->assertJsonPath('data.amount', 40)
            ->assertJsonPath('data.purchase_uuid', $purchase['uuid'])
            ->assertJsonPath('data.supplier_uuid', $supplier['uuid'])
            ->json('data');

        $this->assertStringStartsWith('SPAY-', $partialPayment['reference_number']);
        $this->assertDatabaseHas('purchases', [
            'uuid' => $purchase['uuid'],
            'paid_amount' => 40,
            'remaining_amount' => 60,
            'status' => 'partially_paid',
        ]);
        $this->assertDatabaseHas('suppliers', [
            'uuid' => $supplier['uuid'],
            'current_balance' => 60,
        ]);
        $this->assertDatabaseHas('cashboxes', [
            'uuid' => $cashbox->uuid,
            'current_balance' => -40,
        ]);
        $this->assertDatabaseHas('journal_entries', ['type' => 'supplier_payment']);
        $this->assertDatabaseHas('audit_logs', ['event' => 'supplier_payments.created']);

        $fullPayment = $this->postJson('/api/supplier-payments', [
            'purchase_uuid' => $purchase['uuid'],
            'amount' => 60,
            'payment_method' => 'cash',
            'cashbox_uuid' => $cashbox->uuid,
            'payment_date' => now()->toISOString(),
        ])
            ->assertCreated()
            ->assertJsonPath('data.amount', 60)
            ->json('data');

        $this->assertDatabaseHas('purchases', [
            'uuid' => $purchase['uuid'],
            'paid_amount' => 100,
            'remaining_amount' => 0,
            'status' => 'paid',
        ]);
        $this->assertDatabaseHas('suppliers', [
            'uuid' => $supplier['uuid'],
            'current_balance' => 0,
        ]);

        $this->postJson('/api/supplier-payments', [
            'purchase_uuid' => $purchase['uuid'],
            'amount' => 0.01,
            'payment_method' => 'cash',
            'cashbox_uuid' => $cashbox->uuid,
        ])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['amount']);

        $this->getJson("/api/suppliers/{$supplier['uuid']}/statement")
            ->assertOk()
            ->assertJsonFragment(['reference' => $purchase['purchase_number']])
            ->assertJsonFragment(['reference' => $partialPayment['reference_number']])
            ->assertJsonFragment(['reference' => $fullPayment['reference_number']]);

        $this->deleteJson("/api/supplier-payments/{$partialPayment['uuid']}")
            ->assertOk()
            ->assertJsonPath('message', 'Supplier payment voided.');

        $this->assertSoftDeleted('supplier_payments', ['uuid' => $partialPayment['uuid']]);
        $this->assertDatabaseHas('purchases', [
            'uuid' => $purchase['uuid'],
            'paid_amount' => 60,
            'remaining_amount' => 40,
            'status' => 'partially_paid',
        ]);
        $this->assertDatabaseHas('suppliers', [
            'uuid' => $supplier['uuid'],
            'current_balance' => 40,
        ]);
        $this->assertDatabaseHas('cashboxes', [
            'uuid' => $cashbox->uuid,
            'current_balance' => -60,
        ]);
        $this->assertDatabaseHas('journal_entries', ['type' => 'supplier_payment_void']);
        $this->assertDatabaseHas('audit_logs', ['event' => 'supplier_payments.voided']);

        $this->getJson('/api/supplier-payments?supplier_uuid='.$supplier['uuid'])
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.uuid', $fullPayment['uuid']);
    }

    public function test_deferred_purchase_posts_inventory_and_accounts_payable_journal(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $supplier = $this->postJson('/api/suppliers', [
            'name' => 'Deferred Purchase Supplier',
        ])->assertCreated()->json('data');

        $purchase = $this->postJson('/api/purchases', [
            'supplier_uuid' => $supplier['uuid'],
            'supplier_invoice_number' => 'DEFERRED-001',
            'due_date' => now()->addDays(15)->toISOString(),
            'items' => [[
                'description' => 'Deferred materials',
                'quantity' => 2,
                'unit_price' => 75,
            ]],
        ])
            ->assertCreated()
            ->assertJsonPath('data.total_amount', 150)
            ->assertJsonPath('data.paid_amount', 0)
            ->assertJsonPath('data.remaining_amount', 150)
            ->assertJsonPath('data.status', 'unpaid')
            ->json('data');

        $this->assertDatabaseHas('suppliers', [
            'uuid' => $supplier['uuid'],
            'current_balance' => 150,
        ]);
        $this->assertSame(150.0, $this->journalNet(\App\Models\Purchase::class, $purchase['id'], '1200'));
        $this->assertSame(-150.0, $this->journalNet(\App\Models\Purchase::class, $purchase['id'], '2100'));
        $this->assertDatabaseMissing('supplier_payments', ['purchase_id' => $purchase['id']]);
    }

    public function test_partial_and_full_paid_purchases_create_real_supplier_payments(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $cashbox = Cashbox::query()->where('name', 'Main Cashbox')->firstOrFail();
        $supplier = $this->postJson('/api/suppliers', [
            'name' => 'Paid Purchase Supplier',
        ])->assertCreated()->json('data');

        $partial = $this->postJson('/api/purchases', [
            'supplier_uuid' => $supplier['uuid'],
            'supplier_invoice_number' => 'PARTIAL-001',
            'paid_amount' => 30,
            'payment_method' => 'cash',
            'cashbox_uuid' => $cashbox->uuid,
            'items' => [[
                'description' => 'Partially paid materials',
                'quantity' => 1,
                'unit_price' => 100,
            ]],
        ])
            ->assertCreated()
            ->assertJsonPath('data.paid_amount', 30)
            ->assertJsonPath('data.remaining_amount', 70)
            ->assertJsonPath('data.status', 'partially_paid')
            ->json('data');

        $full = $this->postJson('/api/purchases', [
            'supplier_uuid' => $supplier['uuid'],
            'supplier_invoice_number' => 'FULL-001',
            'paid_amount' => 80,
            'payment_method' => 'cash',
            'cashbox_uuid' => $cashbox->uuid,
            'items' => [[
                'description' => 'Fully paid materials',
                'quantity' => 1,
                'unit_price' => 80,
            ]],
        ])
            ->assertCreated()
            ->assertJsonPath('data.paid_amount', 80)
            ->assertJsonPath('data.remaining_amount', 0)
            ->assertJsonPath('data.status', 'paid')
            ->json('data');

        $this->assertDatabaseHas('supplier_payments', ['purchase_id' => $partial['id'], 'amount' => 30]);
        $this->assertDatabaseHas('supplier_payments', ['purchase_id' => $full['id'], 'amount' => 80]);
        $this->assertDatabaseHas('suppliers', [
            'uuid' => $supplier['uuid'],
            'current_balance' => 70,
        ]);
        $this->assertDatabaseHas('cashboxes', [
            'uuid' => $cashbox->uuid,
            'current_balance' => -110,
        ]);
        $this->assertSame(100.0, $this->journalNet(\App\Models\Purchase::class, $partial['id'], '1200'));
        $this->assertSame(-100.0, $this->journalNet(\App\Models\Purchase::class, $partial['id'], '2100'));
    }

    public function test_supplier_invoice_number_cannot_repeat_for_same_supplier(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $supplier = $this->postJson('/api/suppliers', [
            'name' => 'Duplicate Invoice Supplier',
        ])->assertCreated()->json('data');

        $payload = [
            'supplier_uuid' => $supplier['uuid'],
            'supplier_invoice_number' => 'DUP-SUP-001',
            'items' => [[
                'description' => 'Materials',
                'quantity' => 1,
                'unit_price' => 10,
            ]],
        ];

        $this->postJson('/api/purchases', $payload)->assertCreated();
        $this->postJson('/api/purchases', $payload)
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['supplier_invoice_number']);
    }

    public function test_unpaid_purchase_can_be_financially_updated_with_inventory_and_journal_reversal(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $supplier = $this->postJson('/api/suppliers', [
            'name' => 'Purchase Update Supplier',
        ])->assertCreated()->json('data');
        $item = $this->postJson('/api/inventory-items', [
            'name' => 'Update Material',
            'unit' => 'box',
            'quantity_on_hand' => 0,
            'purchase_price' => 1,
        ])->assertCreated()->json('data');

        $purchase = $this->postJson('/api/purchases', [
            'supplier_uuid' => $supplier['uuid'],
            'supplier_invoice_number' => 'UPD-001',
            'items' => [[
                'inventory_item_uuid' => $item['uuid'],
                'description' => 'Initial material',
                'quantity' => 5,
                'unit_price' => 10,
            ]],
        ])
            ->assertCreated()
            ->assertJsonPath('data.total', 50)
            ->json('data');

        $updated = $this->putJson("/api/purchases/{$purchase['uuid']}", [
            'sync_version' => $purchase['sync_version'],
            'supplier_invoice_number' => 'UPD-001-A',
            'items' => [[
                'inventory_item_uuid' => $item['uuid'],
                'description' => 'Updated material',
                'quantity' => 8,
                'unit_price' => 12,
            ]],
        ])
            ->assertOk()
            ->assertJsonPath('data.total', 96)
            ->assertJsonPath('data.remaining_amount', 96)
            ->assertJsonPath('data.status', 'unpaid')
            ->json('data');

        $this->assertSame($purchase['id'], $updated['id']);
        $this->assertDatabaseHas('inventory_items', [
            'uuid' => $item['uuid'],
            'quantity_on_hand' => 8,
            'purchase_price' => 12,
        ]);
        $this->assertDatabaseHas('inventory_movements', [
            'reference_id' => $purchase['id'],
            'type' => 'purchase_reversal',
            'quantity' => -5,
        ]);
        $this->assertDatabaseHas('suppliers', [
            'uuid' => $supplier['uuid'],
            'current_balance' => 96,
        ]);
        $this->assertDatabaseHas('journal_entries', ['source_id' => $purchase['id'], 'type' => 'purchase_update_reversal']);
        $this->assertDatabaseHas('journal_entries', ['source_id' => $purchase['id'], 'type' => 'purchase_update']);
        $this->assertDatabaseHas('audit_logs', ['event' => 'purchases.updated']);
        $this->assertSame(96.0, $this->journalNet(\App\Models\Purchase::class, $purchase['id'], '1200'));
        $this->assertSame(-96.0, $this->journalNet(\App\Models\Purchase::class, $purchase['id'], '2100'));
    }

    public function test_purchase_with_supplier_payments_cannot_be_financially_updated(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $cashbox = Cashbox::query()->where('name', 'Main Cashbox')->firstOrFail();
        $supplier = $this->postJson('/api/suppliers', [
            'name' => 'Blocked Purchase Update Supplier',
        ])->assertCreated()->json('data');

        $purchase = $this->postJson('/api/purchases', [
            'supplier_uuid' => $supplier['uuid'],
            'paid_amount' => 10,
            'payment_method' => 'cash',
            'cashbox_uuid' => $cashbox->uuid,
            'items' => [[
                'description' => 'Paid material',
                'quantity' => 1,
                'unit_price' => 50,
            ]],
        ])->assertCreated()->json('data');

        $this->putJson("/api/purchases/{$purchase['uuid']}", [
            'sync_version' => $purchase['sync_version'],
            'items' => [[
                'description' => 'Changed paid material',
                'quantity' => 1,
                'unit_price' => 60,
            ]],
        ])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['purchase']);

        $this->assertDatabaseHas('purchases', [
            'uuid' => $purchase['uuid'],
            'total' => 50,
            'paid_amount' => 10,
            'remaining_amount' => 40,
            'status' => 'partially_paid',
        ]);
    }

    public function test_unpaid_purchase_delete_cancels_and_reverses_inventory_supplier_balance_and_journal(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $supplier = $this->postJson('/api/suppliers', [
            'name' => 'Purchase Cancel Supplier',
        ])->assertCreated()->json('data');
        $item = $this->postJson('/api/inventory-items', [
            'name' => 'Cancel Material',
            'unit' => 'box',
            'quantity_on_hand' => 2,
            'purchase_price' => 5,
        ])->assertCreated()->json('data');

        $purchase = $this->postJson('/api/purchases', [
            'supplier_uuid' => $supplier['uuid'],
            'items' => [[
                'inventory_item_uuid' => $item['uuid'],
                'description' => 'Cancelled material',
                'quantity' => 5,
                'unit_price' => 10,
            ]],
        ])->assertCreated()->json('data');

        $this->deleteJson("/api/purchases/{$purchase['uuid']}", [
            'reason' => 'Wrong supplier invoice',
        ])
            ->assertOk()
            ->assertJsonPath('message', 'Purchase cancelled.');

        $this->assertDatabaseHas('purchases', [
            'uuid' => $purchase['uuid'],
            'status' => 'cancelled',
            'paid_amount' => 0,
            'remaining_amount' => 0,
            'deleted_at' => null,
        ]);
        $this->assertDatabaseHas('inventory_items', [
            'uuid' => $item['uuid'],
            'quantity_on_hand' => 2,
        ]);
        $this->assertDatabaseHas('inventory_movements', [
            'reference_id' => $purchase['id'],
            'type' => 'purchase_reversal',
            'quantity' => -5,
        ]);
        $this->assertDatabaseHas('suppliers', [
            'uuid' => $supplier['uuid'],
            'current_balance' => 0,
        ]);
        $this->assertDatabaseHas('journal_entries', ['source_id' => $purchase['id'], 'type' => 'purchase_cancellation']);
        $this->assertDatabaseHas('audit_logs', ['event' => 'purchases.cancelled']);
        $this->assertSame(0.0, $this->journalNet(\App\Models\Purchase::class, $purchase['id'], '1200'));
        $this->assertSame(0.0, $this->journalNet(\App\Models\Purchase::class, $purchase['id'], '2100'));
    }

    public function test_purchase_with_supplier_payments_cannot_be_cancelled(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $cashbox = Cashbox::query()->where('name', 'Main Cashbox')->firstOrFail();
        $supplier = $this->postJson('/api/suppliers', [
            'name' => 'Blocked Purchase Cancel Supplier',
        ])->assertCreated()->json('data');

        $purchase = $this->postJson('/api/purchases', [
            'supplier_uuid' => $supplier['uuid'],
            'paid_amount' => 10,
            'payment_method' => 'cash',
            'cashbox_uuid' => $cashbox->uuid,
            'items' => [[
                'description' => 'Paid material',
                'quantity' => 1,
                'unit_price' => 50,
            ]],
        ])->assertCreated()->json('data');

        $this->deleteJson("/api/purchases/{$purchase['uuid']}")
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['purchase']);

        $this->assertDatabaseHas('purchases', [
            'uuid' => $purchase['uuid'],
            'status' => 'partially_paid',
            'remaining_amount' => 40,
        ]);
        $this->assertDatabaseMissing('journal_entries', ['source_id' => $purchase['id'], 'type' => 'purchase_cancellation']);
    }

    public function test_supplier_payment_create_requires_supplier_payment_permission(): void
    {
        $this->seed();

        $role = Role::query()->create(['name' => 'Supplier Payment Viewer']);
        $permission = Permission::query()->where('key', PermissionKey::SUPPLIER_PAYMENTS_VIEW)->firstOrFail();
        $role->permissions()->sync([$permission->id]);
        $user = User::factory()->create(['role_id' => $role->id]);
        $supplier = Supplier::query()->create([
            'name' => 'Blocked Payment Supplier',
            'current_balance' => 100,
        ]);

        Sanctum::actingAs($user);

        $this->getJson('/api/supplier-payments')->assertOk();
        $this->postJson('/api/supplier-payments', [
            'supplier_uuid' => $supplier->uuid,
            'amount' => 10,
            'payment_method' => 'cash',
        ])->assertForbidden();
    }

    private function journalNet(string $sourceType, int $sourceId, string $accountCode): float
    {
        $net = DB::table('journal_entries')
            ->join('journal_entry_lines', 'journal_entries.id', '=', 'journal_entry_lines.journal_entry_id')
            ->where('journal_entries.source_type', $sourceType)
            ->where('journal_entries.source_id', $sourceId)
            ->where('journal_entry_lines.account_code', $accountCode)
            ->selectRaw('COALESCE(SUM(journal_entry_lines.debit - journal_entry_lines.credit), 0) as net')
            ->value('net');

        return round((float) $net, 2);
    }
}
