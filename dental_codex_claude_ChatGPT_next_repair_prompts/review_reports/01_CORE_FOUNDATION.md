# Batch 01 - Core / Foundation / Routing / Bootstrap

Scope reviewed:
- Flutter app entry, bootstrap, providers, routing, app shell, environment/config, core error handling, connectivity, secure storage, and general folder structure.
- Compared against `dental_codex_specs/PROJECT_MASTER_SPEC.md` and `dental_codex_specs/CODEX_PROMPTS.md`.
- Checked `dental_codex_specs` for separate architecture/foundation specs. No additional architecture/foundation-specific spec file was found there.

## Review Matrix

| Area | Status | Implemented | Missing | Temporary/Placeholder | Problems | Suggestions |
| --- | --- | --- | --- | --- | --- | --- |
| Spec alignment | Partial | Uses Flutter, Fluent UI, Riverpod, GoRouter, Laravel backend directory, feature-first `lib/core`, `lib/features`, `lib/shared` structure. | Required core `database/local_database.dart`, sync engine, sync queue, and conflict resolver are absent from `lib/core`. | `lib/core/sync/sync_status.dart` is only an enum. Several app destinations still route to placeholder pages. | Master spec requires offline-first and sync-safe foundations before modules, but the current project has many business modules while core database/sync foundation remains incomplete. | Add the missing foundation pieces before expanding module behavior further. Keep module-specific local stores behind a shared core database/sync contract. |
| Flutter app entry | Pass | `lib/main.dart` delegates to `bootstrap()`. `lib/bootstrap.dart` calls `WidgetsFlutterBinding.ensureInitialized()` and starts `DentalClinicApp` inside `ProviderScope`. | No global async/runtime error boundary in app entry. No initialization for logging, config validation, local database, or sync services. | None. | `lib/bootstrap.dart:7` and `lib/bootstrap.dart:9` are minimal and do not wire `runZonedGuarded`, `FlutterError.onError`, or `PlatformDispatcher.instance.onError`. | Add centralized bootstrap error capture and startup initialization once error/logging policy is defined. |
| Bootstrap/providers | Partial | Riverpod is present. Providers exist for app config, router, theme mode, locale, auth, connectivity, API client, secure storage. | No `ProviderObserver`, provider overrides for test/env config, persisted locale/theme, or explicit startup restoration state at app level. | Theme and locale providers are in-memory only. | `authControllerProvider` triggers `restoreSession` via `Future.microtask` in `lib/features/auth/presentation/controllers/auth_controller.dart:71`, while router redirects immediately. This can flash or misroute to login before restore finishes. | Add an app startup/auth restoration gate, and consider provider overrides for config, storage, API, and testability. |
| Routing | Problem | GoRouter is configured with public login/forgot-password routes, access denied route, ShellRoute, route names/paths, and auth redirect. | General route-level permission guard is missing. No modular route registration per feature. Detail route selection is not mapped back to parent sections. | Some navigation destinations fall back to `FoundationPlaceholderPage`. | Permission metadata exists in `lib/core/routing/app_navigation.dart`, and the sidebar hides unauthorized items in `lib/shared/widgets/app_sidebar.dart:21`, but `lib/core/routing/app_router.dart:75` only protects user-management routes. Authenticated users can deep-link to other permissioned routes. | Enforce `destination.permission` in `redirect` or route metadata for every protected route. Split feature routes into module-owned route lists to reduce core coupling. |
| App shell | Partial | `AppShell` wraps a Fluent UI `NavigationView` sidebar and topbar. Navigation is auth-aware, localized, and includes sync badge, branch selector, locale switcher, theme toggle, quick add, notification icon, and user menu. | Active navigation state for detail routes is missing. Search, branch selector, notification button, and some quick actions are not fully functional foundation services. | `FoundationHomePage` and `FoundationPlaceholderPage` are still used for incomplete destinations. | `lib/shared/widgets/app_sidebar.dart:77` matches only exact paths and returns dashboard index for unmatched detail routes, so detail pages can show the wrong selected section. | Add parent-route matching for details pages and keep placeholders clearly separated from implemented module routes. |
| Environment/config | Partial | `AppConfig` supports `APP_ENV`, `API_BASE_URL`, and request timeout through `String.fromEnvironment`. | No validation for production/staging config. No platform-specific development base URL handling. No typed feature flags or environment capabilities. | Default API URL is `http://localhost:8000`. | `lib/core/config/app_config.dart:21` defaults to localhost, which works on desktop but not Android emulator/device without overrides. Invalid env names silently fall back to development. | Require explicit production config, add platform-aware dev defaults or documented run args, and fail fast on invalid critical config. |
| Core API and error handling | Partial | Dio API client, API response wrapper, API exception, failure model, and error mapper exist. API client attaches bearer token from secure storage. | No global error boundary. No central logging from API/client errors. No automatic 401 refresh/retry flow. `ApiResponse.success` is parsed but not enforced. | Error handling is mostly skeleton-level. | `lib/core/errors/error_mapper.dart` is not broadly integrated. `lib/core/api/api_client.dart:72` returns parsed API responses even if `success` is false, leaving each caller to handle contract failures inconsistently. | Centralize failure mapping, enforce API contract semantics, add auth-expiry handling, and route unexpected failures through app logging. |
| Connectivity | Partial | Connectivity service wraps `connectivity_plus`; topbar sync badge observes `connectivityStatusProvider`. | No initial value seeding from `current()`. No internet reachability check. No sync queue integration. | Sync badge is an online/offline indicator only. | `lib/core/network/connectivity_service.dart:32` listens only to `watch()`, so UI can remain loading until the stream emits. `isOnline` at `lib/core/network/connectivity_service.dart:9` trusts network type and does not verify actual API reachability. | Emit current connectivity before stream updates, add a lightweight reachability probe, and later connect this to sync status and retry policy. |
| Secure storage | Partial | `SecureStorageService` wraps `FlutterSecureStorage` for access token, refresh token, auth session JSON, current user JSON, and clear session. Auth controller persists access token/session/current user. | Refresh token is not persisted by auth flow. No secure storage platform options or storage error handling. No token rotation/refresh integration. | Session restore supports offline cached session behavior. | `writeRefreshToken` exists in `lib/core/security/secure_storage_service.dart:26`, but `_persistSession` in `lib/features/auth/presentation/controllers/auth_controller.dart:224` writes only access token, session JSON, and current user. | Persist and refresh tokens consistently when backend contract supports them, and add secure storage options/policies per platform. |
| General folder structure | Partial | `lib/core`, `lib/features`, and `lib/shared` exist. Core folders for API, auth, config, errors, localization, logging, network, permissions, routing, security, sync, theme, and utils exist. | `lib/core/database` is missing. `lib/core/sync/sync_engine.dart`, `sync_queue.dart`, and `conflict_resolver.dart` are missing. | Some feature modules have their own local data source and sync queue implementations. | The required core foundation is incomplete while module-specific persistence/sync pieces already exist, risking divergent offline behavior across modules. | Establish shared core database and sync abstractions first, then have modules implement against that contract. |

