# Runtime E2E QA Report

Date: 2026-05-18  
Project: Dental Clinic Management System  
Runtime backend: `http://127.0.0.1:8000`  
Frontend targets: Windows desktop plus Flutter web-server fallback for browser inspection attempts.

## Summary

The project can be migrated, seeded, served, built for Windows, and exercised against the real Laravel API. The API workflow for patient creation, dental chart, appointment, visit, treatment plan, invoice, payment, patient timeline, reports, settings, notifications, and sync status passed.

Two runtime risks were fixed before final validation:

1. Reports filters no longer use raw date/ID text fields; the reports page now uses date pickers and searchable patient/doctor selectors.
2. Stale secure-storage tokens after `migrate:fresh --seed` now clear the local session and return to login instead of leaving the app shell open with `Unauthenticated` errors.

## Environment

| Item | Result |
|---|---|
| Backend migrate/seed | First default attempt failed because `.env` points to PostgreSQL host `postgres`; rerun passed with runtime SQLite override. |
| Backend serve | Passed on `127.0.0.1:8000`; `/api/health` returned success. |
| Windows target | Available and launched. Initial debug build passed after clearing ReadOnly attributes on localization folders. |
| Windows release build | Passed: `build/windows/x64/runner/Release/dental_clinic.exe`. |
| Web target | Started on `127.0.0.1:53017`, but in-app browser automation was unstable after keyboard automation; Windows screenshots were used as primary visual evidence. |

## Commands Run

| Command | Result |
|---|---|
| `flutter devices` | Windows, Chrome, and Edge available. |
| `php artisan migrate:fresh --seed` | Failed with PostgreSQL host `postgres` unresolved. |
| SQLite override + `php artisan migrate:fresh --seed` | Passed. |
| `php artisan serve --host=127.0.0.1 --port=8000` | Passed. |
| `php artisan route:list --path=api` | Passed, 214 API routes listed. |
| `flutter run -d windows --dart-define=API_BASE_URL=http://127.0.0.1:8000` | Passed after localization directory attributes were fixed; debug run later lost device connection. |
| `flutter build windows --dart-define=API_BASE_URL=http://127.0.0.1:8000` | Passed. |
| `flutter analyze` | Passed. |
| `flutter test` | Passed, 43 tests. |
| `php artisan test` | Passed, 69 tests / 722 assertions. |
| `vendor/bin/pint --test` | Passed. |

## Runtime Fixes Applied

| Risk | Fix | Files |
|---|---|---|
| Reports filters used raw `YYYY-MM-DD` and numeric ID fields. | Replaced with `AppDatePickerField` and `AppSelectorField` backed by real patient/doctor selector providers and remote search. | `lib/features/reports/presentation/pages/reports_dashboard_page.dart` |
| Stale secure-storage token kept app visually authenticated after database reset. | `restoreSession`, `login`, and `refreshCurrentUser` now clear secure storage on 401 and reset auth state. | `lib/features/auth/presentation/controllers/auth_controller.dart` |
| Windows build failed because localization directories had ReadOnly directory attributes. | Cleared ReadOnly attributes on `lib/core/localization/l10n` and `lib/core/localization/generated`. | File attributes only |

## API Workflow QA

Evidence file: `review_reports/runtime_api_workflow_results.json`

| Workflow | Result | Notes |
|---|---:|---|
| Auth login | Pass | `admin@example.com` / `password`. |
| Protected auth profile | Pass | Token accepted after using `access_token`. |
| Create patient | Pass | Created runtime QA patient. |
| Edit patient | Pass | Updated name, phone, and status. |
| Patient summary/profile data | Pass | Summary loaded. |
| Dental chart item | Pass | Tooth 16 deep caries item created. |
| Tooth clinical note | Pass | Tooth note event created. |
| Appointment | Pass | Created and confirmed. |
| Visit | Pass | Created visit linked to appointment and tooth. |
| Treatment plan | Pass | Created, submitted, approved. |
| Invoice | Pass | Created invoice linked to visit. |
| Payment | Pass | Added cash payment. |
| Patient timeline | Pass | Timeline returned 9 events. |
| Reports dashboard API | Pass | Dashboard returned 7 top-level data keys. |
| Settings schema API | Pass | Endpoint returned successful envelope. |
| Notifications API | Pass | Endpoint returned successful empty list. |
| Sync status API | Pass | Endpoint returned successful envelope. |

## Windows Visual QA

