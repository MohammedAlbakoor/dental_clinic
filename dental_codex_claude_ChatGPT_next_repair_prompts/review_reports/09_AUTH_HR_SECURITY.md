# Batch 09 - Auth, HR, and Security Review

Scope reviewed:
- Authentication, permissions, roles, users, route protection, session handling, middleware, policies, employees, doctors, payroll, commissions, asset access, and security posture.
- Flutter auth, permission-aware navigation, route guards, secure storage, HR pages, and asset pages.
- Laravel auth routes/controllers/services, permission middleware, role/user services, policies, HR controllers/models/requests, asset access/controllers/services, audit logging, migrations, seeders, and related tests.
- Compared against `dental_codex_specs/AUTH_MODULE.md`, `dental_codex_specs/EMPLOYEES_DOCTORS_MODULE.md`, `dental_codex_specs/ASSETS_MODULE.md`, and security/permission rules in `dental_codex_specs/PROJECT_MASTER_SPEC.md`.

No application code was modified. No tests were executed; existing tests were inspected.

## Review Matrix

| Area | Status | Implemented | Missing | Temporary/Placeholder | Problems | Suggestions |
| --- | --- | --- | --- | --- | --- | --- |
| Authentication backend | Partial | Laravel Sanctum is installed and used for `/api/auth/login`, `/logout`, `/refresh`, and `/me`. Login accepts email or phone, hashes/checks passwords with Laravel Hash, blocks non-active users at login, updates last login metadata, returns bearer token, user, and permissions, and logs login/logout/failed/blocked/refresh events. | No login rate limiting or lockout, no MFA, no password reset API, no email verification workflow, no token device/session listing, no revoke-all-sessions endpoint, and no active-status check after token issuance. | `AuthSkeletonController` still exists unused. | A user blocked after login can likely keep using an existing Sanctum token until expiry because middleware checks permissions but not current account status. Refresh is protected by the existing access token and has no frontend scheduler/interceptor. | Add throttle/lockout to login, status-check middleware for all authenticated API requests, password reset flow, device/session management, token revocation controls, and tests for blocked-after-login behavior. |
| Authentication frontend | Partial | Login page, forgot-password placeholder, current user menu, logout, encrypted local session persistence through `flutter_secure_storage`, offline session restoration, loading/error states, and auth providers exist. | No automatic token refresh, no actual forgot-password flow, no profile edit page, no forced logout on server-side role/status changes, and no explicit offline action restrictions beyond provider-level API gating. | Forgot-password screen explicitly says recovery will be connected later. Offline mode is restored before server validation. | Offline sessions keep cached permissions until the app can call `/auth/me`; stale permissions can temporarily expose UI actions. The stored refresh token methods exist but no refresh token is issued or used. | Add refresh scheduling/interceptor handling, password recovery, current-profile management, server invalidation handling, and offline restrictions for actions needing server authorization. |
| Users management | Partial | Users API exists behind `auth:sanctum` and `users.manage`. Users can be listed, created, updated, and deleted; passwords are cast as hashed; resources hide passwords/tokens; UI supports CRUD with status and role assignment. Audit logs record user create/update/delete. | No branch assignment UI/API, no doctor access assignment UI/API, no self role-demotion protection, no prevention of disabling/deleting the last admin, no password policy beyond min length, and no forced token revocation on status/role/password changes. | None. | `users.deleted` calls `delete()` but `User` lacks the `SoftDeletes` trait despite the migration adding `deleted_at`, so user deletion is hard-delete behavior. Existing personal access token rows are not explicitly revoked on user deletion/password/status changes. | Add `SoftDeletes` to `User`, revoke tokens on sensitive account changes, protect last-admin/self-lockout cases, add branch/doctor access management, and enforce stronger password policy. |
| Roles and permissions | Partial | `roles`, `permissions`, and `role_permission` tables exist. Permission keys are centralized in backend and Flutter. Seeder creates all permission keys and an Admin role. Roles API supports create/update/delete with permission sync and audit logs. UI includes roles management and permission matrix. | No separate permissions for user create/update/delete, role create/update/delete, permission assignment, audit-log viewing, security settings, branch access management, doctor access management, leave approval, attendance management, payroll approval/pay, commission payout, or asset reports/export. | Permission matrix is read-only for assignments; actual changes happen in the role dialog. | `users.manage` is too broad for all user, role, and permission administration. System roles cannot be deleted, but they can still be edited by the API/UI. `RoleService::syncPermissions` silently ignores unknown keys after validation, which is fine for API requests but not a complete integrity strategy. | Split auth administration permissions by workflow, lock or tightly control system-role edits, add audit-log access permissions, and add tests for role mutation edge cases. |
| Backend route protection | Partial | Most business API routes are grouped under `auth:sanctum` and use permission middleware. HR and assets routes have view/create/update/delete/manage permissions. Auth management routes require `users.manage`. | `/api/sync/*` skeleton routes are public. `/api/portal/status` is public. `/api/health` is intentionally public. No route-level branch/doctor scoping exists. No status-check middleware for authenticated users. | Sync and portal endpoints return skeleton/not-implemented responses. | Public sync endpoints are low-impact while skeletal, but they violate the stated rule that protected/sensitive routes require authentication and will become high risk if implementation is added under the same route group. | Put sync routes behind `auth:sanctum` and `sync.manage` where appropriate, document intentionally public portal/status routes, and add a global active-user middleware to the API group. |
| Frontend route protection | Problem | Global GoRouter redirects unauthenticated users to login. Auth management routes redirect to access denied without `users.manage`. Sidebar hides destinations when a destination permission is defined. Some pages and providers check permissions before loading data. | Most module routes are not guarded in GoRouter. Direct URLs for doctors, employees, attendance, payroll, commissions, assets, asset details, finance details, and several other feature routes can be opened by authenticated users even if sidebar hides them. | Unauthorized pages often render empty tables/null states because providers return empty data instead of access denied. | UI-level security is inconsistent. Example: direct navigation to HR pages can show page chrome and action links even when the data provider suppresses API calls. Employees page shows Attendance/Payroll navigation buttons without checking the target permissions. | Add per-route permission metadata in `app_router.dart`, return `AccessDeniedPage` for unauthorized module routes, and keep provider checks as a defense-in-depth fallback. |
| Permission middleware | Partial | Custom `EnsurePermission` validates any listed permission against `User::hasPermission()`. It throws 401 for unauthenticated and 403 for missing permission. Permission alias is registered in `bootstrap/app.php`. | No support for requiring all permissions, branch-scoped permissions, resource-owner checks, or active-user/status checks. | None. | The middleware implements "any permission" semantics only. That is acceptable for simple route gates, but insufficient for scoped ERP access. | Extend middleware or add dedicated guards for active status, branch scope, doctor scope, and all-of permission requirements. |
| Policies | Partial | Policies exist for patients, appointments, visits, dental chart, finance objects, users, and roles. | No `DoctorPolicy`, `EmployeePolicy`, `PayrollPolicy`, `CommissionPolicy`, `AssetPolicy`, `AuditLogPolicy`, branch access policies, or doctor access policies. Existing routes mainly rely on middleware rather than policies. | None. | The master spec asks for policies as part of scalable Laravel authorization; HR/assets currently lack policy-level resource authorization. | Add policies for HR/assets/security resources and use them for resource-specific checks, especially branch/doctor scoped access and sensitive HR salary/payroll views. |
| Branch and doctor access | Problem | `user_branch` and `user_doctor_access` migrations exist. Many domain records carry `branch_id` and/or `doctor_id`. | No Eloquent relationships on `User`, no services/controllers/UI for assigning branch or doctor access, no query scoping by authenticated user's allowed branches/doctors, and no middleware/policies enforcing these tables. | Tables are structural placeholders. | A user with broad module permission can access all branches/doctors because branch/doctor ACL tables are not used. This is a major multi-branch/multi-doctor privacy and operations gap. | Implement branch/doctor access assignment, add scoped query builders/policies, filter list/detail/report APIs by allowed scope, and test cross-branch/cross-doctor denial. |
| Doctors module | Partial | Backend doctors table/model/resource/controller/request/routes exist. APIs support list, show, create, update with `doctors.view/create/update`. Flutter has doctors list, doctor profile, add-doctor dialog, commission navigation, and provider-level permission checks. | No delete endpoint, no doctor schedule CRUD, no working-hours UI/API, no doctor user-linking UI, no doctor-specific access enforcement, no update dialog in Flutter, and no audit logs for doctor create/update. | Doctor profile is read-only. Commission flow is basic. | Doctor changes are not audited despite HR sensitivity. Doctor schedules from the spec are represented by a table only. | Add doctor service/audit layer, delete/deactivate flow, schedule/working-hours management, user linkage, scoped access enforcement, and edit UI. |
| Employees module | Partial | Backend employees table/model/resource/controller/request/routes exist. APIs support list, show, create, update with `employees.view/create/update`. Flutter has employees list, employee profile, add-employee dialog, salary display, attendance/payroll navigation, and provider-level permission checks. | No delete/terminate endpoint, no employee edit UI, no leave APIs/UI, no branch validation against a branches table, no employee user-linking UI, no salary field protection separate from general employee view, and no audit logs for employee create/update. | Employee profile is mostly read-only except quick attendance recording. | Salary is returned under `employees.view`; there is no separate payroll/salary permission. Employee create/update are controller-level CRUD without service/audit controls. | Split employee salary/payroll visibility from basic employee profile, add leaves and termination workflows, validate branch IDs, audit HR changes, and add edit/terminate UI. |
| Attendance and leaves | Partial | Attendance table, model, resource, request, list/create endpoints, and Flutter attendance list exist. Employee profile can create a same-day present attendance row. | No leave endpoints/UI, no attendance update/delete/approval, no check-in/check-out workflow, no duplicate attendance prevention, no branch/manager approval, no overtime/late calculation, and no audit logs. | Employee profile "Record attendance" creates a minimal present row using current date. | `employees.update` controls attendance creation, which is coarse. Users with employee update rights can write attendance for any employee. | Add dedicated `attendance.view/manage` and `leaves.view/manage/approve` permissions, duplicate constraints, approval workflow, audit logs, and scoped employee access. |
| Payroll | Partial | Payroll and payroll items tables/models/resources/controller/request/routes exist. Payroll creation calculates gross, advances, deductions, and net from employee salaries. Flutter lists payrolls and can create a current-month payroll if `payroll.manage` is present. | No approval/pay workflow, no salary receipts, no payroll export/print, no accounting posting, no bank/cashbox payment integration, no per-item edit flow, no employee subset UI, and no audit logs. | Create payroll button auto-generates the current month with default items and minimal controls. | Payroll can expose all employee compensation to any `payroll.view` user without branch/scope restrictions. Duplicate month is database-constrained but not handled as a user-friendly workflow. | Add draft-review-approve-pay lifecycle, payroll item editing, salary receipts, accounting/payment integration, audit logs, and branch-scoped payroll visibility. |
| Commissions | Partial | Commission tables, model/resource-like controller output, commission list, doctor performance endpoint, and Flutter commissions page exist. Permissions include `commissions.view/manage`. | No commission rule CRUD API/UI, no commission payout/approval, no automatic commission generation from invoices/payments using doctor rules, no status transitions, and no manage route using `commissions.manage`. | Commission records are manually seeded/created in tests; UI is read-only. | `commissions.manage` exists but is not used by routes. Finance also has a separate global-rate commission report, so commission calculations are not unified. | Make doctor commission records the source of truth, implement rule management and payout lifecycle, use `commissions.manage`, and reconcile with finance reports. |
| Asset access | Partial | Asset tables/models/resources/controller/service/routes exist. Asset APIs enforce `assets.view/create/update/delete` and `assets.maintenance.manage`. Asset service audits create/update/delete/maintenance. Flutter lists assets, dashboard KPIs, details, edit/delete/maintenance actions gated by permissions, and provider-level view checks. | No branch-scoped asset access, no asset category management UI/API, no maintenance update/complete workflow, no status history table, no report/export permissions beyond `assets.view`, and no access denied page for unauthorized direct routes. | Supplier/category inputs in dialogs use raw UUID/code-style fields. | `assets.view` grants maintenance cost/depreciation reports; no separate permission for sensitive asset valuation/reports. Branch ID is accepted as an integer without validating user branch access. | Add `assets.reports.view`, branch-scoped asset queries, category management, maintenance completion/status history, better selectors, and route-level frontend guards. |
| Audit logging | Partial | Audit table/service exist. Auth, users, roles, patients, appointments, visits, dental chart, accounting, inventory, and assets have some audit records. | No audit API/UI, no audit-log permission, no HR doctor/employee/attendance/payroll/commission audit events, no token/session audit beyond login/logout/refresh, and no audit filtering/export. | None. | HR changes can affect salaries, attendance, payroll, and commissions without audit records. Audit writes report exceptions but do not fail the business transaction if logging fails. | Add audit events for all HR/security-sensitive mutations, expose a protected audit log viewer, and consider transactional audit requirements for critical operations. |
| Security configuration | Problem | API exception renderer returns generic JSON for unexpected errors. Passwords are hidden in resources. Laravel config defaults debug false unless env overrides. | No documented production hardening, no CORS/Sanctum config file, no secure session cookie enforcement, no session encryption in current env, no login throttling, no default admin password guard, and no secret hygiene checks. | Local `.env` has development settings, debug enabled, and seed defaults are usable if not overridden. | Default admin credentials in `DatabaseSeeder` are dangerous if deployed without env overrides. `APP_DEBUG=true` and session encryption disabled are acceptable locally but unsafe in production. | Add deployment checks that fail production with default admin password/debug enabled, configure CORS/Sanctum explicitly, enable secure cookies/session encryption as applicable, and document production secret rotation. |
| Session handling | Partial | Sanctum personal access tokens have `expires_at`; remember-me changes token lifetime from 1 to 30 days. Logout deletes the current token. Refresh deletes the current token and issues a new one. Flutter persists access token/session/current user in secure storage and clears on logout/expiry. | No refresh token, no automatic refresh use, no idle timeout in Flutter, no revoke other sessions, no token list, no status/role revalidation while token remains valid, no server-side offline session rules, and no token cleanup task. | Secure storage has refresh token methods that are unused. | Offline mode is convenient but can preserve stale permissions. Existing tokens are not explicitly revoked when users are blocked, roles changed, passwords changed, or users are deleted. | Add session management endpoints, automatic refresh before expiry, token revocation on security events, token pruning, and periodic `/auth/me` revalidation. |
| Tests | Partial | Backend feature tests cover login/profile/logout, inactive-login denial, users.manage route protection, role/user creation, HR write permission denial, asset write permission denial, and asset sync conflict. | No frontend auth/route permission tests, no unauthenticated coverage for every sensitive route, no blocked-after-token test, no branch/doctor scope tests, no role/system-role edge tests, no payroll/attendance audit tests, and no token revocation tests. | None. | Tests validate the current MVP but do not cover the highest-risk authorization and session lifecycle cases. | Add authorization matrix tests across routes, frontend router tests, security lifecycle tests, and branch/doctor data-leak tests. |
| Enterprise readiness | Problem | Core RBAC, Sanctum auth, permission-aware UI primitives, HR/asset schemas, and several guarded APIs exist. | Missing scoped authorization, full HR workflows, complete session controls, security hardening, complete policy coverage, audit UI, and production-grade operational controls. | Several modules are MVP-level or read-only. | Current implementation is not ready for multi-branch or role-segregated production use without branch/doctor scoping and stricter session/security controls. | Prioritize scoped access, active-user middleware, frontend route guards, HR audit/workflows, and session hardening before expanding feature depth. |

