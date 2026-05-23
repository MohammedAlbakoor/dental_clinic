# Batch 06 - Clinical Workflow Review

Scope reviewed:
- Appointments, calendar, scheduling, doctor assignment, chair assignment, waiting list, reminders, repeat flags, and appointment-to-visit flow
- Visits, visit teeth, visit completion, visit-to-dental-chart integration, documentation readiness, and related workflow placeholders
- Treatment plan presence across frontend routes, backend schema/API, dental chart links, accounting links, and patient profile
- Frontend pages, widgets, providers, repositories, models, and local/remote data sources
- Backend routes, controllers, requests, resources, services, models, migrations, config, policies, permissions, and feature tests
- Compared against `dental_codex_specs/APPOINTMENTS_MODULE.md`, `dental_codex_specs/VISITS_MODULE.md`, `dental_codex_specs/DENTAL_CHART.md`, `dental_codex_specs/EMPLOYEES_DOCTORS_MODULE.md`, and `dental_codex_specs/PROJECT_MASTER_SPEC.md`

No application code was modified. No tests were executed; existing tests were inspected.

## Review Matrix

| Area | Status | Implemented | Missing | Temporary/Placeholder | Problems | Suggestions |
| --- | --- | --- | --- | --- | --- | --- |
| Clinical workflow coverage | Partial | Appointments and visits are real modules with backend APIs, Flutter screens, providers, repositories, local caches, permissions, audit logs, and tests. Appointment-to-visit and visit-to-dental-chart links exist. | Treatment plans, prescriptions, clinical files/images, lab works, consent forms, and full accounting/payment workflows are not clinically integrated. | Patient profile tabs and several visit/detail actions use generic placeholders. | The workflow supports a small-clinic MVP but is not yet the enterprise clinical workflow promised by the specs. | Treat appointments and visits as foundations; prioritize treatment plans and linked clinical artifacts before expanding UI breadth. |
| Appointments backend schema | Pass with gaps | `appointments` includes uuid, clinic/branch, patient, doctor, chair, visit, title, type, start/end, status, confirmation, color, notes, reminder, waiting-list, emergency, repeat, soft delete, and sync version. `appointment_status_logs` exists. | `doctor_id`, `chair_id`, `branch_id`, `clinic_id`, and `visit_id` are not enforced with full foreign keys to real scheduling resources; no recurrence expansion table. | None. | Public resources expose numeric IDs, and weak referential integrity allows orphan doctor/chair/visit links. | Add FKs or UUID link resolution, introduce a real chair/resource model, and normalize recurring appointment instances. |
| Appointment APIs and permissions | Pass with gaps | Required APIs exist for list, create, show, update, delete, confirm, cancel, reschedule, and calendar availability. Routes use appointment permissions. | No dedicated arrived/no-show/start-treatment/complete status actions; no reminder-send API; no WhatsApp integration API; no recurring-instance operations. | WhatsApp shortcut is only a toast in Flutter. | Confirm uses update permission rather than a dedicated confirm permission, and status changes can be made through generic update. | Add explicit workflow transition endpoints and enforce allowed status transitions. |
| Scheduling conflict prevention | Partial | Backend rejects overlapping appointments for the same doctor or chair and blocks bookings outside configured working hours. Frontend local datasource detects doctor/chair overlap offline. | Conflict checks do not validate doctor existence, chair existence, branch scope, doctor-specific working hours, chair maintenance/down time, leave/absence, or cross-branch doctor travel. | Conflict review UI is only a confirmation prompt or pending/conflict chip, not a review screen. | Availability and conflict logic use global working hours from config, not `doctor_working_hours`. | Move scheduling rules into a dedicated scheduler service using doctor working hours, branch calendars, chair/resource calendars, leave, holidays, and maintenance. |
| Calendar availability | Partial | `/api/calendar/availability` returns working hours, slots, and busy appointments. Frontend has an availability provider. | The calendar board does not visibly consume returned availability slots; no unavailable-slot shading, no doctor/chair-specific calendars, no holiday/leave awareness. | Offline availability returns a static empty model. | Availability can mark slots available without a selected doctor or chair, because it uses generic filters and global hours. | Render availability state in the board and require explicit resource context for bookability decisions. |
| Calendar frontend UX | Partial | Day, week, and month views exist. Day view can group by doctor or chair. It has today navigation, today indicator, tooltip, click-to-open detail panel, double-click slot creation, drag/drop reschedule, resize handle, status colors, waiting list panel, and filters. | No true multi-resource schedule from doctor/chair master data; no real availability overlay; no keyboard scheduling; no compact mobile calendar; no recurrence management; no appointment density handling beyond month `+N`. | Related visits and financial summary in detail panel are placeholders. | Time grid hard-codes 08:00-18:00 and 30-minute hour cells instead of using returned working hours. Doctor/chair filters are raw numeric text boxes. | Load doctors/chairs into pickers, drive grid hours from availability, add unavailable-slot styling, and add workflow buttons for arrived/no-show/in-treatment/completed. |
| Appointment creation and rescheduling | Partial | Create/edit dialog covers patient UUID/name, doctor ID, chair ID, branch ID, dates/times, type, status, reminder, repeat rule, waiting-list flag, emergency flag, notes, and internal notes. Reschedule dialog supports doctor/chair/branch changes and notes. | No patient search/autocomplete, no doctor/chair pickers, no treatment-plan or invoice link, no recurrence builder, no reminder channel choice, no validation preview before save. | Repeat rule is a raw text field. | User can type invalid doctor/chair IDs that pass frontend validation until backend; chair IDs are not backed by real chair resources. | Replace raw ID fields with searchable resource selectors and add a conflict/availability preview before saving. |
| Waiting list and emergency flow | Partial | Waiting-list and emergency flags are stored, shown in the waiting-list panel, and excluded from conflict blocking. Emergency appointments get badges/icons. | No promotion workflow from waiting list into an available slot; no triage priority/order; no automated reminders or patient contact actions. | Waiting-list panel is a simple list. | `appointment_type = waiting_list` and `is_waiting_list` can diverge. | Add a waiting-list workflow with priority, requested windows, drag-to-slot promotion, and consistent type/flag semantics. |
| Reminder and WhatsApp workflow | Problem | `reminder_at` field exists and appears in create/detail UI. WhatsApp shortcut button exists. | No notification jobs, reminder status logs, reminder channels, message templates, send history, or WhatsApp deep link/API. | WhatsApp shortcut only shows a placeholder toast. | Users can believe reminder/WhatsApp workflow is operational when it is not. | Hide or label placeholder actions until notifications are implemented, then add reminder queue, delivery state, and templates. |
| Doctor assignment | Partial | Appointments and visits require/store `doctor_id`; visits inherit doctor from linked appointment; doctor CRUD exists with color and working-hour table. Doctor filters and doctor columns exist. | Scheduling does not use `doctors` table, doctor UUIDs, status, color, or `doctor_working_hours`. Flutter shows raw doctor IDs, not names/colors. | Doctor profile does not show schedule. | A deleted/inactive/nonexistent doctor can be assigned because appointment/visit `doctor_id` is only an integer. | Enforce doctor FK/exists validation, expose doctor pickers, render doctor names/colors, and apply doctor schedules/leave to booking. |
| Chair assignment | Problem | Appointment has `chair_id`; conflict detection blocks overlap on same chair; chair filters and chair columns exist. | No chair model/API, no chair picker, no chair status, no chair branch ownership, no maintenance blackout integration, no FK to assets. | Chair fields are raw numeric inputs/labels. | Assets can categorize dental chairs, but appointment `chair_id` is not tied to assets or a chairs table. | Introduce chairs as schedule resources or bind dental-chair assets to scheduling with availability, branch, status, and maintenance rules. |
| Appointment-to-visit workflow | Partial | Detail panel has Start Visit. It opens the visit form prefilled with patient, doctor, appointment, branch, visit date, and notes. Backend links a visit to appointment and moves appointment to `in_treatment` or `completed`. | No arrived/start-treatment status workflow before visit creation; related visits section does not show actual linked visit; no automatic navigation to created visit from appointment detail. | Related visits section is placeholder text. | Starting a visit relies on patient UUID being present and does not handle walk-ins cleanly from appointment detail. | Add explicit "Arrive", "Start treatment", and "Open linked visit" actions, and render linked visits in the panel. |
| Visit backend schema | Pass with gaps | `visits` and `visit_teeth` match core spec fields, including patient, doctor, appointment, branch, date, chief complaint, diagnosis, treatment done, notes, next visit recommendation, status, soft delete, sync version, and tooth/surface/treatment details. | No images/X-rays, prescriptions, invoice items, payments, consent forms, files, labwork, or treatment-plan item links on visit records. | None. | `doctor_id` is not a FK, and visit teeth delete/recreate on each update, losing per-row continuity. | Add proper clinical artifact relationships and consider stable visit-tooth IDs or diff-based updates. |
| Visit APIs and permissions | Pass with gaps | Required APIs exist for list, create, show, update, delete, and complete. Routes use visit permissions and feature tests cover permission gaps. | No create-from-appointment endpoint, no add-file/prescription/invoice/payment endpoints, no cancel workflow action, no next-appointment suggestion endpoint. | None. | Complete endpoint only accepts clinical notes/treatment done and cannot atomically create invoice/prescription/file/next appointment. | Add workflow endpoints for complete visit with optional clinical artifacts and follow-up appointment creation. |
| Visit UI and documentation form | Partial | Visit list, visit details, patient visits tab, visit form, mini odontogram, tooth editor, status badges, and patient timeline integration exist. Form captures patient, doctor, appointment, branch, date/time, complaint, diagnosis, treatment, notes, teeth, surfaces, before/after condition, treatment code, and next recommendation. | No image/X-ray upload, prescription builder, invoice item editor, payment capture, consent capture, vitals/medical alerts acknowledgement, provider signature, or structured procedure/service catalog. | Add image/X-ray, prescription, invoice item, and payment buttons show placeholder toasts. | Documentation is enough for narrative notes but not audit-grade clinical documentation. | Add structured clinical sections, required completion checks, attachment upload, prescription/invoice widgets, and signature/audit metadata. |
| Visit completion workflow | Partial | Complete action sets status to completed, records tooth treatment events, creates completed dental chart items, updates linked appointment to completed, increments sync version, and invalidates related Flutter providers. | No completion checklist, no required diagnosis/treatment validation, no invoice/payment/prescription creation, no next appointment creation, no treatment-plan progress update. | None. | Completion creates new completed chart items instead of reconciling planned treatments, so clinical duplicates can accumulate. | Complete visits through a transaction that updates treatment plan items, planned chart items, invoice items, prescriptions, and next appointment suggestions. |
| Visit-to-dental-chart integration | Partial | Visit teeth create tooth events on creation and treatment events/chart items on completion. Patient and tooth timelines include these events. | Visit form uses a simplified mini odontogram and does not load current tooth chart state; no linking to existing planned treatment/chart item. | Related files/prescriptions/invoice/payment sections are placeholders. | Visit completion cannot close a planned treatment or treatment plan item because no plan workflow exists. | Let clinicians select planned chart/treatment-plan items during visit documentation and mark them completed during visit completion. |
| Treatment plans | Problem | Navigation label exists; patient overview/tabs mention treatment plans; dental chart and invoice items have `treatment_plan_item_id` fields. | No `treatment_plans` or `treatment_plan_items` migrations, models, APIs, repositories, providers, pages, tests, permissions, or workflow. No treatment plan spec file exists beyond master spec references. | `/treatment-plans` route and patient Treatment Plans tab resolve to placeholder pages; dental chart "add to treatment plan" is placeholder. | Treatment workflow is mostly naming only; integer fields can reference nonexistent plan items. | Implement treatment plans as a first-class module before relying on related IDs: plans, items, statuses, approvals, estimates, phases, payments, visit completion updates, and chart links. |
| Patient profile clinical integration | Partial | Patient profile embeds Dental Chart and Visits tabs and has Add Visit quick action. Header shows next appointment from appointment data and last visit from completed visits. Timeline includes appointments, visits, and tooth events. | Appointments, Treatment Plans, Payments, Invoices, Images/X-rays, Prescriptions, Lab Works, and Consent Forms tabs are placeholders. Add Appointment/Add Payment/Upload File are placeholders. | Multiple profile tabs and quick actions show module placeholder messages. | The profile is not yet the complete clinical cockpit described by specs. | Wire patient-specific appointments, plans, invoices/payments, files, prescriptions, and labwork into the profile. |
| Offline and sync workflow | Partial | Appointment and visit repositories switch online/offline, cache data locally, queue pending operations, detect local appointment conflicts, and mark 409 server conflicts. Pending/conflict badges exist. | No sync queue processor, no retry/replay, no conflict review screen, no server-side sync implementation for these workflows, no offline availability beyond local appointment conflicts. | Backend sync endpoints are skeletons elsewhere; conflict review is represented by chips/payload storage only. | Offline support can store pending work but cannot complete a real sync lifecycle. | Build a sync worker, conflict-resolution UI, and backend sync APIs before claiming offline readiness. |
| Tests | Partial | Backend feature tests cover appointment CRUD/status/conflict/working-hours/availability/permissions and visit create/update/complete/timeline/permissions. Flutter tests cover calendar selection/double-click and mini odontogram tooth selection. | No tests for doctor-specific working hours, chair resource validation, waiting-list promotion, reminders, recurrence, linked visit rendering, treatment plans, visit attachments, invoice/payment/prescription workflows, offline queue replay, or conflict UI. | None. | Existing tests do not catch the biggest enterprise gaps because many related workflows are placeholders. | Add scheduler unit tests, resource calendar tests, integration tests for appointment-to-visit-to-plan-to-invoice, and Flutter provider/widget tests for conflict and placeholder replacement. |
| Enterprise readiness | Problem | Basic branch/clinic fields, permissions, status logs, audit logs, and sync_version fields exist. | No tenant isolation, branch hours, holidays, chair maintenance scheduling integration, doctor leaves, approval workflows, recurrence engine, reminders, treatment-plan approvals, task queues, or operational dashboards for clinical flow. | Several enterprise modules are placeholder routes. | The current workflow is operationally useful but not safe for multi-branch enterprise deployment. | Add scoping, resource calendars, workflow states, audit-grade clinical artifacts, notifications, and reporting before enterprise use. |

