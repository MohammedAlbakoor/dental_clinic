# Batch 10 - Reports, Dashboard, Settings, Notifications, Localization Review

Scope reviewed:
- Dashboard routes and dashboard frontend placeholders
- Reports frontend, providers, remote data source, report models, backend report endpoints, and report tests
- Settings and notifications feature folders, navigation, permissions, route behavior, and database coverage
- Localization ARB files, generated localization output, locale provider, theme provider, app shell, top bar, and hardcoded strings
- Chart and KPI card implementation
- Compared against `dental_codex_specs/REPORTS_MODULE.md`, `dental_codex_specs/NOTIFICATIONS_BACKUP_MODULE.md`, and relevant dashboard/settings/localization requirements in `dental_codex_specs/PROJECT_MASTER_SPEC.md`

No application code was modified. No tests were executed; existing tests were inspected.

## Review Matrix

| Area | Status | Implemented | Missing | Temporary/Placeholder | Problems | Suggestions |
| --- | --- | --- | --- | --- | --- | --- |
| Dashboard | Problem | Root route exists, sidebar points to `/`, and the app shell includes top bar, global search field, sync badge, branch selector, language switcher, theme toggle, quick add, notification icon, and user menu. | No real clinic dashboard page, no `lib/features/dashboard` implementation files, no operational KPIs, no appointment/finance/inventory/clinical widgets, no charts, no alerts, and no drilldowns. | Root route renders `FoundationHomePage` with the foundation-ready message. | The main dashboard does not meet the master spec expectation for a professional ERP landing view. | Build a real dashboard feature with daily appointments, patient/visit KPIs, revenue/debt cards, low stock, maintenance due, sync conflicts, notification alerts, and role-aware drilldowns. |
| Reports frontend | Partial | `ReportsDashboardPage` renders report categories, KPI cards, count tables, loading/error states, permission-aware sections, and export actions. | No filter bar, no date/branch/doctor/status controls, no individual report pages, no chart area, no detailed data tables for most categories, no print preview, and no download result handling. | Export buttons call a queue endpoint and only show a toast. | The UI does not pass filters to providers, so backend date range support is unreachable from the global reports page. | Add report filter state, reusable filter widgets, report detail pages, chart widgets, data tables, drilldowns, and export/download lifecycle UI. |
| Reports backend | Partial | `ReportsController` exposes dashboard, medical, appointments, financial, inventory, HR, assets, and export endpoints; routes enforce report permissions; `ReportsModuleTest` covers aggregates and export queue response. | Many required reports are absent: treatment plans, common problems, patients without recent visits, no-show/cancellation rates, schedule/chair utilization, invoice aging, payment methods, discounts, taxes, cashbox movement, bank movement, material usage, employee performance, and downloadable exports. | `/api/reports/export` returns an accepted `queued` response with a UUID but does not create files or jobs. | Only `from` and `to` are implemented generally; branch, doctor, and status filters are missing despite the spec. Export accepts `filters` but does not use them. | Introduce report query objects with shared filters, add the missing report families, and implement async export jobs that produce PDF, Excel, CSV, and printable artifacts. |
| Financial and inventory dashboards | Partial | Finance and inventory modules have dashboard pages with KPI cards and quick actions; financial backend returns chart datasets; inventory dashboard includes low-stock and expiring item tables. | These are module dashboards, not the main dashboard. Finance chart datasets are not visualized. Inventory dashboard has no charting, trend, or branch filter. | Financial dashboard chart section renders status chips named like charts. | Useful summaries exist, but they are not integrated into a unified executive dashboard. | Reuse these providers/cards in a consolidated role-aware dashboard and replace chart chips with real chart components. |
| KPI cards | Partial | `FinanceKpiCard` is reused in finance, inventory, assets, reports, and financial reports. Cards support title, value, icon, and status tone. | No trend deltas, comparison periods, compact/expanded variants, loading skeleton variant, semantic currency/number formatting, or click/drilldown behavior. | None, but many KPI cards display raw `0` when permissions or payload fields are missing. | `FinanceKpiCard` is finance-named but used globally, making the component taxonomy unclear. Money formatting is fixed to `toStringAsFixed(2)` with no currency/localization. | Rename/generalize the card, add localized number/currency formatting, loading/empty states, trend metadata, and optional navigation actions. |
| Charts | Problem | Dental odontogram uses a custom painter, and finance backend returns `charts` data for revenue vs expenses, payment methods, top services, and doctor revenue. | No reporting/chart widget library, no chart components for global reports, no visualizations for dashboard report endpoints, and no use of the financial chart payload. | Financial chart area is only a row of `AppStatusChip` labels. | The reports spec requires chart visualization, but management charts are essentially absent. | Add a chart package or internal chart widgets, define report chart models, render line/bar/pie charts, and include empty/loading/error states. |
| Notifications | Missing | A top-bar ringer icon exists and appointment models/forms support `reminder_at`. Localized strings mention notifications and WhatsApp reminders. | No notifications feature files, no notification list/flyout, no unread count, no notification APIs/controllers, no migrations for `notifications`, `notification_templates`, `notification_settings`, no notification permissions, and no reminder jobs/channels. | Ringer icon has an empty `onPressed`; WhatsApp reminder copy says it will connect later. | The notifications spec is not implemented beyond surface hints. | Add database tables, backend services/jobs, notification list/flyout, unread counts, templates/settings, appointment/payment/inventory/asset/sync/backup triggers, and permissions. |
| Settings | Missing | Settings is present in route names and sidebar footer. Backend/frontend permission constants include `settings.manage`. | No settings page implementation, no settings feature files, no settings backend controller, no settings table migration, no categories from the spec, no settings.view/settings.update split, and no backup/settings/storage/security UI. | `/settings` falls through to `FoundationPlaceholderPage`. | Business rules still live in config/code instead of editable settings, conflicting with the master spec rule not to hard-code business rules. | Build settings storage and UI categories for clinic profile, branches, currency, language, date/time format, working hours, invoices, receipts, dental chart colors, sync, backup, storage, notification templates, and security. |
| User preferences | Problem | Locale and theme can be changed from the top bar. Auth session is persisted in secure storage. | Locale and theme are in-memory Riverpod notifiers only; branch selection and search are not persisted; no profile/preferences API; no per-user dashboard/report preferences. | Branch selector is hard-coded to `main`; search has an empty item list. | User preferences reset on app restart and are not tied to the authenticated user. | Persist theme, locale, branch, dashboard layout, report default filters, and table density per user locally and server-side. |
| Localization structure | Partial | Flutter localization is configured through `l10n.yaml`; English and Arabic ARB files exist; generated localizations support `en` and `ar`; app shell uses localized sidebar/top-bar labels. | Settings/notifications copy is not complete because those modules are absent. Date, time, currency, status labels, backend report labels, and money formatting are not fully localized. | Some ARB copy still references future modules/placeholders. | The localization system exists, but user-facing report labels from backend counts are raw status/code strings. | Localize status/code mappings client-side or return localized labels from a controlled translation layer; add ICU formatting for dates, numbers, and currencies. |
| Arabic localization quality | Problem | `app_ar.arb` has the same 533 non-meta keys as `app_en.arb`, and generated Dart files exist. | 22 Arabic report-related strings are corrupted as question marks, including report category names, export labels, KPI labels, and count labels. | Generated `app_localizations_ar.g.dart` contains the same corrupted strings. | Arabic reporting UI will show unreadable `????` text for the newly added reports area. | Restore the corrupted Arabic strings in `app_ar.arb` and regenerate localizations. Add a check that rejects replacement-character/question-mark corruption in ARB files. |
| Hardcoded strings | Partial | Most visible Flutter UI in reviewed files uses `AppLocalizations`. | `FluentApp.router(title: 'Dental Clinic ERP')` is hard-coded; backend report count labels return raw status/condition codes; `error.toString()` is displayed directly; some empty action labels exist in finance pages outside this batch scope. | Placeholder strings are localized but still visible in unfinished modules. | Hardcoded/raw backend labels will not produce polished Arabic or clinician-friendly report output. | Use localized app title, map backend enum/code labels to localized display values, normalize API error messages, and audit empty/hardcoded labels before release. |
| Permissions | Partial | Report permissions exist on frontend and backend; report routes enforce them; tests cover restricted report access. | Missing `settings.view`, `settings.update`, `notifications.view`, `notifications.manage`, `backup.create`, and `backup.restore` permissions from the notifications/settings spec. | Settings has only `settings.manage`. | The implemented permission model does not match the spec for settings, notifications, and backup. | Add the missing permissions and use them in navigation, routes, policies/middleware, and UI gates. |
| Backup and restore | Missing | None found in reviewed application code. | No backup tables, backup logs, backup routes/controllers/jobs, manual backup, daily backup, restore flow, S3/MinIO storage settings, or backup failure notifications. | None. | The backup section of the notifications/settings spec is unimplemented. | Add backup tables, scheduled backup jobs, restore workflow, admin-only permissions, backup logs, storage configuration, and failure notifications. |