## Security Concerns

- Existing Sanctum tokens are not invalidated or denied when a user is later blocked, deactivated, role-changed, password-changed, or deleted.
- Login has no visible rate limiting, lockout, IP/device throttling, or brute-force protection beyond normal credential validation.
- `users.manage` grants broad control over users, roles, and permissions, including role edits that can change system-wide access.
- Branch and doctor ACL tables exist but are not enforced, so module permissions are global rather than scoped.
- Public `/api/sync/*` skeleton routes should be moved behind authentication before any real sync implementation lands.
- Local development defaults include debug mode and default admin credential behavior; production deployment needs hard guards against those settings.
- HR salary, payroll, and commission data are not separated into finer-grained view permissions.
- Doctor/employee/payroll/attendance/commission mutations are not audited.

## Missing Protections

- Active-account middleware for every authenticated API request.
- Token revocation on user status, password, role, permission, and deletion changes.
- Branch and doctor scope checks in queries, policies, reports, and route model access.
- Frontend route-level permission redirects for all protected modules and detail pages.
- Login throttling/lockout and session/device management.
- Last-admin/self-lockout protection.
- Dedicated permissions for attendance management, leave approval, salary visibility, payroll approval/payment, commission payout, audit-log viewing, role mutation, and asset reports.
- Production checks for default admin password, debug mode, insecure session settings, and missing secret configuration.

