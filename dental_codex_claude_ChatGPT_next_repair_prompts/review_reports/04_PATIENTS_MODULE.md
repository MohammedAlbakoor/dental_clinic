# Batch 04 - Patients Module Review

Scope reviewed:
- Frontend patients module under `lib/features/patients/`
- Backend patient models, migrations, controllers, requests, resources, services, routes, permissions, and tests
- Shared API, permission, localization, table, sync, and connectivity support where used by patients
- Compared against `dental_codex_specs/PATIENTS_MODULE.md`

No application code was modified. No tests were executed; existing tests were inspected.

## Review Matrix

| Area | Status | Implemented | Missing | Temporary/Placeholder | Problems | Suggestions |
| --- | --- | --- | --- | --- | --- | --- |
| Backend migrations | Partial | `patients`, `patient_medical_histories`, `patient_tags`, and `patient_tag_links` exist with most specified columns, UUIDs, soft deletes on patients, `sync_version`, and indexes on common fields. | No foreign keys for `clinic_id`, `branch_id`, or `avatar_file_id`; no local/server sync queue or conflict tables; patient medical history has no deleted/sync metadata. | None. | `file_number` is globally unique, which may not fit multi-clinic or multi-branch deployments. | Add tenant/branch foreign keys or documented scope, avatar file FK, and sync/conflict tables before enterprise rollout. |
| Backend models | Pass with gaps | `Patient`, `PatientMedicalHistory`, and `PatientTag` models exist; patient route binding uses UUID; relationships cover tags, appointments, visits, invoices, payments, creator, and updater. | No patient factory; no explicit clinic/branch scoping model behavior; no avatar/file relation. | None. | Models expose internal numeric IDs through API resources. | Keep UUID route binding, add model scopes for clinic/branch isolation, and prefer UUIDs in public DTOs. |
| Backend APIs and routes | Partial | Required routes exist: patient CRUD, summary, timeline, tag list/create. Extra medical history update route exists. Routes are protected by Sanctum and patient permissions. | No patient summary client integration; no update/delete tag API; no route-level branch/doctor access scoping. | Sync routes exist separately but point to skeleton controllers. | `GET /api/patients` accepts `doctor_id` from frontend query model but backend ignores it. | Add doctor filtering via appointments/visits or assigned-doctor relation; move patient routes into a module route file. |
| Backend requests and validation | Partial | Store/update validate required full name and phone, unique file number, gender/status enums, email, birth date, tags, and medical history arrays. | No phone normalization/format rules; no branch/clinic existence validation; no sync version validation on patient updates; no request authorization beyond route middleware. | None. | Client can send unsupported or stale updates without conflict detection. | Add `sync_version` conflict handling, stricter phone/email/date validation, and branch/clinic existence or scope checks. |
| Backend resources and DTOs | Partial | `PatientResource`, `PatientMedicalHistoryResource`, and `PatientTagResource` serialize most fields; resource hides medical history and finance fields by permission; computes medical alerts, last visit, next appointment, and balance. | No dedicated timeline resource; summary shape is not represented by frontend repository; internal IDs are still emitted. | None. | `PatientResource` runs per-patient queries for balance, last visit, and next appointment, creating N+1 risk on lists. | Preload or aggregate list fields in query services; add explicit resources for patient summary and timeline. |
| Backend search and filters | Problem | Search covers name, phone, WhatsApp, and file number; separate phone/file/status/branch/tag/inactive filters exist. | Doctor filter not implemented; real debt filter missing; last visit and debt amount sorting missing. | `has_debt` is hard-coded to `whereRaw('1 = 0')`; summary fields are partially hard-coded. | Filtering patients with debt returns no patients even when debt exists; `last_visit` and `debt_amount` sorts fall back to `updated_at`. | Implement debt joins/aggregates, doctor filter semantics, normalized phone search, and real sort expressions. |
| Backend summary | Problem | `GET /api/patients/{uuid}/summary` exists and returns patient, alerts, financial summary field, treatment plan, visits, appointment, and images keys. | Real current treatment plan, outstanding invoice count, paid total, last visit, next appointment, and recent images are not populated. | `current_treatment_plan`, `last_visit`, and `next_appointment` are `null`; `recent_images` is `[]`; financial values are zeros. | Summary endpoint can mislead clients because it looks complete but is mostly static. | Build summary from treatment plan, visit, appointment, asset/image, invoice, and payment queries; add tests with real records. |
| Backend timeline | Partial | Timeline merges patient audit logs, dental tooth events, appointments, and visits; creation/update/delete and medical history changes are audit logged. | Missing payments, invoices, uploaded files, prescriptions, lab works, notes, and consent forms. | None. | Timeline uses mixed numeric and string IDs; frontend model parses IDs as `int`, causing non-numeric IDs to become `0`. | Add a timeline resource with string IDs and typed event metadata; include all modules listed in the spec. |
| Backend permissions and audit | Partial | Permission constants match the patient spec; routes use view/create/update/delete/medical-history/financial permissions; audit logs cover create/update/delete, medical history changes, and tag changes. | No dedicated medical-history view route permission beyond resource hiding; no branch/doctor data access restrictions. | None. | Policies exist but route middleware is the real enforcement layer, so authorization is split. | Consolidate policy or middleware use and add scope enforcement for clinic, branch, and doctor access. |
| Flutter feature structure | Pass with gaps | Feature folder has data models, repositories, datasources, domain export, pages, widgets, and providers matching the requested structure. | Domain layer is only an export of the data model; no use cases or repository interfaces. | None. | Architecture is pragmatic but not a clean domain/data separation. | Keep if intentional, or add interfaces/use cases before the module grows further. |
| Flutter models and DTOs | Partial | Patient, medical history, tag, timeline item, summary, and list query models exist. Patient model includes sync status, debt, tags, alerts, last visit, and next appointment. | Patient summary model is unused; timeline ID type is incompatible with backend string IDs; no typed financial summary DTO. | None. | `PatientTimelineItemModel.id` loses string IDs like `visit-1` and `appointment-1`. | Make timeline IDs strings and create typed summary/financial DTOs. |
| Riverpod providers | Pass with gaps | Required providers exist: `patientsListProvider`, `patientDetailsProvider(uuid)`, `patientFormControllerProvider`, `patientTimelineProvider(uuid)`, and `patientTagsProvider`; query and view-mode providers also exist. | No provider for patient summary; no provider for sync queue status or conflict state. | None. | Providers return empty data when permission is missing, which can hide authorization state in downstream widgets. | Add a patient summary provider and explicit permission-denied states where UI needs to distinguish empty from forbidden. |
| Repository and remote datasource | Partial | Repository switches between remote and local based on connectivity, caches remote patients/tags locally, supports CRUD, medical history update, tags, and timeline. | No queue drain, replay, conflict resolution, or pull reconciliation; no remote summary method. | Offline timeline returns a local "Pending local change" item. | Online update/delete do not include `sync_version`; local tag create is not queued to server. | Add a sync worker using backend sync APIs, conflict handling, and summary retrieval. |
| SQLite/offline readiness | Partial | IO local data source creates SQLite tables for patients, patient tags, and a patient sync queue; pending create/update/delete is stored; local file numbers are generated; pending sync badges are shown. | Local SQLite does not mirror full patient tables; no separate local medical history or tag link tables; no replay engine; web/stub storage is in memory only. | Sync backend is skeleton; local timeline offline event is minimal. | Offline CRUD can create queued records, but there is no implemented path to synchronize them later. | Implement full local schema or documented payload store, queue processing, conflict resolution, and post-sync replacement of local IDs/file numbers. |
| Patient list UI | Partial | List has search, phone, file number, branch, doctor, inactive days, status, debt checkbox, tag filters, sort options, table/card view, empty state with add button, hover rows, pending sync badge, and required columns. | No pagination controls despite backend pagination; no real doctor/debt backend support; no debt warning indicator beyond balance text; no avatar file rendering. | None. | Card view edit/delete actions are not permission-gated while table actions mostly are. | Add pagination, enforce permissions consistently in card view, and visually flag debt/VIP/pending sync in both views. |
| Patient create/edit | Partial | Dialog supports file number, full name, phone, WhatsApp, email, birth date, gender, status, city, notes, and tags; create success opens profile from list. | Missing address, occupation, marital status, referral source, branch, clinic, avatar upload, and medical history during create. | File number placeholder says auto-generated offline. | Client validation only checks full name and phone required; email and birth date are plain text with no client validation. | Add full spec fields, date picker, phone/email validators, duplicate file-number feedback, and optional medical history section in create/edit. |
| Patient profile | Partial | Profile header shows avatar initial, name, file number, status, phone/WhatsApp buttons, balance, next appointment, edit, add visit, add appointment, add payment, upload file. Tabs include all 13 requested labels; Overview, Dental Chart, Visits, Notes, and Timeline have real content. | Appointments, Treatment Plans, Payments, Invoices, Images and X-rays, Prescriptions, Lab Works, and Consent Forms tabs are not implemented. | Phone/WhatsApp actions, add appointment, add payment, upload file, treatment plan, and recent images are placeholders. | Profile is visually useful but not yet the central enterprise workflow promised by the spec. | Wire each tab to its module provider, add real quick actions, and preserve tab child state beyond selected index. |
| Medical history UI | Partial | Medical history form supports allergies, chronic diseases, medications, surgeries, diabetes, hypertension, heart disease, smoker, and notes; view/update permissions are used. | Pregnancy status is missing; no structured chips/multi-select; no validation; no create-form integration. | CSV text fields stand in for structured arrays. | Reinitialization from updated patient data may be weak because controllers are initialized only in `initState`. | Add pregnancy status, structured repeatable fields, validation, and refresh-safe controller state. |
| Localization | Partial | Patient list/profile/form/timeline labels exist in English and Arabic ARB files; many patient strings use `AppLocalizations`. | Some Arabic report-era keys contain mojibake in unrelated report strings; backend medical alert labels are English literals. | Placeholder copy is localized as a generic module message. | Backend-provided alert labels such as Diabetes/Hypertension are not localized before display. | Return alert type/code from backend and localize labels on the client, or provide localized API labels by locale. |
| Tests | Partial | Backend `PatientsModuleTest` covers create/search/view/update/delete, create permission, hidden financial fields, branch/tag/inactive filters, timeline audit, and audit delete. | No Flutter patient list/profile/form tests; no local data source tests; no tests for doctor filter, debt filter, sorting, real summary values, timeline payment/invoice events, or offline sync. | Laravel example tests remain elsewhere. | Current tests would not catch the debt filter stub or summary placeholders. | Add focused backend tests for all spec filters/sorts and real summary/timeline data; add Flutter widget/provider tests for list, profile, forms, permissions, and offline behavior. |

