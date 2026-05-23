# Prompt 05 — visit_uuid Clinical Linking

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
Allow clinical records to link to visits using public `visit_uuid`, not only numeric backend `visit_id`.

## Required Work
1. Inspect visit model/resource and clinical attachment/prescription/lab/notes requests, controllers, services, and Flutter workflows.
2. Add support for `visit_uuid` in relevant backend APIs while preserving existing `visit_id` compatibility.
3. Validate visit belongs to same patient and branch/doctor consistency if fields exist.
4. Update Flutter workflows to send visit_uuid where numeric visit_id is unavailable.
5. Remove disabled states caused only by missing visit_id.
6. Add tests proving attachment, prescription, and lab case can link by visit_uuid, and mismatched patient/visit is rejected.

## Validation
```bash
flutter analyze
flutter test
php artisan test --filter=Visits
php artisan test --filter=DentalChart
vendor/bin/pint --test on changed backend files
```

## Final Report Extra Requirements
Include which clinical entities now accept visit_uuid and any remaining limitations.
