# Batch 03 - Backend Foundation / Laravel Structure / API Contract / Routes / Middleware

Scope reviewed:
- `backend/app/`
- `backend/routes/`
- `backend/config/`
- `backend/tests/`
- `backend/bootstrap/`
- `backend/database/`
- Compared against backend/API requirements in `dental_codex_specs/PROJECT_MASTER_SPEC.md`, `dental_codex_specs/CODEX_PROMPTS.md`, and related module specs.

No tests were executed. This batch only reads files and writes this report.

## Review Matrix

| Area | Status | Implemented | Missing | Temporary/Placeholder | Problems | Suggestions |
| --- | --- | --- | --- | --- | --- | --- |
| Laravel backend foundation | Partial | Laravel 12 app exists with `app/Http/Controllers/Api`, Requests, Resources, Services, Policies, Support, migrations, seeders, tests, Docker files, and Sanctum dependency. | Repositories, Actions, Events, Listeners, Jobs, and Observers are empty or effectively unused. | `backend/FOUNDATION_CONTRACT.md` and README still describe foundation-only stage while many modules are implemented. | The project moved beyond foundation before all required architecture layers were completed. | Decide whether repositories/actions/events are required. If yes, introduce them consistently before more module growth. |
| API response contract | Pass with gaps | `App\Support\ApiResponse` provides `success`, `created`, `accepted`, `error`, `validation`, `notImplemented`, `paginated`, `trace_id`, and `server_time`. `Controller` exposes response helpers. | No formal API schema/OpenAPI contract. No standard error codes beyond message/status/errors. | `notImplemented()` is still used by sync/portal skeletons. | `ApiResponse::noContent()` returns JSON with HTTP 204 semantics, which is not ideal if used. Resources often expose internal IDs despite the foundation contract saying internal IDs remain server-private. | Keep envelope, add schema docs/tests for every status class, and stop exposing internal IDs in public API resources unless explicitly required. |
| Exception handling | Pass | `bootstrap/app.php` wires JSON exception rendering. `ApiExceptionRenderer` handles validation, auth, authorization, model not found, HTTP exceptions, and generic 500s. | No domain exception hierarchy, error code taxonomy, or correlation-id middleware that preserves a single request ID through logs. | None. | Trace IDs are generated per response from `X-Request-Id` or new UUID but are not clearly connected to logs. | Add request correlation middleware and domain exceptions for sync conflicts, business rule violations, and audit-sensitive failures. |
| Route organization | Problem | `routes/api.php` includes `auth.php`, `sync.php`, `portal.php`; many module routes are protected by `auth:sanctum` and permission middleware. | Module route files are missing for patients, appointments, visits, accounting, inventory, assets, HR, and reports. | `sync.php` and `portal.php` are skeleton route files. | `routes/api.php` is large and mixes all modules in one file. It contains about 231 route lines and many repeated middleware calls. | Split routes by module and group prefixes/middleware per module to reduce drift and review risk. |
| Route protection | Problem | Most module routes sit inside `auth:sanctum`; many operations also use permission middleware. Auth routes protect logout/refresh/me. | Sync routes are not authenticated or permission-protected. Portal API status route is unprotected. Health endpoint is public, which is acceptable. | Sync and portal controllers return 501 skeleton envelopes. | `/api/sync/push`, `/api/sync/pull`, `/api/sync/resolve-conflict`, and `/api/sync/status` are public because `routes/sync.php` is required before the authenticated group and has no middleware. | Put sync routes behind `auth:sanctum` plus `permission:sync.manage` or a precise sync permission model before implementing sync. |
| Middleware | Partial | Custom `EnsurePermission` middleware is registered as `permission` in `bootstrap/app.php`. It supports any matching permission from variadic middleware parameters. | No rate limiting, branch/doctor scope middleware, audit context middleware, request ID middleware, tenant/clinic isolation middleware, or sync/device middleware. | None. | Authorization is split between route middleware, occasional inline checks, and mostly unused policies. | Add middleware for API rate limiting, request IDs, clinic/branch scoping, and sync device validation. Consolidate authorization rules. |
| Validation | Partial | 39 FormRequest files exist with detailed rules for many module operations. Validation exceptions use the API envelope. | Several FormRequests rely on route middleware and return `authorize(): true`; others omit explicit `authorize()`. No shared request base class for common API authorization/validation behavior. | None. | Many API requests accept internal integer IDs (`patient_id`, `doctor_id`, `branch_id`, `role_id`) even where specs emphasize UUID public identifiers. | Use UUIDs for public relationships where possible, then resolve to internal IDs in services. Add a common API FormRequest base if policy/request auth is expected. |
| Service layer | Partial | 11 service files exist for auth, audit, patients, appointments, visits, dental chart, accounting, inventory, assets, roles, and users. Business operations often use transactions and audit logging. | No service interfaces/contracts. Some controllers still do significant query/report logic directly. | AuditLogService is functional but still close to a skeleton around event dispatching. | Resources and controllers contain business/data aggregation logic, such as patient timeline and financial calculations. | Move complex query/read-model logic into services/query classes; keep resources as serialization only. |
| Repository structure | Missing | `backend/app/Repositories` directory exists. | No repository files/interfaces were found. | Empty directory. | Master spec expects repositories, and Definition of Done lists Repository for each module, but controllers/services use Eloquent directly. | Either remove repository requirement from architecture or add repository/query abstractions consistently for aggregate modules. |
| Policies | Partial | 10 policy files exist, mostly mapping abilities to `PermissionKey` checks. | Policies are not clearly registered or consistently used by controllers/routes. Several policies do not extend `BasePolicy`. Many module types have no policy. | None. | Route middleware is the real authorization layer; policies currently look decorative for many flows. | Use policies through `$this->authorize()`/`can` middleware or remove unused policies to avoid two drifting authorization systems. |
| Resources | Partial | 30 API resources exist and are widely used in controllers. Permission-aware fields exist in `PatientResource`. | No consistent rule for hiding internal IDs. Some resources compute data by running queries. | None. | Resources expose `id` and many `*_id` fields broadly, conflicting with the foundation contract that internal IDs remain server-private. `PatientResource` performs per-resource queries for balance/visits/appointments, risking N+1 behavior. | Public resources should prefer UUIDs and precomputed/loaded aggregates. Reserve internal IDs for admin-only endpoints if truly needed. |
| UUID usage | Partial | Many models use `HasUuids`, define `uniqueIds()`, and many route-bound models use `getRouteKeyName(): 'uuid'`. Migrations include UUID columns. | Not all public API resources/routes consistently use UUID. `User` and `Role` have UUIDs but route binding still uses numeric IDs by default. | None. | `RoleResource` and `UserResource` expose `id`; `RoleController` and `UserController` API resources route by internal ID unless model binding is changed. | Set UUID route keys for public resources or explicitly document internal admin-only ID usage. |
| Soft delete usage | Partial | Patients, appointments, dental chart items, visits, invoices, payments, inventory items, suppliers, purchases, assets, doctors, employees, expenses, and similar sensitive records use `SoftDeletes`. | `User` migration adds `deleted_at`, but `User` model does not use `SoftDeletes`. Roles appear hard-deleted. | None. | User deletion in `UserService` calls `$user->delete()`, which is a hard delete because the model lacks `SoftDeletes`. This conflicts with the spec rule not to permanently delete sensitive records. | Add `SoftDeletes` to `User`, review role deletion policy, and audit all sensitive models for soft-delete behavior. |
| Pagination standards | Problem | `ApiResponse::paginated()` exists and is used for patients, users, and roles. Pagination metadata is well-shaped under `meta.pagination`. | Most list endpoints use `->get()` and return unpaginated collections. No common pagination/query filter base. | None. | Invoices, appointments, visits, inventory, suppliers, purchases, reports, assets, HR, and many lookup endpoints return unbounded lists. This will not scale for ERP data. | Standardize list endpoints on paginated responses unless intentionally bounded reference data. Add per-page caps and tests. |
| Database/config foundation | Partial | Migrations, seeders, factories, module config files, SQLite/MySQL/Postgres config, Redis config, Sanctum migration, audit config, Docker files exist. | Default DB is SQLite despite spec preferring PostgreSQL. No visible sync log/conflict/portal token migrations. No production secret guard in seeder. | SQLite local dev database exists. | Seeder defaults admin email/password to `admin@example.com` / `password` if env vars are absent. Production seeding with defaults would be unsafe. | Make production seeding fail unless admin credentials are explicitly provided. Align default deployment config with PostgreSQL. Add sync/portal tables before enabling those modules. |
| Tests | Partial | Feature tests exist for API foundation, auth, patients, dental chart, appointments, visits, accounting, inventory/purchases, assets, HR, and reports. Permission tests are present for many modules. | No broad API envelope test across all routes. No dedicated tests for unauthenticated sync access, pagination consistency, internal ID leakage, route model UUID binding, or exception rendering for 401/403/404/422/500. | Laravel example feature/unit tests remain. | Test coverage is feature-heavy but inconsistent on foundation invariants. Example tests add noise. | Add foundation contract tests that enforce auth, envelope, pagination, UUID-only public IDs, and exception behavior globally. Remove example tests. |