## Patient Profile Quality Review

The profile is a usable clinical shell, but it is not yet the full patient-centered workflow described by the spec. Header basics are present: avatar initial, name, file number, status badge, phone/WhatsApp buttons, balance, next appointment, and quick action buttons.

Quality gaps:
- Phone and WhatsApp quick actions show placeholder toast instead of dialing/opening WhatsApp.
- Add visit is wired to the visit dialog; add appointment, add payment, and upload file are placeholders.
- Only Overview, Dental Chart, Visits, Notes, and Timeline tabs have meaningful content.
- The other required tabs are placeholder empty states.
- Financial summary is a single balance line, not a full receivables/payment view.
- Medical alerts are visible and highlighted, but backend labels are English literals.
- Avatar uses the first letter only; `avatar_file_id` is not rendered.
- The selected tab index is kept, but tab child state preservation is not clearly implemented.

## Timeline Readiness

Timeline is partially ready. Backend timeline combines:
- Patient audit logs
- Dental chart tooth events
- Appointments
- Visits

Not ready for full spec coverage:
- Payments
- Invoices
- Uploaded files
- Prescriptions
- Lab works
- Notes
- Consent forms
- Patient creation as a first-class typed timeline item instead of generic audit formatting

Data model issue:
- Backend emits string IDs such as `visit-1`, but Flutter parses timeline IDs as `int`, collapsing those IDs to `0`.

