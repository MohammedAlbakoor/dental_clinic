# Batch 07 - Finance and Accounting Review

Scope reviewed:
- Invoices, payments, expenses, accounting, financial workflows, cashboxes, bank accounts, transactions, debts, installments, and reports
- Finance-related Flutter pages, widgets, providers, repositories, models, and local/remote data sources
- Backend finance APIs, controllers, requests, resources, models, migrations, services, config, permissions, reports, and tests
- Compared against `dental_codex_specs/ACCOUNTING_MODULE.md`, `dental_codex_specs/REPORTS_MODULE.md`, and finance/accounting references in `dental_codex_specs/PROJECT_MASTER_SPEC.md`

No application code was modified. No tests were executed; existing tests were inspected.

## Review Matrix

| Area | Status | Implemented | Missing | Temporary/Placeholder | Problems | Suggestions |
| --- | --- | --- | --- | --- | --- | --- |
| Finance module coverage | Partial | Core invoices, invoice items, payments, refunds, expenses, cashboxes, bank accounts, simple journal entries, financial dashboard, and financial reports exist across backend and Flutter. | Installment schedules, receipts/PDFs, real export files, bank/cashbox movement ledgers, accounting accounts, invoice aging, tax/discount reports, doctor commission posting, and plan/visit invoice automation are missing. | Print/export actions often show queued/placeholder toasts. Offline local data source is an in-memory stub. | The module is a useful MVP, but it does not yet meet the full accounting specification or enterprise finance requirements. | Treat current code as a transactional foundation; add ledgers, document generation, installment/debt workflows, and accounting controls before production use. |
| Invoices | Partial | Backend has migrations, model, resource, create/list/show/update/delete routes, validation, audit events, and journal entry creation. Flutter has list/detail/create/edit dialogs and invoice item totals. | No invoice cancellation endpoint, no invoice PDF generation, no invoice from visit/treatment plan, no invoice aging, no immutable posted state, no credit notes, no approval flow, and no service catalog picker. | `printInvoicePdf` shows an informational toast only. Patient, doctor, branch, cashbox, and service inputs are raw IDs/UUID text fields. | Invoice numbering uses row count plus one, which can collide under concurrency. Updating/deleting invoices does not reverse or adjust previous journal entries. Deleting a paid invoice is allowed as a soft delete without a finance-specific reversal workflow. | Add atomic number sequences, posted/cancelled/voided states, reversal journals, invoice document generation, searchable patient/service/doctor selectors, and prohibit destructive changes once financial activity exists. |
| Invoice calculations | Partial | Backend recalculates line totals, invoice subtotal, invoice discount, tax, total, paid amount, remaining amount, and status. Flutter mirrors invoice item and invoice total calculations. | No currency model, no configurable rounding rules, no line-level percentage discounts, no tax rate model, no tax-inclusive mode, and no validation that invoice status is compatible with paid/remaining amounts. | None. | Frontend and backend duplicate calculation logic. Discount validation only checks permission and minimum value; percentage discount over 100 is silently clamped in calculations rather than rejected. Invoice-level fixed discount is capped to subtotal, while total is based on line totals, which can make edge cases hard to explain. | Centralize calculation rules server-side, expose calculated previews, reject invalid discount/tax combinations, add money value objects or integer minor-unit storage, and test rounding/edge cases. |
| Payments and refunds | Partial | Backend can create standalone or invoice-linked payments, update invoice balances, move cashbox/bank balances, create payment journals, and create negative refund payments. Flutter can receive and refund payments. | No update/delete payment routes, no receipt PDF, no payment allocation across multiple invoices, no overpayment/wallet handling, no payment reversal approval, and no settlement/reconciliation workflow. | Receipt/print functionality is absent from UI; refunds do not ask for amount in the current Flutter flow. | Payments can exceed invoice total; invoice remaining clamps to zero, but no overpayment liability is tracked. A payment can reference both cashbox and bank account, causing both balances to move. `installment` is only a payment method, not a schedule. | Enforce one destination account per payment, prevent or explicitly record overpayments, add receipt generation, support partial refund amount entry, and model payment allocation/reversal separately from raw negative payments. |
| Expenses | Partial | Expense tables, categories, create/list API, validation, cashbox/bank balance movement, journal entry, audit log, Flutter list, and add expense dialog exist. | No update/delete/refund expense APIs, no attachments workflow, no approval, no recurring expenses, no vendor/supplier link, no expense report detail, and no payroll/purchase posting integration. | Category list is hard-coded in Flutter and config-driven on backend. | Expenses allow either or both cashbox and bank account IDs; both balances can be decremented. There is no negative-balance policy or account closure control. | Add account exclusivity validation, attachment upload, approvals, update/reversal workflows, recurring expenses, and unified posting from payroll/purchases. |
| Cashbox | Partial | Cashboxes table/model/resource, seeded main cashbox, list API, balance updates from payments/refunds/expenses, and Flutter list page exist. | No open/close cashbox workflow, no cashbox sessions/shifts, no movement ledger, no transfers, no cash count, no variance approval, no branch/user ownership, and no close/day-end report. | Page is read-only. | Current balance is a mutable aggregate updated by increments, with no independent movement table for reconciliation. No protection against editing/deleting source transactions after balances move. | Introduce `cashbox_movements` and cashbox sessions, derive/reconcile balances from movements, require cashier ownership, and add close-count variance controls. |
| Bank accounts | Partial | Bank account table/model/resource, seeded main bank account, list API, balance updates from payments/refunds/expenses, and Flutter list page exist. | No create/update/delete accounts, bank movement ledger, transfers, reconciliation, statements, deposits, fees, or branch ownership. | Page is read-only. | Bank balances are direct aggregate fields without ledger-level audit or reconciliation support. | Add bank movement ledger, account management, transfer workflows, reconciliation status, and statement import/export support. |
| Accounting ledger | Problem | `journal_entries` and `journal_entry_lines` exist. Invoice, payment, refund, and expense creation writes simple balanced entries. | No chart of accounts table, accounts table from master spec, ledger reports, trial balance, general ledger, accounts receivable control reconciliation, retained earnings, fiscal periods, locked periods, reversals, or posting status. | Account codes/names are hard-coded in service methods. | Journal entries are not adjusted on invoice update/delete, payment delete/update is not supported, and there is no constraint ensuring debits equal credits. This is not yet a reliable accounting subledger. | Add chart of accounts, posting service, balanced-entry validation, reversal entries, period locks, ledger reports, and reconciliation checks between invoices/payments/cashbox/bank/journal totals. |
| Transactions and integrity | Problem | Financial creates run inside database transactions and use audit logging. Invoice updates have `sync_version` conflict checks. | No idempotency keys, no unique receipt reference constraint, no atomic sequence table, no transaction source ledger, no sync conflict review API, and no duplicate offline replay protection. | Offline queue is represented only by local pending status in memory. | Count-based invoice/receipt/journal numbers are unsafe under concurrent requests. Balance increments can double-apply if an API request is retried without idempotency. | Add idempotency keys, unique receipt/invoice sequence tables, transaction/movement ledger rows, duplicate detection for offline sync, and retry-safe posting semantics. |
| Debts and patient balances | Partial | Invoice `remaining_amount`, patient resource balance/has_debt, patient balances report, and dashboard pending debts exist. | Patient list `has_debt` filter is intentionally nonfunctional, patient summary financial card returns zeros, no invoice aging buckets, no debt collection workflow, no statements, no reminders, no write-off/bad-debt flow. | `PatientController::summary` returns placeholder financial numbers. | Debt appears in patient detail only where `PatientResource` is used with permission; list filtering/sorting by debt does not work. | Implement debt filtering/sorting using invoice aggregates, add patient statement and aging reports, and add collection/reminder/write-off workflows. |
| Installments | Problem | Payment method enum includes `installment`. | No `installments` migration/model/API/UI, no due dates, no schedule generation, no installment status, no reminders, no late fees, and no payment allocation to installment rows. | Installment is only a payment-method string. | The spec explicitly requires installments, but the app cannot create or track an installment plan. | Add installment plans tied to invoices/patients, generated schedule rows, due reminders, allocation logic, status transitions, and reporting. |
| Doctor commissions | Partial | Financial summary and commission report calculate a fixed configured commission rate from paid invoice amounts. HR module also has doctor commission tables and pages. | Accounting does not create `doctor_commissions` rows from invoice/payment events, does not use doctor-specific commission rules, and does not track paid/due commission lifecycle. | Financial report shows doctor IDs rather than names. | There are two disconnected approaches: financial reports calculate commissions on the fly, while HR commission tables require separate rows. This can produce inconsistent commission totals. | Choose one commission source of truth, post commissions from payments/invoices using doctor/service rules, track due/paid/reversed status, and expose doctor names and drilldowns. |
| Reports | Partial | `/api/reports/financial-summary`, `/profit-loss`, `/patient-balances`, `/doctor-commissions`, and global `/reports/financial` exist. Flutter has financial dashboard, financial reports page, and global reports dashboard. | No invoice aging, cashbox movement, bank movement, discounts, taxes, detailed revenue, payment methods report page, top-services table, branch/doctor/status filters across reports, real charts, drilldowns, print, PDF, or Excel generation. | Financial dashboard chart area is status chips only. Financial reports export buttons show toast only. Global export endpoint returns queued status without generating files. | Reporting is summary-level and cannot be used for audit, reconciliation, or management close. | Build report query objects with filters, detail rows, charts, exports, and reconciliation reports. Add async export jobs that produce downloadable files. |
| Frontend finance UX | Partial | Main finance pages exist for dashboard, invoices, invoice details, payments, expenses, cashboxes, bank accounts, and financial reports. Permission gates hide core actions. | No patient/service/account selectors, no filters UI for existing `FinanceFilters`, no print/download flows, no cashbox close flow, no bank reconciliation flow, no installment screens, and no conflict review screen. | Cashbox/bank pages are read-only. Chart and export sections are placeholders. | Raw UUID/ID entry makes the workflow error-prone and unsuitable for daily clinic finance users. | Add searchable selectors, filter bars, drilldowns, document previews, account pickers constrained by payment method, and dedicated workflows for cashbox/bank/installments. |
| Offline and sync | Problem | Repository can create pending invoices/payments/expenses in a local in-memory data source and generates local UUID/reference prefixes. Invoice update conflict can store server payload locally. | No persistent local database for accounting, no sync worker, no push/pull replay, no idempotent server sync for finance, no duplicate receipt prevention beyond local prefix, no admin conflict review, and no durable cash/bank balance handling offline. | `AccountingLocalDataSource` exports an in-memory stub. | Pending finance operations disappear when app process resets. Offline payments can alter local invoice balances without a guaranteed server reconciliation path. | Implement durable local storage, a sync queue with idempotency keys, server-side reconciliation, conflict review UI, and admin approval for financial conflicts. |
| Permissions and audit | Partial | Finance permission keys exist; routes use finance view/create/update/delete/report/profit permissions. Discount permission is enforced in service. Audit logs are written for invoice create/update/delete, payment create/refund, and expense create. | No explicit permissions for refund, cashbox operations, bank operations, journal/ledger access, invoice cancel, receipt print, export finance, or installments. Audit logs are missing for payment update/delete, expense update/delete, cashbox/bank operations, journal adjustments, and exports. | None. | Refund uses the same create payment permission. Cashbox and bank access are only finance view. | Split sensitive permissions by workflow, log every financial document/export/reversal/account movement, and add audit report views. |
| Backend tests | Partial | `AccountingModuleTest` covers invoice creation, totals, partial/full payments, refunds, expenses, cashbox/bank balance movement, financial reports, patient balance, sync conflict, delete, permissions, and discount permission. `ReportsModuleTest` covers financial aggregate reporting and queued export response. | No tests for concurrent numbering, overpayment, double destination accounts, journal balance validation, reversal entries, installment plans, report filters, export file generation, cashbox sessions, bank reconciliation, debt filters, offline sync replay, or receipt/PDF output. | None. | Existing tests mostly confirm the current MVP behavior and do not exercise enterprise accounting risks. | Add finance service unit tests, database constraint tests, concurrency/idempotency tests, and end-to-end tests for invoice-payment-refund-ledger reconciliation. |
| Enterprise readiness | Problem | Basic data model, permissions, audit logs, and transaction wrappers exist. | No tenant/branch accounting controls, fiscal periods, close/lock, approvals, reconciliations, immutable posted documents, idempotency, durable offline sync, export artifacts, or full report suite. | Multiple user-facing actions are placeholders. | Current finance system is not ready for regulated or multi-branch enterprise accounting. | Add accounting controls and reconciliation first, then expand reporting and document generation. |

