# Batch 12 - Quality and Production Review

Scope: Tests, code quality, performance, production readiness, scalability, architecture consistency, error handling, logging, monitoring readiness, frontend tests, backend tests, CI readiness, linting, and performance-sensitive areas.

Compared against: `dental_codex_specs/PROJECT_MASTER_SPEC.md`, module specs under `dental_codex_specs/`, and existing architecture expectations for an enterprise-grade, offline-first dental ERP.

| Area | Status | Implemented | Missing | Temporary/Placeholder | Problems | Suggestions |
|---|---|---|---|---|---|---|
| Frontend tests | Partial | 5 Flutter test files with 7 passing widget tests. Tests cover login rendering, appointment board selection/double-click, odontogram chart interaction, visit mini odontogram, and invoice dialog totals. | No repository/provider tests, local data source tests, route guard tests, permission gate tests, API error tests, offline queue tests, sync conflict UI tests, responsive tests, localization tests, or accessibility tests. | Tests mostly validate visible widgets and simple calculations. | Coverage is too narrow for an ERP UI with auth, permissions, offline mode, accounting, clinical workflows, and localized RTL/LTR behavior. | Add provider/repository unit tests, route/permission tests, offline/local persistence tests, conflict state tests, and golden/responsive widget tests for dense ERP screens. |
| Backend tests | Partial | `composer test` passes: 32 tests, 381 assertions. Feature tests cover auth, permissions, patients, appointments, dental chart, visits, accounting, inventory, assets, HR, reports, and API envelope basics. | No global route authorization matrix, no unauthenticated coverage for every protected route, no concurrency/idempotency tests, no load/performance tests, no queue/job tests, no notification/backup/sync implementation tests, no branch/doctor scope leak tests, no production config guard tests. | `ExampleTest.php` and `Unit\ExampleTest.php` remain. `ApiFoundationTest` intentionally asserts sync skeleton 501 behavior. | Tests confirm MVP behavior but do not prove enterprise safety for medical/financial data, offline replay, multi-branch access, or production hardening. | Add invariant test suites for auth, envelope, UUID routing, pagination, scoped authorization, audit logging, sync replay, idempotency, and financial reconciliation. Remove example tests. |
| Static analysis and linting | Pass | `flutter analyze` passes with no issues. `vendor/bin/pint --test` passes. `analysis_options.yaml` includes `flutter_lints`. Composer includes Laravel Pint. | No stricter Dart rules for unsafe async/state patterns. No PHP static analysis such as PHPStan/Larastan. No dependency policy, architectural lint, or dead-code check. No JS lint/test script. | None. | Current linting is basic and will not catch many production bugs in Laravel services, Eloquent queries, or Flutter state flows. | Add Larastan/PHPStan, stricter Dart analyzer rules, PHP architecture tests, frontend formatting check, and JS lint/build scripts once backend assets are kept. |
| CI readiness | Missing | Local commands exist: `flutter test`, `flutter analyze`, `composer test`, `vendor/bin/pint --test`, `composer audit`. | No `.github/workflows` or other CI pipeline found. No automated matrix for PHP/Flutter/Node. No cache setup. No artifact uploads. No coverage reporting. No deployment gate. | None. | Quality checks are manual. A production branch could merge without running tests, linting, builds, dependency audits, or migration checks. | Add CI with Flutter analyze/test/build, PHP install/test/Pint/PHPStan/audit, migration smoke test, route list smoke test, Docker build check, and coverage artifacts. |
| Frontend production build | Problem | Flutter project runs tests and analyzer successfully. | Release build is not currently proven. `flutter build web --release` failed. Android release signing is still debug-key based. | Android `release` uses debug signing config. | Web release build failed at localization generation because `lib/core/localization/l10n` is marked `ReadOnly`. Android release is not store-ready due debug signing. | Fix localization directory/write setup, add production web build to CI, configure real Android signing, and add platform-specific release checklists. |
| Backend asset build | Problem | Backend `package.json` has Vite build/dev scripts. | No `backend/node_modules`, no JS lockfile, and no CI install/build setup. | None. | `npm run build` fails because `vite` is not installed. Without a lockfile, builds are not reproducible. | Add `package-lock.json` or chosen package-manager lockfile, run clean install in CI, and decide whether Laravel Vite assets are required for production API deployment. |
| Dependency and security checks | Partial | `composer audit` reports no known advisories. Flutter direct dependencies are up to date. | No automated audit in CI. No npm audit possible because there is no JS lockfile/install. No mobile dependency vulnerability process. | None. | Security checks are local and incomplete. | Add scheduled and PR dependency audits for Composer, Dart, and Node. Add Dependabot/Renovate policy and lockfile enforcement. |
| Code architecture consistency | Partial | Flutter uses feature-first folders, Riverpod, GoRouter, repositories, remote data sources, and shared widgets. Laravel uses Controllers, Requests, Resources, Policies, Services, Support, migrations, and seeders. | Required backend `Repositories`, `Actions`, `Events`, `Listeners`, `Jobs`, and `Observers` directories are empty. Flutter `core/database`, `sync_engine.dart`, `sync_queue.dart`, and `conflict_resolver.dart` are missing. | Some README/foundation files still describe business modules as intentionally unimplemented while many modules exist. | Implementation has outgrown the foundation documents and diverges from the master spec's shared offline/sync architecture. | Either update the architecture contract or implement the missing shared layers before adding more modules. Keep module README/spec status accurate. |
| Offline-first and sync readiness | Problem | Some Flutter modules have local data sources and pending/conflict statuses. Backend models commonly include UUIDs and `sync_version`. | Required sync API is not implemented. No shared local database, sync queue, conflict resolver, device ID, retry policy, pull/push protocol, conflict review workflow, or durable accounting sync. | `/api/sync/*` routes return 501 skeleton responses. Accounting local data source is in-memory only. Web uses stub local data sources. | The system does not meet the master spec's offline-first and sync-safe requirements. Local pending writes cannot reliably reach the server. | Build one core sync engine and durable queue, then make all syncable modules use it. Implement `/api/sync/push`, `/api/sync/pull`, `/api/sync/resolve-conflict`, and `/api/sync/status` with tests. |
| Error handling | Partial | Laravel API exception renderer normalizes validation, auth, authorization, 404, HTTP errors, and unexpected API errors. Flutter has `ApiException`, `ErrorMapper`, app error widgets, and API envelope parsing. | No Flutter app-wide `runZonedGuarded`, `FlutterError.onError`, or `PlatformDispatcher.instance.onError`. No automatic 401 refresh/retry. No user-safe global failure policy. No request retry/idempotency model. | Error mapping is present but not broadly enforced. | Unhandled frontend errors and server/client trace correlation are weak. API responses with `success=false` can still be parsed unless callers catch thrown Dio errors. | Add global frontend error boundary, structured error reporting, auth refresh/retry handling, idempotency for mutation retries, and contract tests for all API error statuses. |
| Logging readiness | Partial | Laravel default logging config exists. `AuditLogService` writes DB audit rows and logs `audit.event`. API responses include a generated or incoming `X-Request-Id` trace id. Flutter has a minimal `AppLogger` wrapper around `developer.log`. | No centralized structured logging policy, no correlation middleware to persist/request-log trace ids, no log redaction policy, no frontend log sink, no audit viewer/export, no log shipping config. | Audit logging is implemented for several modules but incomplete for HR/payroll/commission and cross-cutting security events. | Logs are useful in local development but not production operations-ready. Generated `trace_id` is not guaranteed to be present in log context. | Add request-id middleware, JSON logs to stderr, redaction rules, central log aggregation, audit-log API/UI, and coverage for all sensitive medical/financial/HR actions. |
| Monitoring readiness | Missing | Health endpoint exists at `/api/health`; Docker Compose includes API, Nginx, PostgreSQL, Redis, and MinIO services. | No metrics, tracing, uptime checks, APM, queue monitoring, DB monitoring, frontend error monitoring, alert rules, slow-query logging, or dashboard. | None. | Production incidents would be hard to detect and diagnose. | Add metrics endpoint or exporter, OpenTelemetry/APM, queue/failed-job monitoring, uptime checks, log-based alerts, slow-query thresholding, and frontend crash reporting. |
| Performance-sensitive backend areas | Problem | Some patient/user/role endpoints paginate. Eager loading is used in several controllers. Database indexes exist on many high-use fields. | Many high-volume list/report endpoints still use unbounded `get()`. No cursor pagination for timeline/list-heavy APIs. No query budget tests. No cache strategy for expensive reports. | Reports/export endpoint only returns queued metadata and does not dispatch jobs. | Visits, invoices, payments, purchases, inventory, reports, assets, HR, and timeline endpoints can load large tables into memory. ReportsController inventory loads all items and computes stock value in PHP. | Add pagination/cursors everywhere, move report aggregates to SQL/query objects, cache dashboards, add query count tests, and run realistic seed/load tests. |
| Performance-sensitive frontend areas | Partial | UI uses `ListView` in many detail/list screens. Calendar and table widgets are split into components. | No performance profiling, no virtualized large data grids, no pagination-aware frontend providers for most modules, no debounce for search/filter API calls, no image/file optimization flow. | Some selectors use raw UUID text fields instead of searchable async selectors. | Unbounded API responses plus dense Flutter tables can become slow once real clinic data grows. | Add paginated providers, debounced filters, virtualized tables for large datasets, memoized expensive UI calculations, and performance tests for calendar/odontogram/list pages. |
| Scalability | Problem | PostgreSQL/Redis/MinIO are represented in Docker Compose and `.env`. Backend services use transactions for many critical mutations. | No tenant isolation, branch/doctor data scoping, horizontal deployment guidance, queue workers in production config, cache invalidation model, idempotency keys, immutable ledgers, or bulk import/export jobs. | Branch/clinic fields exist but are often nullable and not consistently enforced. | Current system is a single-clinic MVP foundation, not a scalable multi-branch enterprise ERP. | Enforce tenant/branch scopes, add idempotent mutation APIs, formalize read models/report jobs, introduce queue workers and cache policy, and load-test high-volume paths. |
| Production deployment | Problem | Laravel Dockerfile and Nginx config exist. Compose includes PostgreSQL, Redis, and MinIO. `.env` uses pgsql, redis, s3-style disk locally. | No production Docker Compose or Kubernetes/deploy manifests. No health checks in containers. No secrets manager. No TLS/reverse-proxy hardening. No migration/rollback strategy. No backup/restore implementation. No release signing for Android. | `.env.example` has `APP_DEBUG=true`, `SESSION_ENCRYPT=false`, empty AWS bucket/keys, and local/default development posture. Seeder falls back to `admin@example.com` / `password`. | Unsafe defaults can leak into production if not guarded. `Dockerfile` does not build Flutter app or Vite assets, and no worker/scheduler service is defined. | Add production env validation, fail-fast seeding guard, container health checks, worker/scheduler containers, backup jobs, TLS config, deployment runbook, migration rollback plan, and signed mobile release config. |
| Data integrity and financial safety | Partial | Many sensitive backend mutations run in DB transactions and audit logs are present. Soft deletes and `sync_version` appear across multiple models. | No idempotency keys, no concurrency tests, no sequence tables for invoice/receipt/reference numbers, no fiscal close/lock, no immutable posted ledgers, no reconciliation workflow. | Basic journal entries and balance increments exist but are MVP-level. | Retried requests and concurrent users can double-apply financial/inventory changes or generate unsafe references. | Add idempotent request keys, unique sequence tables, lock/reversal rules, ledger reconciliation tests, fiscal periods, and queue-safe transaction design. |
| API contract consistency | Partial | API envelope is consistent in foundation. Route list shows 125 API routes. Resources are used broadly. | Public/internal ID consistency is not fully enforced. Some routes use model IDs or raw UUID text inputs in UI. Not all lists are paginated. No contract tests across all routes. | Skeleton sync/portal routes are publicly registered and return 501. | Enterprise clients need stable, predictable UUID-based APIs and pagination metadata. | Add automated API contract tests for auth, envelope, public identifiers, pagination, status codes, and route permissions. |
| Production UX quality | Partial | Core shell, module pages, dialogs, toasts, empty/loading/error widgets, and localization files exist. | Several workflow controls are no-op or placeholders: patient profile actions, visit attachments/prescriptions/invoice/payment sections, print/export PDF, notifications, branch selector/search, raw UUID fields. | Placeholder text/actions remain visible in production paths. | Users can enter technical IDs manually and click actions that do not perform real work, which is risky in clinical and finance workflows. | Hide unfinished controls or wire them fully. Replace UUID fields with searchable selectors and complete critical patient/visit/finance flows. |

