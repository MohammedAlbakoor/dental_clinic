# Prompt 18 — Final Full Project Audit After Repairs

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
Perform a final audit after all previous repair packages.

## Required Work
Create `review_reports/FINAL_FULL_PROJECT_AUDIT_AFTER_REPAIRS.md` with:
1. Executive summary
2. Production readiness percentage
3. Remaining P0/P1/P2/P3 issues
4. Module completion table
5. Offline/sync table
6. Security audit
7. UI/UX audit
8. Localization audit
9. Backend test status
10. Flutter test status
11. Runtime QA result
12. Remaining placeholders/TODOs
13. Recommended next prompts

## Do Not
- Do not modify code.
- Do not implement fixes.
- Only audit and report.

## Validation
```bash
flutter analyze
flutter test
php artisan test
vendor/bin/pint --test
```
