<?php

namespace App\Services\Inventory;

use App\Models\BankAccount;
use App\Models\BranchTransfer;
use App\Models\Cashbox;
use App\Models\InventoryCategory;
use App\Models\InventoryItem;
use App\Models\InventoryMovement;
use App\Models\JournalEntry;
use App\Models\Purchase;
use App\Models\StockAdjustment;
use App\Models\Supplier;
use App\Models\SupplierPayment;
use App\Models\TreatmentPlanItem;
use App\Models\TreatmentStockUsage;
use App\Models\User;
use App\Models\Visit;
use App\Services\Accounting\AccountingPeriodService;
use App\Services\AuditLogService;
use App\Services\Support\DocumentNumberService;
use App\Support\Audit\AuditEvent;
use Illuminate\Support\Arr;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

final class InventoryService
{
    public function __construct(
        private readonly AuditLogService $auditLogService,
        private readonly DocumentNumberService $documentNumberService,
        private readonly AccountingPeriodService $accountingPeriodService,
    ) {}

    public function createSupplier(array $data, ?User $actor): Supplier
    {
        return DB::transaction(function () use ($data, $actor): Supplier {
            $opening = $this->money($data['opening_balance'] ?? 0);
            $supplier = Supplier::query()->create([
                ...Arr::only($data, ['name', 'contact_name', 'phone', 'email', 'address', 'tax_number', 'status', 'notes']),
                'opening_balance' => $opening,
                'current_balance' => $opening,
                'created_by' => $actor?->id,
                'updated_by' => $actor?->id,
                'sync_version' => 1,
            ]);

            $this->record('suppliers.created', $supplier, $actor, [
                'before' => null,
                'after' => $this->financialSnapshot($supplier),
            ]);

            return $supplier;
        });
    }

    public function updateSupplier(Supplier $supplier, array $data, ?User $actor): Supplier
    {
        return DB::transaction(function () use ($supplier, $data, $actor): Supplier {
            $before = $this->financialSnapshot($supplier);
            $payload = Arr::only($data, ['name', 'contact_name', 'phone', 'email', 'address', 'tax_number', 'status', 'notes']);
            if (array_key_exists('opening_balance', $data)) {
                $oldOpening = (float) $supplier->opening_balance;
                $newOpening = $this->money($data['opening_balance']);
                $payload['opening_balance'] = $newOpening;
                $payload['current_balance'] = $this->money((float) $supplier->current_balance - $oldOpening + $newOpening);
            }
            $payload['updated_by'] = $actor?->id;
            $payload['sync_version'] = $supplier->sync_version + 1;
            $supplier->fill($payload)->save();
            $this->record('suppliers.updated', $supplier->refresh(), $actor, [
                'reason' => $data['reason'] ?? null,
                'before' => $before,
                'after' => $this->financialSnapshot($supplier),
            ]);

            return $supplier->refresh();
        });
    }

    public function deleteSupplier(Supplier $supplier, ?User $actor): void
    {
        DB::transaction(function () use ($supplier, $actor): void {
            $supplier->loadCount(['purchases', 'payments', 'inventoryItems']);
            if ($supplier->purchases_count > 0 || $supplier->payments_count > 0 || $supplier->inventory_items_count > 0) {
                throw ValidationException::withMessages([
                    'supplier' => ['Suppliers linked to purchases, payments, or inventory items cannot be deleted. Mark the supplier inactive instead.'],
                ]);
            }

            $before = $this->financialSnapshot($supplier);
            $supplier->forceFill([
                'deleted_by' => $actor?->id,
                'updated_by' => $actor?->id,
                'status' => 'inactive',
                'sync_version' => $supplier->sync_version + 1,
            ])->save();
            $supplier->delete();
            $this->record('suppliers.deleted', $supplier, $actor, [
                'reason' => 'Supplier disabled/deleted',
                'before' => $before,
                'after' => $this->financialSnapshot($supplier),
            ]);
        });
    }

    public function createItem(array $data, ?User $actor): InventoryItem
    {
        return DB::transaction(function () use ($data, $actor): InventoryItem {
            $initialQuantity = $this->money($data['quantity_on_hand'] ?? 0);
            $item = InventoryItem::query()->create([
                ...Arr::except($data, ['category_code', 'supplier_uuid', 'quantity_on_hand']),
                'category_id' => $this->categoryId($data),
                'supplier_id' => $this->supplierId($data),
                'quantity_on_hand' => $initialQuantity,
                'minimum_quantity' => $this->money($data['minimum_quantity'] ?? 0),
                'purchase_price' => $this->money($data['purchase_price'] ?? 0),
                'selling_price' => array_key_exists('selling_price', $data) ? $this->money($data['selling_price']) : null,
                'status' => $data['status'] ?? 'active',
                'created_by' => $actor?->id,
                'updated_by' => $actor?->id,
                'sync_version' => 1,
            ]);

            if (abs($initialQuantity) > 0.009) {
                $this->movement($item, 'opening', $initialQuantity, $item->purchase_price, null, 'Opening stock', $actor);
            }

            $this->record('inventory_items.created', $item, $actor);

            return $item->load(['category', 'supplier']);
        });
    }

    public function updateItem(InventoryItem $item, array $data, ?User $actor): InventoryItem
    {
        return DB::transaction(function () use ($item, $data, $actor): InventoryItem {
            $payload = Arr::except($data, ['category_code', 'supplier_uuid', 'quantity_on_hand', 'sync_version']);
            if (isset($data['category_code']) || isset($data['category_id'])) {
                $payload['category_id'] = $this->categoryId($data);
            }
            if (isset($data['supplier_uuid']) || isset($data['supplier_id'])) {
                $payload['supplier_id'] = $this->supplierId($data);
            }
            if (array_key_exists('purchase_price', $payload)) {
                $payload['purchase_price'] = $this->money($payload['purchase_price']);
            }
            if (array_key_exists('selling_price', $payload)) {
                $payload['selling_price'] = $payload['selling_price'] === null ? null : $this->money($payload['selling_price']);
            }
            $payload['updated_by'] = $actor?->id;
            $payload['sync_version'] = $item->sync_version + 1;
            $item->fill($payload)->save();
            $this->record('inventory_items.updated', $item, $actor);

            return $item->refresh()->load(['category', 'supplier']);
        });
    }