## Financial Integrity Review

Strengths:
- Financial create operations use database transactions.
- Invoice totals and payment status are recalculated server-side.
- Refunds are represented as negative payments tied to the original payment.
- Cashbox and bank balances are updated in the same transaction as payments/expenses/refunds.
- Audit logs exist for the main create/refund/delete events.
- Basic journal entries are balanced for invoice, payment, refund, and expense creation.

Risks:
- Invoice, receipt, refund, and journal numbers are generated from table counts, not atomic sequences.
- No idempotency keys exist for retry-safe payment or invoice creation.
- Payments and expenses can include both `cashbox_id` and `bank_account_id`, moving both balances.
- Overpayments are not tracked as credit/wallet/liability.
- Balance fields are directly incremented; there is no cashbox or bank movement ledger to reconcile.
- Journal entries are not reversed or adjusted when invoices are updated or deleted.
- There is no constraint or service assertion that each journal entry balances debits and credits.
- Deleting a paid invoice is technically possible through soft delete, without a finance reversal workflow.
- Offline finance data is in-memory only and cannot provide durable conflict or duplicate prevention.

## Calculation Concerns

- Backend and Flutter duplicate invoice total calculations; drift is likely as rules grow.
- Percentage discounts above 100 are accepted by validation and silently clamped during calculation.
- Invoice item discounts are fixed amounts only; percentage line discounts are absent.
- Tax is entered as a raw amount, not as configurable tax codes/rates.
- Money is stored as `decimal(12,2)` in the database but converted to `float` in PHP/Dart calculations.
- Invoice status can be manually set in create/update payloads even when incompatible with paid and remaining amounts.
- Doctor commission reports use a global config rate and paid invoice amount, while HR has separate doctor commission records and doctor-specific commission fields.
- Financial summaries count negative refund payments as reduced revenue, which is acceptable for cash reporting but not a full accrual accounting view.

