# Master Spec Entity Gap Mapping

Scope date: 2026-05-18

This report resolves the master-spec entity names that were flagged as missing or implemented under different names. It intentionally avoids creating broad new modules where the current code does not yet define a safe contract.

| Spec Concept | Existing Implementation | Equivalent? | Missing Backend | Missing Frontend | Missing Tests | Decision |
| --- | --- | --- | --- | --- | --- | --- |
| clinics | `branches`, `clinic_id` nullable columns in some tables, `EnterpriseSettings` clinic scope | جزئي | Dedicated `clinics` table/model is absent | No separate clinic UI | Multi-clinic isolation tests | Do not create `clinics` now. Current product runtime is branch-scoped; treat `branches` as the operational clinic/branch unit until a real multi-clinic tenancy contract exists. |
| branches | `branches` table, `BranchController`, branch switcher, branch-aware providers and filters | نعم | No CRUD management API beyond list | Limited branch settings/admin surface | Multi-branch isolation depth | Keep as implemented. This is the active runtime equivalent for clinic/branch selection. |
| services/service catalog | `service_id` fields existed in invoices, treatment plan items, and commission rules, but no catalog entity existed | جزئي | Implemented `services` table, model, CRUD API, validation against invoice/treatment-plan item service IDs | Flutter catalog management and invoice/treatment service selector still missing | Added backend feature coverage | Added a bounded backend Service Catalog contract. Frontend list/create/edit/select is a follow-up because adding a new Flutter management surface would touch navigation/settings design beyond this prompt. |
| installments/installment plans | `payments.payment_method` supports `installment`; invoices track paid/remaining | جزئي | Dedicated installment schedule table/API absent | No installment plan UI | No installment tests | De-scoped. The spec only names installments without defining plan terms, allocation rules, rescheduling, or payment matching. Implementing now would invent accounting behavior. |
| accounts/chart of accounts | `journal_entries`, `journal_entry_lines.account_code/account_name`, `cashboxes`, `bank_accounts` | جزئي | Dedicated `accounts` chart table absent | No chart-of-accounts management UI | Accountant-level account mapping tests absent | De-scoped. Current accounting uses fixed account codes in journal lines. A chart table should be introduced only with an accountant-reviewed migration and posting rules. |
| generic files/file library | `clinical_attachments`, `invoice_attachments`, backup file metadata | جزئي | No generic `files` table/library | No global file library UI | Generic file ACL tests absent | Do not create a generic library now. Clinical and invoice attachments are domain-specific and safer. Generic non-clinical files need an explicit ACL/ownership spec first. |
| clinical attachments | `clinical_attachments` table/API/download/upload, Flutter clinical tabs, offline multipart sync | نعم | None for the clinical attachment concept | Existing UI present | Existing sync/file tests present | Keep as the clinical file implementation; it is not a generic file library. |
| notification templates | `app_notifications` and preferences existed; no template table existed | جزئي | Implemented `notification_templates` table, model, CRUD API, and `template_key` rendering in notification creation | No Flutter template management UI | Added backend feature coverage | Added a bounded backend template contract linked to notification creation. UI management remains a follow-up under settings/notifications. |
| notification settings/preferences | `notification_preferences`, `NotificationController`, Flutter notification preferences page | نعم | Dedicated `notification_settings` table absent, but user preferences cover runtime settings | Existing preferences UI present | Existing preference tests plus new template tests | Keep `notification_preferences` as the runtime settings equivalent. Do not add a parallel `notification_settings` table unless settings become clinic-wide instead of user-specific. |

## Implemented in this pass

- Backend Service Catalog:
  - `services` table
  - `ServiceCatalogItem` model
  - `/api/services` list/create/update/delete
  - invoice and treatment-plan item validation for `service_id`
  - backend tests for CRUD, invoice linking, invalid service validation, and permissions

- Backend Notification Templates:
  - `notification_templates` table
  - `NotificationTemplate` model
  - `/api/notification-templates` list/create/update/delete
  - `POST /api/notifications` can now accept `template_key` and render `{{ variable }}` placeholders from notification data
  - backend tests for rendering, disabled-template denial, and permissions

## Explicitly De-scoped

- `clinics`: current system is branch-scoped and would need a tenancy contract before a new clinics table.
- `installments`: needs billing rules for schedule generation, due status, payment allocation, and conflict handling.
- `accounts`: needs chart-of-accounts design and migration that preserves current journal/cashbox/bank behavior.
- Generic `files`: needs non-clinical ownership, ACL, storage lifecycle, and portal exposure rules.
- Flutter management surfaces for service catalog and notification templates: backend contracts are now present; UI should be added in a focused prompt so navigation, localization, permissions, and offline cache are handled coherently.