## Permission Granularity Review

Implemented:
- Core keys for patients, appointments, visits, dental chart, finance, inventory, assets, doctors, employees, payroll, commissions, reports, settings, users, and sync exist in backend and Flutter.
- HR and asset routes use separate view/create/update/delete/manage keys.
- Frontend buttons for create/edit/delete/maintenance are partly permission-gated.

Gaps:
- `users.manage` is too coarse for all user, role, and permission actions.
- `employees.view` exposes salary data; salary/payroll visibility should be separate.
- `employees.update` doubles as attendance creation permission.
- `commissions.manage` is defined but unused by routes.
- Asset reports, valuation, depreciation, and maintenance costs use `assets.view`.
- No permissions exist for branch/doctor access administration or audit log access.
- Frontend route protection is incomplete even when permission keys exist.

Assessment:
- Permission vocabulary is a good foundation, but authorization is still role-global and module-level. It is not yet granular enough for a dental ERP with HR, payroll, salary, branch, and doctor privacy requirements.

## Session Handling Review

Implemented:
- Backend issues expiring Sanctum personal access tokens.
- Remember-me extends token lifetime to 30 days; non-remember sessions last 1 day.
- Logout deletes the current access token.
- Refresh rotates the current token when called with a still-valid token.
- Flutter stores token/session/current user in secure storage and restores a valid cached session offline.