## Reporting Quality

Implemented:
- Financial dashboard KPIs: today income, today expenses, net profit, pending debts, cashbox balance, bank balance, monthly revenue, doctor commissions due.
- Financial report endpoints: profit/loss, patient balances, doctor commissions.
- Global reports dashboard with financial aggregates.
- Basic report permission enforcement.

Gaps:
- No invoice aging report.
- No cashbox movement report.
- No bank movement report.
- No discount and tax reports.
- No payment method report page despite dashboard chart data.
- No branch/doctor/status filters in most report endpoints and no filter bar in Flutter.
- No detailed rows/drilldowns for report totals.
- No real chart widgets for financial dashboard chart data.
- No generated PDF, Excel, CSV, or print artifacts.
- Export endpoint only returns a queued status and UUID.

Quality assessment:
- Reporting is adequate for smoke-test dashboards and simple demos.
- Reporting is not adequate for reconciliation, month-end close, collections, accountant handoff, or enterprise management review.

## Missing Accounting Features

- Installment plans and installment rows.
- Chart of accounts and account management.
- Accounts table from master spec.
- Cashbox movements and cashbox sessions.
- Bank movements, transfers, and reconciliation.
- Invoice aging and patient statements.
- Real receipt generation and invoice PDF generation.
- Credit notes, voids, cancellations, and reversals.
- Fiscal periods and locked accounting periods.
- Posting status for financial documents.
- Trial balance, general ledger, and account ledger reports.
- Tax configuration and tax reports.
- Discount reports and discount approval/audit workflow.
- Doctor commission posting from real doctor/service rules.
- Finance exports that produce downloadable files.
- Durable offline sync and admin conflict review for finance.

