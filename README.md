# Dental Clinic Management System

Dental Clinic Management System is a Flutter desktop/web application backed by
a Laravel API. It contains implemented clinical, scheduling, finance, inventory,
HR, reporting, settings, backup, sync, and patient portal workflows.

This README reflects the current local project state and the audit reports under
`review_reports`. It does not certify the system for real clinic production use.

## Current Status

- Flutter application: implemented with Fluent UI, Riverpod, GoRouter, generated
  localization, secure storage, offline cache, and sync/outbox support.
- Laravel API: implemented with Sanctum auth, permissions, request validation,
  resources, services, audit logs, migrations, seeders, reports, exports,
  backups, health checks, and feature tests.
- Automated checks are healthy in the latest local run:
  - `flutter analyze` passed.
  - `php artisan test` passed with 215 tests and 2205 assertions.
- Production status: not ready for real clinic use until production secrets,
  clinical/invoice/report storage, deployment CORS/session domains, backup
  restore drills, and full UI/manual QA are completed in the target environment.

## Implemented Modules

Implemented or substantially connected modules include:

- Authentication, logout, password change/reset API flow, users, roles, and
  permissions.
- Branch and data access scoping.
- Patients, patient profile, medical history, tags, timeline, summaries, and
  linked finance/clinical views.
- Appointments, availability, status changes, cancellation, reminders support,
  and patient appointment views.
- Visits, treatment plans, dental chart, tooth history/context, clinical notes,
  prescriptions, lab cases, attachments, consent forms, and stock usage from
  treatment.
- Invoices, invoice items, discounts, payments, refunds/voiding, cashboxes,
  bank accounts, expenses, journals, financial reports, and exports.
- Inventory items, categories, suppliers, purchases, supplier payments, stock
  adjustments, branch transfers, low stock/expiry views, and inventory reports.
- Service catalog management and use in invoices/treatment plans.
- HR workflows for doctors, employees, attendance, payroll, commissions, and
  leave management.
- Assets, asset maintenance, depreciation data, and asset reports.
- Dashboard, global search, notifications, settings, backup scheduling/restore,
  report exports, offline sync, conflict tracking, and token-based patient
  portal.

Some workflows still require manual end-to-end QA before production, especially
offline conflict cases, large exports, file storage, portal security, mobile
runtime, and every destructive/archive action in the UI.

## Dental Services, Pricing, Visits, Invoices, And Lab Work

The clinical billing flow now uses the service catalog as the source of truth
for dental procedures and default prices.

### Service catalog

Services are managed through the service catalog and the `/api/services`
endpoints. A service can define:

- `code` and `name` for stable clinical and billing references.
- `category`, default unit price, currency, and active/inactive state.
- Dental attributes such as tooth type, surface count, severity, material type
  through pricing rules, and approximate duration where present.
- Whether the service requires lab work.
- Whether invoice price editing is allowed for that service, subject to
  backend permissions and billing settings.

Inactive services should not be used for new visits, treatment plans, or
invoice items. Existing historical records keep their stored service link,
service code, or legacy `treatment_code` so old clinical and financial history
is not lost.

Legacy records that only contain `treatment_code` can be reviewed and migrated
with:

```powershell
cd backend
php artisan services:migrate-legacy-treatment-codes
php artisan services:migrate-legacy-treatment-codes --apply
```

The command runs as a dry run by default. It only links records when an existing
service has a clear matching code or name. Unmatched legacy codes remain stored
and are returned with readable labels where possible.

### Visit to invoice flow

During a visit, each treated tooth can reference a catalog service. The visit
stores the selected tooth, surface, diagnosis before treatment, treatment
result after treatment, service id, legacy treatment code for compatibility,
and proposed unit price. The proposed price is derived from the matching
pricing rule when available, otherwise from the service default price.

When creating an invoice from a visit:

- The invoice item should use the service selected during the visit.
- The item description should come from the service name or readable legacy
  treatment label.
