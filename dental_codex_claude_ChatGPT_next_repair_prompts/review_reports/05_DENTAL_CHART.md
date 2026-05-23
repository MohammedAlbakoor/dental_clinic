# Batch 05 - Dental Chart / Odontogram Module Review

Scope reviewed:
- Flutter dental chart feature under `lib/features/dental_chart/`
- Visit tooth selection and visit-to-chart linkage under `lib/features/visits/`
- Patient profile embedding of the Dental Chart tab
- Laravel dental chart models, migrations, controller, requests, resources, service, routes, config, permissions, and tests
- Compared against `dental_codex_specs/DENTAL_CHART.md`

No application code was modified. No tests were executed; existing tests were inspected.

## Review Matrix

| Area | Status | Implemented | Missing | Temporary/Placeholder | Problems | Suggestions |
| --- | --- | --- | --- | --- | --- | --- |
| Module reality | Partial | This is a real module: backend tables, CRUD APIs, tooth events, visit integration, Flutter providers, repository, local cache, interactive odontogram, side panel, and tests exist. | Full clinical integration with files/images, treatment plans, invoices, reports, prescriptions, lab works, and advanced tooth history is not complete. | Several side-panel and toolbar actions show placeholder toasts or placeholder text. | The module is not a static drawing, but it is not yet the central clinical feature promised by the spec. | Treat current module as a solid MVP foundation and schedule a second pass for integrations and advanced chart UX. |
| Dental chart UI | Partial | `DentalChartTab` is embedded in patient profile and shows toolbar, full odontogram, and right side panel. | No standalone full page route; no compact overview summary; no responsive redesign for narrow widths. | Related side-panel sections use placeholder text. | Chart is wrapped in an `AppCard` and a fixed 390px side panel, which may be cramped on small screens. | Add a responsive layout that collapses the side panel to a drawer/bottom sheet and optionally shows a mini chart on patient overview. |
| Odontogram rendering | Partial | Custom painter draws upper/lower teeth, root guides, FDI-style permanent and deciduous tooth numbering, condition colors, labels, selected highlight, and pending/conflict markers. | Tooth shapes are simplified rectangles with root strokes, not clinical tooth morphology; no arch labels, no quadrant labels, no periodontal/bone layer. | None. | Visuals are clear but simplified for real clinical odontogram usage. | Redesign painter around anatomically meaningful tooth/surface regions while keeping current model contract. |
| Permanent and deciduous support | Pass with gaps | Permanent teeth 18-28 and 48-38 and deciduous teeth 55-65 and 85-75 are available through dentition selector. | No mixed dentition mode; no validation of tooth number against selected dentition. | None. | Backend accepts arbitrary `tooth_number` up to 8 chars, so invalid tooth numbers can be stored. | Add tooth-number validation per dentition and a mixed dentition view for pediatric workflows. |
| Tooth selection and interactions | Partial | Click/tap selects teeth; provider supports multi-select; adding diagnosis/treatment loops over selected teeth; hover changes stroke; selected tooth pulses/zooms. | No keyboard navigation, lasso/range selection, long-press behavior, accessible semantics, or explicit clear-selection command. | None. | Side panel shows only `selectedTeeth.last` details when multiple teeth are selected, so multi-select context is shallow. | Add selection controls, clear action, keyboard/semantic support, and a multi-tooth side panel mode. |
| Hover behavior and tooltip | Partial | Hover tooltip shows tooth number/name, current condition, status, last treatment, last visit date, doctor, and follow-up warning. Widget tests cover hover details. | Tooltip labels are hard-coded English and not localized; touch devices have no equivalent; doctor is only an ID; last visit uses item `updatedAt`, not actual last visit. | None. | Tooltip can be clinically misleading because "last visit" is not derived from visit data. | Localize tooltip text, use actual tooth event/visit data, and support tap/long-press details on touch. |
| Tooth surface support | Partial | Backend, config, visit teeth, Flutter models, item dialog, and painter support the required surface names: occlusal, mesial, distal, buccal, lingual, cervical, root. | Only one surface per chart item; no multi-surface restoration; no per-surface condition state; no MOD/MODB shorthand; no surface-specific hit targets. | Surface rendering is small colored dots, not real tooth-surface areas. | Single-surface model is too limiting for restorations and periodontal findings. | Model surfaces as a list or child table and render distinct anatomical surface regions per tooth. |
| Tooth conditions | Pass with gaps | All spec condition codes are present in `backend/config/dental_chart.php` and duplicated as offline defaults in Flutter repository. | No settings UI or database-backed condition catalog; labels come from backend config in English. | Flutter offline defaults duplicate backend config. | Duplicated condition definitions can drift between backend and frontend. | Cache condition definitions from backend and add an admin settings screen for condition labels/colors. |
| Status colors | Partial | Default clinical color groups exist in backend config and API metadata; UI uses item/condition color and displays condition list swatches. | Colors are not configurable from settings as required; no contrast validation; no legend in main chart toolbar. | Static config acts as the only configuration source. | Offline defaults duplicate backend colors; hard-coded conflict/pending marker colors use raw Fluent `Colors`. | Move color settings to persisted config, expose an editable legend, and keep one source of truth. |
| Right side panel | Partial | Shows selected tooth, current status, current problems, planned treatments, previous treatments, quick actions, condition list, tooth timeline, notes, and sync conflict state. | Missing real related images/X-rays, related appointments/visits, related treatment plan items, tooth financial summary, and print tooth report. | Related files, related visits, related plans, tooth finance, image/X-ray, treatment plan, and invoice actions are placeholders. | The panel includes required headings but not the actual linked data behind many headings. | Back side-panel sections with real providers and links to visit, asset/file, accounting, and treatment plan modules. |
| Quick actions | Partial | Add problem, add treatment, add note, mark completed, delete item, and multi-tooth add are functional. | Add image/X-ray, add to treatment plan, create invoice item, and print tooth report are missing. | Print/export, image/X-ray, treatment plan, and invoice actions show placeholder toasts. | Create/update actions do not let users choose visit, doctor, treatment plan item, or amount from the UI. | Extend dialogs with visit/doctor/context pickers and route placeholder actions to real module dialogs. |
| Timeline support | Partial | `tooth_events` table, timeline API, provider, side-panel timeline, and patient timeline integration exist. Chart create/update/delete and visits create timeline events. | No image/X-ray file payload, no event attachments, no event detail page, no timeline filters, no typed display labels/icons. | Offline event creation is queued locally but not replayed. | Tooth timeline displays raw event type strings and basic notes/date only. | Add typed timeline resource with display metadata, file links, visit links, doctor names, cost, and event filters. |
| Visit linking | Partial | Visits have `visit_teeth`; visit completion creates completed `dental_chart_items`; tooth events include `visit_id`; patient timeline includes dental chart treatment events. | Side panel does not load related visits; chart item dialogs do not choose/link a visit; visit form uses a separate simplified mini odontogram. | Visit linked workflow buttons for images/prescriptions/invoices/payments are placeholders. | Visit completion creates new chart items rather than resolving/updating planned items, so duplicate records can accumulate. | Link completed visits to planned chart items and show related visit cards in the tooth panel. |
| Treatment linking | Problem | `dental_chart_items` and invoice items include `treatment_plan_item_id` fields. | No treatment plan module/tables/API/UI were found; chart UI cannot add to treatment plan; backend request does not validate the referenced ID. | Add to treatment plan button is a placeholder. | Current treatment-plan support is only an integer field with no referential integrity. | Implement treatment plans before exposing the action, and add FK validation or UUID resolution for plan items. |
| Images/X-rays support | Problem | `tooth_events` allows `image` and `xray` event types. | No file/image ID field on `tooth_events`; no dental image model, upload workflow, thumbnail display, X-ray viewer, or tooth/file relation. | Add image/X-ray button and related files section are placeholders. | Event types alone are not enough to support clinical image history. | Add tooth-file association, image metadata, thumbnails, viewer, and upload flow tied to assets/files. |
| Financial linking | Partial | `tooth_events.amount` exists; invoice items have `tooth_number`; side panel has tooth finance section. | No actual tooth financial summary query; create invoice item is placeholder; chart items are not linked to invoice items. | Tooth finance and create invoice item are placeholders. | Financial readiness is metadata-level only from the chart side. | Add tooth-level invoice/payment aggregation and create-invoice-item workflow from selected chart item/treatment. |
| Backend database structure | Partial | `dental_chart_items` closely matches spec and includes patient, tooth, dentition, surface, condition, status, severity, color, notes, visit, treatment plan item, doctor, created/updated by, soft delete, sync version. `tooth_events` closely matches event spec. | `visit_id`, `doctor_id`, and `treatment_plan_item_id` are unsigned integers without FK constraints; no event attachment/file fields; no sync conflict table. | None. | Weak referential integrity will allow orphan links. | Add FKs or UUID-based link tables, plus sync conflict/audit tables for offline device conflicts. |
| Backend APIs | Pass with gaps | Spec routes exist: chart show, create item, update item, delete item, tooth timeline, create tooth event, conditions. Routes use the requested permissions. | No print/report endpoints; no bulk create/update endpoint; no linked data endpoints for tooth panel. | None. | `show` does not validate query filter values; invalid dentition/status values simply filter to no data. | Validate chart query params and add bulk operations for multi-tooth actions. |
| Backend validation | Partial | Store/update validate dentitions, surfaces, condition codes, statuses, severities, colors, notes, and sync version. Tooth events validate event type, old/new values, amount, and notes. | Tooth number is not validated against FDI ranges; visit/doctor/treatment plan IDs are not checked with `exists`; color is any short string, not a color rule. | None. | Invalid linked IDs and tooth numbers can be stored. | Add custom tooth-number rule, FK existence checks, and color format validation. |
| Backend service behavior | Partial | Service creates chart items, auto-fills color, records events, increments sync version, soft-deletes, and records audit logs. | No merge/update semantics for existing tooth status; no plan-to-completion workflow; no branch/clinic scoping. | None. | Update always records `status_change` even if condition/notes changed; delete logs item after soft delete with limited event semantics. | Record more precise event types and enforce scoped access in service/query layer. |
| Offline readiness | Partial | Flutter has SQLite local data source for chart items, events, conditions, a sync queue, pending statuses, and conflict storage. Repository handles offline create/update/delete/event and online 409 conflicts. | No queue drain/replay; backend sync endpoints are skeleton; no automatic pull/merge; no UI to resolve conflicts beyond showing server conflict info. | Local sync queue is unused by a worker. | Offline writes can be stored but not synchronized later in the current implementation. | Implement sync worker, conflict resolution UI, and authenticated backend sync APIs before calling offline support complete. |
| Permissions | Pass with gaps | Backend and Flutter define `dental_chart.view`, create, update, delete, history.view, and print. Routes and UI gates use these permissions. | No branch/clinic/doctor scope enforcement; policies are present but route middleware does most enforcement. | None. | Permission denial in provider returns empty chart data, then UI infers access denied from empty conditions. | Use explicit forbidden states and add tenant/branch/doctor access rules. |
| Localization and RTL | Partial | Main UI strings are localized in English and Arabic; layout uses Fluent and directional widgets in many places. | Odontogram tooltip strings and tooth names are hard-coded English; CustomPainter uses fixed LTR tooth order and `TextDirection.ltr`; backend condition labels are English config values. | None. | RTL compatibility is incomplete for the chart canvas and tooltip content. | Localize tooth names/tooltips/condition labels and decide whether the odontogram should mirror or keep FDI clinical orientation in RTL. |
| Tests | Partial | Backend feature tests cover conditions, item CRUD, sync conflict, tooth events, patient timeline, delete audit, create permission, and history permission. Flutter widget tests cover hit testing and hover tooltip. Visit tests cover visit-to-chart completion. | No tests for deciduous layout, surface marks, multi-select add, side-panel placeholders, local offline queue, conflict UI, invalid tooth validation, or responsive behavior. | None. | Existing tests do not catch missing linked modules or advanced UX gaps. | Add widget/provider/local datasource tests and backend tests for validation, linked IDs, and timeline event richness. |

