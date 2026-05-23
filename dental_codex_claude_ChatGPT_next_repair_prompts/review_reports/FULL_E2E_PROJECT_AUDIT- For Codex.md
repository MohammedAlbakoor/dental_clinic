# Full End-to-End Project Audit

Project: Dental Clinic Management System  
Audit date: 2026-05-17  
Workspace: `C:\Users\MD\AndroidStudioProjects\dental_clinic`  
Mode: Review / test / audit only. No product fixes, feature work, refactors, or source-code edits were performed.

## Executive Verdict

The backend is broad and substantially implemented. Laravel validation passed, the API exposes 195 routes, migrations and seeders run successfully, backend tests pass, and an API-level patient workflow completed end to end: patient, dental chart item, tooth event, clinical note, attachment, lab case, prescription, appointment, visit, treatment plan, invoice, payment, and timeline.

The project is **not ready for real clinical use** because the frontend cannot currently be launched from source in this audit environment. `flutter analyze` and `flutter test` passed before runtime attempts, but both `flutter run -d windows` and `flutter run -d chrome` failed during localization generation because `lib/core/localization/l10n` is read-only to the active execution identity. The existing `build/web` artifact is also incomplete because `main.dart.js` is missing, so full UI click testing, screenshots, route-by-route visual verification, dialog testing, and real frontend patient workflow testing could not be completed.

## Readiness Summary

| Area | Status | Evidence |
|---|---:|---|
| Laravel backend tests | Pass | `52 passed (572 assertions)` |
| Laravel style | Pass | `vendor/bin/pint --test` returned `{"tool":"pint","result":"passed"}` |
| Migrations / seed | Pass | `php artisan migrate:fresh --seed` completed all migrations and seed |
| API route inventory | Pass | `php artisan route:list --path=api` showed `195` API routes |
| Auth API | Pass | Valid admin login succeeded; invalid login returned `422` |
| Backend patient workflow | Pass | API workflow created all major patient-linked records and produced `timeline:count=13` |
| Flutter static analysis | Pass before runtime attempt | `No issues found!` |
| Flutter tests | Pass | `35` tests passed |
| Flutter Windows run | Fail | Localization directory read/write permission error |
| Flutter Chrome run | Fail | Same localization error, followed by missing generated localization file errors |
| Rendered web artifact | Fail | `build/web/main.dart.js` missing; DOM stayed empty |
| Full navigation click test | Blocked | Frontend does not launch |
| Screenshots | Blocked | No runnable rendered frontend surface |

## Commands Run

| Command | Result | Notes |
|---|---:|---|
| `flutter --version` | Pass | Flutter `3.41.6`, Dart `3.11.4` |
| `php -v` | Pass | PHP `8.2.12` |
| `composer --version` | Pass | Composer `2.9.5` |
| `flutter devices` | Pass | Windows, Chrome, Edge detected |
| `flutter analyze` | Pass | `No issues found! (ran in 16.3s)` |
| `flutter test` | Pass | `All tests passed!`, 35 tests |
| `php artisan test` | Pass | 52 tests, 572 assertions |
| `vendor/bin/pint --test` | Pass | JSON pass result |
| `php artisan route:list --path=api` | Pass | 195 routes |
| `php artisan migrate:fresh --seed` | Pass | Fresh schema and admin seed created |
| `php artisan serve --host=127.0.0.1 --port=8000` | Pass | `/api/health` returned success |
| `flutter run -d windows` | Fail | Build failed before app launch |
| `flutter run -d chrome` | Fail | Build failed before app launch |

## Exact Runtime Failures

### `flutter run -d windows`

```text
Launching lib\main.dart on Windows in debug mode...
Building Windows application...
Error: The 'arb-dir' directory, 'LocalDirectory: 'C:\Users\MD\AndroidStudioProjects\dental_clinic\lib\core\localization\l10n'', doesn't allow reading and writing.
Please ensure that the user has read and write permissions.
Target gen_localizations failed
Error: Build process failed.
```

### `flutter run -d chrome`

```text
Launching lib\main.dart on Chrome in debug mode...
Error: The 'arb-dir' directory, 'LocalDirectory: 'C:\Users\MD\AndroidStudioProjects\dental_clinic\lib\core\localization\l10n'', doesn't allow reading and writing.
Please ensure that the user has read and write permissions.
lib/core/localization/app_localizations.dart:1:1: Error: Error when reading 'lib/core/localization/generated/app_localizations.g.dart': The system cannot find the file specified
export 'generated/app_localizations.g.dart';
```

Filesystem evidence:

```text
attrib lib\core\localization\l10n
R C:\Users\MD\AndroidStudioProjects\dental_clinic\lib\core\localization\l10n

icacls lib\core\localization\l10n
DESKTOP-KV189MB\CodexSandboxUsers:(I)(OI)(CI)(RX)
NT AUTHORITY\SYSTEM:(I)(OI)(CI)(F)
BUILTIN\Administrators:(I)(OI)(CI)(F)
DESKTOP-KV189MB\MD:(I)(OI)(CI)(F)
```

The active execution identity has read/execute only. Flutter localization generation requires write access. I did not change permissions or regenerate files because the audit instructions explicitly prohibited fixes.

## Static Project Structure

### Frontend Modules Present

Detected under `lib/features`:

| Module folder | Status |
|---|---|
| `accounting` | Implemented pages, providers, data sources, models |
| `appointments` | Implemented calendar page, detail panel, dialogs, providers |
| `assets` | Implemented list/details/dialogs/providers |
| `auth` | Implemented login, users, roles, permissions, access denied, forgot password placeholder |
| `dashboard` | Implemented enterprise dashboard page |
| `dental_chart` | Implemented chart page, odontogram widgets, clinical tabs, lab works |
| `hr` | Implemented doctors, employees, attendance, payroll, commissions |
| `inventory` | Implemented inventory, purchases, suppliers |
| `notifications` | Implemented notification center and flyout |
| `patients` | Implemented list, profile, dialogs, tabs/timeline |
| `reports` | Implemented reports dashboard and export/schedule UI |
| `settings` | Implemented enterprise settings and backup UI |
| `sync` | Implemented sync conflicts page |
| `treatment_plans` | Implemented list and dialogs |
| `visits` | Implemented list, details, visit form, mini odontogram |

### Empty or Unclear Frontend Folders

These folders exist but contain no active files, while their functionality appears to be implemented elsewhere:

| Empty folder | Actual implementation location / issue |
|---|---|
| `lib/features/doctors` | Implemented under `lib/features/hr` |
| `lib/features/employees` | Implemented under `lib/features/hr` |
| `lib/features/invoices` | Implemented under `lib/features/accounting` |
| `lib/features/labworks` | Implemented under `lib/features/dental_chart` |
| `lib/features/payments` | Implemented under `lib/features/accounting` |
| `lib/features/purchases` | Implemented under `lib/features/inventory` |
| `lib/features/suppliers` | Implemented under `lib/features/inventory` |
| `lib/features/patient_portal` | No frontend implementation found |

This is not necessarily broken, but it is architecturally confusing because the folder names imply module ownership that does not match the implemented code.

### Backend Structure Present

Backend has substantial module coverage:

| Area | Evidence |
|---|---|
| Routes | `backend/routes/api.php`, `auth.php`, `sync.php`, `portal.php` |
| Controllers | 36 API controller files under `backend/app/Http/Controllers/Api` |
| Models | Patients, appointments, visits, chart, finance, inventory, HR, assets, notifications, settings, reports, backups |
| Requests | Auth, patients, appointments, visits, accounting, inventory, HR, assets, roles, users, treatment plans, dental chart |
| Resources | Broad JSON resources for most entities |
| Services | Auth, patients, appointments, dental chart, accounting, inventory, reports, settings, notifications, backups, sync |
| Policies | Patients, appointments, visits, dental chart, invoices, payments, expenses, users, roles |
| Tests | 52 backend tests across major modules |

### Empty Backend Folders

The following backend folders are empty:

| Folder | Risk |
|---|---|
| `backend/app/Actions` | Low if intentionally reserved |
| `backend/app/Events` | Low if intentionally reserved |
| `backend/app/Listeners` | Low if intentionally reserved |
| `backend/app/Observers` | Low if intentionally reserved |
| `backend/app/Repositories` | Medium architecture ambiguity because service/repository boundaries are not consistently used |

## Placeholder / TODO / Mock / Stub Scan

Search terms used:

`placeholder`, `TODO`, `FIXME`, `mock`, `dummy`, `fake`, `coming soon`, `not implemented`, `disabled`, `temp`, `stub`, `FoundationPlaceholderPage`, `modulePlaceholderMessage`

Important findings:

| File | Finding | Risk |
|---|---|---:|
| `README.md` | Says app shell has sidebar/topbar placeholders and business modules intentionally not implemented | Stale documentation conflicts with current implementation |
| `lib/shared/widgets/foundation_page.dart` | `FoundationPlaceholderPage` still exists | Low, fallback only |
| `lib/core/routing/app_router.dart` | Unknown navigation destinations fall back to `FoundationPlaceholderPage` | Low currently, because all sidebar destinations are mapped |
| `lib/core/localization/l10n/app_en.arb` | `foundationReadyMessage`, `modulePlaceholderMessage`, `forgotPasswordTitle`, several placeholder messages | Medium, active strings include unfinished states |
| `lib/shared/widgets/app_topbar.dart` | Global search `AutoSuggestBox` has `items: const []` | High UX gap; search appears but cannot search |
| `lib/shared/widgets/quick_add_menu.dart` | Quick Add defaults to no actions | Medium UX gap; topbar action is mostly empty unless caller injects actions |
| `backend/app/Http/Controllers/Api/PortalSkeletonController.php` | Patient portal status returns not implemented envelope | High for patient portal readiness |
| `backend/app/Http/Controllers/Api/AuthSkeletonController.php` | Skeleton controller remains unused by active routes | Low clutter/confusion |
| `backend/app/Http/Controllers/Api/SyncSkeletonController.php` | Skeleton controller remains unused by active routes | Low clutter/confusion |
| `lib/features/visits/presentation/widgets/visit_form_dialog.dart` | TODO: visit UUID support for attachment/prescription APIs | Medium clinical linkage gap |
| `lib/features/dental_chart/data/datasources/dental_chart_local_data_source_io.dart` | TODO: enqueue clinical attachment push after sync API supports it | High offline sync gap |
| `lib/features/accounting/data/datasources/accounting_local_data_source_io.dart` | TODO: enqueue invoice and payment push after backend SyncRegistry support | High offline finance sync gap |
| `backend/database/factories/UserFactory.php` | Uses `fake()` | Expected in tests/factories, not product dummy data |
| Backend tests | `Storage::fake()` in tests | Expected test isolation |

No `FIXME` occurrences were found in the scanned source areas.

## Localization Audit

| Area | Status | Notes |
|---|---:|---|
| English ARB | Present | `lib/core/localization/l10n/app_en.arb` |
| Arabic ARB | Present | `lib/core/localization/l10n/app_ar.arb` |
| Generated localization exports | Broken after runtime attempt | `app_localizations.dart` exports `generated/app_localizations.g.dart`, but the generated file is missing now |
| RTL/LTR support | Partial | `FluentApp.router` uses locale; many widgets use `EdgeInsetsDirectional` and `PositionedDirectional`; no rendered RTL test possible |
| Hard-coded UI text | Present | Many active screens use raw English strings outside ARB |
| Language toggle | Present in topbar | Cannot runtime-test due frontend launch failure |

Examples of hard-coded active UI strings:

| File | Examples |
|---|---|
| `lib/core/routing/app_navigation.dart` | `Notifications`, `Sync conflicts` |
| `lib/features/appointments/...` | `New`, `Confirmed`, `Arrived`, `No show`, `In treatment`, `Completed` |
| `lib/features/dashboard/...` | `No appointments scheduled today.`, `No recent activity.` |
| `lib/features/dental_chart/...` | `Files`, `Labs`, `Rx`, `Clinical`, `Follow-up`, `Private`, `Image`, `X-ray` |
| `lib/features/settings/...` | `Enterprise settings`, `Offline cache`, `Confirm restore`, `Validation warnings` |
| `lib/features/reports/...` | `Group by`, `Day`, `Week`, `Month`, `Recent exports`, `Scheduled reports` |
| `lib/features/notifications/...` | `Notification center`, `Overview`, `Filters`, `Unread`, `Scheduled`, `Dismissed` |

This means localization is incomplete even though ARB infrastructure exists.

## Routing and Navigation

### Frontend Sidebar Destinations

All sidebar destinations in `appNavigationDestinations` have matching shell routes in `app_router.dart`.

| Sidebar item | Route | Page target | Placeholder? | Notes |
|---|---|---|---:|---|
| Dashboard | `/` | `EnterpriseDashboardPage` | No | Requires auth |
| Patients | `/patients` | `PatientsListPage` | No | No permission key on nav item |
| Appointments | `/appointments` | `AppointmentsCalendarPage` | No | Permission-gated |
| Visits | `/visits` | `VisitsListPage` | No | Permission-gated |
| Dental Chart | `/dental-chart` | `DentalChartPage` | No | Permission-gated |
| Treatment Plans | `/treatment-plans` | `TreatmentPlansPage` | No | Permission-gated |
| Invoices | `/invoices` | `InvoicesListPage` | No | Finance permission |
| Payments | `/payments` | `PaymentsListPage` | No | Finance permission |
| Accounting | `/accounting` | `FinancialDashboardPage` | No | Finance permission |
| Inventory | `/inventory` | `InventoryDashboardPage` | No | Permission-gated |
| Purchases | `/purchases` | `PurchasesListPage` | No | Permission-gated |
| Suppliers | `/suppliers` | `SuppliersListPage` | No | Permission-gated |
| Lab Works | `/lab-works` | `LabWorksPage` | No | Implemented under dental chart |
| Doctors | `/doctors` | `DoctorsListPage` | No | Implemented under HR |
| Employees | `/employees` | `EmployeesListPage` | No | Implemented under HR |
| Assets | `/assets` | `AssetsListPage` | No | Permission-gated |
| Reports | `/reports` | `ReportsDashboardPage` | No | Permission-gated |
| Settings | `/settings` | `SettingsPage` | No | Visible without explicit nav permission |
| Notifications | `/notifications` | `NotificationsPage` | No | Label is hard-coded |
| Sync Conflicts | `/sync/conflicts` | `SyncConflictsPage` | No | Label is hard-coded |
| Users | `/auth/users` | `UsersManagementPage` | No | Requires `users.manage` |
| Roles | `/auth/roles` | `RolesManagementPage` | No | Requires `users.manage` |
| Permissions | `/auth/permissions` | `PermissionsMatrixPage` | No | Requires `users.manage` |

### Additional Frontend Routes

| Route | Page | Notes |
|---|---|---|
| `/login` | `LoginPage` | Public |
| `/forgot-password` | `ForgotPasswordPage` | Explicit placeholder title |
| `/access-denied` | `AccessDeniedPage` | Public route in router |
| `/patients/:uuid` | `PatientProfilePage` | Detail route |
| `/visits/:uuid` | `VisitDetailsPage` | Detail route |
| `/invoices/:uuid` | `InvoiceDetailPage` | Detail route |
| `/expenses` | `ExpensesListPage` | No sidebar item |
| `/cashboxes` | `CashboxPage` | No sidebar item |
| `/bank-accounts` | `BankAccountsPage` | No sidebar item |
| `/financial-reports` | `FinancialReportsPage` | No sidebar item |
| `/inventory/items` | `InventoryListPage` | No sidebar item |
| `/inventory/:uuid` | `InventoryItemDetailsPage` | Detail route |
| `/purchases/:uuid` | `PurchaseDetailsPage` | Detail route |
| `/suppliers/:uuid` | `SupplierDetailsPage` | Detail route |
| `/assets/:uuid` | `AssetDetailsPage` | Detail route |
| `/doctors/:uuid` | `DoctorProfilePage` | Detail route |
| `/employees/:uuid` | `EmployeeProfilePage` | Detail route |
| `/attendance` | `AttendancePage` | No sidebar item |
| `/payroll` | `PayrollPage` | No sidebar item |
| `/commissions` | `CommissionsPage` | No sidebar item |