## Calendar UX Review

Strengths:
- Real calendar page and board exist for appointments.
- Day, week, and month modes are available.
- Day view can group columns by doctor or chair.
- Double-clicking a slot opens appointment creation.
- Drag/drop reschedules appointments and prompts when a local conflict is detected.
- A resize affordance changes duration by 15 minutes.
- Appointment click opens a side detail panel.
- Hover tooltip shows time/title and doctor/chair.
- Today navigation and today indicator exist.
- Waiting list panel is visible beside the calendar.
- Emergency and pending/conflict indicators are surfaced on cards.

Weaknesses:
- Calendar hours are hard-coded in Flutter to 08:00-18:00 instead of using backend availability.
- Availability provider is loaded but not visibly rendered as available/unavailable slot state.
- Doctor and chair columns are generated from appointment IDs or typed filters, not from real doctor/chair master data.
- Doctor/chair filters are raw numeric text inputs.
- Month view is basic and truncates after three appointments.
- Related visits and financial sections in the appointment detail panel are placeholders.
- There are no explicit arrived, no-show, start-treatment, or complete appointment buttons.
- No keyboard scheduling, resource capacity view, schedule density handling, or mobile-specific layout was found.

## Scheduling Conflicts Review

Implemented:
- Backend conflict logic rejects overlapping appointments where time ranges overlap and either doctor or chair matches.
- Waiting-list appointments are excluded from conflict blocking.
- Cancelled, no-show, and completed appointments do not block new bookings.
- Backend rejects appointments outside global configured working hours.
- Frontend local data sources perform offline doctor/chair overlap checks.
- Reschedule drag/drop prompts when local overlap is detected.
- API update/reschedule uses `sync_version` and returns 409 conflict payloads on stale writes.