- Tooth and surface are stored on the invoice item for clinical traceability.
- For tooth-specific dental treatment, quantity is treated as `1` by default.
  Quantity remains available for general invoices or services that are truly
  repeatable.
- If the service has no usable price, invoice creation should fail with a clear
  validation error instead of silently creating a zero-price clinical bill.

Manual invoices are still supported, but service-linked dental invoices should
prefer catalog service items so reporting, profitability, and audit trails stay
connected.

### Price and discount permissions

Backend validation is the final authority for prices and discounts. The UI may
hide or disable fields, but the API must still enforce the rules.

Important permissions and settings:

- `finance.prices.override`: required to invoice a service at a unit price that
  differs from the catalog or pricing-rule price.
- `finance.discounts.apply`: required for discounts above the configured
  non-manager threshold.
- `settings.clinic.manage` / settings management: required to change billing
  settings such as default currency, invoice price editing, discount threshold,
  rounding method, and whether dental service quantity is shown.
- Profitability and lab cost visibility require financial permissions such as
  `finance.profit.view`, `finance.reports.view`, or `suppliers.ledger.view`.

Price overrides are audited with the invoice, service, catalog price, entered
price, and override reason. Lab cost changes are audited with before/after
financial snapshots.

### Lab case workflow

Lab cases are clinical records for work such as crowns, bridges, veneers,
dentures, and other supplier/lab work. A lab case may link to:

- Patient, visit, doctor, tooth or teeth, and dental service.
- Lab supplier/vendor.
- Shade, measurements, files or clinical context where supported.
- Sent date, expected delivery date, received/delivered date, fitted date, and
  workflow status.
- Doctor notes and lab notes.

The lab case lifecycle is separate from the patient invoice lifecycle. A common
flow is:

1. The doctor selects a lab-backed service during the visit.
2. A lab case is created and linked to the visit, tooth, service, and supplier.
3. The clinic records expected and actual lab cost against the lab case.
4. Supplier purchase/payment records may be created for the lab cost.
5. The patient invoice uses the patient-facing service price, not the lab cost.
6. Profitability reports calculate patient sales minus lab cost where the user
   has financial permission.

Do not expose lab cost, supplier invoice numbers, paid/remaining supplier
amounts, or profit margin to patients or to clinical users who do not have the
required financial permissions.

### Patient invoice vs. lab cost

The patient invoice is the amount charged to the patient for the dental service.
It can include discounts, tax, payments, and remaining balance.

The lab cost is the clinic's supplier/vendor cost for producing the crown,
bridge, or other work. It belongs to supplier purchasing/accounting and should
not appear on the patient-facing invoice. It is used internally for supplier
payments and profitability analysis.

Profitability reports connect:

- Patient invoice item sale amount.
- Catalog service and doctor.
- Linked lab case and supplier.
- Actual lab cost.
- Manual price overrides and services missing prices.

These reports must always respect branch and doctor data scopes.

## Repository Layout

```text
lib/                 Flutter application source
test/                Flutter tests
integration_test/    Flutter integration tests
backend/             Laravel API application
backend/tests/       Laravel feature/unit tests
tools/               Local helper scripts
review_reports/      Audit, runtime QA, and repair reports
```

Important reports:

- `review_reports/FULL_MASTER_PROJECT_AUDIT.md`
- `review_reports/FINAL_FULL_PROJECT_AUDIT_AFTER_REPAIRS.md`
- `review_reports/PRODUCTION_READINESS.md`
- `review_reports/RUNTIME_E2E_QA_REPORT.md`
- `review_reports/FINAL_AUDIT_SEQUENTIAL_REPAIR_PROMPTS_AR_2026_05_21.md`

Reports are historical evidence. Re-run the relevant checks after code or
environment changes instead of treating old percentages as current truth.

## Local Requirements

- Flutter SDK compatible with the SDK constraint in `pubspec.yaml`.
- PHP and Composer compatible with the Laravel backend.
- SQLite for simple local development, or PostgreSQL for production-like tests.
- Optional production-like services: Redis, queue worker, and S3-compatible
  object storage such as MinIO.

