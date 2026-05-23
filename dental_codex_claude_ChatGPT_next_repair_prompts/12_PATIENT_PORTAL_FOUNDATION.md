# Prompt 12 — Patient Portal Foundation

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
Replace patient portal skeleton with a real minimal secure portal foundation.

## Required Work
1. Implement token-based portal access, portal status, patient overview, upcoming appointments, visits summary, treatment plans summary, invoices/payments summary, prescriptions summary if allowed, and configurable visibility.
2. Backend: portal token model/table if missing, routes, controller, resources, safety logic, tests.
3. Flutter/Web: patient portal route/page if architecture supports it, responsive mobile-friendly layout.
4. Security: token expiration, revocation, no cross-patient leakage, no internal notes unless explicitly allowed.

## Validation
```bash
flutter analyze
flutter test
php artisan test --filter=Portal
php artisan test
vendor/bin/pint --test
```

## Final Report Extra Requirements
Include portal routes, security model, and what patient can/cannot see.