Gaps:
- Doctor-specific working hours exist in the HR schema but are not used by scheduling.
- No doctor leave/absence, branch holiday, chair maintenance, chair status, branch hours, or room/resource capacity checks.
- No validation that `doctor_id` maps to an active doctor.
- No validation that `chair_id` maps to an available dental chair.
- No cross-branch rule to prevent a doctor being booked in two branches too close together.
- Conflict review UI is not implemented as a real review/resolve workflow.

Risk:
- The current conflict prevention is adequate for a single-branch MVP with manually managed doctors/chairs. It is not adequate for multi-doctor, multi-chair, multi-branch clinical operations.

## Treatment Workflow Quality

Current quality is low because treatment plans are not implemented as a module.

What exists:
- Appointment type can be `treatment`.
- Visit form records `treatment_done` and per-tooth `treatment_code`.
- Visit completion creates tooth treatment events and completed dental chart items.
- Dental chart items and invoice items include `treatment_plan_item_id`.
- Patient profile and navigation include Treatment Plans labels/routes.

What is missing:
- Treatment plan tables, models, resources, services, controllers, routes, repositories, providers, pages, dialogs, tests, permissions, approvals, phases, statuses, estimates, and patient acceptance.
- No linkage from planned dental chart work to visit completion.
- No plan item progress update from visit workflow.
- No plan-to-invoice flow.
- No treatment plan visual report.

