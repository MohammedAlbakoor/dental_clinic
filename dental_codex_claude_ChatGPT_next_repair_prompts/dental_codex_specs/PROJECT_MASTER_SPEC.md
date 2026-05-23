# Dental Clinic ERP — Project Master Specification

## 0. Important Instruction for Codex
Build this project step by step. Do not build all modules at once. Always follow the architecture and rules in this file before implementing any module.

Current target stack:
- Frontend: Flutter + Fluent UI
- State management: Riverpod
- Routing: GoRouter
- Backend: Laravel REST API
- Database: PostgreSQL preferred, MySQL acceptable
- Local offline DB: SQLite using Drift or equivalent
- Realtime: Laravel Reverb / WebSocket
- Queue/cache: Redis
- Storage: MinIO/S3-compatible storage
- Deployment: Docker + Nginx + Ubuntu Server

Main product goal:
Build a professional, enterprise-grade dental clinic ERP system that works online and offline, supports automatic sync when internet returns, manages clinical, financial, accounting, inventory, staff, permissions, assets, reports, and patient portal features.

This must not be a simple CRUD system. It must be designed as a scalable medical ERP.

---

## 1. Product Vision
Create a modern dental clinic management system for single clinics, multi-doctor clinics, and future multi-branch centers.

The system should manage:
- Patients
- Medical history
- Dental chart / odontogram
- Appointments
- Visits
- Treatment plans
- Prescriptions
- Images and X-rays
- Lab works
- Invoices
- Payments
- Installments
- Accounting
- Expenses
- Purchases
- Inventory
- Suppliers
- Assets
- Employees
- Payroll
- Doctors and commissions
- Roles and permissions
- Reports
- Patient portal links
- Notifications
- Backup and restore
- Offline-first workflow
- Sync conflicts
- Audit logs

---

## 2. Core Principles
1. Offline-first: app must work without internet.
2. Sync-safe: every local change must be queued and synced later.
3. Data integrity first: never lose medical or financial data.
4. Permission-aware: every action must check permissions.
5. Audit everything: all sensitive create/update/delete operations must be logged.
6. Modular architecture: each module must be independent and testable.
7. Professional UI: clean Fluent UI design, responsive, RTL/LTR, dark/light.
8. Scalable backend: Laravel services, policies, resources, validation, repositories.
9. Medical UX: the patient profile and dental chart are the center of the system.
10. Do not hard-code business rules; use settings where possible.

---

## 3. Required Folder Structure — Flutter
Use feature-first architecture.

```text
lib/
  main.dart
  app.dart
  bootstrap.dart

  core/
    api/
      api_client.dart
      api_response.dart
      api_exception.dart
      endpoints.dart
    auth/
      auth_session.dart
      auth_guard.dart
      permission_guard.dart
    config/
      app_config.dart
      environment.dart
    database/
      local_database.dart
      migrations/
      daos/
    errors/
      failure.dart
      error_mapper.dart
    localization/
      app_localizations.dart
      l10n/
    logging/
      app_logger.dart
    network/
      connectivity_service.dart
    permissions/
      permission_keys.dart
      permission_service.dart
    routing/
      app_router.dart
      route_names.dart
    security/
      secure_storage_service.dart
    sync/
      sync_engine.dart
      sync_queue.dart
      sync_status.dart
      conflict_resolver.dart
    theme/
      app_colors.dart
      app_theme.dart
      app_typography.dart
      app_spacing.dart
    utils/
      validators.dart
      formatters.dart
      date_utils.dart

  shared/
    widgets/
      app_shell.dart
      app_sidebar.dart
      app_topbar.dart
      app_card.dart
      app_table.dart
      app_dialog.dart
      app_empty_state.dart
      app_loading.dart
      app_error_view.dart
      app_badge.dart
      app_status_chip.dart
    models/
    providers/

  features/
    auth/
    dashboard/
    patients/
    dental_chart/
    appointments/
    visits/
    treatment_plans/
    invoices/
    payments/
    accounting/
    inventory/
    purchases/
    suppliers/
    labworks/
    doctors/
    employees/
    assets/
    reports/
    settings/
    patient_portal/
    notifications/
```

Every feature should contain:
```text
feature_name/
  data/
    models/
    repositories/
    datasources/
  domain/
    entities/
    usecases/
  presentation/
    pages/
    widgets/
    providers/
```

---

## 4. Required Folder Structure — Laravel

```text
app/
  Models/
  Http/
    Controllers/Api/
    Requests/
    Resources/
  Services/
  Repositories/
  Policies/
  Actions/
  Events/
  Listeners/
  Jobs/
  Observers/
  Support/
    ApiResponse.php
    Sync/
    Audit/
    Permissions/

database/
  migrations/
  seeders/
  factories/

routes/
  api.php
  auth.php
  sync.php
  portal.php
```

Use:
- FormRequest validation
- API Resources
- Policies for authorization
- Services for business logic
- Repositories for data access if helpful
- Jobs for heavy tasks
- Events for notifications and audit
- Soft deletes where appropriate
- UUIDs for public identifiers

---

## 5. Design System