## Test Coverage Review

Commands run:

| Command | Result |
|---|---|
| `flutter test` | Passed: 7 tests across 5 Flutter test files. |
| `flutter analyze` | Passed: no issues found. |
| `composer test` | Passed: 32 tests, 381 assertions. |
| `vendor\bin\pint --test` | Passed. |
| `composer audit` | Passed: no known Composer advisories. |
| `flutter pub outdated --no-dev-dependencies` | Direct dependencies up to date; several transitive packages have newer latest versions but are not directly upgradable in this setup. |
| `npm run build` in `backend/` | Failed: `vite` is not recognized because JS dependencies are not installed and no JS lockfile exists. |
| `flutter build web --release` | Failed: localization generation cannot read/write `lib/core/localization/l10n` because the directory is marked `ReadOnly`. |
| `php artisan route:list --path=api` | Passed: 125 API routes listed. |

Coverage strengths:

- Backend feature tests are the strongest part of the test suite.
- Permission checks are tested for many modules.
- Accounting tests cover important payment/refund/report behavior.
- Flutter smoke/widget tests catch a few core rendering and interaction paths.

Coverage gaps:

- No coverage reports or minimum thresholds.
- No CI-enforced coverage.
- No full frontend route/permission suite.
- No offline replay/sync queue tests against a real sync API.
- No performance/load tests.
- No branch/doctor tenant-scope tests.
- No production config guard tests.
- No concurrency/idempotency tests for financial, inventory, and sync mutations.
- No monitoring/logging tests verifying request IDs, structured logs, or audit completeness.