Concerns:
- Refresh is not called anywhere in Flutter.
- There is no refresh token or background refresh strategy.
- Tokens are not revoked on sensitive user or role changes.
- Blocked/inactive status is checked only at login.
- Offline restored permissions can be stale until `/auth/me` succeeds.
- No visible idle timeout, device/session list, revoke-all, or token pruning flow.

## HR Workflow Readiness

Ready as MVP foundation:
- Doctors and employees can be created/listed/viewed.
- Attendance can be recorded in a minimal form.
- Payroll can be generated for a month with basic totals.
- Commissions can be listed and summarized when records exist.
- Backend permissions protect primary HR write routes.

Not ready for production HR:
- No leave workflow despite tables.
- No approval flows for attendance, leaves, payroll, or commissions.
- No employee termination/delete workflow.
- No salary receipts or payroll payment posting.
- No doctor schedules/working-hours management UI/API.
- No audit logs for HR mutations.
- No branch-scoped HR visibility.
- No salary/compensation-specific permission split.

## Files Inspected

Specs:
- `dental_codex_specs/AUTH_MODULE.md`
- `dental_codex_specs/EMPLOYEES_DOCTORS_MODULE.md`
- `dental_codex_specs/ASSETS_MODULE.md`
- `dental_codex_specs/PROJECT_MASTER_SPEC.md`

