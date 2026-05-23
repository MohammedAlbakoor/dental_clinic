# Batch 02 - Design System / Theme / Shared Widgets / UI Components

Scope reviewed:
- `lib/core/theme/`
- `lib/shared/widgets/`
- `lib/shared/components/`
- `lib/shared/layout/`
- Related UI entry/provider files and a focused scan of feature presentation files for design-system usage.
- Compared against `dental_codex_specs/PROJECT_MASTER_SPEC.md` and `dental_codex_specs/CODEX_PROMPTS.md`.

Note: `lib/shared/components/` and `lib/shared/layout/` do not currently exist.

## Review Matrix

| Area | Status | Implemented | Missing | Temporary/Placeholder | Problems | Suggestions |
| --- | --- | --- | --- | --- | --- | --- |
| Design system coverage | Partial | Most required Prompt 2 components exist: `AppCard`, `AppButton`, `AppTable`, `AppDialog`, `ConfirmDialog`, `AppEmptyState`, `SkeletonLoader`, `AppStatusChip`, `SyncStatusBadge`, `DetailSidePanel`, `QuickAddMenu`, form fields, date/time wrappers, and toast helper. | `Data filters` from the master spec, breadcrumbs, reusable page layout/scaffold, toolbar/header actions, responsive grid, KPI/stat card, pagination, tabs wrapper, search/filter bar, and reusable error banner are missing. `SyncStatusBadge` is not exported from `lib/shared/widgets/design_system.dart`. | `QuickAddMenu` defaults to a no-actions flyout. Several module placeholder screens/tabs remain. | The design system is a useful widget kit, but not yet a complete page/composition system. Feature pages still create many one-off layouts. | Add `shared/layout` primitives such as `AppPage`, `AppToolbar`, `AppFilterBar`, `ResponsiveWrap/Grid`, `Breadcrumbs`, and export every shared component from `design_system.dart`. |
| Theme system | Partial | `AppTheme` defines Fluent light/dark themes, accent color, scaffold/pane/card colors, selection colors, and Segoe UI font. `AppColors`, `AppSpacing`, `AppRadii`, and `AppShadows` centralize basic tokens. | Typography scale is effectively absent beyond `fontFamily`. No semantic text styles, component subthemes, disabled/error/focus colors, density rules, chart colors, or status color variants for dark mode. | None. | Theme values are shallow. Many widgets rely directly on Fluent defaults, so visual consistency depends on each implementation. | Expand theme tokens into semantic colors and text styles. Add component-level theme conventions for tables, forms, dialogs, badges, and cards. |
| Colors | Partial | Medical teal/cyan accent and light gray-blue / dark navy-slate backgrounds match the spec direction. Success/warning/danger colors exist. | Secondary medical accent from the spec is not formalized. No neutral scale, info scale, surface variants, border tokens, or dark-mode-adjusted status colors. | None. | Feature UI still uses raw colors such as `Colors.red`, `Colors.orange`, and `Colors.white` in appointment, accounting, dental chart, and mini-odontogram widgets. | Move clinical/status colors into `AppColors`, including refund, conflict, warning, critical alert, chart condition colors, and inverse text colors. |
| Typography | Weak | Fluent typography is used through `FluentTheme.of(context).typography` in shared and feature widgets. | No app-owned heading/body/caption scale, weights, numeric/table style, Arabic font strategy, or text overflow policy. | None. | `AppTypography` only sets `fontFamily = 'Segoe UI'`. Arabic rendering may not be optimal, and feature screens use ad hoc `TextStyle` in some places. | Define semantic typography tokens and an Arabic-capable font fallback strategy. Add table/numeric/label styles for ERP density. |
| Spacing | Partial | `AppSpacing` defines 4/8/12/16/24/32/48 tokens and is used broadly. | No responsive spacing rules or page-level spacing contracts. | None. | Shared widgets and features still use hard-coded spacing (`SizedBox(height: 4)`, `height: 2`, `EdgeInsets.all(10)`, etc.), causing small drift. | Replace raw spacing with tokens and add page/form/table spacing guidelines. |
| Radius | Partial | `AppRadii` defines 4/6/8/12/16/pill. Cards default to 12px; dialogs/panels use 16px. | No named token for the spec's upper card radius range beyond `xl = 16`; no component-specific radius policy. | None. | Some feature widgets use raw values (`BorderRadius.circular(6)`, `12`, `99`). Button radius is 6px while the spec emphasizes softer 12-18px cards. | Keep small control radius if desired, but document it. Replace raw radii in feature widgets with tokens. |
| Shadows | Partial | `AppShadows.subtle` and `AppShadows.raised` exist and are used by cards and side panels. | No dark-mode-specific shadow/elevation guidance, focus rings, overlay shadows, or disabled/pressed elevation states. | None. | All cards receive a subtle shadow even when non-interactive, which can make dense ERP screens visually heavier. | Use shadows more selectively: surface border by default, elevated shadow for hover/overlay/sidebar panels. |
| Fluent UI integration | Pass | App uses `FluentApp.router`, `FluentThemeData`, `NavigationView`, `NavigationPane`, `ContentDialog`, `InfoBar`, `AutoSuggestBox`, `ComboBox`, `DatePicker`, `TimePicker`, and Fluent icons. | No app-level Fluent component theme customization beyond basic theme colors. | None. | Some app-specific controls wrap Fluent widgets but do not expose enough Fluent capabilities, such as suffix actions, helper/error text patterns, clear buttons, and field widths. | Keep Fluent primitives, but define app-level wrappers for common ERP patterns rather than exposing raw Fluent widgets throughout features. |
| Shared widgets | Partial | Good baseline widgets exist and are reused: buttons, cards, tables, dialogs, empty/error/loading states, status chips, badges, form fields, date/time pickers, permission gates, topbar/sidebar, detail panel, skeletons, toasts. | Missing reusable page shell, filter panel, KPI card, section card, split view, responsive detail/list layout, alert/banner, async state wrapper, pagination, table sorting, table horizontal scroll, and bulk action toolbar. | `FoundationPlaceholderPage` and `QuickAddMenu` empty state are placeholders. | Feature modules define local equivalents such as finance KPI/section cards and many ad hoc page headers. | Promote repeated feature patterns into shared components after validating their API across modules. |
| App shell/topbar/sidebar | Partial | Global sidebar, topbar, sync status, language switcher, theme toggle, branch selector, quick add, notification icon, and user menu exist. Sidebar is permission-aware. | Global search is nonfunctional, branch selector has one fixed option, notifications button is empty, and compact/narrow states remove useful status controls. | Search uses `items: const []`; branch selector has `onChanged: (_) {}`; notification button has `onPressed: () {}`. | The topbar satisfies the visual shell spec but some controls look functional while doing nothing. This is a UX trust problem. | Disable or visibly mark nonfunctional controls, or wire them to real providers before production. Add compact alternatives for hidden sync/language controls. |
| Responsive behavior | Partial | Topbar uses `LayoutBuilder` breakpoints. Sidebar uses `PaneDisplayMode.auto`. Several feature pages use `Wrap`, `ListView`, and `SingleChildScrollView`. | Shared layout system for responsive pages/forms/tables is missing. `AppTable` has no built-in horizontal scrolling, column collapse, or mobile/card mode. `DetailSidePanel` has fixed width 420. | None. | Large tables and side panels can overflow on small windows. Feature pages solve responsiveness individually, with inconsistent breakpoints and behavior. | Add shared responsive primitives: `ResponsiveScaffoldPage`, `ResponsiveGrid`, `AdaptiveTable`, `ResponsiveDialogBody`, and panel width constraints based on viewport. |
| Dark mode | Partial | `AppTheme.dark` exists and app-level toggle works for current session. Widgets generally use `FluentTheme` resources. | Theme/locale choices are not persisted. No dark-mode QA evidence. Status colors are static and may not meet contrast in dark mode. | None. | `themeModeProvider` is in-memory only. Raw feature colors may have poor dark-mode contrast. | Persist theme mode and audit contrast for status chips, badges, charts, calendar cells, and alerts. |
| RTL/LTR support | Partial | App localization supports locales; many shared widgets use `EdgeInsetsDirectional`, `AlignmentDirectional`, `Directionality`, and `Localizations.localeOf`. `DetailSidePanel` reverses slide direction for RTL. | No explicit app-level text direction policy was inspected beyond localization support. Some feature widgets force LTR, notably odontogram text direction, which may be clinically intentional but should be documented. | None. | Locale provider defaults to English and is not persisted. Some hard-coded placeholders such as `UUID`, `YYYY-MM-DD`, `30`, and `admin@example.com` are not localized. | Persist locale, document intentional LTR clinical/identifier areas, and localize visible placeholders where they are user-facing. |
| Animations | Partial | Card hover elevation, table row hover background, skeleton shimmer, side panel slide/opacity, and Fluent dialog/toast animations exist. | No centralized motion tokens beyond Fluent durations. Buttons do not define custom transition behavior except state colors. No reduced-motion handling. | None. | `SkeletonLoader` continuously repeats without checking accessibility/reduced-motion preferences. Card/table hover is desktop-oriented and has no equivalent focus/touch affordance. | Add motion guidelines, reduced-motion support, and focus/pressed states for keyboard/touch interactions. |
| Placeholder screens quality | Weak | Placeholders are clean and localized through `FoundationPlaceholderPage` and `AppEmptyState`. | Placeholders lack module-specific expected next actions, permissions/offline guidance, and status clarity. | Multiple feature pages/tabs still use generic placeholder messages. | Some placeholder actions are exposed as normal buttons and toasts, so unfinished areas can feel like broken features rather than planned gaps. | Use a consistent `FeaturePlaceholder` component with module name, scope, disabled actions, and optional "coming later" state. |

