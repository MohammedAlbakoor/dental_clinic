# Prompt 14 — Replace Raw UUID/ID Fields with Selectors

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
Replace user-facing raw UUID/ID input fields with searchable selectors.

## Required Work
1. Scan forms for raw branch_id, branch uuid, doctor id, patient uuid, visit uuid, supplier uuid, inventory item uuid, cashbox/bank account ids.
2. Replace with selectors where list/search endpoints exist.
3. Prioritize patients filters/forms, treatment plan forms, appointment filters/forms, accounting forms, inventory/purchase forms, settings branch fields.
4. Preserve payload field names.
5. If no endpoint exists, keep field but add precise TODO and validation.

## Validation
```bash
flutter analyze
flutter test
```

## Final Report Extra Requirements
Include fields converted and fields left as raw input with exact blocker.