Quality assessment:
- Treatment documentation exists at visit/tooth level.
- Treatment workflow does not exist at plan level.
- Completion currently appends completed chart items and does not reconcile planned treatment.

## Visit Documentation Readiness

Ready:
- Visit date/time, patient, doctor, appointment, branch.
- Chief complaint, diagnosis, treatment done, clinical notes, next visit recommendation.
- Tooth selection through mini odontogram.
- Per-tooth surface, before/after condition, treatment code, and notes.
- Visit status and completion.
- Patient timeline and tooth timeline integration.
- Invoice creation can be launched from visit details with basic prefilled invoice items.

Not ready:
- Images/X-rays upload and viewing.
- Prescription authoring.
- Payment capture inside visit flow.
- Consent forms.
- Lab work requests.
- Clinical file attachments.
- Provider signature/lock after completion.
- Structured services/procedure catalog.
- Required completion checklist.
- Next appointment creation from recommendation.
- Treatment plan item linkage.

Assessment:
- The visit module is documentation-ready for simple notes and tooth-level treatment summaries.
- It is not ready for audit-grade visit closure or complete chairside workflow.

## Missing Enterprise Workflow Features

- Treatment plans with items, phases, approvals, estimates, acceptance, progress, and plan-to-invoice linkage.
- Real chair/resource calendar tied to dental chair assets or a chairs table.
- Doctor schedule enforcement from `doctor_working_hours`.
- Doctor leave, holidays, branch hours, and multi-branch scheduling rules.
- Appointment reminder jobs and delivery tracking.
- WhatsApp template/deep-link/API workflow.
- Waiting-list promotion and priority handling.
- Recurring appointment expansion and exception management.
- Clinical image/X-ray/file upload and associations.
- Prescription builder and medication/instruction templates.
- Lab work requests and tracking.
- Consent form capture.
- Visit completion checklist and clinical lock/signature.
- Conflict resolution screen for offline/server conflicts.
- Sync queue processor and server sync reconciliation.
- Patient-specific appointments tab.
- Patient treatment plan tab.
- Patient invoices/payments/files/prescriptions/labwork tabs.
- Doctor/chair/name/color resource pickers in appointment/visit forms.
- Status transition audit beyond generic update/delete and status logs.

