# Batch 11 - Offline Sync Review

Scope reviewed:
- Offline sync system, SQLite/local DB, local caching, sync queue handling, conflict handling, retry logic, connectivity handling, sync architecture, and sync APIs
- Flutter sync/connectivity core, feature repositories, local data sources, remote data sources, pending sync UI markers, and auth offline session behavior
- Laravel sync routes/controllers, sync support classes, queue/cache config, migrations, sync/version conflict behavior, services, and feature tests
- Compared against `dental_codex_specs/PROJECT_MASTER_SPEC.md`, `PATIENTS_MODULE.md`, `APPOINTMENTS_MODULE.md`, `DENTAL_CHART.md`, `VISITS_MODULE.md`, `ACCOUNTING_MODULE.md`, and sync references in `CODEX_PROMPTS.md`

No application code was modified. No tests were executed; existing code and tests were inspected only.

## Review Matrix

| Area | Status | Implemented | Missing | Temporary/Placeholder | Problems | Suggestions |
| --- | --- | --- | --- | --- | --- | --- |
| Sync architecture | Problem | API endpoint constants exist in Flutter, Laravel sync routes exist, feature repositories can choose remote vs local based on connectivity, and several models carry `syncVersion` plus local `syncStatus`. | No `sync_engine.dart`, `sync_queue.dart`, `conflict_resolver.dart`, unified local database, sync scheduler, push/pull orchestration, durable state machine, sync logs, sync conflicts table, or audit-linked conflict workflow. | `backend/app/Http/Controllers/Api/SyncSkeletonController.php` returns 501 for all sync APIs. `lib/core/sync/sync_status.dart` is only a small enum. | The architecture is feature-by-feature offline fallback, not a real offline-first sync architecture. Queued writes are never pushed after reconnect. | Introduce a central sync engine with durable operation queue, entity registry, dependency ordering, idempotency keys, retry policy, pull checkpointing, and conflict resolution workflow. |
| Required sync APIs | Problem | Required route names exist: `POST /api/sync/push`, `GET /api/sync/pull`, `POST /api/sync/resolve-conflict`, `GET /api/sync/status`. Flutter endpoint constants also exist. | API handlers do not process operations, emit changes, return status, resolve conflicts, or enforce permissions. Flutter does not call any sync endpoint. | Backend foundation test explicitly expects `/api/sync/push` to return 501. | The app exposes the shape of the sync contract but has no usable sync API. | Replace skeleton controller with versioned sync contracts: batched push, incremental pull by checkpoint, conflict creation/resolution, queue status, and per-entity acknowledgements. |
| Local SQLite foundation | Partial | Patients, appointments, dental chart, and visits have local data source implementations using `sqflite_common_ffi`. Each stores a payload JSON snapshot and some indexed fields. | No `lib/core/database/local_database.dart`, no shared migrations/DAOs, no unified SQLite schema, no Drift or equivalent typed schema, no mobile-safe local DB abstraction, and no local tables for many syncable modules. | Accounting local data source exports only an in-memory stub. Inventory, purchases, suppliers, assets, HR, reports, settings, notifications, and many reference tables have no local store. | Local DBs are split into separate feature databases, making cross-entity transactions and dependency ordering impossible. Using `sqflite_common_ffi` in `dart.library.io` paths is risky for Android/iOS without a proper mobile SQLite setup. | Build one app local database with migrations, typed DAOs, foreign keys, sync metadata columns, and platform-appropriate SQLite support. |
| Local sync metadata | Problem | Some local rows store `sync_status`; conflict payload is stored for appointments, dental chart, and visits. Payload JSON often includes server `sync_version`. | Required fields are absent as first-class local columns: `server_id`, `deleted_at`, `last_synced_at`, `device_id`, `version`, and a `failed` state. Most tables do not store `created_at` separately. | Sync status values use Dart enum names like `pendingCreate`, not the spec values `pending_create`, etc. | The local schema cannot reliably compare local base version, device ownership, tombstones, or last synced checkpoints. | Standardize every syncable table on the spec metadata and store base/server snapshots for conflict detection. |
| Sync queue | Problem | Patients, appointments, dental chart, and visits create feature-specific queue tables such as `patient_sync_queue`, `appointment_sync_queue`, `dental_chart_sync_queue`, and `visit_sync_queue`. | No global `sync_queue` table, `entity_type`, `entity_uuid`, queue `status`, `retry_count`, `last_error`, `updated_at`, processing lock, dependency group, idempotency key, or dead-letter handling. No code reads or drains queue rows. | Queue rows are append-only local placeholders. Accounting pending data has no durable queue at all. | Local operations can accumulate forever. Because rows are never marked processing/success/failed, the app cannot recover, inspect, retry, or deduplicate queued work. | Replace feature-specific placeholder queues with one durable queue and per-operation state transitions. Add queue readers, batch push, acknowledgement handling, retry/backoff, and admin-visible diagnostics. |
| Queue atomicity | Problem | Local data sources insert or replace the entity row and then insert a queue row. | No SQLite transaction wraps "write local entity + enqueue operation" for patients, appointments, dental chart, or visits. | None. | A crash between the row write and queue insert can create an unsyncable pending record. A crash after enqueue can create duplicate or stale payloads. | Use a single database transaction for local mutation, queue insert, and pending status update. Store operation payload and entity snapshot consistently. |
| Retry logic | Missing | Laravel queue config has normal backend job retry settings; no sync-specific retry implementation exists. | No sync retry scheduler, exponential backoff, retry counters, last error storage, network error classification, retry-after handling, idempotent replay, or user-visible failed sync state. | None. | Offline changes have no path from pending to retried or failed. API retry at transport level would risk duplicate creates because no idempotency keys exist. | Implement retry as part of sync engine state: pending -> processing -> success/failed, with retry count, last error, next attempt time, and idempotent server processing. |
| Connectivity handling | Partial | `ConnectivityService` wraps `connectivity_plus`; repositories check current connectivity before choosing remote or local. `SyncStatusBadge` shows online/offline based on connectivity stream. Auth can restore a cached session as offline mode before trying `/me`. | No real internet reachability probe, authenticated API health check, debounce, reconnect-triggered sync, sync status aggregation, queue count, or failed/pending display. | Badge labels connectivity only, not actual sync state. | `ConnectivityResult` can report Wi-Fi/mobile even when the API is unreachable. Repositories may choose remote and fail instead of falling back to local on request failure. | Add an API reachability service, sync coordinator listening to connectivity changes, fallback-on-network-error behavior, and UI that separates connectivity from sync health. |
| Repository offline behavior | Partial | Patients, appointments, dental chart, visits, and accounting can read cached/local data when offline. Several create/update/delete flows mark records pending locally. Appointments detect local scheduling conflicts offline. | No background sync after reconnect, no reconciliation after online writes, no pull after push, no offline support for inventory/assets/HR and other syncable modules, and no generic repository contract for syncable entities. | Accounting uses in-memory storage only. Inventory/assets repositories are remote-only. | The app behaves offline only for selected screens and only for the current process/session in accounting. It cannot guarantee eventual consistency. | Define a shared syncable repository pattern where writes always go local first, enqueue, then sync; online direct writes should still update local state through the same queue/ack path. |
| Local caching | Partial | Online list/detail fetches for patients, appointments, dental chart, visits, and accounting seed local stores. Dental chart conditions can be cached locally. | No cache invalidation policy, no pull checkpoints, no cache freshness metadata, no reference-data cache strategy, no pagination-aware local cache, and no cache for many modules. | Some offline fallback data is empty/default, such as calendar availability and some finance reports. | Users can see stale or incomplete data offline without clarity. Separate DB files prevent coherent cache snapshots across a workflow. | Add cache metadata per entity type, incremental pulls, stale indicators, and seeded reference-data caches needed for offline forms. |
| Conflict detection | Partial | Backend CRUD endpoints for appointments, dental chart, visits, invoices, assets, and inventory compare supplied `sync_version` and return 409 with `sync_conflict` and `server_item`. Flutter repositories for appointments, dental chart, visits, and invoices can store server conflict payloads locally. | No field-level diffing, no base snapshot comparison, no auto-merge of non-overlapping fields, no persistent `sync_conflicts` table, no conflict review screen, no conflict API implementation, and no audit log for conflict creation/resolution. Patients do not check `sync_version` on update. Payments/expenses lack conflict handling. | Conflict markers are local model states; resolution API is skeleton. | Current conflict handling is optimistic lock rejection, not the spec's conflict resolution system. It cannot distinguish same-field conflicts from safe merges. | Store local base snapshot, local pending payload, and remote payload. Create server/local conflict records with changed-field sets, review UI, admin choice, custom merge, and audited resolution. |
| Conflict resolution readiness | Problem | Some UI surfaces can show pending/conflict indicators: appointment detail, dental chart teeth/items, visits, and patient pending badges. | No central conflict inbox, no per-field comparison UI, no resolve-local/remote/custom action, no retry after resolution, no finance admin review for financial conflicts. | Local conflict payload is stored for some entities but not consumed by a resolution workflow. | Users can be told a conflict happened but cannot complete the required resolution flow. | Build a conflict review module before enabling real sync push for clinical or financial records. |
| Data integrity | Problem | Backend services use transactions for many CRUD operations and increment `sync_version` on several update paths. Backend uses UUID route keys for major entities. | No idempotency keys, no local/server operation IDs, no durable outbox/inbox, no unique sync operation constraints, no sync tombstone model, no dependency ordering for patient -> appointment/visit/chart/invoice chains, and no server-side duplicate replay protection. | Local delete is represented as pending status rather than durable tombstone semantics. | Duplicate creates, lost updates, orphan operations, and missed deletes are likely once retry/reconnect is added. Offline payment/invoice operations are especially risky. | Add idempotent operation IDs, per-device client IDs, tombstones, operation dependency graph, server-side operation ledger, and strict replay semantics. |
| Accounting offline | Problem | Repository can create pending invoices, payments, refunds, and expenses while offline, with local UUID/reference prefixes. Local invoice balances are adjusted in memory for pending payments. | No persistent accounting SQLite tables, no durable finance sync queue, no finance conflict review, no cashbox/bank offline ledger, no receipt idempotency, and no reconciliation when reconnecting. | `AccountingLocalDataSource` is an in-memory map implementation. | Pending finance data disappears on process restart. Local balance changes may not match eventual server posting. Financial conflicts require admin review by spec but no workflow exists. | Do not treat finance as offline-ready until durable local finance tables, idempotent payment posting, reconciliation, and admin conflict resolution exist. |
| Patients offline | Partial | Patient CRUD can use local SQLite when offline; local file numbers use `LOCAL-...`; patient rows show pending sync badges. Tags can be cached and local tags can be created. | No patient conflict state, no sync version check in backend patient update, no queued tag sync, no durable medical-history child table, no server replay of `patient_sync_queue`, and no duplicate file-number reconciliation on push. | Local tags use negative IDs/local UUIDs only locally. | Patient updates can overwrite server changes because backend update does not validate `sync_version`. Offline-created file numbers require server reconciliation that does not exist. | Add patient `sync_version` checks, local child tables, queued tag operations, and server-side file-number remapping/ack handling. |
| Appointments offline | Partial | Appointment local SQLite supports pending create/update/delete, local overlap checks, conflict payload storage, and pending UI markers. Backend validates schedule conflicts and `sync_version` on update/reschedule. | No queue drain, no remote conflict after delayed offline push, no conflict review, no availability cache, and no dependency handling for locally created patients. | Offline availability returns empty. | Local conflict detection only sees cached/local rows, not remote rows added by another device while offline. | Pull before/after push, re-run server availability/conflict checks during push, and mark unresolved conflicts for review. |
| Dental chart offline | Partial | Dental chart local SQLite stores chart items, conditions, tooth events, pending operations, and conflict payloads; UI marks pending/conflict teeth. Backend uses `sync_version` on item update. | No field-level tooth conflict detection, no conflict review screen, no replay of dental chart/tooth event queue, no visit/chart grouped sync, and no durable relationship to visits. | Default conditions are used if local cache is empty. | The spec says same-tooth same-field conflicts are critical, but current logic only handles whole-record optimistic conflicts on online update. | Model chart changes as field-level operations with visit grouping, base snapshot, tooth/field conflict records, and atomic sync of visit completion plus chart updates. |
| Visits offline | Partial | Visits local SQLite stores pending create/update/complete/delete and conflict payloads. Backend uses transactions for visit create/update/complete and can update chart/appointment on completion. | Offline visit tooth changes are not queued together with dental chart updates in a sync group. No server replay, dependency ordering, or conflict review exists. | None. | Completing a visit offline changes only local visit state; the required chart and appointment side effects cannot happen until a nonexistent sync engine runs. | Queue visit completion as a grouped operation containing visit, tooth rows, chart changes, and appointment side effects with server transactional application. |
| Inventory/assets/HR offline | Problem | Backend inventory/assets include `sync_version` in some models and conflict checks on updates. | No local DB/cache/queue for inventory, purchases, suppliers, assets, HR, doctors, employees, payroll, commissions, attendance, or asset maintenance. | Repositories are remote-only for inventory and assets. | These modules cannot work offline despite master spec sync-safe requirements and syncable schema hints. | Add local stores and sync operations for all syncable modules, prioritizing workflows that must continue offline. |
| Backend sync storage | Missing | `audit_logs` exists and normal Laravel jobs/cache tables exist. | No `sync_logs`, `sync_conflicts`, `sync_operations`, device table, client checkpoint table, tombstones, or per-user sync permissions applied to sync routes. | None. | The server cannot track client devices, operation replay, pull cursors, conflict states, or sync diagnostics. | Add server sync tables and policies before implementing push/pull. Use audit logs for business events, not as a substitute for sync logs. |
| Sync tests | Problem | Backend tests cover normal optimistic-lock conflicts for several modules and confirm sync skeleton returns 501. | No tests for offline local SQLite persistence, queue persistence/drain, reconnect sync, retry, idempotency, conflict resolution, pull checkpoints, tombstones, or data dependencies. | None. | Existing tests validate placeholders and CRUD version checks, not offline readiness. | Add unit tests for local DB/queue, integration tests for sync push/pull, conflict resolution tests, and retry/idempotency tests. |
| Scalability | Problem | Normal CRUD APIs and paginated patients endpoint exist; local tables have a few indexes. | No batched sync, incremental pull, paging through changes, server change log, queue compaction, backpressure, sync throttling, or large-payload strategy. | Local stores keep full entity JSON payloads and simple feature tables. | Full list fetches and JSON payload replacement will not scale to large clinics or multi-device sync. Multiple independent local DBs increase IO and migration complexity. | Design sync around append-only change logs, checkpoints, paged pulls, batched pushes, compacted queue state, and per-entity indexing. |