## UI Consistency Issues

- `lib/shared/widgets/design_system.dart` does not export `sync_status_badge.dart`, even though `SyncStatusBadge` is a required design-system component.
- `lib/shared/components/` and `lib/shared/layout/` are absent, so page composition is not standardized.
- Feature screens mix shared components with raw Fluent widgets and raw constants. Examples include hard-coded colors in appointment warnings/refunds/conflicts and raw spacing/radii in dental chart and appointment widgets.
- Several modules create local card patterns, such as finance KPI/section cards, instead of a shared dashboard/stat component.
- Dialog body layouts are repeated in feature files with local `Wrap`, `Expanded`, and fixed placeholder conventions.

## Design Inconsistencies

- The master spec asks for a calm medical enterprise design with generous spacing and clear typography. The color and spacing direction is aligned, but typography is not defined deeply enough to keep complex ERP screens consistent.
- Status colors are centralized only for basic success/warning/danger. Clinical statuses, conflicts, refunds, overdue items, and calendar indicators use one-off colors.
- Shadows are applied by default to cards. This can make dense administrative pages feel less quiet than the intended enterprise style.
- Button radius and card radius follow different visual languages without documented intent.

## UX Problems

- Topbar search, branch selector, and notification button look interactive but are currently empty or fixed.
- `QuickAddMenu` appears as a primary action even when no quick actions are configured.
- `AppTable` has no built-in sort, pagination, horizontal scroll, column hiding, or mobile adaptation, which will hurt large ERP lists.
- `DetailSidePanel` fixed width can overflow or dominate narrow screens.
- Placeholder module actions sometimes look like available workflows and then show informational placeholder toasts.

