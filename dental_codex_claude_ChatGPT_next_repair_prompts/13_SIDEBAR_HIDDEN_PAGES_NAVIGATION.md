# Prompt 13 — Sidebar / Parent Navigation for Hidden Pages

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
Improve discoverability of implemented pages currently hidden from sidebar.

## Current Hidden Pages
attendance, payroll, commissions, expenses, cashboxes, bank accounts, financial reports.

## Required Work
1. Decide whether each should get a sidebar item, child item, or parent dashboard card/action.
2. Implement discoverable navigation without clutter.
3. Respect permissions.
4. Ensure detail routes highlight parent module correctly.
5. Do NOT create new modules.

## Validation
```bash
flutter analyze
flutter test
```

## Final Report Extra Requirements
Include navigation changes, permission behavior, and any pages intentionally kept hidden.