    public function deleteItem(InventoryItem $item, ?User $actor): void
    {
        DB::transaction(function () use ($item, $actor): void {
            $item->forceFill([
                'deleted_by' => $actor?->id,
                'updated_by' => $actor?->id,
                'sync_version' => $item->sync_version + 1,
            ])->save();
            $item->delete();
            $this->record('inventory_items.deleted', $item, $actor);
        });
    }

    public function adjustStock(InventoryItem $item, array $data, ?User $actor): InventoryItem
    {
        return DB::transaction(function () use ($item, $data, $actor): InventoryItem {
            $quantity = $this->money($data['quantity_change']);
            $adjustment = StockAdjustment::query()->create([
                'inventory_item_id' => $item->id,
                'branch_id' => $data['branch_id'] ?? $item->branch_id,
                'quantity_change' => $quantity,
                'reason' => $data['reason'],
                'notes' => $data['notes'] ?? null,
                'created_by' => $actor?->id,
                'adjustment_date' => isset($data['adjustment_date']) ? Carbon::parse($data['adjustment_date']) : now(),
            ]);

            $this->changeQuantity($item, $quantity);
            $this->movement($item->refresh(), 'adjustment', $quantity, $item->purchase_price, $adjustment, $data['notes'] ?? $data['reason'], $actor, $adjustment->adjustment_date);
            $this->record('stock_adjustments.created', $adjustment, $actor);

            return $item->refresh()->load(['category', 'supplier']);
        });
    }

    public function transferStock(InventoryItem $item, array $data, ?User $actor): InventoryItem
    {
        return DB::transaction(function () use ($item, $data, $actor): InventoryItem {
            $item = InventoryItem::query()->whereKey($item->id)->lockForUpdate()->firstOrFail();

            if ((int) $data['from_branch_id'] === (int) $data['to_branch_id']) {
                throw ValidationException::withMessages([
                    'to_branch_id' => ['Destination branch must be different from source branch.'],
                ]);
            }

            if ($item->branch_id === null || (int) $item->branch_id !== (int) $data['from_branch_id']) {
                throw ValidationException::withMessages([
                    'from_branch_id' => ['Source branch does not match the inventory item branch.'],
                ]);
            }

            $quantity = $this->money($data['quantity']);
            if ((float) $item->quantity_on_hand < $quantity) {
                throw ValidationException::withMessages([
                    'quantity' => ['Transfer quantity exceeds quantity on hand.'],
                ]);
            }

            $destination = $this->destinationItemForTransfer($item, (int) $data['to_branch_id'], $actor);
            $transfer = BranchTransfer::query()->create([
                'inventory_item_id' => $item->id,
                'from_branch_id' => $data['from_branch_id'],
                'to_branch_id' => $data['to_branch_id'],
                'quantity' => $quantity,
                'status' => 'completed',
                'notes' => $data['notes'] ?? null,
                'created_by' => $actor?->id,
                'transfer_date' => isset($data['transfer_date']) ? Carbon::parse($data['transfer_date']) : now(),
            ]);

            $notes = $data['notes'] ?? 'Branch transfer';
            $this->changeQuantity($item, -1 * $quantity, ['updated_by' => $actor?->id]);
            $this->movement($item->refresh(), 'transfer_out', -1 * $quantity, $item->purchase_price, $transfer, $notes, $actor, $transfer->transfer_date);
            $this->changeQuantity($destination, $quantity, ['updated_by' => $actor?->id]);
            $this->movement($destination->refresh(), 'transfer_in', $quantity, $item->purchase_price, $transfer, $notes, $actor, $transfer->transfer_date);
            $this->record('branch_transfers.created', $transfer, $actor, [
                'source_item_uuid' => $item->uuid,
                'destination_item_uuid' => $destination->uuid,
                'from_branch_id' => (int) $data['from_branch_id'],
                'to_branch_id' => (int) $data['to_branch_id'],
                'quantity' => $quantity,
            ]);

            return $item->refresh()->load(['category', 'supplier']);
        });
    }

    public function recordTreatmentUsage(Visit $visit, InventoryItem $item, array $data, ?User $actor): TreatmentStockUsage
    {
        return DB::transaction(function () use ($visit, $item, $data, $actor): TreatmentStockUsage {
            $item = InventoryItem::query()->whereKey($item->id)->lockForUpdate()->firstOrFail();
            $quantity = $this->money($data['quantity']);
            $unitCost = $this->money($item->purchase_price);
            $branchId = $visit->branch_id ?? $item->branch_id;

            if ($item->status !== 'active') {
                throw ValidationException::withMessages([
                    'inventory_item_id' => ['Only active inventory items can be used in treatments.'],
                ]);
            }

            if ($visit->branch_id !== null && $item->branch_id !== null && (int) $visit->branch_id !== (int) $item->branch_id) {
                throw ValidationException::withMessages([
                    'inventory_item_id' => ['Inventory item branch does not match the visit branch.'],
                ]);
            }

            if (! (bool) config('inventory.allow_negative_stock', false) && (float) $item->quantity_on_hand < $quantity) {
                throw ValidationException::withMessages([
                    'quantity' => ['Usage quantity exceeds quantity on hand.'],
                ]);
            }

            $treatmentPlanItemId = $this->treatmentPlanItemId($visit, $data);
            $usageDate = isset($data['usage_date']) ? Carbon::parse($data['usage_date']) : now();

            $usage = TreatmentStockUsage::query()->create([
                'patient_id' => $visit->patient_id,
                'visit_id' => $visit->id,
                'treatment_plan_item_id' => $treatmentPlanItemId,
                'inventory_item_id' => $item->id,
                'doctor_id' => $visit->doctor_id,
                'branch_id' => $branchId,
                'quantity' => $quantity,
                'unit_cost' => $unitCost,
                'total_cost' => $this->money($quantity * $unitCost),
                'usage_date' => $usageDate,
                'notes' => $data['notes'] ?? null,
                'created_by' => $actor?->id,
            ]);

            $this->changeQuantity($item, -1 * $quantity, ['updated_by' => $actor?->id]);
            $movement = $this->movement(
                $item->refresh(),
                'usage',
                -1 * $quantity,
                $unitCost,
                $usage,
                $data['notes'] ?? 'Treatment stock usage',
                $actor,
                $usageDate,
            );

            $usage->forceFill(['inventory_movement_id' => $movement->id])->save();
            $this->record('treatment_stock_usages.created', $usage, $actor, [
                'visit_id' => $visit->id,
                'patient_id' => $visit->patient_id,
                'inventory_item_id' => $item->id,
                'quantity' => $quantity,
            ]);

            return $usage->refresh()->load(['patient', 'visit', 'treatmentPlanItem', 'inventoryItem', 'inventoryMovement']);
        });
    }