## Financial Summary Readiness

Financial readiness is partial:
- `PatientResource.balance` calculates unpaid/partially paid invoice remaining amount when the user has `patients.financial.view`.
- `has_debt` is derived from balance in resources.
- Profile header and overview can display balance.

Not ready:
- `GET /api/patients/{uuid}/summary` returns hard-coded financial summary values.
- `GET /api/patients?has_debt=true` is stubbed to return no patients.
- Debt amount sorting is not implemented.
- Profile Payments and Invoices tabs are placeholders.
- No frontend provider consumes the patient summary endpoint.

## Offline Sync Readiness

Offline readiness is a prototype, not production-ready:
- Local SQLite exists for IO platforms with a `patients` payload table, `patient_tags`, and `patient_sync_queue`.
- Repository can create/update/delete locally when offline and mark rows with pending sync status.
- Local temporary file numbers are generated and local duplicate file numbers are avoided.
- Patient list/profile show pending sync badges.

Missing pieces:
- No process drains `patient_sync_queue`.
- Backend sync endpoints are skeleton 501 responses.
- No conflict resolver for patient records.
- Patient update requests do not validate or compare `sync_version`.
- Local tables do not fully mirror `patients`, `patient_medical_histories`, and `patient_tag_links` as normalized tables.
- Offline-created tags are not queued for backend creation.
- Web/stub local storage is in memory only.

