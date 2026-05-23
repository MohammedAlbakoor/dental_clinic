# Prompt 07 — Centralized Frontend Route Permission Matrix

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
Add consistent frontend route-level permission enforcement.

## Required Work
1. Inspect app_router, app_navigation, permission keys, auth providers, and access denied page.
2. Create centralized route permission matrix using existing permission constants.
3. Protect direct routes for all major modules and detail routes.
4. Unauthorized users should be redirected to access denied.
5. Do NOT change backend permissions unless a mismatch is found.

## Validation
```bash
flutter analyze
flutter test
```

## Final Report Extra Requirements
Include route permission map, public routes, and missing frontend permission constants.