## Sync Architecture Quality

Current quality: **not production-ready and not spec-compliant**.

What exists is a collection of partial offline fallbacks:
- Feature repositories choose remote when connectivity appears online and local when offline.
- A few local data sources persist rows and append placeholder queue rows.
- Backend CRUD endpoints implement simple `sync_version` optimistic checks for selected modules.
- Required sync API paths exist but return 501.

What does not exist is the system-level architecture required by the specs:
- No central sync engine.
- No durable queue processor.
- No reconnect-triggered sync.
- No pull checkpoints.
- No conflict resolver.
- No sync diagnostics.
- No backend operation log.
- No server-side sync application service.

This means the app can create some local pending records, but it cannot make them consistent with the backend later.

## Offline Readiness Review

Offline readiness is **low**.

Ready enough for limited demos:
- Patients can be created/updated/deleted locally with pending badges.
- Appointments can be created/updated/deleted locally with local overlap checks.
- Dental chart items and tooth events can be created locally.
- Visits can be created/updated/completed locally.
- Auth can restore a cached session and mark it offline.

Not ready for real clinic use:
- Pending operations are not synchronized.
- Accounting offline changes are in memory only.
- Inventory/assets/HR are online-only.
- Connectivity status does not prove backend reachability.
- Offline data can be stale, incomplete, or lost.
- There is no user/admin workflow to repair failed sync.