## Whether Module Is Real Or Placeholder

The module is real for core dental charting:
- Real Flutter chart tab and custom-painted odontogram.
- Real condition catalog and status colors.
- Real backend tables and APIs.
- Real chart item create/update/delete.
- Real tooth events and tooth timeline.
- Real visit completion integration that writes dental chart items.
- Real sync-version conflict detection on chart item update.
- Real tests for backend chart flow and basic odontogram UI.

It is placeholder or incomplete for advanced clinical integration:
- Print/export.
- Add image/X-ray.
- Related images/files list.
- Add to treatment plan.
- Treatment plan linking beyond an unvalidated ID.
- Create invoice item from tooth/chart.
- Tooth financial summary.
- Related visits/appointments side-panel section.
- Full offline sync replay.
- Settings-configurable colors.

## UX Quality Review

Strengths:
- The chart is visible directly in the patient profile Dental Chart tab.
- Permanent/deciduous selector, status filter, show-history toggle, add diagnosis, add treatment, and print/export buttons are present.
- Tooth selection and hover feedback are clear.
- Selected teeth pulse and enlarge subtly.
- Pending sync and conflict markers are visible on teeth and item tiles.
- Side panel is clinically organized around current problems, planned work, previous work, actions, notes, conditions, and timeline.

Weaknesses:
- The odontogram is visually simplified and looks more like a custom diagram than a clinical odontogram.
- Tooltip content is partially derived from chart item metadata instead of true visit/timeline data.
- Side panel uses placeholder text for several spec-critical sections.
- Multi-select is useful for adding a condition, but details still focus on only the last selected tooth.
- No explicit legend for status color meanings in the main view.
- No touch equivalent for hover details.
- The fixed side panel and chart minimum width can create cramped layouts.
- Print/export looks available but only shows a placeholder toast.