## Critical Findings

1. Route permissions are incomplete. Permissioned destinations are defined in `lib/core/routing/app_navigation.dart`, and unauthorized sidebar items are hidden in `lib/shared/widgets/app_sidebar.dart:21`, but `lib/core/routing/app_router.dart:75` only blocks user-management routes. A logged-in user can deep-link to routes such as appointments, invoices, inventory, reports, doctors, employees, suppliers, purchases, and assets without the matching permission.

2. Global error handling is not wired. `lib/bootstrap.dart` only initializes widgets and calls `runApp`; the existing `ErrorMapper`, `Failure`, and `AppLogger` are not connected to unhandled Flutter, platform, or zone errors. This makes production diagnostics and consistent user-facing failure handling weak.

3. Required core offline database and sync foundation files are missing. The master spec requires `core/database/local_database.dart`, `core/sync/sync_engine.dart`, `core/sync/sync_queue.dart`, and `core/sync/conflict_resolver.dart`, but only `core/sync/sync_status.dart` exists at core level.

4. Core routing is tightly coupled to feature modules. `lib/core/routing/app_router.dart` imports many feature pages directly and uses a long route-builder conditional chain. This conflicts with the spec principle that modules should remain independent and testable.

5. Development config and connectivity are not robust enough for an offline-first app. `AppConfig` defaults to `http://localhost:8000`, and connectivity state only checks network availability, not backend reachability or sync readiness.

## Files Inspected

Specs:
- `dental_codex_specs/PROJECT_MASTER_SPEC.md`
- `dental_codex_specs/CODEX_PROMPTS.md`
- `dental_codex_specs` directory listing for additional architecture/foundation specs

Flutter foundation:
- `pubspec.yaml`
- `README.md`
- `analysis_options.yaml`
- `l10n.yaml`
- `lib/main.dart`
- `lib/bootstrap.dart`
- `lib/app.dart`
- `lib/core/config/app_config.dart`
- `lib/core/config/environment.dart`
- `lib/core/routing/app_router.dart`
- `lib/core/routing/route_names.dart`
- `lib/core/routing/app_navigation.dart`
- `lib/shared/widgets/app_shell.dart`
- `lib/shared/widgets/app_sidebar.dart`
- `lib/shared/widgets/app_topbar.dart`
- `lib/shared/widgets/sync_status_badge.dart`
- `lib/shared/widgets/foundation_page.dart`
- `lib/shared/providers/theme_mode_provider.dart`
- `lib/shared/providers/app_locale_provider.dart`
- `lib/core/api/api_client.dart`
- `lib/core/api/api_response.dart`
- `lib/core/api/api_exception.dart`
- `lib/core/api/endpoints.dart`
- `lib/core/errors/failure.dart`
- `lib/core/errors/error_mapper.dart`
- `lib/core/network/connectivity_service.dart`
- `lib/core/security/secure_storage_service.dart`
- `lib/core/logging/app_logger.dart`
- `lib/core/sync/sync_status.dart`
- `lib/core/auth/auth_session.dart`
- `lib/core/auth/auth_guard.dart`
- `lib/core/auth/permission_guard.dart`
- `lib/features/auth/presentation/controllers/auth_controller.dart`
- `lib/features/auth/data/repositories/auth_repository.dart`

Directory structure inspected:
- Project root
- `lib/core`
- `lib/features`
- `lib/shared`
- `review_reports`

## Recommended Next Actions

1. Add route-level permission enforcement for every protected route, including deep links and detail routes.
2. Add a bootstrap-level error boundary with `runZonedGuarded`, `FlutterError.onError`, `PlatformDispatcher.instance.onError`, and structured logging.
3. Add a startup/auth restoration state so routing waits for secure-session restoration before redirecting.
4. Create the core database and sync foundation files required by the master spec before relying on module-specific offline implementations.
5. Refactor routing toward feature-owned route definitions to reduce core-to-feature coupling.
6. Harden `AppConfig` with explicit production validation and platform-aware local API defaults.
7. Improve connectivity service to emit initial state, check backend reachability, and expose sync readiness separately from network availability.
8. Add focused tests for auth restore routing, permission redirects, app config parsing, connectivity status behavior, and API error mapping.

