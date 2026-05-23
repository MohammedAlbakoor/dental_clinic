# Batch 08 - Inventory, Purchases, Suppliers, and Assets Review

Scope reviewed:
- Inventory, purchases, suppliers, assets, stock tracking, inventory movement, expiration handling, and purchase workflows
- Flutter inventory and assets pages, widgets, providers, repositories, models, remote data sources, routes, permissions, and endpoint mappings
- Laravel inventory and assets routes, controllers, requests, resources, models, services, config, migrations, seed coverage, and feature tests
- Compared against `dental_codex_specs/INVENTORY_PURCHASES_MODULE.md` and `dental_codex_specs/ASSETS_MODULE.md`

No application code was modified. Targeted backend tests were executed and passed:
- `php artisan test --filter=InventoryPurchasesModuleTest`: 2 passed, 48 assertions
- `php artisan test --filter=AssetsModuleTest`: 2 passed, 31 assertions

## Review Matrix

| Area | Status | Implemented | Missing | Temporary/Placeholder | Problems | Suggestions |
| --- | --- | --- | --- | --- | --- | --- |
| Inventory module coverage | Partial | Real Laravel tables, models, service logic, APIs, permissions, resources, reports, audit logs, and Flutter pages exist for inventory items, categories, suppliers, purchases, adjustments, transfers, movements, dashboard, lists, and detail views. | Barcode scanning workflow, standalone StockMovementPage, material-to-service and treatment usage links, treatment cost estimation, durable offline sync, frontend report pages, item filters/search UI, category management UI, and true branch stock accounting are missing. | Frontend category, supplier, inventory item, asset supplier, and branch inputs are mostly raw codes, UUIDs, or numeric text boxes. | The module is an MVP with useful CRUD and basic stock arithmetic, but it does not yet satisfy branch-aware clinic inventory or treatment-cost workflow requirements. | Keep the current backend as a foundation, then add branch stock balances, lot/expiry records, selectors, scanner support, treatment material usage, and stock report pages. |
| Inventory schema and migrations | Partial | Spec tables are present: `suppliers`, `inventory_items`, `inventory_categories`, `inventory_movements`, `purchases`, `purchase_items`, `stock_adjustments`, and `branch_transfers`. Core fields such as UUIDs, SKU, barcode, quantities, expiry, prices, branch IDs, soft deletes, and sync versions exist where expected. | No stock lot or batch table, no per-branch quantity table, no branch foreign keys, no material usage/service linking tables, no purchase payment ledger, no supplier payment ledger, and no movement sync version. | None. | `inventory_items.quantity_on_hand` is a single aggregate while branch transfer uses branch IDs, so multi-branch stock cannot be represented correctly. `expiry_date` is item-level, so multiple batches with different expiry dates cannot be tracked. | Add `inventory_stock_lots`, `branch_inventory_balances`, and material usage tables. Treat `inventory_movements` as the ledger and derive branch balances from movements or keep them transactionally reconciled. |
| Inventory backend APIs | Partial | Routes cover dashboard, categories, inventory item CRUD, movements, adjustments, transfers, supplier list/create/show/update, purchase list/create/show, and low-stock/expiry/purchase/supplier/valuation reports. Permission middleware is applied. | No purchase update/cancel/receive/payment routes, no supplier delete/inactivate route, no category CRUD, no transfer listing/detail route, no stock adjustment listing, no report route for material usage by service, and no API for barcode lookup. | None. | Supplier update uses `suppliers.create` middleware instead of a distinct update permission. Purchase statuses include `draft` and `cancelled`, but creation always posts stock and supplier balance regardless of status. | Add granular workflow routes and permissions. Separate purchase draft, receiving, posting, payment, return, and cancel actions from raw create. |
| Inventory service logic | Partial | `InventoryService` wraps writes in transactions, creates opening/purchase/adjustment/transfer movements, recalculates supplier opening/current balances, updates item stock and purchase price on purchases, and records audit events. | No idempotency keys, no atomic purchase number sequence, no negative-stock guard for manual adjustments, no destination stock credit for transfers, no transfer-in movement, no lot-level costing/expiry, and no usage deduction from treatments. | None. | `purchaseNumber()` uses total row count plus one and can collide under concurrency. Manual adjustments can drive stock below zero. Branch transfer decrements the source item but does not add stock to the destination branch. | Add sequence table or database-generated document numbers, idempotency keys, stock availability checks, transfer-in movements, and branch-balance reconciliation tests. |
| Stock tracking and movements | Partial | Opening stock, purchases, manual adjustments, and transfer-out entries are recorded with balance-after, unit cost, reference type/id, notes, creator, and timestamp. Item details display movement history. | Transfer-in movements, usage movements from visits/treatments, expired stock movements, return movements, reservation/committed stock, per-branch balances, and movement detail pages are missing. | No standalone StockMovementPage; movements are only shown inside item details. | Movement history is useful, but it is not a full inventory ledger because branch and batch dimensions are incomplete. | Promote movements to a first-class ledger with source/destination branch fields, stock lot references, and dedicated screens/reports. |
| Expiration handling | Partial | `expiry_date` exists on inventory items and purchase items. Dashboard and reports expose expiring-soon items based on configurable alert days. Flutter dashboard and list show expiry status. | No per-batch expiry tracking, no FE expiry input in the purchase dialog, no expired stock workflow, no quarantine/disposal adjustment workflow, no FIFO/FEFO issue logic, and no notification job. | None. | Purchases can overwrite an item-level expiry date, so newer stock can erase visibility of older or differently expiring batches. Expiring-soon reports cannot distinguish quantities by lot. | Track expiry at stock-lot level, report expiring quantities by lot and branch, and add expiry disposal/adjustment workflows. |
| Inventory frontend UX | Partial | Dashboard, inventory list, item details, suppliers list/detail, purchases list/detail, add/edit item, add supplier, create purchase, adjust stock, and transfer stock are wired to providers and APIs. Permission gates hide core actions. | No filter/search controls on list pages, no barcode scan/lookup, no real selectors for categories/suppliers/items/branches, no frontend inventory report pages, no standalone movement page, and no local/offline inventory data source. | Dialogs use raw `UUID` placeholders for supplier and item selection; branch transfer defaults to text values `1` and `2`. | Daily users must know UUIDs/codes to create items, purchases, and assets. This is error-prone and below production workflow quality. | Replace raw text fields with searchable selectors, add scanner workflow, add filters, and surface report endpoints in UI. |
| Suppliers | Partial | Backend supplier create/update/list/show, opening/current balance, status, soft deletes, resources, tests, and Flutter list/create/detail exist. Supplier balance report is implemented. | No frontend supplier edit, no supplier delete/inactivate workflow, no supplier payments/credits, no purchase history on supplier detail, no balance ledger, no address display in detail despite model support, and no duplicate supplier controls. | Add supplier dialog creates only a subset of fields and has no client validation for required name/email format. | Supplier balance is adjusted from opening balance and unpaid purchase remainder only; there is no way to pay suppliers or reconcile statements. | Add supplier detail tabs for purchases, payments, credits, and statement ledger. Wire edit/inactivate and add supplier payment workflow. |
| Purchase workflow | Partial | Backend purchase creation supports supplier, branch, invoice number, date, discount, tax, paid amount, line items, totals, status, supplier balance update, stock increase, and movement creation. Flutter can create and view purchases. | No edit/cancel/return/receive workflow, no multi-line frontend purchase editor, no purchase date picker in Flutter, no line expiry input in Flutter, no supplier/item selectors, no supplier payment workflow, no attachment/PDF invoice, and no purchase approval. | Flutter create dialog supports only one line item and defaults description if blank. | Backend allows caller-provided `draft` or `cancelled` status but still increments stock and supplier balance. This makes configured statuses misleading and potentially financially wrong. | Model purchases as draft, posted/received, paid, returned, and cancelled states. Only received/posting actions should affect stock and supplier balances; cancellation should create reversing movements. |
| Purchase reporting | Partial | Backend reports exist for low stock, expiring soon, purchase summary, supplier balances, and stock valuation. Global reports endpoints also reference inventory/assets. | No frontend pages for inventory reports, no material usage by service report, no branch/category/supplier filters for valuation and supplier balance, no export artifacts, and no drilldown from reports to source records. | Endpoint constants exist in Flutter but report endpoints are not consumed by inventory UI. | Reporting is API-level only for most inventory reports, limiting operational usefulness. | Build report screens with filters, detail rows, drilldowns, and export generation. Add material usage reporting after treatment material usage is implemented. |
| Asset module coverage | Partial | Real backend assets tables, models, service, CRUD APIs, maintenance scheduling, dashboard, reports, resources, permissions, audit logs, and feature tests exist. Flutter has assets dashboard/list/detail, add/edit/delete, and schedule maintenance. | MaintenanceCalendar and MaintenanceReports screens from the spec are missing. Asset category API/UI, maintenance update/complete/cancel workflows, warranty alerts, asset status history, supplier selectors, and branch selectors are missing. | Supplier is entered as raw UUID; category is entered as raw code. | Current assets module is usable for basic register and scheduled maintenance, but not ready for full maintenance operations or lifecycle governance. | Add maintenance calendar/report pages, maintenance completion, warranty alerts, status history, category management, and selectors for supplier/category/branch. |
| Asset schema and depreciation | Partial | `assets`, `asset_categories`, `asset_maintenance`, and `asset_depreciation` exist. Asset fields align closely with spec: branch, category, serial, purchase, supplier, warranty, location, status, notes, soft delete, and sync version. Depreciation rows are generated. | No asset status history table, no configurable depreciation method/life/salvage value, no maintenance attachments/vendor fields, and no warranty alert table/job. | None. | Depreciation is hard-coded to straight-line over five years and report output does not expose the generated schedule rows. | Store depreciation policy per category or asset, expose depreciation schedule, and add status-history rows for every status transition. |
| Asset maintenance lifecycle | Partial | Scheduling maintenance creates `asset_maintenance`, can include scheduled/completed dates, cost, status, notes, and sets asset status to maintenance when scheduled. Dashboard and reports count due maintenance. | No endpoint/UI to complete, cancel, reschedule, or edit maintenance after creation. No automatic return from maintenance to active. No calendar view. | Detail page labels the maintenance table as a calendar, but it is a basic table. | Scheduling future maintenance immediately changes asset status to `maintenance`, which can make active equipment appear unavailable before service starts. | Separate scheduled maintenance from current asset operating status. Add maintenance occurrence statuses and actions: schedule, start, complete, cancel, reschedule. |
| Asset frontend UX | Partial | Assets dashboard KPIs, table, details, add/edit dialog, delete confirmation, maintenance scheduling, and permission-aware buttons are implemented. | No filters/search, no maintenance calendar, no report pages, no status selector in asset dialog, no branch field, no category/supplier pickers, and no warranty alert view. | Supplier UUID placeholder and category-code text entry. | Users cannot manage asset status directly from the dialog and must know internal category codes and supplier UUIDs. | Add structured pickers, status controls, filters, and dedicated maintenance calendar/report pages. |
| Providers and repositories | Partial | Riverpod providers and repositories wrap remote APIs for inventory and assets. Action controllers refresh related providers after writes. | No local/offline data source, no sync queue, no frontend wrapper for inventory report endpoints, no asset report data source methods, no supplier update method in Flutter repository, no purchase filtering parameters, and no branch-aware provider families. | None. | `sync_version` fields exist but there is no inventory/assets offline conflict workflow on the client beyond including sync version on update. | Add local stores and sync workers after branch/lot design is stable. Expand repositories to cover existing report and update endpoints. |
| Permissions and audit | Partial | Inventory, purchase, supplier, asset, and maintenance permissions exist and are enforced on most routes. Audit events are recorded for create/update/delete and stock/maintenance events. | No suppliers update/delete permission, no purchase cancel/update/payment permissions, no asset maintenance update/complete permission split, and no audit events for report/export access. | None. | Supplier update is guarded by create permission. Purchase creation permission covers creating a purchase that posts stock and supplier balance. | Split permissions by operational risk: receive stock, adjust stock, transfer stock, cancel purchase, pay supplier, complete maintenance, and export reports. |
| Backend tests | Partial | `InventoryPurchasesModuleTest` covers supplier/item/purchase creation, movements, adjustments, transfers, reports, deletion, audit, and permissions. `AssetsModuleTest` covers asset creation, depreciation, maintenance scheduling, reports, sync conflict, deletion, audit, and permissions. Targeted tests pass. | No tests for purchase draft/cancel status behavior, concurrent purchase numbering, negative adjustment prevention, branch transfer destination stock, lot expiry, material usage, supplier payment, maintenance completion, status history, selectors, or report filters. | None. | Existing tests confirm current MVP behavior, but they do not protect the highest-risk stock accounting gaps. | Add service-level edge tests and end-to-end tests for branch transfer, purchase lifecycle, lot expiry, supplier balance reconciliation, and maintenance status lifecycle. |
| Frontend tests | Problem | No inventory/assets Flutter widget or provider tests were found under `test/`. | List, detail, dialogs, permissions, provider refresh, error states, and form validation are untested on the frontend. | None. | Backend tests can pass while daily UI workflows remain raw UUID/text driven or regress visually. | Add widget/provider tests for inventory dashboard/list/detail, purchase dialog multi-line behavior, stock actions, suppliers, assets, and maintenance scheduling. |
| Enterprise readiness | Problem | Basic transactional backend, permissions, audit logs, sync_version fields, dashboard metrics, and core CRUD screens exist. | No tenant isolation, robust branch inventory, idempotency, approval workflows, durable offline sync, barcode hardware integration, lot-level expiry, immutable posted documents, supplier payable workflow, maintenance lifecycle, or export artifacts. | Several UI workflows expose MVP raw identifiers instead of production selectors. | The module is not ready for multi-branch enterprise inventory or asset operations despite useful MVP foundations. | Prioritize stock correctness before adding more UI breadth: branch balances, stock lots, purchase posting/reversal, supplier ledger, maintenance lifecycle, idempotency, and tests. |