## Data Structure Quality

Good:
- `dental_chart_items` matches the spec closely.
- `tooth_events` captures independent tooth timeline events.
- `visit_teeth` supports visit-level tooth data.
- `sync_version` exists for chart items and is checked on update.
- Conditions, surfaces, statuses, severities, dentitions, event types, and status colors are centralized in backend config and exposed through API metadata.

Gaps:
- A chart item supports only one `surface`.
- `visit_id`, `doctor_id`, and `treatment_plan_item_id` are not enforced as foreign keys on dental chart items or tooth events.
- No attachment/file relation exists for image/X-ray events.
- No treatment plan tables or treatment plan item resources were found.
- No uniqueness rule prevents duplicate active records for the same patient/tooth/surface/status/condition.
- Frontend duplicates default condition config for offline use, creating drift risk.
- Public resources expose internal numeric IDs.

## Scalability Review

The current scale profile is acceptable for a small clinic MVP because a single patient has a bounded tooth set. The larger risks are data growth and clinical history quality:
- Tooth events are capped at 100 per tooth in the timeline API, but there is no pagination or cursor for long histories.
- Chart show returns all matching items for a patient and may accumulate duplicates over years.
- Resource serialization can lazy-load patient UUIDs per item unless relationships are preloaded.
- Visit completion appends completed chart items instead of resolving planned items, which can inflate chart item count.
- Offline data stores payload blobs plus a queue, but no queue processor or compaction exists.
- Search/report aggregation over dental findings currently counts all chart items, not necessarily current/latest clinical state.