Screenshots captured with native `PrintWindow` from the Windows Flutter app:

| Page / Action | Opens | Screenshot |
|---|---:|---|
| Initial Windows debug dashboard | Pass | `review_reports/runtime_windows_printwindow.png` |
| Patients | Pass | `review_reports/runtime_windows_patients_corrected.png` |
| Dashboard | Pass | `review_reports/runtime_windows_dashboard_final.png` |
| Patients filters/list | Pass | `review_reports/runtime_windows_patients_final.png` |
| Appointments | Pass | `review_reports/runtime_windows_appointments_final.png` |
| Visits | Pass | `review_reports/runtime_windows_visits_final.png` |
| Dental Chart | Pass | `review_reports/runtime_windows_dental_chart_final.png` |
| Invoices | Pass | `review_reports/runtime_windows_invoices_final.png` |
| Payments | Pass | `review_reports/runtime_windows_payments_final.png` |
| Accounting | Pass | `review_reports/runtime_windows_accounting_final.png` |
| Inventory | Pass | `review_reports/runtime_windows_inventory_final.png` |
| Purchases | Pass | `review_reports/runtime_windows_purchases_final.png` |
| Suppliers | Pass | `review_reports/runtime_windows_suppliers_final.png` |
| Lab Works | Pass | `review_reports/runtime_windows_lab_works_final.png` |
| Sidebar lower section | Partial | `review_reports/runtime_windows_sidebar_scrolled_down.png` |
| Doctors | Partial | Coordinate navigation after scroll was imprecise; screenshot set retained. |
| Employees | Partial | Coordinate navigation after scroll was imprecise; screenshot set retained. |
| Assets | Partial | Coordinate navigation after scroll was imprecise; screenshot set retained. |
| Reports | Partial | Coordinate navigation after scroll was imprecise; screenshot set retained. |
| Stale-token fix after release build | Pass | `review_reports/runtime_windows_release_after_auth_fix.png` |

## Broken / Risky Runtime Findings

| Finding | Severity | Status |
|---|---:|---|
| Default backend `.env` requires PostgreSQL host `postgres`; local host did not resolve it. | P1 local-launch risk | Not changed; runtime QA used explicit SQLite override. |
| Debug `flutter run -d windows` eventually logged `Lost connection to device`. | P2 | Not enough evidence to isolate app crash vs debug runner disconnect; release build completed and launched. |
| Browser automation for Flutter web became black/empty after low-level keyboard interaction in the in-app browser. | P2 tooling/runtime QA limitation | Not treated as app failure because Windows release rendered correctly. |
| Sidebar lower-page coordinate testing is not equivalent to a full manual click-through of every nested/footered item. | P2 QA coverage gap | Documented; screenshots and static route/API coverage partially compensate. |

## What Could Not Be Fully Tested

| Area | Reason |
|---|---|
| Full native Windows form submission via UI | No reliable semantic UI tree for Flutter Windows was available; coordinate automation is brittle. API workflow tested the same backend contracts. |
| Every dialog button state on Windows | Same native UI automation limitation. Existing widget tests cover several dialogs, and API workflow covered persisted operations. |
| File attachment upload through UI | Browser/native automation did not safely support file picker interaction in this pass. Existing backend and sync tests cover attachment upload paths. |
| Offline mode and conflict resolution via UI | Requires controlled network toggling and deterministic local pending/conflict rows. API/tests cover sync conflict mechanics; UI smoke was limited. |
| Printing/export visual layout | PDF endpoints and export queue routes are covered by tests/API; visual PDF design was not deeply reviewed in this runtime pass. |

## Next Repair Prompts

1. Add a dedicated native/desktop UI automation harness or Flutter integration test driver for Windows route and dialog smoke tests.
2. Add a local runtime profile that uses SQLite or starts Docker PostgreSQL automatically so `migrate:fresh --seed` does not depend on manual env overrides.
3. Add a visible session-expired banner or forced login redirect test for stale token/401 behavior.
4. Add UI-level tests for reports filter selectors to prevent regression to raw ID/date fields.
5. Add E2E scripts for file upload, offline queue, and sync conflict resolution with deterministic fixtures.

## Final Readiness Assessment

The project is substantially closer to runtime-ready after this pass. Backend and Flutter automated tests are green, Windows build is green, core API workflows pass, and the stale-token runtime issue is fixed. It is not yet ready to claim complete production QA because native Windows UI automation and full manual dialog/form coverage remain incomplete.
