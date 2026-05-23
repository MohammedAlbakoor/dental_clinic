# Prompt 17 — Runtime E2E QA Script and Manual Test Report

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
Create and run a real runtime QA plan after launch issues are fixed.

## Required Work
1. Start backend with migrate:fresh --seed and php artisan serve.
2. Start Flutter using Windows, or Chrome if Windows unavailable.
3. Manually test login, every sidebar item, topbar actions, patient creation, patient profile tabs, dental chart workflows, appointments, visits, treatment plan, invoice, payment, notification center, settings, reports, and sync conflicts.
4. Create `review_reports/RUNTIME_E2E_QA_REPORT.md`.
5. Do NOT fix bugs in this prompt.

## Validation
```bash
flutter analyze
flutter test
php artisan test
vendor/bin/pint --test
```

## Final Report Extra Requirements
Include pages tested, broken buttons, broken routes, runtime errors, screenshot paths if captured, and next repair prompts.