## Search/Filter Quality

Implemented well enough for basic use:
- Combined search by name, phone, WhatsApp, and file number.
- Separate phone and file number filters.
- Status, branch, tags, inactive days, sort, table/card toggle.

Weak or broken:
- Doctor filter exists in Flutter query/UI but backend ignores it.
- Debt filter exists in UI/backend but backend forces no matches.
- `last_visit` and `debt_amount` sort values are accepted but use `updated_at`.
- No phone normalization, fuzzy matching, or search highlighting.
- No frontend pagination controls, while backend returns paginated patient data.

## Form Validation Review

Backend validation is better than frontend validation:
- Backend validates required full name and phone, unique file number, email format, birth date not in future, gender/status enums, tags, and medical history arrays.
- Frontend validates only full name and phone required.

Missing frontend validation:
- Email format
- Birth date format and future-date prevention
- Phone and WhatsApp format
- File number duplicate feedback before online submit
- Required branch/clinic if the enterprise workflow needs them
- Max length constraints
- Structured validation for medical history arrays

Missing fields in create/edit:
- Address
- Occupation
- Marital status
- Referral source
- Branch
- Clinic
- Avatar upload
- Pregnancy status
- Medical history during initial patient creation

## Missing Enterprise Features

- Clinic/branch tenant isolation and scoped uniqueness rules
- Doctor filter and doctor access scoping
- Real debt filtering and debt sorting
- Patient summary backed by real visits, appointments, treatment plans, images, invoices, and payments
- Full timeline across payments, invoices, files, prescriptions, lab works, notes, consent forms
- Full offline sync replay, pull, conflict resolution, and sync audit
- Patient merge/duplicate detection
- Advanced search normalization for phone numbers and multilingual names
- Patient consent/privacy controls
- Patient document/avatar integration
- Bulk import/export
- Full audit view for patient changes
- Pagination UI and saved filter views
- Rich medical alerts with severity, codes, and localization
- Insurance/guarantor/emergency contact fields if required for enterprise clinics

## Files Inspected

Spec:
- `dental_codex_specs/PATIENTS_MODULE.md`