### Navigation Issues

| Issue | Impact |
|---|---|
| Full click test blocked | Cannot verify actual runtime page rendering, sidebar selection, dialogs, or route transitions |
| Detail routes are not represented in sidebar selection | `_selectedIndexFor` only matches exact destination paths, so details likely highlight Dashboard instead of parent module |
| Settings has no explicit sidebar permission | Users without settings permission may still see the item, then hit API-level errors |
| Patients nav has no explicit permission | Users without patient permission may still see the item, depending on auth state |
| Topbar search has no items/provider | Search control is visually present but nonfunctional |
| Quick Add has no default actions | Topbar action exists but often opens an informational empty flyout |

## Backend API Coverage

`php artisan route:list --path=api` reports 195 routes. Major route groups are present:

| Group | Coverage |
|---|---|
| Auth | login, logout, refresh, me |
| Roles/users/permissions | roles CRUD except show, users CRUD except show, permissions list |
| Patients | CRUD, summary, PDF summary, timeline, medical history, tags |
| Dental chart | conditions, chart show/export, items create/update/delete, tooth context/timeline/events |
| Clinical records | attachments, lab cases, prescriptions, notes |
| Appointments | CRUD, confirm, cancel, reschedule, availability |
| Visits | CRUD, complete |
| Treatment plans | CRUD, submit, approve, reject, patient accept, complete item, invoice, PDF |
| Accounting | invoices, payments, refunds, expenses, cashboxes, bank accounts, reports |
| Inventory | dashboard, categories, items, movements, adjustments, transfers, reports |
| Suppliers / purchases | supplier CRUD, purchase create/list/show |
| Assets | dashboard, CRUD, maintenance, reports |
| HR | doctors, employees, attendance, payrolls, commissions, doctor performance |
| Reports | dashboard, enterprise/medical/financial/inventory/HR/assets analytics, exports, schedules |
| Settings | index, update, schema, effective, diagnostics |
| Backups | runs, validate, restore, schedules, process due |
| Notifications | list, create, stats, read, dismiss, preferences, devices, process due |
| Sync | push, pull, acknowledgements, checkpoint, resolve conflict, status |
| Portal | `/api/portal/status` skeleton only |

### Frontend API Constants Not Used

These `ApiEndpoints` entries exist but were not referenced outside `endpoints.dart` during static scan:

`health`, `inventoryLowStock`, `inventoryExpiringSoon`, `inventoryPurchaseSummary`, `inventorySupplierBalances`, `inventoryStockValuation`, `assetReportsAssetsList`, `assetReportsMaintenanceDue`, `assetReportsMaintenanceCosts`, `assetReportsDepreciation`, `doctorPerformance`, `notificationProcessDue`, `notificationDevices`, `settingsEffective`, `settingsDiagnostics`, `payroll`, `notification`, `backup`, `patientSummary`, `clinicalAttachment`, `clinicalLabCase`, `clinicalPrescription`, `clinicalNote`, `reportExportDownload`, `syncAcknowledgements`, `syncCheckpoint`, `syncResolveConflict`, `syncStatus`.

This does not mean the backend route is broken. It means the frontend currently does not exercise those endpoints directly, or uses server-provided URLs instead.

## Auth Audit

| Flow | Status | Evidence |
|---|---:|---|
| Login screen | Partial | `widget_test.dart` confirms unauthenticated login flow renders; runtime UI blocked |
| Valid login API | Works | `admin@example.com` / `password` returned token, user, 96 permissions |
| Invalid login API | Works | Wrong password returned HTTP `422` |
| Logout API | Present | `/api/auth/logout`; frontend clears local session even if server logout fails |
| Session persistence | Partial | Frontend stores token/session/user in `SecureStorageService`; runtime persistence not tested |
| Expired token behavior | Partial | `AuthState.isAuthenticated` rejects expired sessions; live expired-token flow not tested |
| Permission-based visibility | Partial | Sidebar filters by permission for most modules; router only explicitly protects users/roles/permissions |
| Protected routes | Partial | Unauthenticated users redirect to login; permission route protection is incomplete on frontend but backend enforces permissions |
| User menu | Static pass | Flyout shows user, email, offline label, logout action |
| Secure storage | Static pass | Token injected into Dio requests from secure storage |

## Module-Level Audit

| Module | Frontend status | Backend status | Broken / missing / risky items | Priority |
|---|---|---|---|---:|
| Auth | Implemented but runtime blocked | Implemented and tested | Forgot password is placeholder; frontend route protection only covers auth management routes; runtime login not clickable | P0 |
| Dashboard | Implemented | Uses reports/finance/appointments sources | Cannot render-test; some empty-state strings hard-coded | P1 |
| Patients | Implemented | CRUD, tags, summary, timeline, medical history | UI workflow not runnable; patients nav not permission-gated in sidebar; offline local support exists | P0 |
| Patient Profile | Implemented | Summary/timeline and linked records present | Full tab verification blocked; images/X-rays depend on clinical attachments | P0 |
| Dental Chart / Odontogram | Implemented | Items, surfaces, events, export, conditions | Some placeholders remain for related files/finance/appointments; clinical attachment offline sync TODO | P0 |
| Appointments | Implemented | CRUD/status/availability | Drag feedback has no-op callback; runtime drag/drop not tested | P1 |
| Visits | Implemented | CRUD/complete/tooth link | TODO for `visit_uuid` in attachment/prescription APIs; runtime form not tested | P1 |
| Treatment Plans | Implemented | Workflow, approval, item completion, invoice, PDF | Runtime UI not tested; API workflow works | P1 |
| Invoices | Implemented under accounting | CRUD, PDF, payments, conflicts | Offline invoice push TODO; UI not tested | P0 |
| Payments | Implemented under accounting | Create, refund, visit links | Offline payment push TODO; UI not tested | P0 |
| Accounting | Implemented | Reports, cashboxes, bank accounts, journal entries | Some backend finance reports not clearly surfaced from top-level nav | P1 |
| Inventory | Implemented | Dashboard, items, movements, adjustments, transfers | Inventory report endpoint constants not used by frontend | P2 |
| Purchases | Implemented under inventory | Create/list/show | No update/delete purchase route found | P2 |
| Suppliers | Implemented under inventory | Create/list/show/update | No delete supplier route found | P2 |
| Lab Works | Implemented under dental chart | Clinical lab cases | Dedicated folder empty; runtime page not tested | P2 |
| Employees | Implemented under HR | CRUD-ish list/show/create/update | Dedicated folder empty; no delete route found | P2 |
| Doctors | Implemented under HR | CRUD-ish list/show/create/update | Dedicated folder empty; no delete route found | P2 |
| Assets | Implemented | CRUD, maintenance, reports | Asset report endpoints not used by frontend constants scan | P2 |
| Reports | Implemented | Extensive analytics/export/schedule | Some text hard-coded; runtime report export not clicked | P1 |
| Settings | Implemented | Settings schema/update/effective/diagnostics | Settings visible without explicit nav permission; runtime blocked | P1 |
| Notifications | Implemented | List, create, preferences, read/dismiss | Device/process-due endpoints not used by frontend; hard-coded labels | P2 |
| Backup | Implemented inside settings | Manual, validate, restore, schedules | Restore is high-risk; runtime confirmation dialog not tested | P0 |
| Exports / Printing | Partial | PDFs/export endpoints exist | Frontend print/export flows not runtime-tested; `reportExportDownload` helper unused | P1 |
| Offline Sync | Partial | Backend sync and local sync engine exist | Finance and clinical attachment push TODOs; not all modules have durable local offline support | P0 |
| Conflict Handling | Partial | Backend conflict detection; frontend sync conflicts page | UI conflict resolution not runtime-tested; frontend endpoint helpers for resolve/status unused directly | P0 |
| Patient Portal | Missing frontend / skeleton backend | `/api/portal/status` not implemented | Not ready | P0 |