    public function createPurchase(array $data, ?User $actor): Purchase
    {
        return DB::transaction(function () use ($data, $actor): Purchase {
            $purchaseDate = isset($data['purchase_date']) ? Carbon::parse($data['purchase_date']) : now();
            $this->accountingPeriodService->assertOpenFor($purchaseDate, 'create purchase');

            $supplierId = $this->supplierId($data);
            if ($supplierId) {
                Supplier::query()
                    ->whereKey($supplierId)
                    ->lockForUpdate()
                    ->firstOrFail();
            }
            $this->ensureSupplierInvoiceNumberIsUnique($supplierId, $data['supplier_invoice_number'] ?? null);

            $items = $this->purchaseItems($data['items']);
            $subtotal = $this->money(array_sum(array_column($items, 'total')));
            $discount = $this->money($data['discount_value'] ?? 0);
            $tax = $this->money($data['tax_value'] ?? 0);
            $total = $this->money(max(0, $subtotal - $discount + $tax));
            $paid = $this->money($data['paid_amount'] ?? 0);
            if ($this->moneyCents($paid) > $this->moneyCents($total)) {
                throw ValidationException::withMessages([
                    'paid_amount' => ['Paid amount cannot exceed purchase total.'],
                ]);
            }

            if ($this->moneyCents($paid) > 0 && ! $supplierId) {
                throw ValidationException::withMessages([
                    'supplier_id' => ['A supplier is required when recording an initial purchase payment.'],
                ]);
            }

            $purchase = Purchase::query()->create([
                'supplier_id' => $supplierId,
                'branch_id' => $data['branch_id'] ?? null,
                'purchase_number' => $this->purchaseNumber(),
                'supplier_invoice_number' => $data['supplier_invoice_number'] ?? null,
                'purchase_date' => $purchaseDate,
                'due_date' => isset($data['due_date']) ? Carbon::parse($data['due_date']) : null,
                'subtotal' => $subtotal,
                'discount_value' => $discount,
                'tax_value' => $tax,
                'total' => $total,
                'paid_amount' => 0,
                'remaining_amount' => $total,
                'status' => $this->purchaseStatus($total, 0),
                'notes' => $data['notes'] ?? null,
                'created_by' => $actor?->id,
                'updated_by' => $actor?->id,
                'sync_version' => 1,
            ]);

            foreach ($items as $itemData) {
                $this->createPurchaseItemAndApplyInventory($purchase, $itemData, $actor);
            }

            if ($purchase->supplier_id) {
                Supplier::query()->whereKey($purchase->supplier_id)->increment('current_balance', $total);
            }

            $this->recordPurchaseJournal($purchase, $actor);

            if ($this->moneyCents($paid) > 0) {
                $this->createSupplierPayment([
                    'supplier_id' => $purchase->supplier_id,
                    'purchase_id' => $purchase->id,
                    'branch_id' => $purchase->branch_id,
                    'cashbox_id' => $data['cashbox_id'] ?? null,
                    'cashbox_uuid' => $data['cashbox_uuid'] ?? null,
                    'bank_account_id' => $data['bank_account_id'] ?? null,
                    'bank_account_uuid' => $data['bank_account_uuid'] ?? null,
                    'payment_method' => $data['payment_method'] ?? 'other',
                    'payment_date' => $data['purchase_date'] ?? now()->toISOString(),
                    'amount' => $paid,
                    'notes' => "Initial payment for purchase {$purchase->purchase_number}",
                ], $actor);
            }

            $this->record('purchases.created', $purchase->refresh(), $actor, [
                'before' => null,
                'after' => $this->financialSnapshot($purchase),
            ]);

            return $purchase->refresh()->load(['supplier', 'items.inventoryItem', 'supplierPayments']);
        });
    }