## Enterprise Readiness

Current readiness: low to medium for a single-clinic MVP; low for enterprise.

Enterprise blockers:
- No immutable posted-document model.
- No close/lock period controls.
- No reconciliation workflows.
- No idempotency or atomic numbering.
- No durable offline sync for financial operations.
- No cashbox shift controls or variance management.
- No bank ledger or statement reconciliation.
- No detailed accounting ledger reports.
- Raw ID/UUID inputs make user error likely.
- Placeholder print/export/chart actions are visible in production UI paths.

Enterprise path:
- First stabilize financial integrity: idempotency, sequences, ledgers, reversals, cashbox/bank movements.
- Then add operational finance workflows: installments, receipts, PDFs, selectors, filters, cashbox close, bank reconciliation.
- Then build accounting/reporting depth: chart of accounts, journal controls, ledger reports, aging, statements, exports, and fiscal close.

## Files Inspected

Specs:
- `dental_codex_specs/ACCOUNTING_MODULE.md`
- `dental_codex_specs/REPORTS_MODULE.md`
- `dental_codex_specs/PROJECT_MASTER_SPEC.md`

Backend migrations/config:
- `backend/database/migrations/2026_05_14_050000_create_accounting_tables.php`
- `backend/database/migrations/2026_05_14_051000_add_refund_fields_to_payments_table.php`
- `backend/database/migrations/2026_05_14_062000_create_hr_tables.php`
- `backend/config/accounting.php`
- `backend/database/seeders/DatabaseSeeder.php`