## Inventory Workflow Quality

Strengths:
- Backend inventory and purchase operations are implemented in services and transactions rather than static screens.
- Inventory item creation records opening stock movements.
- Purchases increase stock, update purchase price and expiry, record purchase movements, and increase supplier balance by the unpaid remainder.
- Manual adjustment and transfer actions exist and are visible from item detail.
- Low-stock and expiring-soon alerts appear in the dashboard and API reports.
- Permission gates and audit events are present for the main workflows.

Weaknesses:
- Workflow inputs are too raw for clinic staff: supplier UUIDs, item UUIDs, category codes, and branch IDs are typed manually.
- Branch transfer is not a true transfer because destination stock and transfer-in movement are not created.
- Purchase creation is too broad: it can post stock even when the status is draft or cancelled.
- Expiry is item-level, not lot-level, so stock cannot be managed safely when multiple batches exist.
- No treatment/service material usage path exists, so stock is not consumed by clinical workflows and treatment cost cannot be estimated from materials.

## Asset Management Readiness

Ready for:
- Basic asset register
- Asset create/edit/delete
- Dashboard KPIs for total, active, maintenance, broken, value, and maintenance due
- Basic maintenance scheduling
- Basic depreciation calculation
- Backend report endpoints for assets list, maintenance due, maintenance costs, and depreciation