## Missing Reusable Components

- `AppPage` / `ResponsiveScaffoldPage`
- Breadcrumbs
- Page header with primary/secondary actions
- Filter/search bar and saved filter chips
- Data filters component required by the master spec
- Responsive grid / KPI grid
- KPI/stat card
- Section card
- Async state wrapper for loading/empty/error/data
- Error/validation banner
- Paginated/sortable/adaptive table
- Bulk action toolbar
- Tab wrapper
- Feature placeholder component

## Animation Quality Review

- Positive: `AppCard`, `AppTable`, `SkeletonLoader`, and `DetailSidePanel` provide the core interactions required by the spec.
- Concern: Motion is component-local, not governed by shared motion tokens.
- Concern: Skeleton shimmer repeats indefinitely and does not account for reduced-motion preferences.
- Concern: Button transitions are mostly Fluent defaults plus color state changes, not a clearly defined app motion style.
- Concern: Dialog fade/scale is left to Fluent defaults; acceptable, but not explicitly reviewed or customized.

## Hover/Interaction Review

- Positive: Cards elevate slightly on hover, and table rows get a subtle hover background.
- Positive: Topbar icon buttons use tooltips for dark mode and user menu.
- Concern: Clickable `AppCard` uses `GestureDetector`, so keyboard focus/activation semantics are weaker than a real button/control.
- Concern: Table row hover works, but focus/selected states are not defined.
- Concern: Some icon buttons have empty handlers, especially notifications and calendar-board placeholders.