## Dashboard Quality Review

- The primary dashboard is still a foundation placeholder, not an operational dashboard.
- Module-level dashboards exist for finance and inventory, and assets also has KPI usage outside the requested focus, but these are not composed into the main route.
- The app shell is relatively complete visually: sidebar, top bar, sync indicator, quick add, language, theme, branch, search, notifications, and profile controls are present.
- Several shell controls are not functional enough for production: notification icon is no-op, branch selector is hard-coded, search has no source, and user preferences do not persist.
- Recommended dashboard baseline: today appointments, waiting/emergency appointments, active visits, new patients, revenue, expenses, debt, low stock, expiring inventory, asset maintenance due, unread notifications, sync status/conflicts, and quick action shortcuts.

## Reporting Completeness

Implemented:
- Global dashboard summary endpoint with patients, appointments, visits, revenue, expenses, low stock, assets, and employees.
- Medical, appointment, financial, inventory, HR, and asset summary endpoints.
- Frontend report sections with KPI cards and limited count tables.
- Permission checks for major report categories.
- Basic backend test coverage for report aggregates and export queue response.

Missing against the reports spec:
- Filter bar and frontend filter state.
- Branch, doctor, and status filters.
- Chart visualization.
- Real PDF, Excel, CSV, and print output.
- Individual report pages with data tables and drilldowns.
- Treatment plans, most common problems, patients without recent visits.
- No-show rate, cancellation rate, doctor schedule utilization, chair utilization.
- Invoice aging, payment methods, discounts, taxes, cashbox movement, bank movement.
- Expiring materials and material usage in the global reports dashboard.
- Absence, advances, employee performance.
- Downloadable/exported artifacts and export history/status.