## Files Inspected

Specs:
- `dental_codex_specs/APPOINTMENTS_MODULE.md`
- `dental_codex_specs/VISITS_MODULE.md`
- `dental_codex_specs/DENTAL_CHART.md`
- `dental_codex_specs/EMPLOYEES_DOCTORS_MODULE.md`
- `dental_codex_specs/PROJECT_MASTER_SPEC.md`

Frontend appointments:
- `lib/features/appointments/presentation/pages/appointments_calendar_page.dart`
- `lib/features/appointments/presentation/widgets/appointments_calendar_board.dart`
- `lib/features/appointments/presentation/widgets/create_appointment_dialog.dart`
- `lib/features/appointments/presentation/widgets/reschedule_appointment_dialog.dart`
- `lib/features/appointments/presentation/widgets/appointment_detail_panel.dart`
- `lib/features/appointments/presentation/widgets/waiting_list_panel.dart`
- `lib/features/appointments/presentation/widgets/appointment_status_badge.dart`
- `lib/features/appointments/presentation/providers/appointments_providers.dart`
- `lib/features/appointments/data/models/appointment_model.dart`
- `lib/features/appointments/data/models/appointment_filters.dart`
- `lib/features/appointments/data/models/calendar_availability_model.dart`
- `lib/features/appointments/data/repositories/appointments_repository.dart`
- `lib/features/appointments/data/datasources/appointments_remote_data_source.dart`
- `lib/features/appointments/data/datasources/appointments_local_data_source.dart`
- `lib/features/appointments/data/datasources/appointments_local_data_source_io.dart`
- `lib/features/appointments/data/datasources/appointments_local_data_source_stub.dart`