## Patient Workflow Audit

### API-Level Workflow Tested

Because the Flutter app could not launch, the patient workflow was tested at API level against the running seeded backend.

Result: **Pass at backend/API level.**

Records created:

| Step | Result |
|---|---|
| Create patient | `019e34bf-abfe-72e0-98f9-5c478c45887b` |
| Add tooth problem | Dental chart item `019e34bf-acec-737f-acb2-be1b7f5edb09` |
| Add tooth note/event | Tooth event `019e34bf-add8-70af-801e-f0304a6f9767` |
| Add clinical note | `019e34bf-aed2-73cc-89f6-109e97b112ba` |
| Add attachment | Multipart upload returned HTTP `201`, attachment `019e34c0-2c37-72fc-8cde-28ec9f1399c9` |
| Add prescription | `019e34bf-b099-734c-ba66-a0cf398a6612` |
| Add lab case | `019e34bf-afc4-72b0-adf6-1bcd0b1536de` |
| Add appointment | `019e34bf-b18b-72e6-b4f2-b7dab982417e` |
| Add visit | `019e34bf-b26d-724d-b061-98e54cc4a80b` |
| Complete visit | Status became `completed` |
| Create treatment plan | `019e34bf-b45d-7121-9681-c4ade210bd59`, estimated total `2100` |
| Submit / approve / patient accept | Plan reached `in_progress` |
| Complete plan item | Progress became `50` |
| Create invoice from plan | `019e34bf-b920-7178-bc0d-4b856f4f0599`, total `2100` |
| Add payment | `019e34bf-ba15-73a8-859a-37b1ea2ee03f`, amount `500` |
| Check timeline | `13` timeline events returned |

### UI-Level Workflow

Status: **Blocked.**

The requested UI workflow could not be clicked because:

1. `flutter run -d windows` fails before app launch.
2. `flutter run -d chrome` fails before app launch.
3. Existing `build/web` is not usable because `main.dart.js` is absent.
4. Browser DOM inspection showed only the bootstrap script and no Flutter canvas/glass pane.

Therefore these could not be truthfully verified in UI:

| UI action | Status |
|---|---|
| Create patient from dialog | Not tested |
| Edit patient | Not tested |
| Open patient profile | Not tested |
| Review overview | Not tested |
| Open dental chart tab | Not tested |
| Add tooth problem/surface from odontogram | Not tested |
| Add clinical note from UI | Not tested |
| Add attachment from UI | Not tested |
| Add prescription from UI | Not tested |
| Add lab case from UI | Not tested |
| Add appointment for patient | Not tested |
| Add visit from profile | Not tested |
| Link visit to tooth | Not tested |
| Create treatment plan from patient/chart | Not tested |
| Create invoice from UI | Not tested |
| Add payment from UI | Not tested |
| Check all patient tabs visually | Not tested |

## Topbar and Shell Audit

| Control | Static status | Runtime status | Notes |
|---|---|---|---|
| Global search | Present but nonfunctional | Not tested | `AutoSuggestBox<String>(items: const [])` |
| Sync badge | Present | Not tested | No runtime verification |
| Branch selector | Present but single fixed branch | Not tested | `main` only; `onChanged: (_) {}` |
| Language toggle | Present | Not tested | English/Arabic provider exists |
| Theme toggle | Present | Not tested | Light/dark provider exists |
| Quick Add | Present but empty by default | Not tested | Shows no-actions message if not injected |
| Notifications button | Permission-gated | Not tested | Flyout implemented |
| User menu | Present | Not tested | Logout implemented |

## Backend Tests Breakdown

All backend feature tests passed:

| Test class | Coverage |
|---|---|
| `AccountingModuleTest` | invoices, payments, expenses, reports, visit-linked finance, permissions, conflicts |
| `ApiFoundationTest` | health and skeleton envelopes |
| `AppointmentsModuleTest` | appointment CRUD/status/permissions |
| `AssetsModuleTest` | assets, maintenance, reports, permissions |
| `AuthModuleTest` | login/me/logout, inactive user, roles/users/permissions |
| `BackupSystemTest` | manual backup, validate, restore, schedule processing |
| `DentalChartModuleTest` | chart items, conditions, timeline, conflicts, permissions |
| `EmployeesDoctorsModuleTest` | doctors, employees, attendance, payroll, commissions |
| `EnterpriseReportsModuleTest` | KPIs, analytics, exports, schedules |
| `InventoryPurchasesModuleTest` | inventory, suppliers, purchases, movements, reports |
| `NotificationsModuleTest` | alerts, read state, preferences, scheduled notifications |
| `PatientsModuleTest` | CRUD, permissions, financial visibility, filters |
| `ReportsModuleTest` | global reports, export permissions |
| `SettingsModuleTest` | settings load/update/sync/schema/permissions |
| `SyncInfrastructureTest` | push, pull, conflicts, checkpoint, notifications, finance changes |
| `TreatmentPlansModuleTest` | treatment workflow, finance link, PDF |
| `VisitsModuleTest` | visits, completion, timeline, tooth linkage, permissions |

## Flutter Tests Breakdown

All frontend tests passed before runtime attempts:

| Test group | Coverage |
|---|---|
| Accounting local data source | Durable invoice/payment/visit links |
| Create invoice dialog | Calculated totals |
| Sync conflict store | Conflict storage/resolution/audit |
| Sync engine push queue | Acknowledgements and unsupported entities |
| Sync pull local applier | Patients, finance, notifications, conflict preservation |
| Sync queue | Retry/dead-letter/checkpoints/logs |
| Dental chart odontogram | Tooth hit testing and hover details |
| Settings local cache | Pending local settings and schema decode |
| Visit mini odontogram | Tooth selection |
| Widget smoke | Unauthenticated login flow renders |

## Risk Register

| Priority | Risk | Why it matters |
|---:|---|---|
| P0 | Frontend cannot launch from source | Blocks real users, QA, screenshots, and deployment confidence |
| P0 | Generated localization file missing after failed run | `app_localizations.dart` imports a file that is absent; future analyze/build may fail until generation works |
| P0 | Patient portal is skeleton only | Portal is in requested scope and not implemented |
| P0 | Offline finance and clinical attachment push are TODO | Invoices/payments/attachments are high-value clinical/financial records |
| P0 | Backup restore UI cannot be runtime-tested | Restore is destructive/high-stakes; needs full confirmation and recovery QA |
| P0 | Full UI permission behavior not verified | Backend permissions pass tests, but frontend visibility/route enforcement is partial |
| P1 | Global search is nonfunctional | Search box exists with no data/actions |
| P1 | Quick Add is mostly empty | Prominent topbar action does not provide expected create workflows |
| P1 | Hard-coded English strings remain | Arabic/RTL production quality is incomplete |
| P1 | Detail route sidebar selection likely wrong | Details do not map to parent sidebar item |
| P1 | Existing web build artifact incomplete | `build/web` lacks `main.dart.js`; cannot serve as fallback |
| P2 | Empty feature folders obscure module ownership | Makes maintenance and onboarding harder |
| P2 | Some API constants are unused | Indicates incomplete frontend surfacing of backend capabilities |
| P2 | README is stale | It describes foundation placeholders while many modules now exist |

## Recommended Next Work

1. Fix the localization generation permissions and restore generated localization outputs.
2. Re-run `flutter analyze`, `flutter test`, `flutter run -d windows`, and a clean web build after fixing permissions.
3. Perform the full sidebar/topbar click audit in the running app.
4. Add integration/widget coverage for login, sidebar navigation, topbar actions, patient create/edit/profile, and backup restore confirmation.
5. Implement real global search or remove the visible inactive search box until it is ready.
6. Wire Quick Add to real create workflows.
7. Complete patient portal or remove it from ready scope.
8. Finish offline sync enqueue support for invoices, payments, and clinical attachments.
9. Move hard-coded UI strings into ARB files and verify Arabic RTL screens visually.
10. Add frontend permission tests for every sidebar item, not only backend permission tests.
11. Add generated artifact/build checks to CI so missing localization output and missing `main.dart.js` cannot ship.
12. Reconcile empty feature folders with actual module ownership.