Quality assessment:
- The current reports module is a useful aggregate MVP.
- It is not complete enough for management reporting, accounting close, clinic operations review, or Arabic production use.

## Localization Completeness

- English and Arabic ARB files have full key parity: 533 non-meta keys each.
- Generated localizations are wired through `AppLocalizations` and used broadly in the reviewed Flutter UI.
- The app supports `en` and `ar` locales and uses `FluentApp.router` localization delegates.
- Locale switching works only for the current runtime session.
- Arabic report keys added near the end of `app_ar.arb` are corrupted as question marks in 22 entries, and the generated Arabic Dart file contains the same corruption.
- Date, time, money, status, and backend enum/code labels are not fully localized or formatted through locale-aware APIs.

## Hardcoded Strings Review

Findings:
- `lib/app.dart` hard-codes the app window title as `Dental Clinic ERP` instead of using `l10n.appTitle`.
- Report count labels returned by backend aggregation, such as appointment status, visit status, condition code, and asset status, are raw database/code values.
- Several user-facing errors display `error.toString()`, which can leak technical API/client wording and is not localized.
- The branch selector value is hard-coded to `main`, although its visible label is localized.
- The reviewed reports/settings/notifications UI mostly uses localization getters for static labels.

Recommended cleanup:
- Use `l10n.appTitle` wherever a visible app title is shown.
- Centralize localized enum/status/condition labels for report tables.
- Normalize API errors into localized user-facing messages.
- Add a localization lint or test for direct user-visible literals in Flutter widgets.

## Chart Quality Review