Scalability improvements:
- Add current-state read models per tooth/surface plus immutable history events.
- Add paginated tooth timelines.
- Add composite indexes for current state queries.
- Preload patient relation or inject patient UUID into chart resources.
- Add archival/history filters beyond `status != historical`.
- Reconcile planned-to-completed records during visit completion.

## Missing Advanced Dental Features

- Anatomical tooth shapes with surface-level hit regions.
- Multi-surface restorations and condition mapping.
- Mixed dentition support.
- Periodontal charting: pocket depth, bleeding, mobility, recession, furcation.
- Occlusion, mobility, eruption, and orthodontic annotations.
- Root/canal-level modeling for endodontics.
- Tooth-specific image/X-ray viewer with before/after comparison.
- Treatment plan visual overlay.
- Clinical severity workflows and escalation.
- Tooth-level cost/invoice/payment aggregation.
- Printable full chart, tooth report, treatment plan report, before/after report, and PDF export.
- Configurable condition/color settings.
- Doctor attribution with names and links.
- Audit/history diff viewer.
- Conflict resolution UI for offline edits.
- Accessibility and keyboard workflows.
- Localized tooth names, tooltip labels, and condition labels.

## Files Inspected

Spec:
- `dental_codex_specs/DENTAL_CHART.md`
- Related references in `dental_codex_specs/VISITS_MODULE.md`, `dental_codex_specs/ACCOUNTING_MODULE.md`, `dental_codex_specs/PROJECT_MASTER_SPEC.md`, and `dental_codex_specs/CODEX_PROMPTS.md`

Frontend dental chart:
- `lib/features/dental_chart/data/models/dental_chart_model.dart`
- `lib/features/dental_chart/data/models/dental_chart_item_model.dart`
- `lib/features/dental_chart/data/models/dental_condition_model.dart`
- `lib/features/dental_chart/data/models/tooth_event_model.dart`
- `lib/features/dental_chart/data/datasources/dental_chart_remote_data_source.dart`
- `lib/features/dental_chart/data/datasources/dental_chart_local_data_source.dart`
- `lib/features/dental_chart/data/datasources/dental_chart_local_data_source_io.dart`
- `lib/features/dental_chart/data/datasources/dental_chart_local_data_source_stub.dart`
- `lib/features/dental_chart/data/repositories/dental_chart_repository.dart`
- `lib/features/dental_chart/domain/entities/dental_chart.dart`
- `lib/features/dental_chart/presentation/providers/dental_chart_providers.dart`
- `lib/features/dental_chart/presentation/widgets/dental_chart_tab.dart`
- `lib/features/dental_chart/presentation/widgets/odontogram_chart.dart`