Frontend visits:
- `lib/features/visits/presentation/pages/visits_list_page.dart`
- `lib/features/visits/presentation/pages/visit_details_page.dart`
- `lib/features/visits/presentation/widgets/visit_form_dialog.dart`
- `lib/features/visits/presentation/widgets/patient_visits_tab.dart`
- `lib/features/visits/presentation/widgets/visit_teeth_mini_odontogram.dart`
- `lib/features/visits/presentation/widgets/visit_status_badge.dart`
- `lib/features/visits/presentation/providers/visits_providers.dart`
- `lib/features/visits/data/models/visit_model.dart`
- `lib/features/visits/data/models/visit_tooth_model.dart`
- `lib/features/visits/data/models/visit_filters.dart`
- `lib/features/visits/data/repositories/visits_repository.dart`
- `lib/features/visits/data/datasources/visits_remote_data_source.dart`
- `lib/features/visits/data/datasources/visits_local_data_source.dart`
- `lib/features/visits/data/datasources/visits_local_data_source_io.dart`
- `lib/features/visits/data/datasources/visits_local_data_source_stub.dart`

Frontend integration:
- `lib/features/patients/presentation/pages/patient_profile_page.dart`
- `lib/features/patients/presentation/widgets/patient_timeline_widget.dart`
- `lib/features/dental_chart/presentation/widgets/dental_chart_tab.dart`
- `lib/core/routing/app_router.dart`
- `lib/core/routing/app_navigation.dart`
- `lib/core/routing/route_names.dart`
- `lib/core/api/endpoints.dart`
- `lib/core/permissions/permission_keys.dart`

