# Reports Module Specification

## Goal
Provide medical, financial, administrative, inventory, and performance reports with filters, charts, PDF export, Excel export, and print support.

## Report Categories

### Medical Reports
- New patients
- Visits
- Treatments completed
- Treatment plans
- Dental chart conditions
- Most common problems
- Patients without recent visits

### Appointment Reports
- Appointments by status
- No-show rate
- Cancellation rate
- Doctor schedule utilization
- Chair utilization

### Financial Reports
- Revenue
- Expenses
- Net profit
- Patient debts
- Invoice aging
- Payment methods
- Discounts
- Taxes
- Cashbox movement
- Bank movement
- Doctor commissions

### Inventory Reports
- Low stock
- Expiring materials
- Stock valuation
- Purchase summary
- Supplier balances
- Material usage

### HR Reports
- Attendance
- Absence
- Salaries
- Advances
- Employee performance

### Assets Reports
- Assets list
- Maintenance due
- Maintenance costs
- Depreciation

## Global Requirements
Every report supports:
- Date range
- Branch filter
- Doctor filter where relevant
- Status filter where relevant
- PDF export
- Excel export
- Print
- Chart visualization
- Summary cards

## UI
Reports dashboard with categories. Each report page includes:
- Filter bar
- KPI summary cards
- Chart area
- Data table
- Export buttons

## Permissions
```text
reports.view
reports.medical.view
reports.financial.view
reports.profit.view
reports.inventory.view
reports.hr.view
reports.assets.view
reports.export
```
