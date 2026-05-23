# Codex Execution Prompts

Use these prompts one by one. Do not send all at once.

---

## Prompt 1 — Foundation
Read `PROJECT_MASTER_SPEC.md` completely. Implement only the project foundation. Do not implement business modules yet.

Required:
- Flutter app skeleton
- Fluent UI setup
- Riverpod setup
- GoRouter setup
- Theme system structure
- Localization structure for Arabic RTL and English LTR
- AppShell skeleton with sidebar and topbar
- Core API client skeleton
- Error handling skeleton
- Connectivity service skeleton
- Secure storage skeleton
- Laravel project structure assumptions and base API response format

Stop after foundation. Do not build patients, appointments, dental chart, or accounting yet.

---

## Prompt 2 — Design System
Read `PROJECT_MASTER_SPEC.md` and implement the complete Fluent UI design system only.

Required components:
- AppCard
- AppButton styles
- AppTable
- AppDialog
- ConfirmDialog
- EmptyState
- SkeletonLoader
- StatusChip
- SyncStatusBadge
- DetailSidePanel
- QuickAddMenu
- Form fields
- Date/time pickers wrappers
- Toast notifications
- Hover effects
- Dark/light theme
- RTL/LTR support

Stop after design system.

---

## Prompt 3 — Backend Foundation
Read `PROJECT_MASTER_SPEC.md`. Implement Laravel backend foundation only.

Required:
- API response wrapper
- Auth route skeleton
- Base controller conventions
- Exception handling
- Pagination response format
- Policy structure
- Permission middleware structure
- Audit log service skeleton
- Sync route file skeleton
- Portal route file skeleton
- Docker-ready environment assumptions

Stop after backend foundation.

---

## Prompt 4 — Auth Module
Read `AUTH_MODULE.md` and implement Auth and Permissions only.

Do not implement patients or other modules yet.

---

## Prompt 5 — Patients Module
Read `PATIENTS_MODULE.md` and implement Patients module completely according to Definition of Done.

Do not implement Dental Chart yet except placeholders/tabs.

---

## Prompt 6 — Dental Chart Module
Read `DENTAL_CHART.md` and implement the advanced odontogram module.

This is a critical module. Do not simplify it into a static image.

---

## Prompt 7 — Appointments Module
Read `APPOINTMENTS_MODULE.md` and implement appointments and calendar.

---

## Prompt 8 — Visits Module
Read `VISITS_MODULE.md` and implement visits/reviews and clinical timeline.

---

## Prompt 9 — Accounting Module
Read `ACCOUNTING_MODULE.md` and implement accounting, invoices, payments, expenses, cashboxes, and financial reports.

---

## Prompt 10 — Inventory/Purchases/Assets/Employees/Reports
Read each related module file and implement one module at a time only after the previous one is complete.