    public function updatePurchase(Purchase $purchase, array $data, ?User $actor): Purchase
    {
        return DB::transaction(function () use ($purchase, $data, $actor): Purchase {
            $purchase->loadMissing(['items', 'supplierPayments']);
            $this->accountingPeriodService->assertOpenFor($purchase->purchase_date, 'update purchase');
            if (isset($data['purchase_date'])) {
                $this->accountingPeriodService->assertOpenFor(Carbon::parse($data['purchase_date']), 'move purchase');
            }

            $this->ensurePurchaseCanBeFinanciallyMutated($purchase, 'modified');

            $before = $this->financialSnapshot($purchase);
            $oldSupplierId = $purchase->supplier_id;
            $oldTotal = $this->money($purchase->total);
            $supplierId = (array_key_exists('supplier_id', $data) || array_key_exists('supplier_uuid', $data))
                ? $this->supplierId($data)
                : $purchase->supplier_id;
            $supplierInvoiceNumber = array_key_exists('supplier_invoice_number', $data)
                ? $data['supplier_invoice_number']
                : $purchase->supplier_invoice_number;
            $this->ensureSupplierInvoiceNumberIsUnique($supplierId, $supplierInvoiceNumber, $purchase);

            $items = array_key_exists('items', $data)
                ? $this->purchaseItems($data['items'])
                : $purchase->items->map(fn ($item): array => [
                    'inventory_item_id' => $item->inventory_item_id,
                    'description' => $item->description,
                    'quantity' => (float) $item->quantity,
                    'unit_price' => (float) $item->unit_price,
                    'total' => (float) $item->total,
                    'expiry_date' => $item->expiry_date,
                ])->all();

            $subtotal = $this->money(array_sum(array_column($items, 'total')));
            $discount = array_key_exists('discount_value', $data) ? $this->money($data['discount_value'] ?? 0) : $this->money($purchase->discount_value);
            $tax = array_key_exists('tax_value', $data) ? $this->money($data['tax_value'] ?? 0) : $this->money($purchase->tax_value);
            $total = $this->money(max(0, $subtotal - $discount + $tax));

            $this->reversePurchaseInventory($purchase, $actor, 'Purchase update reversal '.$purchase->purchase_number);
            if ($oldSupplierId) {
                Supplier::query()->whereKey($oldSupplierId)->decrement('current_balance', $oldTotal);
            }
            $this->recordPurchaseReversalJournal($purchase, 'purchase_update_reversal', 'Purchase update reversal '.$purchase->purchase_number, $actor);

            $purchase->items()->delete();
            $purchase->forceFill([
                'supplier_id' => $supplierId,
                'branch_id' => array_key_exists('branch_id', $data) ? $data['branch_id'] : $purchase->branch_id,
                'supplier_invoice_number' => $supplierInvoiceNumber,
                'purchase_date' => array_key_exists('purchase_date', $data) ? Carbon::parse($data['purchase_date']) : $purchase->purchase_date,
                'due_date' => array_key_exists('due_date', $data) ? ($data['due_date'] ? Carbon::parse($data['due_date']) : null) : $purchase->due_date,
                'subtotal' => $subtotal,
                'discount_value' => $discount,
                'tax_value' => $tax,
                'total' => $total,
                'paid_amount' => 0,
                'remaining_amount' => $total,
                'status' => $this->purchaseStatus($total, 0),
                'notes' => array_key_exists('notes', $data) ? $data['notes'] : $purchase->notes,
                'updated_by' => $actor?->id,
                'sync_version' => $purchase->sync_version + 1,
            ])->save();

            foreach ($items as $itemData) {
                $this->createPurchaseItemAndApplyInventory($purchase, $itemData, $actor);
            }

            if ($supplierId) {
                Supplier::query()->whereKey($supplierId)->increment('current_balance', $total);
            }
            $this->recordPurchaseJournal($purchase->refresh(), $actor, 'purchase_update', 'Purchase update '.$purchase->purchase_number);
            $this->record('purchases.updated', $purchase->refresh(), $actor, [
                'financial_changed' => true,
                'old_total' => $oldTotal,
                'new_total' => $total,
                'reason' => $data['reason'] ?? null,
                'before' => $before,
                'after' => $this->financialSnapshot($purchase),
            ]);

            return $purchase->refresh()->load(['supplier', 'items.inventoryItem', 'supplierPayments']);
        });
    }

    public function deletePurchase(Purchase $purchase, ?User $actor, ?string $reason = null): void
    {
        DB::transaction(function () use ($purchase, $actor, $reason): void {
            $purchase->loadMissing(['items', 'supplierPayments']);
            $this->accountingPeriodService->assertOpenFor($purchase->purchase_date, 'cancel purchase');
            $this->ensurePurchaseCanBeFinanciallyMutated($purchase, 'cancelled');

            if ($purchase->status === 'cancelled') {
                return;
            }

            $before = $this->financialSnapshot($purchase);
            $this->reversePurchaseInventory($purchase, $actor, 'Purchase cancellation '.$purchase->purchase_number);
            if ($purchase->supplier_id) {
                Supplier::query()->whereKey($purchase->supplier_id)->decrement('current_balance', $this->money($purchase->total));
            }
            $this->recordPurchaseReversalJournal($purchase, 'purchase_cancellation', 'Purchase cancellation '.$purchase->purchase_number, $actor);
            $purchase->forceFill([
                'paid_amount' => 0,
                'remaining_amount' => 0,
                'status' => 'cancelled',
                'updated_by' => $actor?->id,
                'deleted_by' => $actor?->id,
                'sync_version' => $purchase->sync_version + 1,
            ])->save();
            $this->record('purchases.cancelled', $purchase->refresh(), $actor, [
                'reason' => $reason,
                'previous_total' => $this->money($purchase->total),
                'before' => $before,
                'after' => $this->financialSnapshot($purchase),
            ]);
        });
    }

    public function createSupplierPayment(array $data, ?User $actor): SupplierPayment
    {
        return DB::transaction(function () use ($data, $actor): SupplierPayment {
            $paymentDate = isset($data['payment_date']) ? Carbon::parse($data['payment_date']) : now();
            $this->accountingPeriodService->assertOpenFor($paymentDate, 'create supplier payment');

            $purchase = $this->purchaseFrom($data);
            if ($purchase) {
                $purchase = Purchase::query()
                    ->whereKey($purchase->id)
                    ->lockForUpdate()
                    ->firstOrFail();
            }
            $supplier = $purchase?->supplier ?? $this->supplierFrom($data);
            if (! $supplier) {
                throw ValidationException::withMessages([
                    'supplier_id' => ['A supplier or purchase is required for supplier payment.'],
                ]);
            }
            $supplier = Supplier::query()
                ->whereKey($supplier->id)
                ->lockForUpdate()
                ->firstOrFail();

            if ($purchase && $purchase->supplier_id !== $supplier->id) {
                throw ValidationException::withMessages([
                    'purchase_id' => ['The selected purchase belongs to a different supplier.'],
                ]);
            }

            $amount = $this->positiveMoney($data['amount'], 'amount');
            $this->ensureSupplierPaymentAmountAllowed($supplier, $purchase, $amount);

            $cashboxId = $this->cashboxId($data);
            $bankAccountId = $this->bankAccountId($data);
            $this->ensureSingleSettlementAccount($cashboxId, $bankAccountId);

            $payment = SupplierPayment::query()->create([
                'uuid' => $data['uuid'] ?? null,
                'supplier_id' => $supplier->id,
                'purchase_id' => $purchase?->id,
                'branch_id' => $data['branch_id'] ?? $purchase?->branch_id,
                'cashbox_id' => $cashboxId,
                'bank_account_id' => $bankAccountId,
                'payment_date' => $paymentDate,
                'payment_method' => $data['payment_method'],
                'reference_number' => $data['reference_number'] ?? $this->supplierPaymentNumber(),
                'amount' => $amount,
                'notes' => $data['notes'] ?? null,
                'created_by' => $actor?->id,
                'updated_by' => $actor?->id,
                'sync_version' => 1,
            ]);

            if ($purchase) {
                $this->applySupplierPaymentToPurchase($purchase, $amount);
            }

            Supplier::query()->whereKey($supplier->id)->decrement('current_balance', $amount);
            $this->moveCashOrBank($cashboxId, $bankAccountId, -1 * $amount);
            $this->recordSupplierPaymentJournal(
                payment: $payment,
                type: 'supplier_payment',
                description: "Supplier payment {$payment->reference_number}",
                actor: $actor,
                reverse: false,
            );
            $this->record('supplier_payments.created', $payment, $actor, [
                'supplier_id' => $supplier->id,
                'purchase_id' => $purchase?->id,
                'before' => null,
                'after' => $this->financialSnapshot($payment),
            ]);

            return $payment->load(['supplier', 'purchase', 'cashbox', 'bankAccount']);
        });
    }

