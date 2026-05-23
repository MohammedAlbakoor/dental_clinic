# Prompt 11 — Consent Forms Module Foundation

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
Implement a real consent forms foundation instead of an empty patient tab.

## Required Work
1. Implement consent templates and patient consent records with status, signed_at, revoked_at if needed, notes, and PDF/export readiness if supported.
2. Backend: migrations, models, requests, resources, controller, routes, permissions, tests.
3. Flutter: patient consent tab, list, create from template, view consent, signed/unsigned states, loading/empty/error states.
4. Do NOT fake signed forms or implement hardware signature integration unless already available.

## Validation
```bash
flutter analyze
flutter test
php artisan test
vendor/bin/pint --test
```

## Final Report Extra Requirements
Include consent workflows implemented and remaining signature/PDF features.