## Performance Bottlenecks

- Many backend list endpoints use unbounded `get()`, including visits, invoices, payments, purchases, inventory items, suppliers, reports, assets, payroll, attendance, doctors, employees, and related report endpoints.
- Report aggregation is often done in request/response time rather than through queued jobs, cached read models, or optimized SQL query classes.
- `ReportsController::inventory` loads all inventory items and calculates low-stock count and stock value in PHP.
- Patient timeline loads up to 100 rows from each event source, merges in memory, then trims to 100. This can be acceptable for MVP data but should be pushed into a query/read-model strategy for scale.
- Flutter providers generally expect full result lists rather than paginated/cursor result models.
- Local Flutter data sources often load all local rows then filter in Dart.
- No query count tests, slow-query thresholds, or seeded load tests were found.

## Scalability Concerns

- The master spec targets single clinics, multi-doctor clinics, and future multi-branch centers, but tenant/branch scoping is not consistently enforced.
- `clinic_id` and `branch_id` fields are often nullable and not uniformly checked by policies or queries.
- Sync is not production-ready; required sync endpoints are skeletons.
- No shared core local database/sync engine exists.
- No idempotency mechanism protects retries or offline replay.
- Empty backend architecture directories (`Repositories`, `Actions`, `Events`, `Listeners`, `Jobs`, `Observers`) show a gap between spec and implementation.
- No queue-backed export, notification, backup, or sync processing was found.
- Cache strategy is framework-default; no domain cache invalidation plan exists.
- Raw UUID/manual ID entry in UI does not scale operationally for daily clinic use.