Backend appointments:
- `backend/database/migrations/2026_05_14_030000_create_appointments_table.php`
- `backend/database/migrations/2026_05_14_030001_create_appointment_status_logs_table.php`
- `backend/app/Models/Appointment.php`
- `backend/app/Models/AppointmentStatusLog.php`
- `backend/app/Services/Appointments/AppointmentService.php`
- `backend/app/Http/Controllers/Api/AppointmentController.php`
- `backend/app/Http/Requests/Appointments/StoreAppointmentRequest.php`
- `backend/app/Http/Requests/Appointments/UpdateAppointmentRequest.php`
- `backend/app/Http/Requests/Appointments/RescheduleAppointmentRequest.php`
- `backend/app/Http/Requests/Appointments/CalendarAvailabilityRequest.php`
- `backend/app/Http/Requests/Appointments/CancelAppointmentRequest.php`
- `backend/app/Http/Resources/AppointmentResource.php`
- `backend/app/Http/Resources/AppointmentStatusLogResource.php`
- `backend/app/Policies/AppointmentPolicy.php`
- `backend/config/appointments.php`

Backend visits:
- `backend/database/migrations/2026_05_14_040000_create_visits_table.php`
- `backend/database/migrations/2026_05_14_040001_create_visit_teeth_table.php`
- `backend/app/Models/Visit.php`
- `backend/app/Models/VisitTooth.php`
- `backend/app/Services/Visits/VisitService.php`
- `backend/app/Http/Controllers/Api/VisitController.php`
- `backend/app/Http/Requests/Visits/StoreVisitRequest.php`
- `backend/app/Http/Requests/Visits/UpdateVisitRequest.php`
- `backend/app/Http/Requests/Visits/CompleteVisitRequest.php`
- `backend/app/Http/Resources/VisitResource.php`
- `backend/app/Http/Resources/VisitToothResource.php`
- `backend/app/Policies/VisitPolicy.php`
- `backend/config/visits.php`

Backend integration:
- `backend/routes/api.php`
- `backend/app/Http/Controllers/Api/PatientController.php`
- `backend/app/Http/Resources/PatientResource.php`
- `backend/database/migrations/2026_05_14_020000_create_dental_chart_items_table.php`
- `backend/database/migrations/2026_05_14_020001_create_tooth_events_table.php`
- `backend/database/migrations/2026_05_14_050000_create_accounting_tables.php`
- `backend/database/migrations/2026_05_14_061000_create_assets_tables.php`
- `backend/database/migrations/2026_05_14_062000_create_hr_tables.php`
- `backend/app/Models/Doctor.php`
- `backend/app/Models/DoctorWorkingHour.php`
- `backend/app/Http/Controllers/Api/DoctorController.php`
- `backend/app/Http/Resources/DoctorResource.php`
- `backend/app/Support/Permissions/PermissionKey.php`
- `backend/database/seeders/DatabaseSeeder.php`

Tests inspected:
- `backend/tests/Feature/AppointmentsModuleTest.php`
- `backend/tests/Feature/VisitsModuleTest.php`
- `test/appointments/appointments_calendar_board_test.dart`
- `test/visits/visit_teeth_mini_odontogram_test.dart`

## Recommended Improvements

1. Implement treatment plans as a complete first-class module before adding more placeholder plan links.
2. Replace raw doctor/chair numeric fields with searchable pickers backed by real resources and active/status validation.
3. Connect appointment scheduling to `doctor_working_hours`, branch hours, holidays, leave, chair maintenance, and chair availability.
4. Render backend availability in the calendar board and remove hard-coded grid hours.
5. Add explicit appointment workflow transitions: arrived, no-show, in-treatment, completed, confirm, cancel, reschedule.
6. Build waiting-list promotion, priority, and available-slot matching.
7. Replace reminder and WhatsApp placeholders with real notification/template/send tracking workflows or hide them until ready.
8. Make appointment detail load real linked visits, invoices, treatment plan, and patient context.
9. Extend visit completion to update treatment plan items, close planned chart items, create invoices/payments/prescriptions/files, and optionally schedule follow-up.
10. Add clinical documentation attachments: images, X-rays, prescriptions, files, consent forms, and lab requests.
11. Add visit completion checklist, signature/lock behavior, and audit-grade status transitions.
12. Implement sync queue processing and a conflict-resolution UI for offline clinical changes.
13. Add tests for scheduling edge cases, chair/doctor resource validation, visit completion integrations, treatment plans, placeholders, and offline replay.