## Final Readiness Decision

**Not ready for real use.**

The backend is much closer to production readiness than the frontend. The API surface, migrations, tests, permissions, and patient workflow are strong enough for continued internal development and backend integration testing. The frontend, however, currently cannot launch from source, cannot be clicked through, and cannot be visually verified. A dental clinic system cannot be considered ready while the main app runtime is blocked and high-value offline sync paths remain unfinished.










# Full End-to-End Project Audit

Project: Dental Clinic Management System  
Workspace: `C:\Users\MD\AndroidStudioProjects\dental_clinic`  
Audit date: 2026-05-17  
Scope: Review, test, and audit only. No feature implementation, refactor, deletion, or fixes were performed.

## Executive Verdict

The backend is much more complete than the frontend runtime state. Laravel migrations, seeding, API routing, automated tests, permissions, and a full API-level patient workflow all passed. The backend has broad real module coverage across auth, patients, appointments, visits, dental chart, treatment plans, accounting, inventory, HR, assets, notifications, settings, reports, backups, and sync.

The project is **not ready for real use** because the Flutter app cannot currently be launched from source on either Windows or Chrome. `flutter analyze` and `flutter test` passed before runtime launch attempts, but `flutter run -d windows` and `flutter run -d chrome` both failed during localization generation. The specific blocker is filesystem permission/read-only state on `lib/core/localization/l10n`, which prevents Flutter from regenerating localization output. The existing `build/web` artifact is also incomplete because `build/web/main.dart.js` is missing, so rendered browser navigation and click testing could not be completed.

Backend readiness: **Partial to strong prototype readiness**  
Frontend runtime readiness: **Blocked**  
End-to-end product readiness: **Not production ready**

## Commands Run

| Command | Result | Notes |
|---|---:|---|
| `flutter --version` | Passed | Flutter `3.41.6`, Dart `3.11.4`. |
| `flutter devices` | Passed | Windows, Chrome, and Edge detected. |
| `flutter analyze` | Passed | `No issues found! (ran in 16.3s)`. |
| `flutter test` | Passed | `35` Flutter tests passed. |
| `php -v` | Passed | PHP `8.2.12`. |
| `composer --version` | Passed | Composer `2.9.5`. |
| `php artisan test` | Passed | `52` Laravel tests, `572` assertions passed. |
| `vendor/bin/pint --test` | Passed | JSON output: `{"tool":"pint","result":"passed"}`. |
| `php artisan route:list --path=api` | Passed | `195` API routes listed. |
| `php artisan migrate:fresh --seed` | Passed | All migrations ran, database seeded. |
| `php artisan serve --host=127.0.0.1 --port=8000` | Passed | Backend served and `/api/health` returned success. |
| `flutter run -d windows` | Failed | Localization directory cannot be read/written. |
| `flutter run -d chrome` | Failed | Same localization failure plus missing generated localization output. |

## Exact Runtime Failure

Windows:

```text
Launching lib\main.dart on Windows in debug mode...
Building Windows application...
Error: The 'arb-dir' directory, 'LocalDirectory: 'C:\Users\MD\AndroidStudioProjects\dental_clinic\lib\core\localization\l10n'', doesn't allow reading and writing.
Please ensure that the user has read and write permissions.
Target gen_localizations failed
Error: Build process failed.
```

Chrome:

```text
Launching lib\main.dart on Chrome in debug mode...
Error: The 'arb-dir' directory, 'LocalDirectory: 'C:\Users\MD\AndroidStudioProjects\dental_clinic\lib\core\localization\l10n'', doesn't allow reading and writing.
lib/core/localization/app_localizations.dart:1:1: Error: Error when reading 'lib/core/localization/generated/app_localizations.g.dart': The system cannot find the file specified
export 'generated/app_localizations.g.dart';
Failed to compile application.
```

Filesystem evidence:

```text
attrib lib\core\localization\l10n
R C:\Users\MD\AndroidStudioProjects\dental_clinic\lib\core\localization\l10n

icacls lib\core\localization\l10n
DESKTOP-KV189MB\CodexSandboxUsers:(I)(OI)(CI)(RX)
NT AUTHORITY\SYSTEM:(I)(OI)(CI)(F)
BUILTIN\Administrators:(I)(OI)(CI)(F)
DESKTOP-KV189MB\MD:(I)(OI)(CI)(F)
```

The source run could not proceed to UI navigation, login, dialogs, screenshots, or sidebar click testing. The existing `build/web` folder could be served, but it did not contain `main.dart.js`, so it rendered only the bootstrap script shell and no Flutter app.

## Static Project Structure

### Frontend Modules Present

`lib/features` contains:

| Feature folder | Status |
|---|---|
| `accounting` | Implemented pages, providers, repository, remote/local data sources. |
| `appointments` | Implemented calendar page, dialogs, detail panel, providers, local/remote data sources. |
| `assets` | Implemented list/detail pages, dialogs, providers, remote data source. |
| `auth` | Implemented login, forgot password placeholder page, access denied, users, roles, permissions. Some domain/data folders empty. |
| `dashboard` | Implemented enterprise dashboard page. |
| `dental_chart` | Implemented dental chart page, odontogram widgets, clinical dialogs, lab works page. |
| `doctors` | Empty folder. Actual doctors UI lives under `features/hr`. |
| `employees` | Empty folder. Actual employees UI lives under `features/hr`. |
| `hr` | Implemented doctors, employees, attendance, payroll, commissions pages. |
| `inventory` | Implemented dashboard, item list/detail, purchases, suppliers pages and dialogs. |
| `invoices` | Empty folder. Actual invoice UI lives under `features/accounting`. |
| `labworks` | Empty folder. Actual lab works UI lives under `features/dental_chart`. |
| `notifications` | Implemented notification center page and topbar flyout. |
| `patients` | Implemented list, profile, dialogs, lookup panel, timeline, local/remote data. |
| `patient_portal` | Empty folder. No Flutter portal implementation found. |
| `payments` | Empty folder. Actual payments UI lives under `features/accounting`. |
| `purchases` | Empty folder. Actual purchases UI lives under `features/inventory`. |
| `reports` | Implemented dashboard, filters, exports, schedules. |
| `settings` | Implemented settings, backup, restore, schedules. |
| `suppliers` | Empty folder. Actual suppliers UI lives under `features/inventory`. |
| `sync` | Implemented sync conflicts page and providers. |
| `treatment_plans` | Implemented list/form/widgets/providers/local/remote data. |
| `visits` | Implemented list/detail/dialogs/providers/local/remote data. |

### Backend Modules Present

Backend has controllers, models, migrations, resources, requests, services, policies, tests, and sync support for most requested modules. API controllers include:

`AuthController`, `PatientController`, `AppointmentController`, `VisitController`, `DentalChartController`, `TreatmentPlanController`, `InvoiceController`, `PaymentController`, `ExpenseController`, `CashboxController`, `BankAccountController`, `InventoryItemController`, `InventoryCategoryController`, `SupplierController`, `PurchaseController`, `AssetController`, `AssetReportController`, `DoctorController`, `EmployeeController`, `AttendanceController`, `PayrollController`, `CommissionController`, `ReportsController`, `FinancialReportController`, `NotificationController`, `EnterpriseSettingsController`, `BackupController`, `SyncController`, `RoleController`, `PermissionController`, and `UserController`.

Skeleton controllers still present:

| File | Status |
|---|---|
| `backend/app/Http/Controllers/Api/AuthSkeletonController.php` | Unused skeleton controller; real `AuthController` is routed. |
| `backend/app/Http/Controllers/Api/SyncSkeletonController.php` | Unused skeleton controller; real `SyncController` is routed. |
| `backend/app/Http/Controllers/Api/PortalSkeletonController.php` | Routed at `GET /api/portal/status`; returns not implemented. |

Empty backend folders:

| Folder | Finding |
|---|---|
| `backend/app/Actions` | Empty. |
| `backend/app/Events` | Empty. |
| `backend/app/Listeners` | Empty. |
| `backend/app/Observers` | Empty. |
| `backend/app/Repositories` | Empty. |
| `backend/.tmp.drivedownload` | Empty temp folder. |
| `backend/.tmp.driveupload` | Empty temp folder. |

## Placeholder / TODO / Mock / Stub Scan

Search terms included: `placeholder`, `TODO`, `FIXME`, `mock`, `dummy`, `fake`, `coming soon`, `not implemented`, `disabled`, `temp`, `stub`, `FoundationPlaceholderPage`, `modulePlaceholderMessage`.

Important findings:

| Location | Finding | Impact |
|---|---|---|
| `README.md` | States app shell/topbar placeholders and business modules intentionally not implemented. | README is stale relative to current implemented modules. |
| `lib/shared/widgets/foundation_page.dart` | `FoundationPlaceholderPage` still exists. | Router fallback can show placeholder for unhandled nav destinations. Currently all defined sidebar destinations map to real pages. |
| `lib/core/localization/l10n/app_en.arb` | `foundationReadyMessage`, `modulePlaceholderMessage`, `forgotPasswordTitle`, `dentalChartPlaceholder`, related module placeholders. | Placeholder text remains in user-facing localization. |
| `lib/shared/widgets/app_topbar.dart` | Global search `AutoSuggestBox` has `items: const []`. | Topbar search UI is visible but not functional. |
| `lib/shared/widgets/quick_add_menu.dart` | Default `actions = const []`; topbar uses default. | Quick Add opens a flyout that says there are no quick actions. |
| `lib/features/appointments/presentation/widgets/appointments_calendar_board.dart` | Drag feedback block uses `onPressed: () {}`. | Acceptable for drag feedback only, not a user-facing broken action. |
| `lib/features/visits/presentation/widgets/visit_form_dialog.dart` | TODO: accept `visit_uuid` in clinical attachment/prescription APIs. | Visit-linked clinical attachments/prescriptions are incomplete. |
| `lib/features/accounting/data/datasources/accounting_local_data_source_io.dart` | TODO: enqueue invoice and payment push operations after backend SyncRegistry support. | Offline finance push is incomplete despite backend sync registry support now existing. |
| `lib/features/dental_chart/data/datasources/dental_chart_local_data_source_io.dart` | TODO: enqueue clinical attachment push after sync API supports file upload. | Offline attachment sync is incomplete. |
| `backend/app/Http/Controllers/Api/PortalSkeletonController.php` | Returns not implemented envelope. | Patient portal is not implemented beyond status skeleton. |
| `backend/database/factories/UserFactory.php` | Uses Faker. | Normal test factory usage, not product dummy data. |
| `backend/tests/*` | `Storage::fake`, fake API clients, seeded fake test data. | Normal test-only fakes. |

No `FIXME` hits were found in project-owned source.

## Localization / RTL / Theme

| Area | Finding |
|---|---|
| Localization files | English and Arabic ARB files exist. Generated localization files existed earlier in the file list but runtime generation is now blocked and generated output is missing. |
| Hard-coded strings | Many UI strings bypass localization, especially Notifications, Reports, Settings, Sync Conflicts, Dental Chart filters, Appointment statuses, and several dialog labels. |
| RTL | Arabic locale is available and FluentApp receives `locale`, but runtime could not launch, so RTL rendering, overflow, and navigation mirroring were not visually verified. |
| Language toggle | Topbar has English/Arabic `ComboBox`; source indicates it updates `appLocaleProvider`. Runtime blocked, not click-tested. |
| Theme toggle | Topbar has `ToggleSwitch` bound to `themeModeProvider`. Runtime blocked, not click-tested. |
| Dark/light mode | Theme objects exist and tests compile; visual dark/light behavior could not be verified. |

Hard-coded examples:

| File | Example |
|---|---|
| `lib/core/routing/app_navigation.dart` | `Notifications`, `Sync conflicts`. |
| `lib/features/appointments/presentation/pages/appointments_calendar_page.dart` | Appointment status labels `New`, `Confirmed`, `No show`, etc. |
| `lib/features/reports/presentation/pages/reports_dashboard_page.dart` | `Invalid report range`, `Scheduled reports`, `Group by`, `PDF`, `Excel`, etc. |
| `lib/features/settings/presentation/pages/settings_page.dart` | `Enterprise settings`, `Offline cache`, `Backup operation failed`, `Confirm restore`, etc. |
| `lib/features/notifications/presentation/pages/notifications_page.dart` | `Notification center`, `Overview`, `Filters`, `Schedule notification`, categories/priorities. |
| `lib/features/sync/presentation/pages/sync_conflicts_page.dart` | `Open conflicts`, `Resolution note`, `Custom merged value`, `Use`. |

## Route and Navigation Audit

### Frontend Sidebar Destinations

Sidebar source: `lib/core/routing/app_navigation.dart`  
Router source: `lib/core/routing/app_router.dart`

| Page / Icon | Route | Opens Correctly | Placeholder? | Errors | Missing UI | Notes |
|---|---|---:|---:|---|---|---|
| Dashboard / home | `/` | Not runtime-tested | No in source | Runtime blocked | Visual state unknown | Maps to `EnterpriseDashboardPage`. |
| Patients / people | `/patients` | Not runtime-tested | No in source | Runtime blocked | Visual state unknown | Maps to `PatientsListPage`. |
| Appointments / calendar | `/appointments` | Not runtime-tested | No in source | Runtime blocked | Visual state unknown | Maps to `AppointmentsCalendarPage`. |
| Visits / clipboard | `/visits` | Not runtime-tested | No in source | Runtime blocked | Visual state unknown | Maps to `VisitsListPage`. |
| Dental Chart / medical | `/dental-chart` | Not runtime-tested | No in source | Runtime blocked | Visual state unknown | Maps to `DentalChartPage`. |
| Treatment Plans / test plan | `/treatment-plans` | Not runtime-tested | No in source | Runtime blocked | Visual state unknown | Maps to `TreatmentPlansPage`. |
| Invoices / invoice | `/invoices` | Not runtime-tested | No in source | Runtime blocked | Visual state unknown | Maps to accounting `InvoicesListPage`. |
| Payments / card | `/payments` | Not runtime-tested | No in source | Runtime blocked | Visual state unknown | Maps to accounting `PaymentsListPage`. |
| Accounting / bank | `/accounting` | Not runtime-tested | No in source | Runtime blocked | Visual state unknown | Maps to `FinancialDashboardPage`. |
| Inventory / package | `/inventory` | Not runtime-tested | No in source | Runtime blocked | Visual state unknown | Maps to `InventoryDashboardPage`. |
| Purchases / cart | `/purchases` | Not runtime-tested | No in source | Runtime blocked | Visual state unknown | Maps to inventory `PurchasesListPage`. |
| Suppliers / shop | `/suppliers` | Not runtime-tested | No in source | Runtime blocked | Visual state unknown | Maps to inventory `SuppliersListPage`. |
| Lab Works / beaker | `/lab-works` | Not runtime-tested | No in source | Runtime blocked | Visual state unknown | Maps to dental chart `LabWorksPage`. |
| Doctors / medical care | `/doctors` | Not runtime-tested | No in source | Runtime blocked | Visual state unknown | Maps to HR `DoctorsListPage`. |
| Employees / employee self service | `/employees` | Not runtime-tested | No in source | Runtime blocked | Visual state unknown | Maps to HR `EmployeesListPage`. |
| Assets / asset library | `/assets` | Not runtime-tested | No in source | Runtime blocked | Visual state unknown | Maps to `AssetsListPage`. |
| Reports / report document | `/reports` | Not runtime-tested | No in source | Runtime blocked | Visual state unknown | Maps to `ReportsDashboardPage`. |
| Settings / settings | `/settings` | Not runtime-tested | No in source | Runtime blocked | Visual state unknown | Maps to `SettingsPage`. |
| Notifications / ringer | `/notifications` | Not runtime-tested | No in source | Runtime blocked | Visual state unknown | Label is hard-coded, not localized. |
| Sync Conflicts / branch compare | `/sync/conflicts` | Not runtime-tested | No in source | Runtime blocked | Visual state unknown | Label is hard-coded, not localized. |
| User Management / contact card | `/auth/users` | Not runtime-tested | No in source | Runtime blocked | Visual state unknown | Protected by `users.manage`. |
| Roles / permissions | `/auth/roles` | Not runtime-tested | No in source | Runtime blocked | Visual state unknown | Protected by `users.manage`. |
| Permission Matrix / security group | `/auth/permissions` | Not runtime-tested | No in source | Runtime blocked | Visual state unknown | Protected by `users.manage`. |