Backend auth, security, permissions:
- `backend/routes/api.php`
- `backend/routes/auth.php`
- `backend/routes/sync.php`
- `backend/routes/portal.php`
- `backend/bootstrap/app.php`
- `backend/config/auth.php`
- `backend/config/session.php`
- `backend/config/app.php`
- `backend/app/Http/Controllers/Api/AuthController.php`
- `backend/app/Http/Controllers/Api/AuthSkeletonController.php`
- `backend/app/Http/Controllers/Api/UserController.php`
- `backend/app/Http/Controllers/Api/RoleController.php`
- `backend/app/Http/Controllers/Api/PermissionController.php`
- `backend/app/Http/Middleware/EnsurePermission.php`
- `backend/app/Http/Requests/Auth/LoginRequest.php`
- `backend/app/Http/Requests/Users/StoreUserRequest.php`
- `backend/app/Http/Requests/Users/UpdateUserRequest.php`
- `backend/app/Http/Requests/Roles/StoreRoleRequest.php`
- `backend/app/Http/Requests/Roles/UpdateRoleRequest.php`
- `backend/app/Http/Resources/UserResource.php`
- `backend/app/Http/Resources/RoleResource.php`
- `backend/app/Http/Resources/PermissionResource.php`
- `backend/app/Models/User.php`
- `backend/app/Models/Role.php`
- `backend/app/Models/Permission.php`
- `backend/app/Models/AuditLog.php`
- `backend/app/Enums/UserStatus.php`
- `backend/app/Services/Auth/AuthService.php`
- `backend/app/Services/Users/UserService.php`
- `backend/app/Services/Roles/RoleService.php`
- `backend/app/Services/AuditLogService.php`
- `backend/app/Support/Audit/AuditEvent.php`
- `backend/app/Support/Permissions/PermissionKey.php`
- `backend/app/Support/ApiExceptionRenderer.php`
- `backend/app/Support/ApiResponse.php`
- `backend/app/Policies/BasePolicy.php`
- `backend/app/Policies/UserPolicy.php`
- `backend/app/Policies/RolePolicy.php`
- `backend/database/migrations/2026_05_14_000000_create_roles_table.php`
- `backend/database/migrations/2026_05_14_000001_create_permissions_table.php`
- `backend/database/migrations/2026_05_14_000002_create_role_permission_table.php`
- `backend/database/migrations/2026_05_14_000003_add_auth_fields_to_users_table.php`
- `backend/database/migrations/2026_05_14_000004_create_user_branch_table.php`
- `backend/database/migrations/2026_05_14_000005_create_user_doctor_access_table.php`
- `backend/database/migrations/2026_05_14_000006_create_audit_logs_table.php`
- `backend/database/migrations/2026_05_14_000007_create_personal_access_tokens_table.php`
- `backend/database/seeders/DatabaseSeeder.php`
- `backend/database/factories/UserFactory.php`
- `backend/composer.json`