## Security Concerns

1. Sync endpoints are public. `routes/sync.php` defines push/pull/resolve/status without `auth:sanctum` or permission middleware. These endpoints are currently skeletons, but leaving this shape in place is risky before sync implementation.
2. Internal numeric IDs are exposed through many API resources (`id`, `patient_id`, `doctor_id`, `branch_id`, etc.). This conflicts with the API foundation contract and makes authorization/scope mistakes easier to exploit.
3. Default admin seed credentials fall back to `admin@example.com` and `password` when environment variables are absent.
4. `User` has a `deleted_at` column but no `SoftDeletes` trait, so user deletion is permanent.
5. No rate limiting or login throttling was found in the reviewed route/middleware setup.
6. Branch/clinic/doctor scope enforcement is not centralized, so multi-branch data isolation is not yet structurally guaranteed.

## Architectural Concerns

- `routes/api.php` has grown into a module registry and detailed route implementation file. This makes permission drift likely.
- Repositories are required by the spec but absent in implementation.
- Policies exist but routes mainly use permission middleware; authorization responsibilities are split and may drift.
- Controllers still own many read queries and report/query aggregation.
- Resources sometimes perform database queries, which can create hidden N+1 issues and mix serialization with business logic.
- Sync architecture is represented only by skeleton endpoints and scattered `sync_version` fields; the required sync tables and conflict workflow are not present at backend foundation level.