Backend routes/controllers/services:
- `backend/routes/api.php`
- `backend/app/Services/Accounting/AccountingService.php`
- `backend/app/Http/Controllers/Api/InvoiceController.php`
- `backend/app/Http/Controllers/Api/PaymentController.php`
- `backend/app/Http/Controllers/Api/ExpenseController.php`
- `backend/app/Http/Controllers/Api/CashboxController.php`
- `backend/app/Http/Controllers/Api/BankAccountController.php`
- `backend/app/Http/Controllers/Api/FinancialReportController.php`
- `backend/app/Http/Controllers/Api/ReportsController.php`
- `backend/app/Http/Controllers/Api/PatientController.php`
- `backend/app/Http/Controllers/Api/CommissionController.php`

Backend requests/resources/models:
- `backend/app/Http/Requests/Accounting/StoreInvoiceRequest.php`
- `backend/app/Http/Requests/Accounting/UpdateInvoiceRequest.php`
- `backend/app/Http/Requests/Accounting/StorePaymentRequest.php`
- `backend/app/Http/Requests/Accounting/StoreExpenseRequest.php`
- `backend/app/Http/Requests/Accounting/RefundPaymentRequest.php`
- `backend/app/Http/Resources/InvoiceResource.php`
- `backend/app/Http/Resources/InvoiceItemResource.php`
- `backend/app/Http/Resources/PaymentResource.php`
- `backend/app/Http/Resources/ExpenseResource.php`
- `backend/app/Http/Resources/CashboxResource.php`
- `backend/app/Http/Resources/BankAccountResource.php`
- `backend/app/Http/Resources/PatientResource.php`
- `backend/app/Models/Invoice.php`
- `backend/app/Models/InvoiceItem.php`
- `backend/app/Models/Payment.php`
- `backend/app/Models/Expense.php`
- `backend/app/Models/ExpenseCategory.php`
- `backend/app/Models/Cashbox.php`
- `backend/app/Models/BankAccount.php`
- `backend/app/Models/JournalEntry.php`
- `backend/app/Models/JournalEntryLine.php`
- `backend/app/Models/DoctorCommission.php`
- `backend/app/Support/Permissions/PermissionKey.php`