Backend HR and assets:
- `backend/config/hr.php`
- `backend/config/assets.php`
- `backend/app/Http/Controllers/Api/DoctorController.php`
- `backend/app/Http/Controllers/Api/EmployeeController.php`
- `backend/app/Http/Controllers/Api/AttendanceController.php`
- `backend/app/Http/Controllers/Api/PayrollController.php`
- `backend/app/Http/Controllers/Api/CommissionController.php`
- `backend/app/Http/Controllers/Api/AssetController.php`
- `backend/app/Http/Controllers/Api/AssetReportController.php`
- `backend/app/Http/Requests/Hr/StoreDoctorRequest.php`
- `backend/app/Http/Requests/Hr/StoreEmployeeRequest.php`
- `backend/app/Http/Requests/Hr/StoreAttendanceRequest.php`
- `backend/app/Http/Requests/Hr/StorePayrollRequest.php`
- `backend/app/Http/Requests/Assets/StoreAssetRequest.php`
- `backend/app/Http/Requests/Assets/UpdateAssetRequest.php`
- `backend/app/Http/Requests/Assets/StoreAssetMaintenanceRequest.php`
- `backend/app/Http/Resources/DoctorResource.php`
- `backend/app/Http/Resources/EmployeeResource.php`
- `backend/app/Http/Resources/EmployeeAttendanceResource.php`
- `backend/app/Http/Resources/PayrollResource.php`
- `backend/app/Http/Resources/AssetResource.php`
- `backend/app/Http/Resources/AssetMaintenanceResource.php`
- `backend/app/Models/Doctor.php`
- `backend/app/Models/DoctorWorkingHour.php`
- `backend/app/Models/DoctorCommissionRule.php`
- `backend/app/Models/DoctorCommission.php`
- `backend/app/Models/Employee.php`
- `backend/app/Models/EmployeeAttendance.php`
- `backend/app/Models/EmployeeLeave.php`
- `backend/app/Models/Payroll.php`
- `backend/app/Models/PayrollItem.php`
- `backend/app/Models/Asset.php`
- `backend/app/Models/AssetCategory.php`
- `backend/app/Models/AssetMaintenance.php`
- `backend/app/Models/AssetDepreciation.php`
- `backend/app/Services/Assets/AssetService.php`
- `backend/database/migrations/2026_05_14_061000_create_assets_tables.php`
- `backend/database/migrations/2026_05_14_062000_create_hr_tables.php`