Not ready for:
- Real maintenance operations calendar
- Completing/cancelling/rescheduling maintenance
- Current status history and lifecycle audit beyond general audit logs
- Warranty alerts
- Configurable depreciation
- Supplier/category/branch picker-driven workflows
- Enterprise asset availability tracking

## Purchase Workflow Review

Implemented:
- Purchase create/list/show APIs and Flutter list/detail/create screens.
- Server-side subtotal, discount, tax, total, paid, remaining, and status calculation.
- Stock increment for purchase lines linked to inventory items.
- Supplier balance increment by remaining amount.
- Purchase movement creation.

Critical gaps:
- No update, cancellation, return, or reversal flow.
- No supplier payment workflow.
- No frontend support for multiple line items.
- No frontend line expiry date entry.
- No supplier or item picker.
- No purchase invoice PDF/attachment.
- No posting boundary between draft purchase and received stock.

Main risk:
- The backend accepts `status` during purchase creation but still applies stock and supplier balance side effects. Draft and cancelled purchases should not affect stock or payable balances until explicitly posted or received.

## Missing Stock Logic

- Per-branch stock balances
- Transfer-in movement and destination branch stock credit
- Stock lot/batch records
- Lot-level expiry quantities
- FIFO/FEFO issue logic
- Negative stock prevention for adjustments and usage
- Stock reservations or committed quantities
- Material usage by service/treatment
- Treatment cost estimation from used materials
- Purchase returns and stock reversals
- Expired stock disposal workflow
- Unit conversions
- Barcode scan and barcode lookup workflow
- Idempotent stock posting for retried API calls
- Atomic purchase number generation