## Flutter Setup

From the project root:

```powershell
flutter pub get
flutter gen-l10n
flutter analyze
flutter test
```

Run the app against a local API:

```powershell
flutter run -d windows --dart-define=API_BASE_URL=http://127.0.0.1:8000
```

For Windows launch with localization preflight:

```powershell
.\tools\run_windows.ps1
```

After changing files under `lib/core/localization/l10n`, regenerate and verify:

```powershell
.\tools\check_localization.ps1
```

## Laravel Setup

From `backend/`:

```powershell
composer install
Copy-Item .env.local.example .env
php artisan key:generate
php artisan migrate
php artisan db:seed
php artisan serve --host=127.0.0.1 --port=8000
```

Use `migrate:fresh` only when you intentionally want to delete local data.

Useful backend checks:

```powershell
php artisan test
php artisan route:list --path=api
vendor/bin/pint --test
php artisan config:clear
php artisan cache:clear
```

For production-like validation, use PostgreSQL/Redis/object storage and run the
targeted readiness checks described in `review_reports/PRODUCTION_READINESS.md`.

## Security And Data Handling

Do not commit or share:

- `.env`, `.env.production`, copied environment files, or real `APP_KEY` values.
- Local SQLite databases or database dumps.
- `backend/storage/app/private` contents.
- Clinical attachments, invoice attachments, generated reports, exports, or
  backups containing real clinic/patient data.
- Mail, database, Redis, S3, MinIO, SMS, payment, or portal secrets.

Use `.env.example` or `.env.local.example` as templates only. Generate real
secrets on the target host and keep `APP_DEBUG=false` outside local development.

Private clinical and financial files must stay behind authenticated API routes.
Do not expose `backend/storage/app/private` through `backend/public`, web-server
aliases, or object-storage public buckets.
Before production, confirm the final storage disk, object storage policies,
backup encryption/retention, and restore procedures in a staging environment.

## Production Readiness Notes

The included Docker/Laravel baseline can support PostgreSQL, Redis queues/cache,
and S3-compatible storage, but a real deployment still needs environment-specific
verification:

- Final DNS, TLS, reverse proxy, firewall, CORS, Sanctum, and session domains.
- Real secret management and credential rotation.
- Queue workers and scheduler supervision.
- Staging backup creation, validation, and restore drill.
- Production storage migration for clinical attachments, invoice attachments,
  and report exports if local disk is still used.
- Full UI click-through on the target platforms.
- RTL/Arabic visual QA, responsive QA, and mobile/tablet checks if those targets
  are in scope.

Until those items are closed, treat the project as suitable for controlled
internal QA and staged pilot testing only, not as production-ready clinic
software.

## Offline Permissions And Sync Safety

When Flutter restores a cached session before it can verify the user with the
server, the session is marked as offline. In that mode the UI uses cached
identity data for read workflows, but high-risk permissions are disabled in
`AuthSession.hasPermission`, including user management, settings management,
backup restore/manage, financial deletion, payment refunds, purchase voiding,
and supplier payment voiding.

Financial delete/refund operations and enterprise settings updates are
online-only. They must not be queued into local pending sync because revoked
roles, disabled users, closed accounting periods, or newer server-side balances
cannot be trusted while offline. Patients, appointments, visits, inventory item
edits, purchases, and supported clinical edits can still use the existing
sync-outbox flow and must rely on server conflict handling when connectivity
returns.

Manual verification checklist after offline-related changes:

- Restore a cached session while disconnected and confirm the top bar shows
  `Offline mode`.
- Confirm user/settings/backup/financial delete/refund actions are hidden,
  disabled, or rejected while offline.
- Create a supported offline operation, reconnect, run sync, and confirm the
  outbox is acknowledged or a conflict appears on the sync conflicts page.
- Revoke or reduce a user's permissions on the server, keep the client offline,
  and confirm blocked high-risk permissions remain unavailable until the next
  successful profile refresh.
#   d e n t a l _ c l i n i c  
 