    public function updateSupplierPayment(SupplierPayment $payment, array $data, ?User $actor): SupplierPayment
    {
        return DB::transaction(function () use ($payment, $data, $actor): SupplierPayment {
            $this->accountingPeriodService->assertOpenFor($payment->payment_date, 'update supplier payment');
            if (isset($data['payment_date'])) {
                $this->accountingPeriodService->assertOpenFor(Carbon::parse($data['payment_date']), 'move supplier payment');
            }

            $before = $this->financialSnapshot($payment);
            $payload = Arr::only($data, ['payment_date', 'reference_number', 'notes']);
            if (array_key_exists('payment_date', $payload)) {
                $payload['payment_date'] = Carbon::parse($payload['payment_date']);
            }
            $payload['updated_by'] = $actor?->id;
            $payload['sync_version'] = $payment->sync_version + 1;

            $payment->fill($payload)->save();
            $this->record('supplier_payments.updated', $payment->refresh(), $actor, [
                'reason' => $data['reason'] ?? null,
                'before' => $before,
                'after' => $this->financialSnapshot($payment),
            ]);

            return $payment->refresh()->load(['supplier', 'purchase', 'cashbox', 'bankAccount']);
        });
    }

    public function deleteSupplierPayment(SupplierPayment $payment, ?User $actor, ?string $reason = null): void
    {
        DB::transaction(function () use ($payment, $actor, $reason): void {
            $payment->loadMissing(['supplier', 'purchase', 'cashbox', 'bankAccount']);
            $this->accountingPeriodService->assertOpenFor($payment->payment_date, 'void supplier payment');
            $amount = $this->money($payment->amount);
            $before = $this->financialSnapshot($payment);

            if ($payment->purchase) {
                $this->reverseSupplierPaymentFromPurchase($payment->purchase, $amount);
            }

            Supplier::query()->whereKey($payment->supplier_id)->increment('current_balance', $amount);
            $this->moveCashOrBank($payment->cashbox_id, $payment->bank_account_id, $amount);
            $this->recordSupplierPaymentJournal(
                payment: $payment,
                type: 'supplier_payment_void',
                description: "Supplier payment void {$payment->reference_number}",
                actor: $actor,
                reverse: true,
            );
            $payment->forceFill([
                'deleted_by' => $actor?->id,
                'updated_by' => $actor?->id,
                'sync_version' => $payment->sync_version + 1,
            ])->save();
            $payment->delete();
            $this->record('supplier_payments.voided', $payment, $actor, [
                'reason' => $reason,
                'before' => $before,
                'after' => $this->financialSnapshot($payment),
            ]);
        });
    }

    public function supplierStatement(Supplier $supplier): array
    {
        $purchases = $supplier->purchases()
            ->latest('purchase_date')
            ->get()
            ->map(fn (Purchase $purchase): array => [
                'type' => 'purchase',
                'uuid' => $purchase->uuid,
                'date' => $purchase->purchase_date?->toISOString(),
                'reference' => $purchase->purchase_number,
                'debit' => (float) $purchase->total,
                'credit' => 0.0,
                'balance_effect' => (float) $purchase->total,
                'status' => $purchase->status,
            ]);

        $payments = $supplier->payments()
            ->latest('payment_date')
            ->get()
            ->map(fn (SupplierPayment $payment): array => [
                'type' => 'supplier_payment',
                'uuid' => $payment->uuid,
                'date' => $payment->payment_date?->toISOString(),
                'reference' => $payment->reference_number,
                'debit' => 0.0,
                'credit' => (float) $payment->amount,
                'balance_effect' => -1 * (float) $payment->amount,
                'status' => 'posted',
            ]);

        return [
            'supplier_id' => $supplier->id,
            'supplier_uuid' => $supplier->uuid,
            'supplier_name' => $supplier->name,
            'opening_balance' => (float) $supplier->opening_balance,
            'current_balance' => (float) $supplier->current_balance,
            'entries' => $purchases->concat($payments)
                ->sortByDesc('date')
                ->values()
                ->all(),
        ];
    }

    private function purchaseItems(array $items): array
    {
        return array_map(function (array $item): array {
            $quantity = $this->money($item['quantity']);
            $unitPrice = $this->money($item['unit_price']);

            return [
                'inventory_item_id' => $this->inventoryItemId($item),
                'description' => $item['description'],
                'quantity' => $quantity,
                'unit_price' => $unitPrice,
                'total' => $this->money($quantity * $unitPrice),
                'expiry_date' => isset($item['expiry_date']) ? Carbon::parse($item['expiry_date']) : null,
            ];
        }, $items);
    }

    private function createPurchaseItemAndApplyInventory(Purchase $purchase, array $itemData, ?User $actor): void
    {
        $purchaseItem = $purchase->items()->create($itemData);
        if (! $purchaseItem->inventory_item_id) {
            return;
        }

        $item = InventoryItem::query()->findOrFail($purchaseItem->inventory_item_id);
        $this->changeQuantity($item, (float) $purchaseItem->quantity, [
            'purchase_price' => $purchaseItem->unit_price,
            'expiry_date' => $purchaseItem->expiry_date ?? $item->expiry_date,
        ]);
        $this->movement($item->refresh(), 'purchase', (float) $purchaseItem->quantity, $purchaseItem->unit_price, $purchase, "Purchase {$purchase->purchase_number}", $actor, $purchase->purchase_date);
    }

