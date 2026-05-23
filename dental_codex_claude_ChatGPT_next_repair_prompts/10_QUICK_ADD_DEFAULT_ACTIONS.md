# Prompt 10 — Quick Add Default Actions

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
Make Quick Add useful across the app.

## Required Work
Add default Quick Add actions based on permissions:
- Add Patient
- Add Appointment
- Add Visit
- Add Invoice
- Add Payment
- Add Expense
- Add Inventory Item
- Add Purchase
- Add Supplier
- Add Lab Case if supported
- Add Treatment Plan

Reuse existing dialogs/pages. Hide actions if permission is missing. If an action cannot open safely globally, add precise disabled state.

## Validation
```bash
flutter analyze
flutter test
```

## Final Report Extra Requirements
Include actions added and actions omitted with exact reasons.