## Visual Hierarchy Review

- Positive: Page headers, cards, section spacing, status chips, and Fluent typography provide a reasonable baseline hierarchy.
- Weakness: `AppTypography` has no semantic hierarchy beyond Fluent defaults, so dense screens rely on local choices.
- Weakness: Placeholder pages are visually clean but generic; they do not clearly distinguish "not implemented" from "empty data".
- Weakness: KPI/dashboard patterns are feature-local and may drift across accounting, inventory, reports, and assets.

## Files Inspected

Specs:
- `dental_codex_specs/PROJECT_MASTER_SPEC.md`
- `dental_codex_specs/CODEX_PROMPTS.md`
- Focused scan of design-related requirements in `dental_codex_specs`

Theme:
- `lib/core/theme/app_colors.dart`
- `lib/core/theme/app_theme.dart`
- `lib/core/theme/app_typography.dart`
- `lib/core/theme/app_spacing.dart`
- `lib/core/theme/app_radii.dart`
- `lib/core/theme/app_shadows.dart`

Shared widgets:
- `lib/shared/widgets/app_badge.dart`
- `lib/shared/widgets/app_button.dart`
- `lib/shared/widgets/app_card.dart`
- `lib/shared/widgets/app_date_time_pickers.dart`
- `lib/shared/widgets/app_dialog.dart`
- `lib/shared/widgets/app_empty_state.dart`
- `lib/shared/widgets/app_error_view.dart`
- `lib/shared/widgets/app_form_fields.dart`
- `lib/shared/widgets/app_loading.dart`
- `lib/shared/widgets/app_shell.dart`
- `lib/shared/widgets/app_sidebar.dart`
- `lib/shared/widgets/app_status_chip.dart`
- `lib/shared/widgets/app_table.dart`
- `lib/shared/widgets/app_toast.dart`
- `lib/shared/widgets/app_topbar.dart`
- `lib/shared/widgets/design_system.dart`
- `lib/shared/widgets/detail_side_panel.dart`
- `lib/shared/widgets/foundation_page.dart`
- `lib/shared/widgets/permission_gate.dart`
- `lib/shared/widgets/quick_add_menu.dart`
- `lib/shared/widgets/skeleton_loader.dart`
- `lib/shared/widgets/sync_status_badge.dart`

Related UI files/scans:
- `lib/app.dart`
- `lib/shared/providers/theme_mode_provider.dart`
- `lib/shared/providers/app_locale_provider.dart`
- Focused `rg` scans across `lib/features/**/presentation` for shared component usage, raw colors, raw spacing/radius, hover/animation usage, responsiveness, and placeholder UI.

Missing inspected paths:
- `lib/shared/components/` does not exist.
- `lib/shared/layout/` does not exist.

## Recommended Improvements

1. Add missing shared layout/composition primitives: `AppPage`, page header/action bar, breadcrumbs, filter bar, responsive grid, section card, KPI card, and feature placeholder.
2. Expand `AppTypography` from a font-family holder into a semantic text system with Arabic fallback support.
3. Add semantic color tokens for neutral surfaces, borders, info, refunds, conflicts, overdue alerts, clinical warnings, and chart states.
4. Replace feature-level raw colors, spacing, and radii with `AppColors`, `AppSpacing`, and `AppRadii`.
5. Upgrade `AppTable` with horizontal scroll, sorting hooks, pagination, selectable rows, empty/loading/error slots, and adaptive card mode.
6. Make topbar controls honest: wire search/branch/notifications, disable them, or replace them with explicit placeholders.
7. Persist theme mode and locale.
8. Add responsive constraints to `DetailSidePanel`, dialogs, and table-heavy screens.
9. Add reduced-motion handling for skeletons and hover animations.
10. Export `SyncStatusBadge` from `design_system.dart` and treat that file as the stable public API for shared UI.