    private function reversePurchaseInventory(Purchase $purchase, ?User $actor, string $description): void
    {
        foreach ($purchase->items as $purchaseItem) {
            if (! $purchaseItem->inventory_item_id) {
                continue;
            }

            $item = InventoryItem::query()->find($purchaseItem->inventory_item_id);
            if (! $item) {
                continue;
            }

            $quantity = -1 * (float) $purchaseItem->quantity;
            $this->changeQuantity($item, $quantity);
            $this->movement($item->refresh(), 'purchase_reversal', $quantity, $purchaseItem->unit_price, $purchase, $description, $actor, now());
        }
    }

    private function purchaseFrom(array $data): ?Purchase
    {
        if (isset($data['purchase_id'])) {
            return Purchase::query()->with('supplier')->find($data['purchase_id']);
        }

        if (isset($data['purchase_uuid'])) {
            return Purchase::query()->with('supplier')->where('uuid', $data['purchase_uuid'])->first();
        }

        return null;
    }

    private function supplierFrom(array $data): ?Supplier
    {
        if (isset($data['supplier_id'])) {
            return Supplier::query()->find($data['supplier_id']);
        }

        if (isset($data['supplier_uuid'])) {
            return Supplier::query()->where('uuid', $data['supplier_uuid'])->first();
        }

        return null;
    }

    private function inventoryItemId(array $data): ?int
    {
        if (isset($data['inventory_item_id'])) {
            return (int) $data['inventory_item_id'];
        }
        if (isset($data['inventory_item_uuid'])) {
            return InventoryItem::query()->where('uuid', $data['inventory_item_uuid'])->value('id');
        }

        return null;
    }

    private function categoryId(array $data): ?int
    {
        if (isset($data['category_id'])) {
            return (int) $data['category_id'];
        }
        if (isset($data['category_code'])) {
            return InventoryCategory::query()->where('code', $data['category_code'])->value('id');
        }

        return null;
    }

    private function treatmentPlanItemId(Visit $visit, array $data): ?int
    {
        $item = null;
        if (isset($data['treatment_plan_item_id'])) {
            $item = TreatmentPlanItem::query()->find($data['treatment_plan_item_id']);
        } elseif (isset($data['treatment_plan_item_uuid'])) {
            $item = TreatmentPlanItem::query()->where('uuid', $data['treatment_plan_item_uuid'])->first();
        }

        if (! $item) {
            return null;
        }

        if ((int) $item->patient_id !== (int) $visit->patient_id) {
            throw ValidationException::withMessages([
                'treatment_plan_item_id' => ['Treatment plan item does not belong to the visit patient.'],
            ]);
        }

        if ($item->visit_id !== null && (int) $item->visit_id !== (int) $visit->id) {
            throw ValidationException::withMessages([
                'treatment_plan_item_id' => ['Treatment plan item is linked to a different visit.'],
            ]);
        }

        return $item->id;
    }

    private function supplierId(array $data): ?int
    {
        if (isset($data['supplier_id'])) {
            return (int) $data['supplier_id'];
        }
        if (isset($data['supplier_uuid'])) {
            return Supplier::query()->where('uuid', $data['supplier_uuid'])->value('id');
        }

        return null;
    }

    private function destinationItemForTransfer(InventoryItem $source, int $branchId, ?User $actor): InventoryItem
    {
        $query = InventoryItem::query()
            ->where('branch_id', $branchId);

        if ($source->sku !== null || $source->barcode !== null) {
            $query->where(function ($inner) use ($source, $branchId): void {
                if ($source->sku !== null) {
                    $inner->orWhere('sku', $this->branchScopedCode($source->sku, $branchId));
                }
                if ($source->barcode !== null) {
                    $inner->orWhere('barcode', $this->branchScopedCode($source->barcode, $branchId));
                }
            });
        } else {
            $query
                ->where('name', $source->name)
                ->where('unit', $source->unit)
                ->where('category_id', $source->category_id)
                ->where('supplier_id', $source->supplier_id);
        }

        $destination = $query->lockForUpdate()->first();
        if ($destination instanceof InventoryItem) {
            return $destination;
        }

        return InventoryItem::query()->create([
            'name' => $source->name,
            'category_id' => $source->category_id,
            'supplier_id' => $source->supplier_id,
            'sku' => $source->sku === null ? null : $this->branchScopedCode($source->sku, $branchId),
            'barcode' => $source->barcode === null ? null : $this->branchScopedCode($source->barcode, $branchId),
            'unit' => $source->unit,
            'quantity_on_hand' => 0,
            'minimum_quantity' => $this->money($source->minimum_quantity),
            'expiry_date' => $source->expiry_date,
            'purchase_price' => $this->money($source->purchase_price),
            'selling_price' => $source->selling_price === null ? null : $this->money($source->selling_price),
            'storage_location' => $source->storage_location,
            'branch_id' => $branchId,
            'status' => $source->status,
            'created_by' => $actor?->id,
            'updated_by' => $actor?->id,
            'sync_version' => 1,
        ]);
    }

    private function branchScopedCode(string $value, int $branchId): string
    {
        $candidate = $value.'-B'.$branchId;

        return mb_substr($candidate, 0, 255);
    }

    private function cashboxId(array $data): ?int
    {
        if (isset($data['cashbox_id'])) {
            $id = (int) $data['cashbox_id'];
            if (! Cashbox::query()->whereKey($id)->exists()) {
                throw ValidationException::withMessages([
                    'cashbox_id' => ['The selected cashbox does not exist.'],
                ]);
            }

            return $id;
        }

        if (isset($data['cashbox_uuid'])) {
            $id = Cashbox::query()->where('uuid', $data['cashbox_uuid'])->value('id');
            if (! $id) {
                throw ValidationException::withMessages([
                    'cashbox_uuid' => ['The selected cashbox does not exist.'],
                ]);
            }

            return (int) $id;
        }

        return null;
    }

    private function bankAccountId(array $data): ?int
    {
        if (isset($data['bank_account_id'])) {
            $id = (int) $data['bank_account_id'];
            if (! BankAccount::query()->whereKey($id)->exists()) {
                throw ValidationException::withMessages([
                    'bank_account_id' => ['The selected bank account does not exist.'],
                ]);
            }

            return $id;
        }

        if (isset($data['bank_account_uuid'])) {
            $id = BankAccount::query()->where('uuid', $data['bank_account_uuid'])->value('id');
            if (! $id) {
                throw ValidationException::withMessages([
                    'bank_account_uuid' => ['The selected bank account does not exist.'],
                ]);
            }

            return (int) $id;
        }

        return null;
    }

