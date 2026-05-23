# Prompt 15 — Offline Scope Matrix for Inventory / HR / Assets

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
Normalize offline behavior for modules that are currently online-only or unclear.

## Modules
inventory, purchases, suppliers, doctors, employees, attendance, payroll, commissions, assets, reports, backups.

## Required Work
1. Create documented offline support matrix.
2. For each module decide: offline-ready, pull-only, online-only, or future offline.
3. Online-only modules must show clear online-required states when offline.
4. Do NOT implement full offline sync for all modules in this prompt.
5. Do NOT fake local tables.

## Validation
```bash
flutter analyze
flutter test
```

## Final Report Extra Requirements
Include offline support matrix, UI changes, and modules deferred.