## Production Deployment Concerns

- No CI workflow exists.
- `flutter build web --release` fails due localization directory permissions.
- Backend `npm run build` fails due missing JS dependencies and lockfile.
- Android release build uses debug signing.
- Docker Compose is development-oriented and lacks container health checks.
- No production worker/scheduler service is defined for queues, reports, notifications, backups, or sync.
- `.env.example` keeps development defaults such as `APP_DEBUG=true` and `SESSION_ENCRYPT=false`.
- Admin seeding falls back to `admin@example.com` and `password` if production env variables are absent.
- No secret-management process is documented.
- No production backup/restore implementation exists despite spec requirements.
- No migration rollback or deployment runbook was found.
- No TLS, CORS/Sanctum production hardening, or rate-limit policy was found beyond default pieces.

## Monitoring and Logging Readiness

Implemented:

- `/api/health` endpoint.
- Laravel logging channels.
- Audit log table/service for several modules.
- API response `trace_id`.
- Minimal Flutter `AppLogger`.

Missing:

- Request ID middleware that writes the same trace ID into logs.
- Structured JSON logs and redaction policy.
- Central log shipping configuration.
- Metrics endpoint/exporter.
- APM/tracing.
- Frontend crash/error reporting.
- Queue and failed-job monitoring.
- Database slow-query monitoring.
- Alert rules and dashboards.
- Audit log viewer/export.
- Monitoring tests or operational runbooks.

Readiness: not production-ready for operations. The app can emit local logs and audit rows, but it cannot yet support reliable incident detection, triage, or compliance review.

## Files Inspected

Specs and reports:

- `dental_codex_specs/PROJECT_MASTER_SPEC.md`
- `dental_codex_specs/ACCOUNTING_MODULE.md`
- `dental_codex_specs/APPOINTMENTS_MODULE.md`
- `dental_codex_specs/ASSETS_MODULE.md`
- `dental_codex_specs/AUTH_MODULE.md`
- `dental_codex_specs/CODEX_PROMPTS.md`
- `dental_codex_specs/DENTAL_CHART.md`
- `dental_codex_specs/EMPLOYEES_DOCTORS_MODULE.md`
- `dental_codex_specs/INVENTORY_PURCHASES_MODULE.md`
- `dental_codex_specs/NOTIFICATIONS_BACKUP_MODULE.md`
- `dental_codex_specs/PATIENTS_MODULE.md`
- `dental_codex_specs/PATIENT_PORTAL_MODULE.md`
- `dental_codex_specs/REPORTS_MODULE.md`
- `dental_codex_specs/VISITS_MODULE.md`
- `review_reports/00_REVIEW_INDEX.md`
- `review_reports/01_CORE_FOUNDATION.md`
- `review_reports/02_DESIGN_SYSTEM.md`
- `review_reports/03_BACKEND_FOUNDATION.md`
- `review_reports/04_PATIENTS_MODULE.md`
- `review_reports/05_DENTAL_CHART.md`
- `review_reports/06_CLINICAL_WORKFLOW.md`
- `review_reports/07_FINANCE_ACCOUNTING.md`
- `review_reports/08_INVENTORY_ASSETS.md`
- `review_reports/09_AUTH_HR_SECURITY.md`
- `review_reports/10_REPORTS_SETTINGS_LOCALIZATION.md`
- `review_reports/11_OFFLINE_SYNC.md`
- `review_reports/13_FINAL_SUMMARY.md`

Frontend:

- `pubspec.yaml`
- `pubspec.lock`
- `analysis_options.yaml`
- `l10n.yaml`
- `README.md`
- `lib/main.dart`
- `lib/bootstrap.dart`
- `lib/app.dart`
- `lib/core/api/api_client.dart`
- `lib/core/api/api_exception.dart`
- `lib/core/api/api_response.dart`
- `lib/core/api/endpoints.dart`
- `lib/core/auth/auth_guard.dart`
- `lib/core/auth/auth_session.dart`
- `lib/core/auth/permission_guard.dart`
- `lib/core/config/app_config.dart`
- `lib/core/config/environment.dart`
- `lib/core/errors/error_mapper.dart`
- `lib/core/errors/failure.dart`
- `lib/core/logging/app_logger.dart`
- `lib/core/network/connectivity_service.dart`
- `lib/core/permissions/permission_keys.dart`
- `lib/core/permissions/permission_service.dart`
- `lib/core/routing/app_router.dart`
- `lib/core/routing/route_names.dart`
- `lib/core/security/secure_storage_service.dart`
- `lib/core/sync/sync_status.dart`
- `lib/shared/widgets/permission_gate.dart`
- `lib/shared/widgets/sync_status_badge.dart`
- `lib/features/auth/presentation/controllers/auth_controller.dart`
- `lib/features/patients/data/datasources/patients_local_data_source.dart`
- `lib/features/patients/data/datasources/patients_local_data_source_io.dart`
- `lib/features/patients/data/datasources/patients_local_data_source_stub.dart`
- `lib/features/appointments/data/datasources/appointments_local_data_source.dart`
- `lib/features/appointments/data/datasources/appointments_local_data_source_io.dart`
- `lib/features/dental_chart/data/datasources/dental_chart_local_data_source.dart`
- `lib/features/visits/data/datasources/visits_local_data_source.dart`
- `lib/features/visits/data/repositories/visits_repository.dart`
- `lib/features/accounting/data/datasources/accounting_local_data_source.dart`
- `lib/features/accounting/data/datasources/accounting_local_data_source_stub.dart`
- representative feature providers/pages/widgets across auth, patients, appointments, dental chart, visits, accounting, inventory, assets, HR, and reports.

Frontend tests:

- `test/widget_test.dart`
- `test/accounting/create_invoice_dialog_test.dart`
- `test/appointments/appointments_calendar_board_test.dart`
- `test/dental_chart/odontogram_chart_test.dart`
- `test/visits/visit_teeth_mini_odontogram_test.dart`

Backend:

- `backend/composer.json`
- `backend/composer.lock`
- `backend/package.json`
- `backend/phpunit.xml`
- `backend/README.md`
- `backend/FOUNDATION_CONTRACT.md`
- `backend/Dockerfile`
- `backend/docker-compose.yml`
- `backend/docker/php/local.ini`
- `backend/docker/nginx/default.conf`
- `backend/.env`
- `backend/.env.example`
- `backend/bootstrap/app.php`
- `backend/routes/api.php`
- `backend/routes/auth.php`
- `backend/routes/sync.php`
- `backend/routes/portal.php`
- `backend/config/app.php`
- `backend/config/audit.php`
- `backend/config/auth.php`
- `backend/config/cache.php`
- `backend/config/database.php`
- `backend/config/filesystems.php`
- `backend/config/logging.php`
- `backend/config/queue.php`
- `backend/app/Http/Controllers/Api/ApiController.php`
- `backend/app/Http/Controllers/Api/AuthController.php`
- `backend/app/Http/Controllers/Api/PatientController.php`
- `backend/app/Http/Controllers/Api/VisitController.php`
- `backend/app/Http/Controllers/Api/ReportsController.php`
- representative controllers under `backend/app/Http/Controllers/Api`
- representative requests under `backend/app/Http/Requests`
- representative resources under `backend/app/Http/Resources`
- `backend/app/Http/Middleware/EnsurePermission.php`
- `backend/app/Services/Auth/AuthService.php`
- `backend/app/Services/AuditLogService.php`
- representative services under `backend/app/Services`
- representative models under `backend/app/Models`
- representative policies under `backend/app/Policies`
- `backend/app/Support/ApiResponse.php`
- `backend/app/Support/ApiExceptionRenderer.php`
- `backend/app/Support/Permissions/PermissionKey.php`
- `backend/database/migrations/*`
- `backend/database/seeders/DatabaseSeeder.php`

Backend tests:

- `backend/tests/TestCase.php`
- `backend/tests/Feature/AccountingModuleTest.php`
- `backend/tests/Feature/ApiFoundationTest.php`
- `backend/tests/Feature/AppointmentsModuleTest.php`
- `backend/tests/Feature/AssetsModuleTest.php`
- `backend/tests/Feature/AuthModuleTest.php`
- `backend/tests/Feature/DentalChartModuleTest.php`
- `backend/tests/Feature/EmployeesDoctorsModuleTest.php`
- `backend/tests/Feature/ExampleTest.php`
- `backend/tests/Feature/InventoryPurchasesModuleTest.php`
- `backend/tests/Feature/PatientsModuleTest.php`
- `backend/tests/Feature/ReportsModuleTest.php`
- `backend/tests/Feature/VisitsModuleTest.php`
- `backend/tests/Unit/ExampleTest.php`

Platform/build files:

- `android/app/build.gradle.kts`
- `android/gradle.properties`
- `.github/` was checked and not found.

## Recommended Improvements

1. Add CI immediately with Flutter analyze/test/build, PHP test/Pint/PHPStan/audit, JS install/build, migration smoke tests, and coverage artifacts.
2. Fix frontend release build by resolving localization directory permissions and adding `flutter build web --release` to CI.
3. Add a JS lockfile and deterministic install path for backend Vite assets, or remove Vite from the backend production surface if unused.
4. Configure real Android release signing and document mobile release steps.
5. Implement the required sync APIs and a shared durable sync engine before treating offline mode as production-ready.
6. Add global frontend error capture and centralized production logging with request/trace correlation.
7. Add monitoring: metrics, traces, frontend crash reporting, queue/failed-job alerts, slow-query logs, uptime checks, and dashboards.
8. Replace unbounded backend `get()` list endpoints with pagination/cursors and query objects.
9. Move heavy reports/export generation to queued jobs with durable artifacts in S3/MinIO.
10. Add production config guards for `APP_DEBUG`, default admin credentials, missing secrets, insecure session settings, and missing storage/queue dependencies.
11. Enforce tenant/branch/doctor scoping in policies, services, and tests.
12. Add idempotency keys and concurrency tests for finance, inventory, sync, and clinical mutations.
13. Replace raw UUID/manual ID inputs in Flutter with searchable selectors and validated domain pickers.
14. Hide or complete placeholder controls before any production release.
15. Add audit coverage for all HR, payroll, commission, security, medical, and financial mutations.
16. Add backup/restore jobs, storage retention policy, restore tests, and operational runbook.
17. Add load/performance tests with realistic seeded clinic data and query-count assertions for high-volume endpoints.
18. Update README/foundation contract documents so they match the current implementation state.

Overall readiness: the project has useful MVP foundations and the current automated tests pass, but it is not production-ready against the enterprise requirements in `dental_codex_specs`. The largest blockers are missing CI, failing release builds, unimplemented sync, weak monitoring/logging, unbounded API queries, unsafe production defaults, and missing multi-branch/security/accounting hardening.