## Files Inspected

Specs:
- `dental_codex_specs/INVENTORY_PURCHASES_MODULE.md`
- `dental_codex_specs/ASSETS_MODULE.md`

Backend routes/config/support:
- `backend/routes/api.php`
- `backend/config/inventory.php`
- `backend/config/assets.php`
- `backend/app/Support/Permissions/PermissionKey.php`

Backend inventory and purchase source:
- `backend/database/migrations/2026_05_14_060000_create_inventory_purchases_tables.php`
- `backend/app/Services/Inventory/InventoryService.php`
- `backend/app/Http/Controllers/Api/InventoryItemController.php`
- `backend/app/Http/Controllers/Api/InventoryCategoryController.php`
- `backend/app/Http/Controllers/Api/InventoryReportController.php`
- `backend/app/Http/Controllers/Api/PurchaseController.php`
- `backend/app/Http/Controllers/Api/SupplierController.php`
- `backend/app/Http/Requests/Inventory/StoreInventoryItemRequest.php`
- `backend/app/Http/Requests/Inventory/UpdateInventoryItemRequest.php`
- `backend/app/Http/Requests/Inventory/StorePurchaseRequest.php`
- `backend/app/Http/Requests/Inventory/StoreStockAdjustmentRequest.php`
- `backend/app/Http/Requests/Inventory/StoreBranchTransferRequest.php`
- `backend/app/Http/Requests/Inventory/StoreSupplierRequest.php`
- `backend/app/Http/Requests/Inventory/UpdateSupplierRequest.php`
- `backend/app/Http/Resources/InventoryItemResource.php`
- `backend/app/Http/Resources/InventoryMovementResource.php`
- `backend/app/Http/Resources/InventoryCategoryResource.php`
- `backend/app/Http/Resources/PurchaseResource.php`
- `backend/app/Http/Resources/PurchaseItemResource.php`
- `backend/app/Http/Resources/SupplierResource.php`
- `backend/app/Models/InventoryItem.php`
- `backend/app/Models/InventoryCategory.php`
- `backend/app/Models/InventoryMovement.php`
- `backend/app/Models/Purchase.php`
- `backend/app/Models/PurchaseItem.php`
- `backend/app/Models/Supplier.php`
- `backend/app/Models/StockAdjustment.php`
- `backend/app/Models/BranchTransfer.php`