### Visual Style
- Medical, modern, calm, enterprise-level.
- Primary colors: medical blue / cyan / teal.
- Secondary colors: violet or green medical accent.
- Light background: very light gray-blue.
- Dark mode: deep navy / slate.
- Cards with 12–18px radius.
- Soft shadows only.
- Generous spacing.
- Clear typography.
- RTL Arabic and LTR English.

### UI Layout
Global app shell:
- Left sidebar
- Top bar
- Global search
- Sync status indicator
- Notifications icon
- Quick add button
- Branch selector
- Language switcher
- Theme toggle
- User menu

Content pages:
- Page title
- Breadcrumbs
- Filter area
- Primary action button
- Main data area
- Optional right-side details panel

### Interaction Rules
- Hover on cards: slight elevation + soft shadow.
- Hover on table rows: subtle background.
- Buttons: smooth color transition.
- Side panels: slide animation.
- Dialogs: fade + scale.
- Loading: skeletons instead of spinners where possible.
- Empty states: friendly illustration/icon + clear action.
- Save success: toast notification.
- Delete actions: confirmation dialog.

### Components to Build First
- AppShell
- Sidebar
- TopBar
- AppCard
- AppButton variants
- AppTable
- Data filters
- StatusChip
- SyncStatusBadge
- PermissionGate
- ConfirmDialog
- AppToast
- EmptyState
- SkeletonLoader
- DetailSidePanel
- QuickAddMenu

---

## 6. Offline Sync Architecture
Every syncable table must include:

```text
id local primary key
uuid public stable id
server_id nullable
created_at
updated_at
deleted_at nullable
sync_status: synced | pending_create | pending_update | pending_delete | conflict | failed
last_synced_at nullable
device_id
version integer
```

Local operations:
1. Write to local SQLite immediately.
2. Add entry to sync queue.
3. Update UI instantly.
4. If online, attempt push.
5. Pull server changes after push.
6. Resolve conflicts.

Sync queue fields:
```text
id
entity_type
entity_uuid
operation: create | update | delete
payload_json
status: pending | processing | success | failed
retry_count
last_error
created_at
updated_at
```

Conflict handling:
- If different fields changed, merge automatically.
- If same field changed locally and remotely, create conflict record.
- Show conflict review screen.
- Admin selects local, remote, or custom merged version.
- Log conflict in audit logs.

Required Sync APIs:
```http
POST /api/sync/push
GET  /api/sync/pull?last_sync=timestamp
POST /api/sync/resolve-conflict
GET  /api/sync/status
```

---

## 7. Main Database Tables
Minimum tables:

```text
clinics
branches
users
roles
permissions
role_permission
user_branch
user_doctor_access
doctors
employees
patients
patient_medical_histories
patient_tags
patient_tag_links
appointments
visits
dental_chart_items
tooth_events
treatment_plans
treatment_plan_items
services
invoices
invoice_items
payments
installments
expenses
accounts
cashboxes
bank_accounts
journal_entries
journal_entry_lines
suppliers
purchases
purchase_items
inventory_items
inventory_movements
assets
asset_maintenance
labworks
prescriptions
prescription_items
files
consent_forms
notifications
audit_logs
sync_logs
sync_conflicts
settings
backups
portal_tokens
```

---

## 8. Sidebar Modules
Sidebar order:
1. Dashboard
2. Patients
3. Appointments
4. Visits
5. Dental Chart
6. Treatment Plans
7. Invoices
8. Payments
9. Accounting
10. Inventory
11. Purchases
12. Suppliers
13. Lab Works
14. Doctors
15. Employees
16. Assets
17. Reports
18. Settings

---

## 9. Coding Standards
- Use meaningful names.
- Never create giant widgets; split UI.
- Never place API calls directly inside UI widgets.
- Use repositories and providers.
- Handle loading, empty, error, offline, and permission states.
- Every destructive operation requires confirmation.
- Every financial operation requires audit log.
- Every medical operation requires audit log.
- Do not delete sensitive records permanently; use soft delete.
- Use DTOs/resources on backend.
- Validate all inputs on frontend and backend.
- Add comments only where logic is complex.

---

## 10. Implementation Order
Codex must implement in this order:

1. Project foundation
2. Design system
3. Laravel backend foundation
4. Auth and permissions
5. Offline local database foundation
6. Sync engine foundation
7. Patients module
8. Dental chart module
9. Appointments module
10. Visits module
11. Treatment plans
12. Invoices and payments
13. Accounting
14. Inventory and purchases
15. Lab works
16. Doctors and employees
17. Assets
18. Reports
19. Patient portal
20. Notifications
21. Backup and restore
22. Polish, testing, performance

---

## 11. Definition of Done for Every Module
A module is not complete unless it includes:
- Database migration
- Laravel model
- Validation request
- API resource
- Controller
- Policy/permission checks
- Service layer if needed
- API routes
- Flutter models/entities
- Local SQLite tables if syncable
- Repository
- Riverpod providers
- List screen
- Details screen
- Create/edit forms
- Search and filters
- Loading/empty/error states
- Offline support where relevant
- Sync queue integration where relevant
- Audit logging where relevant
- Basic tests or at least testable architecture