Frontend related:
- `lib/features/patients/presentation/pages/patient_profile_page.dart`
- `lib/features/visits/presentation/widgets/visit_teeth_mini_odontogram.dart`
- `lib/features/visits/presentation/widgets/visit_form_dialog.dart`
- `lib/features/visits/data/models/visit_tooth_model.dart`
- `lib/core/api/endpoints.dart`
- `lib/core/permissions/permission_keys.dart`
- `lib/core/localization/l10n/app_en.arb`
- `lib/core/localization/l10n/app_ar.arb`

Backend:
- `backend/config/dental_chart.php`
- `backend/routes/api.php`
- `backend/database/migrations/2026_05_14_020000_create_dental_chart_items_table.php`
- `backend/database/migrations/2026_05_14_020001_create_tooth_events_table.php`
- `backend/database/migrations/2026_05_14_040000_create_visits_table.php`
- `backend/database/migrations/2026_05_14_040001_create_visit_teeth_table.php`
- `backend/app/Models/DentalChartItem.php`
- `backend/app/Models/ToothEvent.php`
- `backend/app/Models/VisitTooth.php`
- `backend/app/Http/Controllers/Api/DentalChartController.php`
- `backend/app/Http/Requests/DentalChart/StoreDentalChartItemRequest.php`
- `backend/app/Http/Requests/DentalChart/UpdateDentalChartItemRequest.php`
- `backend/app/Http/Requests/DentalChart/StoreToothEventRequest.php`
- `backend/app/Http/Resources/DentalChartItemResource.php`
- `backend/app/Http/Resources/ToothEventResource.php`
- `backend/app/Services/DentalChart/DentalChartService.php`
- `backend/app/Services/Visits/VisitService.php`
- `backend/app/Policies/DentalChartPolicy.php`
- `backend/app/Support/Permissions/PermissionKey.php`

Tests:
- `backend/tests/Feature/DentalChartModuleTest.php`
- `backend/tests/Feature/VisitsModuleTest.php`
- `test/dental_chart/odontogram_chart_test.dart`
- `test/visits/visit_teeth_mini_odontogram_test.dart`

## Recommended Redesigns If Needed

1. Redesign the tooth model around current state plus immutable events. Keep `tooth_events` as the timeline source and derive active tooth/surface state from chart items or a read model.
2. Replace single `surface` with multi-surface support. Use either a JSON array, a child table, or one item per surface with a grouped restoration ID.
3. Rework the painter to render anatomical surface regions and allow surface-level click targets.
4. Split the side panel into real data sections with providers: timeline, visits, files/images, treatment plan items, invoices/payments, notes.
5. Implement the integration actions before keeping them visually equal to real actions: add image/X-ray, add to treatment plan, create invoice item, print tooth report.
6. Add a chart color/condition settings module and remove duplicated offline defaults where possible.
7. Add conflict resolution UI that shows local vs server item and lets the user keep local, accept server, or merge fields.
8. Add query validation and FK validation for all linked IDs.
9. Add responsive chart layout for tablet/mobile and support touch details without hover.
10. Add tests for deciduous teeth, surface marks, multi-select, offline queue, conflict UI, invalid tooth numbers, and real related-data sections.

## Recommended Improvements

1. Implement real image/X-ray file linkage, including upload, thumbnail display, and event attachment.
2. Implement treatment plan tables/API/UI before exposing add-to-treatment-plan as a real workflow.
3. Implement tooth financial summary and invoice-item creation from chart/treatment records.
4. Validate FDI tooth numbers by dentition and add mixed dentition support.
5. Add real related visits and appointments in the side panel using `visit_id` and tooth events.
6. Replace placeholder print/export with report generation or hide it until implemented.
7. Add persisted configurable colors and a visible color legend.
8. Use localized labels for tooltip, condition names, event types, statuses, and tooth names.
9. Add backend pagination/cursors for long tooth timelines.
10. Complete offline sync replay against authenticated sync APIs and expose conflict resolution in the chart UI.