- No chart package is present in `pubspec.yaml`.
- No reusable chart widgets were found for reports/dashboard management charts.
- `FinancialReportController` returns chart payloads, but `FinancialDashboardPage` displays only labels for those chart names.
- `ReportsDashboardPage` has KPI cards and count tables but no chart area.
- The odontogram is a clinical chart and does not satisfy reporting chart requirements.

Recommended chart approach:
- Add reusable report chart models and widgets for time series, grouped bars, pies/donuts, and ranked lists.
- Render financial backend chart data first because it already exists.
- Extend report endpoints to return consistent chart payloads for medical, appointment, inventory, HR, and asset reports.
- Include chart empty states, legends, tooltips, RTL-safe labels, and export-friendly rendering.

## Files Inspected

- `dental_codex_specs/REPORTS_MODULE.md`
- `dental_codex_specs/NOTIFICATIONS_BACKUP_MODULE.md`
- `dental_codex_specs/PROJECT_MASTER_SPEC.md`
- `lib/core/routing/app_router.dart`
- `lib/core/routing/route_names.dart`
- `lib/core/routing/app_navigation.dart`
- `lib/shared/widgets/foundation_page.dart`
- `lib/shared/widgets/app_shell.dart`
- `lib/shared/widgets/app_sidebar.dart`
- `lib/shared/widgets/app_topbar.dart`
- `lib/shared/providers/app_locale_provider.dart`
- `lib/shared/providers/theme_mode_provider.dart`
- `lib/app.dart`
- `lib/features/reports/presentation/pages/reports_dashboard_page.dart`
- `lib/features/reports/presentation/providers/reports_providers.dart`
- `lib/features/reports/data/datasources/reports_remote_data_source.dart`
- `lib/features/reports/data/models/report_models.dart`
- `lib/features/accounting/presentation/pages/financial_dashboard_page.dart`
- `lib/features/accounting/presentation/pages/financial_reports_page.dart`
- `lib/features/accounting/presentation/widgets/finance_widgets.dart`
- `lib/features/inventory/presentation/pages/inventory_dashboard_page.dart`
- `lib/core/api/endpoints.dart`
- `lib/core/permissions/permission_keys.dart`
- `lib/core/localization/app_localizations.dart`
- `lib/core/localization/l10n/app_en.arb`
- `lib/core/localization/l10n/app_ar.arb`
- `lib/core/localization/generated/app_localizations.g.dart`
- `lib/core/localization/generated/app_localizations_en.g.dart`
- `lib/core/localization/generated/app_localizations_ar.g.dart`
- `l10n.yaml`
- `backend/routes/api.php`
- `backend/app/Http/Controllers/Api/ReportsController.php`
- `backend/app/Http/Controllers/Api/FinancialReportController.php`
- `backend/app/Http/Controllers/Api/InventoryReportController.php`
- `backend/app/Http/Controllers/Api/AssetReportController.php`
- `backend/app/Support/Permissions/PermissionKey.php`
- `backend/tests/Feature/ReportsModuleTest.php`
- `backend/database/migrations`
- `lib/features/dashboard`
- `lib/features/settings`
- `lib/features/notifications`

## Recommended Improvements

1. Replace `FoundationHomePage` with a real role-aware dashboard feature.
2. Implement settings and notifications as first-class modules before expanding preference-dependent behavior.
3. Fix the 22 corrupted Arabic report strings and regenerate localizations.
4. Add report filter state and UI, then wire filters to backend endpoints.
5. Implement branch, doctor, and status filters in report query services.
6. Add chart widgets and render the existing financial chart payload.
7. Convert report export from a queued placeholder response into real jobs with downloadable PDF, Excel, CSV, and print output.
8. Persist user preferences for locale, theme, branch, dashboard layout, and report defaults.
9. Add notifications tables, templates, settings, unread UI, and triggers for appointments, finance, inventory, assets, sync, backup, and portal requests.
10. Add settings tables/APIs and the missing permissions from the spec: `settings.view`, `settings.update`, `notifications.view`, `notifications.manage`, `backup.create`, and `backup.restore`.
11. Localize backend-provided report labels or map raw codes to localized labels in Flutter.
12. Add automated checks for ARB key parity, corrupted Arabic strings, and direct user-visible hardcoded strings.