## Missing Backend Layers

- Repository interfaces/implementations
- Module route files beyond `auth.php`, `sync.php`, and `portal.php`
- Request ID/correlation middleware
- Rate limit middleware/policies
- Branch/clinic/doctor access middleware
- Sync service, sync queue, conflict resolver, sync logs, sync conflicts
- Portal token/access-log foundation
- Event/listener/observer implementations for audit and notifications
- OpenAPI/API schema contract

## API Consistency Review

- The top-level response envelope is consistent where `ApiResponse` is used.
- Validation, auth, authorization, not-found, HTTP, and generic exceptions are normalized for API requests.
- Pagination is inconsistent: patients/users/roles use the standard paginator envelope, but many list endpoints return full collections.
- Public identifier consistency is weak: UUIDs exist, but resources and some route bindings still expose/use numeric IDs.
- Error bodies use `errors` flexibly; sync conflicts use structured `errors.type = sync_conflict`, but this is not documented as a standard error taxonomy.
- Some endpoints use module-specific metadata under `meta`, but no shared conventions exist for filters/options/statuses metadata.

## Route Structure Quality

- Good: `auth.php`, `sync.php`, and `portal.php` are separate route files and are included from `api.php`.
- Good: Most module routes are inside an `auth:sanctum` group and have explicit permission middleware.
- Weak: Almost all module routes are still inline in `api.php`, making the file large and repetitive.
- Weak: Sync and portal skeleton routes are not inside auth/permission groups.
- Weak: Permission middleware is attached route by route rather than grouped by module/resource capability, increasing copy-paste mistakes.
- Bug candidate: supplier update uses `PermissionKey::SUPPLIERS_CREATE` instead of a supplier update/manage permission.