### Additional Frontend Routes

| Route | Page | Notes |
|---|---|---|
| `/login` | `LoginPage` | Widget test confirms unauthenticated login flow renders. Runtime blocked. |
| `/forgot-password` | `ForgotPasswordPage` | Title says password recovery placeholder. |
| `/access-denied` | `AccessDeniedPage` | Used by router permission redirect. |
| `/patients/:uuid` | `PatientProfilePage` | Contains profile workflow/tabs. Runtime blocked. |
| `/visits/:uuid` | `VisitDetailsPage` | Contains visit detail actions. Runtime blocked. |
| `/invoices/:uuid` | `InvoiceDetailPage` | Contains invoice edit/payment/pdf actions. Runtime blocked. |
| `/expenses` | `ExpensesListPage` | Not in sidebar directly. |
| `/cashboxes` | `CashboxPage` | Not in sidebar directly. |
| `/bank-accounts` | `BankAccountsPage` | Not in sidebar directly. |
| `/financial-reports` | `FinancialReportsPage` | Not in sidebar directly. |
| `/inventory/items` | `InventoryListPage` | Not in sidebar directly. |
| `/inventory/:uuid` | `InventoryItemDetailsPage` | Detail route. |
| `/purchases/:uuid` | `PurchaseDetailsPage` | Detail route. |
| `/suppliers/:uuid` | `SupplierDetailsPage` | Detail route. |
| `/assets/:uuid` | `AssetDetailsPage` | Detail route. |
| `/doctors/:uuid` | `DoctorProfilePage` | Detail route. |
| `/employees/:uuid` | `EmployeeProfilePage` | Detail route. |
| `/attendance` | `AttendancePage` | Not in sidebar directly. |
| `/payroll` | `PayrollPage` | Not in sidebar directly. |
| `/commissions` | `CommissionsPage` | Not in sidebar directly. |

### Route vs Sidebar Mismatch

No defined sidebar destination falls through to `FoundationPlaceholderPage`; all current `appNavigationDestinations` have explicit page mappings in `app_router.dart`.

However, several feature folders are empty while their pages live in different modules:

| Empty feature folder | Actual routed implementation |
|---|---|
| `features/doctors` | `features/hr/presentation/pages/doctors_list_page.dart` |
| `features/employees` | `features/hr/presentation/pages/employees_list_page.dart` |
| `features/invoices` | `features/accounting/presentation/pages/invoices_list_page.dart` |
| `features/payments` | `features/accounting/presentation/pages/payments_list_page.dart` |
| `features/purchases` | `features/inventory/presentation/pages/purchases_list_page.dart` |
| `features/suppliers` | `features/inventory/presentation/pages/suppliers_list_page.dart` |
| `features/labworks` | `features/dental_chart/presentation/pages/lab_works_page.dart` |
| `features/patient_portal` | No Flutter implementation found. |

This is not a direct runtime bug, but it is an architecture clarity risk.

## Backend API Route Audit

`php artisan route:list --path=api` returned `195` routes. Major route groups exist for:

| Group | Status |
|---|---|
| Auth | Login/logout/refresh/me routes implemented. |
| Roles/permissions/users | Implemented and protected by `users.manage`. |
| Patients/tags/medical history/timeline/summary PDF | Implemented. |
| Dental chart/tooth events/clinical notes/attachments/lab cases/prescriptions | Implemented. |
| Appointments/calendar availability/status flow | Implemented. |
| Visits/complete/delete | Implemented. |
| Treatment plans/workflow/PDF/invoice | Implemented. |
| Invoices/payments/refunds/expenses/cashboxes/bank accounts | Implemented. |
| Financial reports | Implemented. |
| Inventory/categories/items/movements/adjustments/transfers/reports | Implemented. |
| Purchases/suppliers | Implemented. |
| Assets/maintenance/reports | Implemented. |
| Doctors/employees/attendance/payroll/commissions | Implemented. |
| Reports dashboard/analytics/exports/schedules | Implemented. |
| Notifications/preferences/devices/process due | Implemented. |
| Settings/schema/effective/diagnostics | Implemented. |
| Backups/schedules/restore/validate | Implemented. |
| Sync push/pull/checkpoint/status/conflict resolution | Implemented. |
| Patient portal | Only `GET /api/portal/status`; skeleton not implemented. |

### Frontend API Constants Not Currently Used

The following `ApiEndpoints` constants/functions were not referenced outside `endpoints.dart` during static scan:

`health`, inventory report endpoints, asset report endpoints, `doctorPerformance`, `notificationProcessDue`, `notificationDevices`, `settingsEffective`, `settingsDiagnostics`, `payroll(uuid)`, `notification(uuid)`, `backup(uuid)`, `patientSummary(uuid)`, direct clinical update/delete helpers, report export download, and several sync status/checkpoint/resolve helpers.

Impact: backend supports more API surface than the current Flutter UI uses. This is not necessarily broken, but it means some backend features are not exposed or are only partially exposed in the frontend.

## Auth Audit

| Flow | Result | Evidence |
|---|---|---|
| Backend valid login | Works | `POST /api/auth/login` with `admin@example.com` / `password` returned `success: true`, token, user, and 96 permissions. |
| Backend invalid login | Works | Wrong password returned HTTP `422`. |
| Backend profile route | Covered by tests | `AuthModuleTest` passes for login/profile/logout. |
| Logout | Covered by tests/source | Real `AuthController@logout`; frontend topbar calls logout then routes to `/login`. Runtime click not tested. |
| Session persistence | Partial | Frontend stores session/current user/access token in secure storage. Runtime restore not tested due launch failure. |
| Expired token behavior | Partial | Frontend clears expired session during restore. HTTP interceptor does not auto-refresh on `401`; manual `refresh` exists. |
| Permission-based visibility | Partial | Sidebar filters destinations by permissions. Router only explicitly blocks users/roles/permissions routes; other protected routes depend on hidden sidebar and backend authorization. |
| Secure storage | Partial | Uses `flutter_secure_storage`; runtime platform behavior not tested. |
| Forgot password | Placeholder | `forgotPasswordTitle` is "Password recovery placeholder"; no backend recovery routes found. |

## Backend Patient Workflow Smoke Test

An API-level workflow was executed against the running Laravel server after `migrate:fresh --seed`. It passed.

| Step | Result |
|---|---|
| Login as seeded admin | Passed |
| Create patient | Passed: `019e34bf-abfe-72e0-98f9-5c478c45887b` |
| Add dental chart item for tooth 16 | Passed |
| Add tooth note event | Passed |
| Add clinical note | Passed |
| Upload clinical attachment | Passed with multipart file, HTTP `201` |
| Add lab case | Passed |
| Add prescription | Passed |
| Create appointment | Passed |
| Create visit linked to appointment and tooth | Passed |
| Complete visit | Passed, status `completed` |
| Create treatment plan | Passed, total `2100` |
| Submit/approve/patient-accept plan | Passed |
| Complete treatment plan item linked to visit | Passed, progress `50` |
| Create invoice from treatment plan | Passed, total `2100` |
| Add payment | Passed, amount `500` |
| Check patient timeline | Passed, timeline count `13` |

Backend workflow conclusion: the core clinical-to-finance API flow works with seeded admin permissions. This does not prove the Flutter UI can complete the same workflow because the app cannot launch.

## Page-Level Functional Audit

Because Flutter runtime is blocked, the `Works` column separates source/API evidence from rendered UI evidence.