## Conflict Resolution Readiness

Conflict resolution readiness is **poor**.

Implemented:
- Some backend endpoints reject stale `sync_version` with HTTP 409.
- Some frontend models can store `serverConflict`.
- Some screens expose pending/conflict visual markers.

Missing:
- Base snapshot storage.
- Field-level diffs.
- Auto-merge of different fields.
- Conflict records.
- Conflict review UI.
- Admin resolution workflow.
- Resolution API behavior.
- Audit log entries for conflict creation/resolution.
- Patient/payment/expense conflict handling.

The current behavior detects selected stale writes only when online CRUD calls happen directly. It does not handle conflicts discovered while replaying queued offline changes because replay does not exist.

## Data Integrity Concerns

- Local entity writes and queue inserts are not atomic.
- Queue rows have no processing state, retry count, error field, or idempotency key.
- Queues are append-only and never consumed.
- Duplicate replay protection is absent on both client and server.
- Local deletes are pending row states, but there is no tombstone model or delete acknowledgement.
- Feature-specific local DB files cannot transactionally sync linked workflows, such as visit completion plus chart updates plus appointment status.
- Backend patient updates do not enforce `sync_version`, despite patients being syncable.
- Finance offline state is in-memory, so pending payments/invoices can be lost.
- Count-based financial numbering and missing idempotency make future retry behavior dangerous.
- Connectivity checks can send writes to remote during captive portal/API outage and fail without local fallback.