Flutter auth, routing, permissions:
- `lib/core/api/api_client.dart`
- `lib/core/api/endpoints.dart`
- `lib/core/auth/auth_session.dart`
- `lib/core/auth/auth_guard.dart`
- `lib/core/auth/permission_guard.dart`
- `lib/core/config/app_config.dart`
- `lib/core/config/environment.dart`
- `lib/core/permissions/permission_keys.dart`
- `lib/core/permissions/permission_service.dart`
- `lib/core/routing/app_router.dart`
- `lib/core/routing/app_navigation.dart`
- `lib/core/routing/route_names.dart`
- `lib/core/security/secure_storage_service.dart`
- `lib/shared/widgets/app_sidebar.dart`
- `lib/shared/widgets/app_topbar.dart`
- `lib/shared/widgets/permission_gate.dart`
- `lib/features/auth/data/models/auth_user.dart`
- `lib/features/auth/data/models/role_model.dart`
- `lib/features/auth/data/models/permission_model.dart`
- `lib/features/auth/data/repositories/auth_repository.dart`
- `lib/features/auth/presentation/controllers/auth_controller.dart`
- `lib/features/auth/presentation/pages/login_page.dart`
- `lib/features/auth/presentation/pages/forgot_password_page.dart`
- `lib/features/auth/presentation/pages/access_denied_page.dart`
- `lib/features/auth/presentation/pages/users_management_page.dart`
- `lib/features/auth/presentation/pages/roles_management_page.dart`
- `lib/features/auth/presentation/pages/permissions_matrix_page.dart`

Flutter HR and assets:
- `lib/features/hr/data/datasources/hr_remote_data_source.dart`
- `lib/features/hr/data/models/hr_models.dart`
- `lib/features/hr/presentation/providers/hr_providers.dart`
- `lib/features/hr/presentation/pages/doctors_list_page.dart`
- `lib/features/hr/presentation/pages/doctor_profile_page.dart`
- `lib/features/hr/presentation/pages/employees_list_page.dart`
- `lib/features/hr/presentation/pages/employee_profile_page.dart`
- `lib/features/hr/presentation/pages/attendance_page.dart`
- `lib/features/hr/presentation/pages/payroll_page.dart`
- `lib/features/hr/presentation/pages/commissions_page.dart`
- `lib/features/hr/presentation/widgets/hr_dialogs.dart`
- `lib/features/assets/data/datasources/assets_remote_data_source.dart`
- `lib/features/assets/data/models/asset_models.dart`
- `lib/features/assets/data/repositories/assets_repository.dart`
- `lib/features/assets/presentation/providers/assets_providers.dart`
- `lib/features/assets/presentation/pages/assets_list_page.dart`
- `lib/features/assets/presentation/pages/asset_details_page.dart`
- `lib/features/assets/presentation/widgets/asset_dialogs.dart`

Tests inspected:
- `backend/tests/Feature/AuthModuleTest.php`
- `backend/tests/Feature/EmployeesDoctorsModuleTest.php`
- `backend/tests/Feature/AssetsModuleTest.php`

## Recommended Improvements

1. Add global authenticated-user status middleware and revoke tokens when users are blocked, deactivated, deleted, password-changed, or role-changed.
2. Move sync routes behind authentication and `sync.manage` before implementing real sync behavior.
3. Add permission metadata to Flutter routes and redirect unauthorized direct navigation to `AccessDeniedPage`.
4. Implement branch and doctor access assignments, user relationships, scoped backend policies, scoped reports, and frontend branch/doctor filters.
5. Split `users.manage` into user, role, permission, branch-access, doctor-access, and audit-log permissions.
6. Split HR permissions for employee salary visibility, attendance management, leave approval, payroll approval/payment, and commission payout.
7. Add policies for doctors, employees, attendance, leaves, payroll, commissions, assets, asset reports, audit logs, branch access, and doctor access.
8. Add audit logging for doctor, employee, attendance, leave, payroll, and commission mutations.
9. Add login throttling/lockout, password reset, stronger password policy, last-admin/self-lockout protection, and MFA-ready account fields.
10. Add automatic token refresh in Flutter or redesign refresh around true refresh tokens/session rotation.
11. Add session management APIs for listing/revoking devices and revoking all sessions.
12. Fix user deletion semantics by adding `SoftDeletes` to `User` or removing `deleted_at` and explicitly pruning/revoking related tokens.
13. Add production deployment checks for default admin credentials, debug mode, insecure session settings, missing app key, and missing HTTPS/secure-cookie settings.
14. Complete HR workflows: doctor schedules, leaves, attendance check-in/out, payroll approval/payment, salary receipts, commission rules, commission payout, and HR reports.
15. Add authorization tests for every sensitive route, blocked-after-login tokens, branch/doctor scope denial, frontend route protection, system-role edits, and HR audit coverage.
