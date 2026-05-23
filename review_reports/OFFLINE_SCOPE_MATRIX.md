# Offline Scope Matrix - Inventory / HR / Assets / Reports / Backups

Date: 2026-05-18

This matrix reflects the post-remediation offline behavior. Inventory, suppliers, purchases, HR master data, attendance, payroll drafts, assets, report caches, scheduled reports, backup history, and backup schedules now have durable local cache coverage. Offline writes are queued through the existing sync outbox only where there is a real sync entity and backend sync registry support.

| Module | Scope Decision | Implemented Behavior | Conflict / Safety Rule |
| --- | --- | --- | --- |
| Inventory dashboard | Offline-ready from cache | Online reads refresh item cache; offline dashboard is computed from cached inventory items. | Pending local rows are preserved during pull and are not overwritten by remote data. |
| Inventory items | Offline-ready | List/details use local cache offline. Create/update/delete and stock quantity changes queue `inventory_items` sync operations offline. | Server version conflicts are handled by the existing sync engine; stock movement audit still depends on server acknowledgement. |
| Inventory movements | Pull/cache-supported, read-only offline | Online movement reads remain server-derived; sync pull can cache `inventory_movements`. Offline page shows cached/empty movement history instead of failing. | Movement rows are not pushed from client because they are derived audit records. |
| Suppliers | Offline-ready | List/details cache locally. Offline supplier creation queues `suppliers` sync operations. | Remote pulls do not overwrite pending/conflict/failed supplier rows. |
| Purchases | Offline-ready for purchase draft create | Lists/details cache locally. Offline purchase creation queues a `purchases` operation with item payload. | Final stock, supplier balances, purchase numbers, and movement audit are finalized by backend sync acknowledgement. |
| Doctors | Offline-ready | Doctor list/details cache locally. Offline doctor creation queues `doctors` sync operations. | HR entities are versionless on backend, so last accepted sync write wins after queue processing. |
| Employees | Offline-ready | Employee list/details cache locally. Offline employee creation queues `employees` sync operations. | Branch-scoped reads filter cached rows locally. |
| Attendance | Offline-ready | Attendance list cache is available offline. Offline attendance creation queues `employee_attendance` sync operations. | Duplicate/day validation remains a server responsibility when the outbox is pushed. |
| Payroll | Offline-ready for queued creation | Payroll list caches locally. Offline payroll creation queues `payrolls` sync operations. | Payroll totals are server-computed after sync; local draft starts with zero totals. |
| Commissions | Pull-only | Commission lists cache locally and remain readable offline. | Commissions are derived from finance/doctor rules and are not pushed from client. |
| Assets | Offline-ready | Dashboard/list/details cache locally. Offline create/update/delete queue `assets` sync operations. | Maintenance/depreciation derived values are refreshed from backend after sync. |
| Asset maintenance | Sync entity registered | Backend and frontend sync registries include `asset_maintenance`. | UI scheduling still calls the existing action path; server acknowledgement refreshes asset details. |
| Reports | Offline cache plus scheduled-report outbox | Report data is cached by report/filter key. Exports list and schedules cache locally. Scheduled report creation queues `scheduled_reports` offline. | Export generation and process-due actions remain online-only because they create server files/jobs. |
| Backups | Offline cache plus schedule outbox | Backup history and schedules cache locally. Backup schedule saves can queue `backup_schedules` offline. | Manual backup, validation, restore, and process-due remain online-only because they require server storage and queue execution. |

## Implementation Summary

- Added local database tables for inventory, suppliers, purchases, assets, HR, reports, and backups.
- Added backend and Flutter sync registry coverage for the new sync entities.
- Added local data sources and offline-first repositories for Inventory, Assets, HR, Reports, and Backups.
- Removed online-only guards from views/actions that now have cache/outbox behavior.
- Kept online guards only for operations that physically require backend execution: report export generation, report process-due, manual backup, backup validation, backup restore, and backup process-due.

## Remaining Server-Bound Operations

The following are intentionally not converted to local execution because doing so would create fake behavior:

- Creating a physical backup file.
- Validating a backup archive.
- Restoring a backup archive.
- Processing due backup jobs.
- Generating report export files.
- Processing due scheduled report jobs.

These actions still show a clear connection-required state when offline.