## Scalability Concerns

- Sync would need batched, paginated, incremental pull; current code uses normal list endpoints and local replacement.
- No server change log exists to support `GET /api/sync/pull?last_sync=timestamp`.
- Timestamp-only pull would be unsafe without server monotonic checkpoints and tombstones.
- JSON payload snapshots inside local rows are easy to start with but inefficient for large filtered datasets and migrations.
- Separate feature DBs multiply migration cost and make cross-module queries expensive.
- No queue compaction exists, so repeated edits to the same entity could replay stale intermediate payloads.
- No throttling or backpressure exists for large reconnect bursts.

## Recommended Redesigns

1. Create one local database layer under `lib/core/database` with typed migrations, DAOs, foreign keys, and a shared sync metadata contract for every syncable table.
2. Replace feature-specific queue tables with one `sync_queue` table matching the spec plus `idempotency_key`, `device_id`, `base_version`, `base_payload_json`, `next_attempt_at`, and `priority`.
3. Implement `SyncEngine` as the only writer for remote sync: local write first, enqueue in the same transaction, push when online, pull after successful push, then update local records from server acknowledgements.
4. Add server sync tables: `sync_operations`, `sync_logs`, `sync_conflicts`, `sync_devices`, `sync_checkpoints`, and per-entity tombstones/change log.
5. Implement sync APIs with batched request/response envelopes, per-operation statuses, idempotent replay, dependency ordering, and conflict payloads.
6. Build a conflict review module with field-level diffs, local/remote/custom merge, admin review for finance, and audited resolution.
7. Add reconnect handling that verifies API reachability, debounces connectivity changes, drains queue with backoff, and surfaces pending/failed counts in UI.
8. Move accounting offline support from in-memory maps to durable SQLite before allowing offline financial operations.
9. Add tests for local persistence, queue transactions, retry/backoff, idempotency, conflict resolution, pull checkpoints, tombstones, and grouped clinical operations.