    private function ensureSingleSettlementAccount(?int $cashboxId, ?int $bankAccountId): void
    {
        if ($cashboxId && $bankAccountId) {
            throw ValidationException::withMessages([
                'cashbox_id' => ['Select either a cashbox or a bank account, not both.'],
                'bank_account_id' => ['Select either a cashbox or a bank account, not both.'],
            ]);
        }
    }

    private function ensureSupplierInvoiceNumberIsUnique(?int $supplierId, ?string $supplierInvoiceNumber, ?Purchase $exceptPurchase = null): void
    {
        if (! $supplierId || blank($supplierInvoiceNumber)) {
            return;
        }

        if (Purchase::query()
            ->withTrashed()
            ->where('supplier_id', $supplierId)
            ->where('supplier_invoice_number', $supplierInvoiceNumber)
            ->when($exceptPurchase, fn ($query) => $query->whereKeyNot($exceptPurchase->id))
            ->exists()) {
            throw ValidationException::withMessages([
                'supplier_invoice_number' => ['Supplier invoice number has already been used for this supplier.'],
            ]);
        }
    }

    private function ensurePurchaseCanBeFinanciallyMutated(Purchase $purchase, string $action): void
    {
        if ($purchase->status === 'cancelled') {
            throw ValidationException::withMessages([
                'purchase' => ["Cancelled purchases cannot be {$action}."],
            ]);
        }

        if ($purchase->supplierPayments()->withTrashed()->exists()) {
            throw ValidationException::withMessages([
                'purchase' => ["Purchases with supplier payments cannot be {$action}. Void the supplier payments first, then create a correcting purchase workflow."],
            ]);
        }
    }

    private function ensureSupplierPaymentAmountAllowed(Supplier $supplier, ?Purchase $purchase, float $amount): void
    {
        if ($purchase && $this->moneyCents($amount) > $this->moneyCents($purchase->remaining_amount)) {
            throw ValidationException::withMessages([
                'amount' => ['Payment amount cannot exceed the remaining purchase balance.'],
            ]);
        }

        if (! $purchase && $this->moneyCents($amount) > $this->moneyCents($supplier->current_balance)) {
            throw ValidationException::withMessages([
                'amount' => ['Payment amount cannot exceed the supplier balance.'],
            ]);
        }
    }

    private function recordPurchaseJournal(Purchase $purchase, ?User $actor, string $type = 'purchase', ?string $description = null): void
    {
        $this->accountingPeriodService->assertOpenFor($purchase->purchase_date, 'record purchase journal');
        $amount = $this->money($purchase->total);
        $entry = JournalEntry::query()->create([
            'entry_number' => $this->journalNumber(),
            'type' => $type,
            'entry_date' => $purchase->purchase_date,
            'description' => $description ?? "Purchase {$purchase->purchase_number}",
            'source_type' => Purchase::class,
            'source_id' => $purchase->id,
            'created_by' => $actor?->id,
        ]);

        foreach ([
            ['account_code' => '1200', 'account_name' => 'Inventory asset', 'debit' => $amount, 'credit' => 0],
            ['account_code' => '2100', 'account_name' => 'Accounts payable', 'debit' => 0, 'credit' => $amount],
        ] as $line) {
            $entry->lines()->create([
                'account_code' => $line['account_code'],
                'account_name' => $line['account_name'],
                'debit' => $this->money($line['debit']),
                'credit' => $this->money($line['credit']),
            ]);
        }
    }

    private function recordPurchaseReversalJournal(Purchase $purchase, string $type, string $description, ?User $actor): void
    {
        $this->accountingPeriodService->assertOpenFor(now(), 'record purchase reversal journal');
        $amount = $this->money($purchase->total);
        $entry = JournalEntry::query()->create([
            'entry_number' => $this->journalNumber(),
            'type' => $type,
            'entry_date' => now(),
            'description' => $description,
            'source_type' => Purchase::class,
            'source_id' => $purchase->id,
            'created_by' => $actor?->id,
        ]);

        foreach ([
            ['account_code' => '2100', 'account_name' => 'Accounts payable', 'debit' => $amount, 'credit' => 0],
            ['account_code' => '1200', 'account_name' => 'Inventory asset', 'debit' => 0, 'credit' => $amount],
        ] as $line) {
            $entry->lines()->create([
                'account_code' => $line['account_code'],
                'account_name' => $line['account_name'],
                'debit' => $this->money($line['debit']),
                'credit' => $this->money($line['credit']),
            ]);
        }
    }

    private function applySupplierPaymentToPurchase(Purchase $purchase, float $amount): void
    {
        $paid = $this->money((float) $purchase->paid_amount + $amount);
        $remaining = $this->money(max(0, (float) $purchase->total - $paid));

        $purchase->forceFill([
            'paid_amount' => $paid,
            'remaining_amount' => $remaining,
            'status' => $this->purchaseStatus($purchase->total, $paid),
            'sync_version' => $purchase->sync_version + 1,
        ])->save();
    }

    private function reverseSupplierPaymentFromPurchase(Purchase $purchase, float $amount): void
    {
        $paid = $this->money(max(0, (float) $purchase->paid_amount - $amount));
        $remaining = $this->money(max(0, (float) $purchase->total - $paid));

        $purchase->forceFill([
            'paid_amount' => $paid,
            'remaining_amount' => $remaining,
            'status' => $this->purchaseStatus($purchase->total, $paid),
            'sync_version' => $purchase->sync_version + 1,
        ])->save();
    }

    private function purchaseStatus(float|string $total, float $paid): string
    {
        $totalCents = $this->moneyCents($total);
        $paidCents = $this->moneyCents($paid);

        return match (true) {
            $paidCents >= $totalCents => 'paid',
            $paidCents > 0 => 'partially_paid',
            default => 'unpaid',
        };
    }

    private function changeQuantity(InventoryItem $item, float $quantityChange, array $extra = []): void
    {
        $item->forceFill([
            ...$extra,
            'quantity_on_hand' => $this->money((float) $item->quantity_on_hand + $quantityChange),
            'sync_version' => $item->sync_version + 1,
        ])->save();
    }

