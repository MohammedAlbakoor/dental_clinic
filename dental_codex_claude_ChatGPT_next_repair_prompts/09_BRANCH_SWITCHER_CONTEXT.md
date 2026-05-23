# Prompt 09 — Real Branch Switcher Context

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
Replace hard-coded branch switcher with real branch context or hide it safely if branch support is not ready.

## Required Work
1. Inspect backend branch support and frontend branch filters/context.
2. If real branch API exists, implement branch provider, load available branches, persist selected branch, and apply selected branch to relevant filters.
3. If branch API is not ready, hide switcher or show precise disabled state.
4. Respect permissions and do not fake branches.

## Validation
```bash
flutter analyze
flutter test
php artisan test --filter=Settings
vendor/bin/pint --test on changed backend files
```

## Final Report Extra Requirements
Include whether branch switching is real or hidden, and pages that respect selected branch.