Flutter accounting:
- `lib/features/accounting/data/datasources/accounting_remote_data_source.dart`
- `lib/features/accounting/data/datasources/accounting_local_data_source.dart`
- `lib/features/accounting/data/datasources/accounting_local_data_source_stub.dart`
- `lib/features/accounting/data/repositories/accounting_repository.dart`
- `lib/features/accounting/data/models/invoice_model.dart`
- `lib/features/accounting/data/models/invoice_item_model.dart`
- `lib/features/accounting/data/models/payment_model.dart`
- `lib/features/accounting/data/models/expense_model.dart`
- `lib/features/accounting/data/models/financial_summary_model.dart`
- `lib/features/accounting/data/models/finance_filters.dart`
- `lib/features/accounting/data/models/finance_sync_status.dart`
- `lib/features/accounting/data/models/cashbox_model.dart`
- `lib/features/accounting/data/models/bank_account_model.dart`
- `lib/features/accounting/presentation/providers/accounting_providers.dart`
- `lib/features/accounting/presentation/pages/financial_dashboard_page.dart`
- `lib/features/accounting/presentation/pages/invoices_list_page.dart`
- `lib/features/accounting/presentation/pages/invoice_detail_page.dart`
- `lib/features/accounting/presentation/pages/payments_list_page.dart`
- `lib/features/accounting/presentation/pages/expenses_list_page.dart`
- `lib/features/accounting/presentation/pages/cashbox_page.dart`
- `lib/features/accounting/presentation/pages/bank_accounts_page.dart`
- `lib/features/accounting/presentation/pages/financial_reports_page.dart`
- `lib/features/accounting/presentation/widgets/create_invoice_dialog.dart`
- `lib/features/accounting/presentation/widgets/receive_payment_dialog.dart`
- `lib/features/accounting/presentation/widgets/add_expense_dialog.dart`
- `lib/features/accounting/presentation/widgets/finance_widgets.dart`

Flutter reports/routing:
- `lib/features/reports/data/datasources/reports_remote_data_source.dart`
- `lib/features/reports/data/models/report_models.dart`
- `lib/features/reports/presentation/providers/reports_providers.dart`
- `lib/features/reports/presentation/pages/reports_dashboard_page.dart`
- `lib/core/api/endpoints.dart`
- `lib/core/routing/app_router.dart`
- `lib/core/routing/app_navigation.dart`
- `lib/core/routing/route_names.dart`
- `lib/core/permissions/permission_keys.dart`

Tests:
- `backend/tests/Feature/AccountingModuleTest.php`
- `backend/tests/Feature/ReportsModuleTest.php`
- `test/accounting/create_invoice_dialog_test.dart`

## Recommended Improvements

1. Add atomic document sequences and idempotency keys for invoices, payments, refunds, and journal entries.
2. Enforce account destination exclusivity for payments and expenses; a transaction should affect either cashbox or bank unless it is an explicit transfer.
3. Add cashbox and bank movement tables and derive/reconcile balances from movements.
4. Implement posted/cancelled/voided invoice states with reversal journal entries instead of destructive finance edits.
5. Add installment plan tables, APIs, UI, reminders, payment allocation, and reports.
6. Replace raw UUID/ID finance inputs with searchable patient, doctor, service, cashbox, and bank selectors.
7. Implement real invoice/receipt PDF generation and report export files.
8. Add invoice aging, patient statement, cashbox movement, bank movement, tax, discount, and payment method reports.
9. Unify doctor commission logic between accounting reports and HR commission records.
10. Add durable offline storage, sync replay, duplicate prevention, and admin conflict review for financial operations.
11. Add ledger-grade tests for balancing, overpayment, refunds, reversals, concurrent numbering, idempotency, and reconciliation.
12. Add fiscal period locks, chart of accounts, general ledger, trial balance, and account reconciliation before enterprise deployment.
