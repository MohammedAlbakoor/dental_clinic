# Prompt 06 — Localization Cleanup for Hard-Coded UI Strings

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
Move visible hard-coded UI strings to localization.

## Required Work
1. Scan Flutter UI files for visible hard-coded English strings.
2. Prioritize app_navigation, notifications, sync conflicts, treatment plans, dental chart, settings, reports/dashboard, appointments statuses, visit dialogs, and accounting pages.
3. Add missing keys to `app_en.arb` and `app_ar.arb`.
4. Use the existing generated localization pattern.
5. Do NOT change business logic or rewrite UI.

## Validation
```bash
flutter gen-l10n
flutter analyze
flutter test
```

## Final Report Extra Requirements
Include number of strings migrated and any remaining hard-coded strings with reasons.