Backend:
- `backend/routes/api.php`
- `backend/routes/sync.php`
- `backend/app/Models/Patient.php`
- `backend/app/Models/PatientMedicalHistory.php`
- `backend/app/Models/PatientTag.php`
- `backend/app/Enums/PatientGender.php`
- `backend/app/Enums/PatientStatus.php`
- `backend/app/Http/Controllers/Api/PatientController.php`
- `backend/app/Http/Controllers/Api/PatientTagController.php`
- `backend/app/Http/Controllers/Api/SyncSkeletonController.php`
- `backend/app/Http/Requests/Patients/StorePatientRequest.php`
- `backend/app/Http/Requests/Patients/UpdatePatientRequest.php`
- `backend/app/Http/Requests/Patients/UpdateMedicalHistoryRequest.php`
- `backend/app/Http/Requests/Patients/StorePatientTagRequest.php`
- `backend/app/Http/Resources/PatientResource.php`
- `backend/app/Http/Resources/PatientMedicalHistoryResource.php`
- `backend/app/Http/Resources/PatientTagResource.php`
- `backend/app/Services/Patients/PatientService.php`
- `backend/app/Policies/PatientPolicy.php`
- `backend/app/Support/Permissions/PermissionKey.php`
- `backend/app/Support/ApiResponse.php`
- `backend/app/Http/Middleware/EnsurePermission.php`
- `backend/database/migrations/2026_05_14_010000_create_patients_table.php`
- `backend/database/migrations/2026_05_14_010001_create_patient_medical_histories_table.php`
- `backend/database/migrations/2026_05_14_010002_create_patient_tags_table.php`
- `backend/database/migrations/2026_05_14_010003_create_patient_tag_links_table.php`
- `backend/tests/Feature/PatientsModuleTest.php`

Frontend:
- `lib/features/patients/data/models/patient_model.dart`
- `lib/features/patients/data/models/patient_medical_history_model.dart`
- `lib/features/patients/data/models/patient_summary_model.dart`
- `lib/features/patients/data/models/patient_tag_model.dart`
- `lib/features/patients/data/models/patient_timeline_item_model.dart`
- `lib/features/patients/data/models/patient_list_query.dart`
- `lib/features/patients/data/datasources/patients_remote_data_source.dart`
- `lib/features/patients/data/datasources/patients_local_data_source.dart`
- `lib/features/patients/data/datasources/patients_local_data_source_io.dart`
- `lib/features/patients/data/datasources/patients_local_data_source_stub.dart`
- `lib/features/patients/data/repositories/patients_repository.dart`
- `lib/features/patients/domain/entities/patient.dart`
- `lib/features/patients/presentation/providers/patients_providers.dart`
- `lib/features/patients/presentation/pages/patients_list_page.dart`
- `lib/features/patients/presentation/pages/patient_profile_page.dart`
- `lib/features/patients/presentation/widgets/patient_form_dialog.dart`
- `lib/features/patients/presentation/widgets/medical_history_form.dart`
- `lib/features/patients/presentation/widgets/patient_timeline_widget.dart`
- `lib/features/patients/presentation/widgets/patient_status_badge.dart`

Shared/support:
- `lib/core/api/endpoints.dart`
- `lib/core/api/api_client.dart`
- `lib/core/api/api_response.dart`
- `lib/core/network/connectivity_service.dart`
- `lib/core/permissions/permission_keys.dart`
- `lib/core/localization/l10n/app_en.arb`
- `lib/core/localization/l10n/app_ar.arb`
- `lib/shared/widgets/permission_gate.dart`
- `lib/shared/widgets/app_table.dart`
- `lib/core/utils/validators.dart`
- Existing Flutter tests under `test/`

## Recommended Improvements

1. Replace the `has_debt` stub with invoice balance filtering and implement `debt_amount` sorting.
2. Implement doctor filtering explicitly, either by assigned doctor, recent visit doctor, appointment doctor, or documented business rule.
3. Make patient summary real and add a frontend `patientSummaryProvider`.
4. Convert timeline item IDs to strings and add typed timeline resources/events for all modules in the spec.
5. Build real profile tabs for Appointments, Treatment Plans, Payments, Invoices, Images and X-rays, Prescriptions, Lab Works, and Consent Forms.
6. Wire profile quick actions to real dialogs/routes with correct permissions.
7. Add a sync worker that drains the SQLite queue and uses authenticated sync APIs with conflict handling.
8. Add `sync_version` validation/conflict checks to patient update and medical history update.
9. Expand create/edit forms to all specified fields and add client-side email, phone, date, and length validation.
10. Add frontend patient tests plus backend tests for debt filter, doctor filter, sort behavior, real summary values, and full timeline event coverage.
