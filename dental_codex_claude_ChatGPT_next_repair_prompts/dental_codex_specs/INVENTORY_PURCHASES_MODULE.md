# Inventory, Purchases, and Suppliers Module Specification

## Goal
Manage dental materials, stock levels, purchases, suppliers, expiry dates, stock movements, and branch transfers.

## Tables
```text
suppliers
inventory_items
inventory_categories
inventory_movements
purchases
purchase_items
stock_adjustments
branch_transfers
```

## Inventory Item Fields
```text
id
uuid
name
category_id
sku
barcode
supplier_id nullable
unit
quantity_on_hand
minimum_quantity
expiry_date nullable
purchase_price
selling_price nullable
storage_location
branch_id
status
created_at
updated_at
deleted_at
sync_version
```

## Features
- Add/edit materials.
- Barcode support.
- Stock alerts.
- Expiry alerts.
- Purchase invoice.
- Supplier balance.
- Stock movement history.
- Manual stock adjustment.
- Branch transfer.
- Link materials to services/treatments.
- Estimate treatment cost based on used materials.

## Screens
- InventoryDashboard
- InventoryList
- InventoryItemDetails
- AddInventoryItem
- PurchasesList
- PurchaseDetails
- CreatePurchase
- SuppliersList
- SupplierDetails
- StockMovementPage

## Reports
- Low stock
- Expiring soon
- Purchase summary
- Supplier balance
- Stock valuation
- Material usage by service

## Permissions
```text
inventory.view
inventory.create
inventory.update
inventory.delete
purchases.view
purchases.create
suppliers.view
suppliers.create
```
