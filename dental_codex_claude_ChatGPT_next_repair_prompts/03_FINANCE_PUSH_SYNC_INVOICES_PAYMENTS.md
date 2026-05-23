# Prompt 03 — Finance Push Sync for Invoices and Payments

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
Implement real offline push sync for invoices and payments.

## Current State
Finance pull sync exists for invoices, invoice_items, and payments. Push sync is still missing/TODO.

## Required Work
1. Inspect sync queue/outbox, accounting local datasource, accounting repository, backend sync registry, invoice/payment controllers/services/requests/resources, and conflict detection.
2. Implement real push queue support for:
   - invoice create/update/delete or void if supported
   - payment create
   - payment refund/update if supported
3. Preserve visit_uuid linkage, invoice_items linkage, patient linkage, branch/doctor consistency, and cashbox/bank consistency if present.
4. Ensure server validation prevents invalid patient/visit/payment states.
5. Add conflict-safe behavior using existing conflict infrastructure.
6. Do NOT fake successful sync or bypass backend validation.

## Validation
```bash
flutter analyze
flutter test
php artisan test --filter=Accounting
php artisan test --filter=SyncInfrastructure
vendor/bin/pint --test on changed backend files
```

## Final Report Extra Requirements
Include which finance push operations now work, unsupported operations, and conflict behavior.
