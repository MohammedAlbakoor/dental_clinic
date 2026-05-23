# Prompt 02 — Fix ReportsModuleTest Failure + Full Backend Test Green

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
Fix the failing ReportsModuleTest and restore full backend test success.

## Current Known Failure
- `Tests\Feature\ReportsModuleTest`
- Expected: `data.emergency_count = 1`
- Actual: `data.emergency_count = 0`

## Required Work
1. Inspect ReportsModuleTest, report controller/service, emergency_count calculation, appointment/visit emergency fields, date/branch filters, and auth scoping.
2. Find the real root cause.
3. Fix only the root cause.
4. Do NOT weaken, disable, or rewrite the test.
5. Do NOT fake emergency data.

## Validation
```bash
php artisan test --filter=ReportsModuleTest
php artisan test
vendor/bin/pint --test
```

## Final Report Extra Requirements
Include root cause, exact fix, and whether full `php artisan test` now passes.