Backend assets source:
- `backend/database/migrations/2026_05_14_061000_create_assets_tables.php`
- `backend/app/Services/Assets/AssetService.php`
- `backend/app/Http/Controllers/Api/AssetController.php`
- `backend/app/Http/Controllers/Api/AssetReportController.php`
- `backend/app/Http/Requests/Assets/StoreAssetRequest.php`
- `backend/app/Http/Requests/Assets/UpdateAssetRequest.php`
- `backend/app/Http/Requests/Assets/StoreAssetMaintenanceRequest.php`
- `backend/app/Http/Resources/AssetResource.php`
- `backend/app/Http/Resources/AssetMaintenanceResource.php`
- `backend/app/Models/Asset.php`
- `backend/app/Models/AssetCategory.php`
- `backend/app/Models/AssetMaintenance.php`
- `backend/app/Models/AssetDepreciation.php`

Flutter inventory source:
- `lib/core/api/endpoints.dart`
- `lib/core/routing/app_router.dart`
- `lib/core/routing/app_navigation.dart`
- `lib/core/routing/route_names.dart`
- `lib/features/inventory/data/models/inventory_models.dart`
- `lib/features/inventory/data/datasources/inventory_remote_data_source.dart`
- `lib/features/inventory/data/repositories/inventory_repository.dart`
- `lib/features/inventory/presentation/providers/inventory_providers.dart`
- `lib/features/inventory/presentation/pages/inventory_dashboard_page.dart`
- `lib/features/inventory/presentation/pages/inventory_list_page.dart`
- `lib/features/inventory/presentation/pages/inventory_item_details_page.dart`
- `lib/features/inventory/presentation/pages/purchases_list_page.dart`
- `lib/features/inventory/presentation/pages/purchase_details_page.dart`
- `lib/features/inventory/presentation/pages/suppliers_list_page.dart`
- `lib/features/inventory/presentation/pages/supplier_details_page.dart`
- `lib/features/inventory/presentation/widgets/inventory_item_dialog.dart`
- `lib/features/inventory/presentation/widgets/purchase_dialog.dart`
- `lib/features/inventory/presentation/widgets/supplier_dialog.dart`
- `lib/features/inventory/presentation/widgets/stock_action_dialogs.dart`
- `lib/features/inventory/presentation/widgets/inventory_widgets.dart`