## Files Inspected

Specs:
- `dental_codex_specs/PROJECT_MASTER_SPEC.md`
- `dental_codex_specs/PATIENTS_MODULE.md`
- `dental_codex_specs/APPOINTMENTS_MODULE.md`
- `dental_codex_specs/DENTAL_CHART.md`
- `dental_codex_specs/VISITS_MODULE.md`
- `dental_codex_specs/ACCOUNTING_MODULE.md`
- `dental_codex_specs/CODEX_PROMPTS.md`

Flutter core:
- `pubspec.yaml`
- `lib/core/sync/sync_status.dart`
- `lib/core/network/connectivity_service.dart`
- `lib/core/api/endpoints.dart`
- `lib/core/api/api_client.dart`
- `lib/core/security/secure_storage_service.dart`
- `lib/core/auth/auth_session.dart`
- `lib/shared/widgets/sync_status_badge.dart`

Flutter data and repositories:
- `lib/features/patients/data/datasources/patients_local_data_source.dart`
- `lib/features/patients/data/datasources/patients_local_data_source_io.dart`
- `lib/features/patients/data/datasources/patients_local_data_source_stub.dart`
- `lib/features/patients/data/datasources/patients_remote_data_source.dart`
- `lib/features/patients/data/repositories/patients_repository.dart`
- `lib/features/patients/data/models/patient_model.dart`
- `lib/features/appointments/data/datasources/appointments_local_data_source.dart`
- `lib/features/appointments/data/datasources/appointments_local_data_source_io.dart`
- `lib/features/appointments/data/datasources/appointments_local_data_source_stub.dart`
- `lib/features/appointments/data/datasources/appointments_remote_data_source.dart`
- `lib/features/appointments/data/repositories/appointments_repository.dart`
- `lib/features/appointments/data/models/appointment_model.dart`
- `lib/features/dental_chart/data/datasources/dental_chart_local_data_source.dart`
- `lib/features/dental_chart/data/datasources/dental_chart_local_data_source_io.dart`
- `lib/features/dental_chart/data/datasources/dental_chart_local_data_source_stub.dart`
- `lib/features/dental_chart/data/datasources/dental_chart_remote_data_source.dart`
- `lib/features/dental_chart/data/repositories/dental_chart_repository.dart`
- `lib/features/dental_chart/data/models/dental_chart_item_model.dart`
- `lib/features/visits/data/datasources/visits_local_data_source.dart`
- `lib/features/visits/data/datasources/visits_local_data_source_io.dart`
- `lib/features/visits/data/datasources/visits_local_data_source_stub.dart`
- `lib/features/visits/data/datasources/visits_remote_data_source.dart`
- `lib/features/visits/data/repositories/visits_repository.dart`
- `lib/features/visits/data/models/visit_model.dart`
- `lib/features/accounting/data/datasources/accounting_local_data_source.dart`
- `lib/features/accounting/data/datasources/accounting_local_data_source_stub.dart`
- `lib/features/accounting/data/datasources/accounting_remote_data_source.dart`
- `lib/features/accounting/data/repositories/accounting_repository.dart`
- `lib/features/accounting/data/models/finance_sync_status.dart`
- `lib/features/inventory/data/repositories/inventory_repository.dart`
- `lib/features/assets/data/repositories/assets_repository.dart`
- `lib/features/auth/data/repositories/auth_repository.dart`
- `lib/features/auth/presentation/controllers/auth_controller.dart`