## Test Coverage Review

- Existing tests cover many module flows, permissions, audit logs, and some sync-conflict behaviors.
- `ApiFoundationTest` covers health envelope and skeleton sync 501 response.
- `AuthModuleTest` covers login/profile/logout, inactive users, users-manage permission, and role/user management.
- Missing foundation tests: unauthenticated sync denial, all protected routes requiring auth, all sensitive routes requiring permission, route model binding by UUID, no internal IDs in public resources, pagination standard on list endpoints, and exception rendering for 401/403/404/422/500.
- Default Laravel example tests still exist and should be removed or replaced.

## Files Inspected

Specs:
- `dental_codex_specs/PROJECT_MASTER_SPEC.md`
- `dental_codex_specs/CODEX_PROMPTS.md`
- Focused backend/API references across module specs in `dental_codex_specs`

Backend foundation:
- `backend/composer.json`
- `backend/FOUNDATION_CONTRACT.md`
- `backend/README.md`
- `backend/bootstrap/app.php`
- `backend/bootstrap/providers.php`
- `backend/app/Providers/AppServiceProvider.php`
- `backend/app/Support/ApiResponse.php`
- `backend/app/Support/ApiExceptionRenderer.php`
- `backend/app/Support/Permissions/PermissionKey.php`
- `backend/app/Support/Sync/SyncOperation.php`
- `backend/app/Support/Audit/AuditEvent.php`
- `backend/app/Http/Middleware/EnsurePermission.php`
- `backend/app/Http/Controllers/Controller.php`
- `backend/app/Http/Controllers/Api/ApiController.php`
- `backend/app/Http/Controllers/Api/FoundationController.php`
- `backend/app/Http/Controllers/Api/AuthController.php`
- `backend/app/Http/Controllers/Api/AuthSkeletonController.php`
- `backend/app/Http/Controllers/Api/SyncSkeletonController.php`
- `backend/app/Http/Controllers/Api/PortalSkeletonController.php`
- Representative module controllers: `PatientController`, `InvoiceController`, `InventoryItemController`, plus route/controller scans across `backend/app/Http/Controllers/Api`

Routes:
- `backend/routes/api.php`
- `backend/routes/auth.php`
- `backend/routes/sync.php`
- `backend/routes/portal.php`
- `backend/routes/web.php`
- `backend/routes/console.php`

Config:
- `backend/config/app.php`
- `backend/config/auth.php`
- `backend/config/database.php`
- `backend/config/audit.php`
- Module config files under `backend/config`

Requests/resources/policies/services/models:
- Request files under `backend/app/Http/Requests`
- Resource files under `backend/app/Http/Resources`
- Policy files under `backend/app/Policies`
- Service files under `backend/app/Services`
- Model files under `backend/app/Models`
- `backend/app/Repositories` checked and found empty
- `backend/app/Actions`, `backend/app/Events`, `backend/app/Jobs`, `backend/app/Listeners`, `backend/app/Observers` checked and found empty

Database/tests:
- Migrations under `backend/database/migrations`
- `backend/database/seeders/DatabaseSeeder.php`
- `backend/database/factories/UserFactory.php`
- Feature/unit tests under `backend/tests`

## Recommended Improvements

1. Protect sync routes immediately with `auth:sanctum` and the appropriate sync permission.
2. Split `routes/api.php` into module route files and group route middleware by module.
3. Enforce UUID-only public identifiers in route model binding and API resources, or explicitly document exceptions.
4. Add `SoftDeletes` to `User` or remove user deletion until a safe deactivate/delete policy exists.
5. Replace default admin password fallback with a production-safe seeding guard.
6. Standardize pagination for list endpoints and add contract tests for pagination metadata.
7. Either implement repositories/query layers or revise the architecture spec to remove that requirement.
8. Consolidate authorization: use policies consistently or route permission middleware consistently, but avoid parallel systems that drift.
9. Move heavy query/read-model logic out of resources and controllers into services/query objects.
10. Add foundation-level tests for auth protection, permission protection, API envelope errors, UUID binding, ID leakage, and route pagination.

