# Accounting, Invoices, Payments, and Financial Module Specification

## Goal
Build a complete financial system for dental clinics: invoices, payments, installments, expenses, cashboxes, bank accounts, doctor commissions, journal entries, financial reports.

## Backend Tables

### invoices
```text
id
uuid
patient_id
doctor_id nullable
branch_id
invoice_number
invoice_date
due_date nullable
subtotal
discount_type: fixed | percentage nullable
discount_value
tax_value
total
paid_amount
remaining_amount
status: draft | unpaid | partially_paid | paid | cancelled | refunded
notes
created_by
created_at
updated_at
deleted_at
sync_version
```

### invoice_items
```text
id
invoice_id
service_id nullable
treatment_plan_item_id nullable
tooth_number nullable
description
quantity
unit_price
discount_value
tax_value
total
```

### payments
```text
id
uuid
patient_id
invoice_id nullable
branch_id
cashbox_id nullable
bank_account_id nullable
amount
payment_method: cash | card | bank_transfer | insurance | installment | wallet | other
payment_date
reference_number nullable
notes
created_by
created_at
updated_at
deleted_at
sync_version
```

### expenses
```text
id
uuid
branch_id
expense_category_id
amount
expense_date
payment_method
cashbox_id nullable
bank_account_id nullable
description
attachment_file_id nullable
created_by
created_at
updated_at
deleted_at
sync_version
```

### cashboxes
```text
id
uuid
branch_id
name
opening_balance
current_balance
status
created_at
updated_at
```

### bank_accounts
```text
id
uuid
bank_name
account_name
account_number
current_balance
created_at
updated_at
```

### journal_entries / journal_entry_lines
Implement simplified accounting entries for income, expenses, payments, refunds, salaries, purchases.

## APIs
```http
GET    /api/invoices
POST   /api/invoices
GET    /api/invoices/{uuid}
PUT    /api/invoices/{uuid}
DELETE /api/invoices/{uuid}
POST   /api/invoices/{uuid}/payments
GET    /api/payments
POST   /api/payments
GET    /api/expenses
POST   /api/expenses
GET    /api/cashboxes
GET    /api/bank-accounts
GET    /api/reports/financial-summary
GET    /api/reports/profit-loss
GET    /api/reports/patient-balances
GET    /api/reports/doctor-commissions
```

## Flutter Screens
- FinancialDashboardPage
- InvoicesListPage
- InvoiceDetailPage
- CreateInvoicePage/Dialog
- PaymentsListPage
- ReceivePaymentDialog
- ExpensesListPage
- AddExpenseDialog
- CashboxPage
- BankAccountsPage
- FinancialReportsPage

## Required Features
- Create invoice from visit or treatment plan.
- Add services and tooth-related items.
- Partial payments.
- Installments.
- Patient debt tracking.
- Receipts.
- Refunds.
- Discounts.
- Taxes optional.
- Doctor commissions.
- Cashbox movement.
- Bank account movement.
- Print invoice PDF.
- Print receipt PDF.
- Export Excel/PDF.

## Financial Dashboard
Cards:
- Today income
- Today expenses
- Net profit
- Pending debts
- Cashbox balance
- Bank balance
- Monthly revenue
- Doctor commissions due

Charts:
- Revenue vs expenses
- Payment methods
- Top services
- Doctor revenue

## Offline Requirements
- Create invoices offline.
- Receive payments offline with local receipt number.
- Sync payment later.
- Prevent duplicate receipt numbers by using UUID/local prefix offline.
- Financial conflicts require admin review.

## Permissions
```text
finance.view
finance.invoices.create
finance.invoices.update
finance.invoices.delete
finance.payments.create
finance.expenses.create
finance.reports.view
finance.profit.view
finance.discounts.apply
```

## Audit Logs
Mandatory for:
- Invoice create/update/delete/cancel
- Payment create/update/delete/refund
- Expense create/update/delete
- Discount changes
- Cashbox operations