Flutter UI indicators:
- `lib/features/patients/presentation/pages/patients_list_page.dart`
- `lib/features/patients/presentation/pages/patient_profile_page.dart`
- `lib/features/appointments/presentation/widgets/appointment_detail_panel.dart`
- `lib/features/appointments/presentation/widgets/appointments_calendar_board.dart`
- `lib/features/appointments/presentation/pages/appointments_calendar_page.dart`
- `lib/features/dental_chart/presentation/widgets/odontogram_chart.dart`
- `lib/features/dental_chart/presentation/widgets/dental_chart_tab.dart`
- `lib/features/visits/presentation/pages/visit_details_page.dart`
- `lib/features/visits/presentation/pages/visits_list_page.dart`

Backend sync/API/config:
- `backend/routes/api.php`
- `backend/routes/sync.php`
- `backend/app/Http/Controllers/Api/SyncSkeletonController.php`
- `backend/app/Support/Sync/SyncOperation.php`
- `backend/config/database.php`
- `backend/config/queue.php`
- `backend/config/cache.php`

Backend migrations/models/controllers/services:
- `backend/database/migrations/0001_01_01_000002_create_jobs_table.php`
- `backend/database/migrations/2026_05_14_000006_create_audit_logs_table.php`
- `backend/database/migrations/2026_05_14_010000_create_patients_table.php`
- `backend/database/migrations/2026_05_14_020000_create_dental_chart_items_table.php`
- `backend/database/migrations/2026_05_14_020001_create_tooth_events_table.php`
- `backend/database/migrations/2026_05_14_030000_create_appointments_table.php`
- `backend/database/migrations/2026_05_14_040000_create_visits_table.php`
- `backend/database/migrations/2026_05_14_050000_create_accounting_tables.php`
- `backend/database/migrations/2026_05_14_060000_create_inventory_purchases_tables.php`
- `backend/database/migrations/2026_05_14_061000_create_assets_tables.php`
- `backend/app/Models/Patient.php`
- `backend/app/Models/Appointment.php`
- `backend/app/Models/DentalChartItem.php`
- `backend/app/Models/Visit.php`
- `backend/app/Models/Invoice.php`
- `backend/app/Models/Payment.php`
- `backend/app/Models/Expense.php`
- `backend/app/Http/Controllers/Api/PatientController.php`
- `backend/app/Http/Controllers/Api/AppointmentController.php`
- `backend/app/Http/Controllers/Api/DentalChartController.php`
- `backend/app/Http/Controllers/Api/VisitController.php`
- `backend/app/Http/Controllers/Api/InvoiceController.php`
- `backend/app/Http/Controllers/Api/PaymentController.php`
- `backend/app/Services/Patients/PatientService.php`
- `backend/app/Services/Appointments/AppointmentService.php`
- `backend/app/Services/DentalChart/DentalChartService.php`
- `backend/app/Services/Visits/VisitService.php`
- `backend/app/Services/Accounting/AccountingService.php`
- `backend/app/Services/Inventory/InventoryService.php`
- `backend/app/Services/Assets/AssetService.php`

Tests inspected:
- `backend/tests/Feature/ApiFoundationTest.php`
- `backend/tests/Feature/PatientsModuleTest.php`
- `backend/tests/Feature/AppointmentsModuleTest.php`
- `backend/tests/Feature/DentalChartModuleTest.php`
- `backend/tests/Feature/VisitsModuleTest.php`
- `backend/tests/Feature/AccountingModuleTest.php`
- `backend/tests/Feature/AssetsModuleTest.php`
- `backend/tests/Feature/InventoryPurchasesModuleTest.php`
- `test/widget_test.dart`
- `test/appointments/appointments_calendar_board_test.dart`
- `test/dental_chart/odontogram_chart_test.dart`
- `test/visits/visit_teeth_mini_odontogram_test.dart`
- `test/accounting/create_invoice_dialog_test.dart`