Flutter assets source:
- `lib/features/assets/data/models/asset_models.dart`
- `lib/features/assets/data/datasources/assets_remote_data_source.dart`
- `lib/features/assets/data/repositories/assets_repository.dart`
- `lib/features/assets/presentation/providers/assets_providers.dart`
- `lib/features/assets/presentation/pages/assets_list_page.dart`
- `lib/features/assets/presentation/pages/asset_details_page.dart`
- `lib/features/assets/presentation/widgets/asset_dialogs.dart`

Tests:
- `backend/tests/Feature/InventoryPurchasesModuleTest.php`
- `backend/tests/Feature/AssetsModuleTest.php`
- `test/` was scanned for inventory/assets coverage; no Flutter inventory/assets tests were found.

## Recommended Improvements

1. Redesign stock accounting around branch balances and stock lots before expanding UI breadth.
2. Split purchase lifecycle into draft, receive/post, pay supplier, return, and cancel/reverse workflows.
3. Add lot-level expiry tracking with expiring quantity reports and disposal workflows.
4. Replace raw UUID/code/branch text fields with searchable selectors and barcode scan/lookup flows.
5. Add transfer-in movements and destination branch stock credits, then test branch transfer reconciliation.
6. Prevent negative stock unless explicitly permitted by role and reason, and audit override usage.
7. Add treatment/service material usage mapping and automatic stock usage movements from completed clinical work.
8. Add supplier payments, credits, statements, and balance ledger reconciliation.
9. Add maintenance lifecycle APIs and UI: complete, cancel, reschedule, calendar, reports, and status transitions.
10. Add asset status history and configurable depreciation policies.
11. Add frontend report pages for existing inventory and asset report endpoints, with filters and exports.
12. Add backend edge tests for concurrency, idempotency, branch transfers, lot expiry, purchase cancellation, supplier balance reconciliation, and maintenance completion.
13. Add Flutter widget/provider tests for inventory, purchase, supplier, asset, and maintenance workflows.