    private function movement(
        InventoryItem $item,
        string $type,
        float $quantity,
        float|string|null $unitCost,
        ?object $reference,
        ?string $notes,
        ?User $actor,
        ?Carbon $occurredAt = null,
    ): InventoryMovement {
        return InventoryMovement::query()->create([
            'inventory_item_id' => $item->id,
            'branch_id' => $item->branch_id,
            'type' => $type,
            'quantity' => $this->money($quantity),
            'balance_after' => $this->money($item->quantity_on_hand),
            'unit_cost' => $this->money($unitCost ?? 0),
            'reference_type' => $reference ? $reference::class : null,
            'reference_id' => $reference?->id,
            'notes' => $notes,
            'created_by' => $actor?->id,
            'occurred_at' => $occurredAt ?? now(),
        ]);
    }

    private function moveCashOrBank(?int $cashboxId, ?int $bankAccountId, float $amount): void
    {
        if ($cashboxId) {
            Cashbox::query()->whereKey($cashboxId)->increment('current_balance', $amount);
        }

        if ($bankAccountId) {
            BankAccount::query()->whereKey($bankAccountId)->increment('current_balance', $amount);
        }
    }

    private function recordSupplierPaymentJournal(SupplierPayment $payment, string $type, string $description, ?User $actor, bool $reverse): void
    {
        $this->accountingPeriodService->assertOpenFor($payment->payment_date, 'record supplier payment journal');
        $assetCode = $payment->bank_account_id ? '1020' : '1010';
        $assetName = $payment->bank_account_id ? 'Bank' : 'Cashbox';
        $amount = $this->money($payment->amount);
        $lines = $reverse
            ? [
                ['account_code' => $assetCode, 'account_name' => $assetName, 'debit' => $amount, 'credit' => 0],
                ['account_code' => '2100', 'account_name' => 'Accounts payable', 'debit' => 0, 'credit' => $amount],
            ]
            : [
                ['account_code' => '2100', 'account_name' => 'Accounts payable', 'debit' => $amount, 'credit' => 0],
                ['account_code' => $assetCode, 'account_name' => $assetName, 'debit' => 0, 'credit' => $amount],
            ];

        $entry = JournalEntry::query()->create([
            'entry_number' => $this->journalNumber(),
            'type' => $type,
            'entry_date' => $payment->payment_date,
            'description' => $description,
            'source_type' => SupplierPayment::class,
            'source_id' => $payment->id,
            'created_by' => $actor?->id,
        ]);

        foreach ($lines as $line) {
            $entry->lines()->create([
                'account_code' => $line['account_code'],
                'account_name' => $line['account_name'],
                'debit' => $this->money($line['debit']),
                'credit' => $this->money($line['credit']),
            ]);
        }
    }

    private function purchaseNumber(): string
    {
        do {
            $number = $this->documentNumberService->next('PUR');
        } while (Purchase::query()->withTrashed()->where('purchase_number', $number)->exists());

        return $number;
    }

    private function supplierPaymentNumber(): string
    {
        do {
            $number = $this->documentNumberService->next('SPAY');
        } while (SupplierPayment::query()->withTrashed()->where('reference_number', $number)->exists());

        return $number;
    }

    private function journalNumber(): string
    {
        do {
            $number = $this->documentNumberService->next('JE');
        } while (JournalEntry::query()->where('entry_number', $number)->exists());

        return $number;
    }

    private function money(mixed $value): float
    {
        return round((float) $value, 2);
    }

    private function positiveMoney(mixed $value, string $field): float
    {
        $amount = $this->money($value);
        if ($this->moneyCents($amount) <= 0) {
            throw ValidationException::withMessages([
                $field => ['The amount must be greater than zero.'],
            ]);
        }

        return $amount;
    }

    private function moneyCents(mixed $value): int
    {
        return (int) round(((float) $value) * 100);
    }

    private function financialSnapshot(object $model): array
    {
        if ($model instanceof Supplier) {
            return [
                'uuid' => $model->uuid,
                'name' => $model->name,
                'phone' => $model->phone,
                'email' => $model->email,
                'tax_number' => $model->tax_number,
                'opening_balance' => $this->money($model->opening_balance),
                'current_balance' => $this->money($model->current_balance),
                'status' => $model->status,
                'sync_version' => $model->sync_version,
                'deleted_at' => $model->deleted_at?->toISOString(),
            ];
        }

        if ($model instanceof Purchase) {
            return [
                'uuid' => $model->uuid,
                'supplier_id' => $model->supplier_id,
                'purchase_number' => $model->purchase_number,
                'supplier_invoice_number' => $model->supplier_invoice_number,
                'purchase_date' => $model->purchase_date?->toISOString(),
                'due_date' => $model->due_date?->toISOString(),
                'subtotal' => $this->money($model->subtotal),
                'discount_value' => $this->money($model->discount_value),
                'tax_value' => $this->money($model->tax_value),
                'total' => $this->money($model->total),
                'paid_amount' => $this->money($model->paid_amount),
                'remaining_amount' => $this->money($model->remaining_amount),
                'status' => $model->status,
                'sync_version' => $model->sync_version,
                'deleted_at' => $model->deleted_at?->toISOString(),
            ];
        }

        if ($model instanceof SupplierPayment) {
            return [
                'uuid' => $model->uuid,
                'supplier_id' => $model->supplier_id,
                'purchase_id' => $model->purchase_id,
                'cashbox_id' => $model->cashbox_id,
                'bank_account_id' => $model->bank_account_id,
                'payment_date' => $model->payment_date?->toISOString(),
                'payment_method' => $model->payment_method,
                'reference_number' => $model->reference_number,
                'amount' => $this->money($model->amount),
                'sync_version' => $model->sync_version,
                'deleted_at' => $model->deleted_at?->toISOString(),
            ];
        }

        return [];
    }

    private function record(string $event, object $model, ?User $actor, array $properties = []): void
    {
        $this->auditLogService->record(
            new AuditEvent($event, $model::class, (string) $model->id, [
                'action' => $event,
                'sync_version' => $model->sync_version ?? null,
                ...$properties,
            ]),
            $actor,
        );
    }
}
