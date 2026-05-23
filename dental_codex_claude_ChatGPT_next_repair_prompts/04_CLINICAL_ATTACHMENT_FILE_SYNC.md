# Prompt 04 — Clinical Attachment File/Blob Sync

## Mandatory Rules
- Read this entire prompt before editing.
- Do NOT skip any requirement.
- Be extremely careful and verify every item before finishing.
- Keep the change set small, focused, and limited to this prompt only.
- Reuse the existing architecture, naming, patterns, widgets, providers, services, repositories, permissions, routes, API contracts, and tests.
- Do NOT implement unrelated features.
- Do NOT do broad refactors unless this prompt explicitly asks for them.
- Do NOT create fake APIs, fake records, fake sync behavior, dummy data, fake UI workflows, or placeholder-only implementations.
- If a dependency/API/model/table is missing, either implement the real minimal contract required by this prompt or leave a precise TODO with the exact blocker and report it.
- Preserve existing working behavior.
- Preserve pending local offline changes and never overwrite pending/conflict/failed rows unless this prompt explicitly asks for conflict handling.
- After implementation, run the requested validation commands.
- Final response must include:
  1. Files changed.
  2. What was completed.
  3. What was intentionally not changed.
  4. Remaining TODOs/placeholders and exact reasons.
  5. Validation results.
  6. Remaining risks.

## Goal
Implement real sync support for clinical attachments/images/X-rays created offline.

## Current Known Gap
`dental_chart_local_data_source_io.dart` contains TODO to enqueue clinical attachment push after sync API supports file upload metadata/blob handling.

## Required Work
1. Inspect clinical attachment model/resource/controller/service, local attachment table, sync outbox, file upload/download APIs, and storage abstraction.
2. Implement a real safe contract for metadata sync, file/blob upload retry, pending file state, failed upload state, server acknowledgement, and local record update.
3. Support linking attachments to patient, tooth_number, surface, visit_uuid/visit_id, treatment_plan, and dental_chart_item where available.
4. Offline-created files must remain pending until connectivity exists.
5. Do NOT fake uploads or mark records synced before backend confirmation.

## Validation
```bash
flutter analyze
flutter test
php artisan test --filter=DentalChart
php artisan test --filter=SyncInfrastructure
vendor/bin/pint --test on changed backend files
```

## Final Report Extra Requirements
Include queue behavior, retry behavior, failure behavior, and large file risks.