| Module | Page | Works | Broken Actions | Placeholders | Missing Features | UX Issues | Priority |
|---|---|---|---|---|---|---|---|
| Auth | Login | Partial | Runtime login not click-tested | None on login form | No visual validation | Cannot verify errors/loading in runtime | P0 due app launch blocker |
| Auth | Forgot Password | Placeholder | No actual recovery flow found | Page title says placeholder | Password reset backend absent | Misleading if exposed | P1 |
| Auth | Users | Source/API tests pass | Runtime dialogs not tested | None obvious | No visual validation | Permissions route only protected here | P1 |
| Auth | Roles | Source/API tests pass | Runtime dialogs not tested | None obvious | No visual validation | Same as above | P1 |
| Auth | Permissions Matrix | Source/API tests pass | Runtime not tested | None obvious | No edit audit from runtime | Unknown layout | P2 |
| Dashboard | Enterprise Dashboard | Source present | Runtime not tested | No source placeholder | Uses empty list when unauthenticated/no permission | Unknown charts/layout | P1 |
| Patients | Patients List | Source/API tests pass | Runtime filters/dialogs not tested | None obvious | UI workflow unverified | Search/filter layout unknown | P1 |
| Patients | Patient Profile | Source/API workflow passes | Runtime tabs/actions not tested | Related module placeholders in l10n | Images/X-rays only through attachments; patient portal absent | Unknown tab overflow | P1 |
| Dental Chart | Dental Chart Page | Source/API workflow passes | Runtime odontogram not tested | `dentalChartPlaceholder` l10n remains | Export/report flow partially separated | Cannot verify hit testing visually outside tests | P1 |
| Dental Chart | Patient Dental Chart Tab | Source rich; widget tests pass | Runtime add/edit/delete not tested | Related files/finance/appointments placeholder messages | Offline attachment push incomplete | Unknown clinical tab usability | P1 |
| Lab Works | Lab Works Page | API lab cases passed | Runtime not tested | No full placeholder | Dedicated empty `features/labworks` folder | Status labels hard-coded | P2 |
| Appointments | Calendar | Backend/tests pass | Runtime drag/drop/reschedule not tested | None obvious | Need visual calendar QA | One no-op exists only in drag feedback | P1 |
| Visits | List/Details/Dialog | Backend/tests pass | Runtime not tested | Linked disabled sections in detail page | Visit-linked clinical attachment/Rx API TODO | Complex dialog unverified | P1 |
| Treatment Plans | List/Form | Backend workflow passed | Runtime submit/approve/complete not tested | None obvious | Patient-facing approval portal absent | Many hard-coded labels | P1 |
| Invoices | List/Detail/Dialog | Backend/tests pass | Runtime not tested | None obvious | Frontend folder empty but accounting page routed | PDF/download visual not tested | P1 |
| Payments | List/Dialog | Backend/tests pass | Runtime not tested | None obvious | Refund UI exists in sources but not runtime-tested | Frontend folder empty | P1 |
| Accounting | Dashboard/Expenses/Cashbox/Bank/Reports | Backend/tests pass | Runtime not tested | None obvious | Offline finance push TODO | Some endpoints unused in UI | P1 |
| Inventory | Dashboard/List/Item Detail | Backend/tests pass | Runtime not tested | None obvious | Offline sync not clearly implemented for inventory | UUID placeholders in dialogs are raw | P2 |
| Purchases | List/Details/Dialog | Backend/tests pass | Runtime not tested | None obvious | No update/delete purchase routes found | UUID placeholders in forms | P2 |
| Suppliers | List/Details/Dialog | Backend/tests pass | Runtime not tested | None obvious | No supplier delete route found | Empty feature folder alias | P2 |
| Assets | List/Details/Dialog/Maintenance | Backend/tests pass | Runtime not tested | None obvious | Asset report endpoints not referenced by UI constants scan | UUID placeholders | P2 |
| Doctors | List/Profile/Dialog | Backend/tests pass | Runtime not tested | None obvious | No delete doctor route found | Empty feature folder alias | P2 |
| Employees | List/Profile/Dialog | Backend/tests pass | Runtime not tested | None obvious | No delete employee route found | Empty feature folder alias | P2 |
| Reports | Dashboard/Exports/Schedules | Backend/tests pass | Runtime not tested | No full placeholder | Download helper unused; many hard-coded labels | Date fields are plain text placeholders | P2 |
| Settings | Settings/Backups/Restore | Backend/tests pass | Runtime not tested | None full-page | Effective/diagnostics constants unused | Many hard-coded labels | P1 |
| Notifications | Page/Flyout | Backend/tests pass | Runtime not tested | None full-page | Device registration/process-due constants unused | Many hard-coded labels | P2 |
| Backup | Settings section | Backend/tests pass | Runtime not tested | None full-page | Restore risk controls need manual review | Backup UUID manual field | P1 |
| Sync Conflicts | Page | Tests pass for store/queue | Runtime conflict resolution not tested | None full-page | API resolve/status helpers unused in UI scan | Hard-coded UI labels | P1 |
| Patient Portal | Backend status route only | Not implemented | N/A | Skeleton controller | Full portal missing | Not available to users | P1 |

## Topbar Actions

| Action | Source status | Runtime status | Finding |
|---|---|---|---|
| Global search | Visible `AutoSuggestBox` | Not tested | `items: const []`; non-functional placeholder. |
| Sync status badge | Present | Not tested | Uses sync diagnostics providers; visual state unverified. |
| Branch selector | Present | Not tested | Single hard-coded `main` branch; `onChanged: (_) {}` no behavior. |
| Language toggle | Present | Not tested | Updates locale provider; visual RTL/LTR unverified. |
| Theme toggle | Present | Not tested | Updates theme provider; dark/light visual unverified. |
| Quick Add | Present | Not tested | No actions passed, so flyout says no quick actions. |
| Notifications button | Permission-gated | Not tested | Notification flyout source exists. |
| User menu | Present | Not tested | Logout action source exists; profile item disabled intentionally. |

## Offline / Sync Audit

Backend sync:

| Area | Status |
|---|---|
| Sync routes | Implemented: push, pull, acknowledgements, checkpoint, resolve-conflict, status. |
| Sync registry | Backend registers enterprise settings, patients, tags, appointments, visits, dental chart entities, clinical entities, treatment plans, invoices, invoice items, payments, notifications. |
| Conflict handling | Backend tests pass for version conflicts and conflict resolution retries. |
| Notification sync | Backend and Flutter pull applier include notifications. |
| Accounting sync | Backend registry includes invoices, invoice items, payments. Flutter pull applier includes finance pulls. |

Frontend sync/offline:

| Area | Status |
|---|---|
| Local DB | Exists with migrations/tables and tests. |
| Patients offline | Local create/update/delete pending support exists. |
| Appointments offline | Local pending support exists. |
| Visits offline | Local pending support exists. |
| Dental chart offline | Local pending support exists for chart and clinical records. |
| Treatment plans offline | Local pending support exists. |
| Accounting offline | Local data source exists, but invoice/payment push TODOs remain. |
| Clinical attachments offline | File upload sync TODO remains. |
| Inventory/assets/HR offline | Mostly remote-only repository patterns; offline behavior unclear or absent. |
| Conflict UI | Sync conflicts page exists; runtime not tested. |

Risk: Sync is one of the riskiest production areas. Automated tests are good for queue/pull/conflict mechanics, but there is no successful full app launch to observe user-facing sync state, stale data handling, or conflict resolution UX.

## Backend Tests Summary

Laravel tests passed:

| Test file | Coverage indicated |
|---|---|
| `AccountingModuleTest` | Invoices, payments, refunds, expenses, reports, finance permissions, visit-linked finance. |
| `ApiFoundationTest` | Health envelope, skeleton routes. |
| `AppointmentsModuleTest` | Calendar, appointment status flow, permissions. |
| `AssetsModuleTest` | Assets, maintenance, reports, permissions. |
| `AuthModuleTest` | Login/profile/logout, inactive user, users/roles/permissions. |
| `BackupSystemTest` | Manual backups, validation, restore, schedules. |
| `DentalChartModuleTest` | Chart items, timeline, conflicts, permissions. |