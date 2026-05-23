import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/permissions/permission_keys.dart';
import '../../core/routing/route_names.dart';
import '../../core/theme/app_spacing.dart';
import '../../features/accounting/presentation/widgets/add_expense_dialog.dart';
import '../../features/accounting/presentation/widgets/create_invoice_dialog.dart';
import '../../features/accounting/presentation/widgets/receive_payment_dialog.dart';
import '../../features/appointments/presentation/widgets/create_appointment_dialog.dart';
import '../../features/auth/presentation/controllers/auth_controller.dart';
import '../../features/auth/presentation/widgets/change_password_dialog.dart';
import '../../features/branches/presentation/widgets/branch_switcher.dart';
import '../../features/inventory/presentation/widgets/inventory_item_dialog.dart';
import '../../features/inventory/presentation/widgets/purchase_dialog.dart';
import '../../features/inventory/presentation/widgets/supplier_dialog.dart';
import '../../features/notifications/presentation/widgets/notification_center_button.dart';
import '../../features/patients/presentation/widgets/patient_form_dialog.dart';
import '../../features/search/presentation/widgets/global_search_box.dart';
import '../../features/treatment_plans/presentation/widgets/treatment_plan_form_dialog.dart';
import '../../features/visits/presentation/widgets/visit_form_dialog.dart';
import '../providers/app_locale_provider.dart';
import '../providers/theme_mode_provider.dart';
import 'quick_add_menu.dart';
import 'sync_status_badge.dart';

class AppTopBar extends ConsumerStatefulWidget {
  const AppTopBar({this.navigationOpen, this.onToggleNavigation, super.key});

  final bool? navigationOpen;
  final VoidCallback? onToggleNavigation;

  @override
  ConsumerState<AppTopBar> createState() => _AppTopBarState();
}

class _AppTopBarState extends ConsumerState<AppTopBar> {
  final _profileFlyoutController = FlyoutController();
  final _toolsFlyoutController = FlyoutController();

  @override
  void dispose() {
    _profileFlyoutController.dispose();
    _toolsFlyoutController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = ref.watch(effectiveAppLocaleProvider);
    final auth = ref.watch(authControllerProvider);
    final user = auth.currentUser;

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 900;
        final narrow = constraints.maxWidth < 650;

        final theme = FluentTheme.of(context);
        final isDark = theme.brightness == Brightness.dark;

        return Container(
          height: 58,
          padding: const EdgeInsetsDirectional.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: theme.micaBackgroundColor,
            border: Border(
              bottom: BorderSide(color: theme.resources.cardStrokeColorDefault),
            ),
          ),
          child: Row(
            children: [
              if (widget.onToggleNavigation != null) ...[
                Tooltip(
                  message: l10n.toggleNavigation,
                  child: IconButton(
                    icon: Icon(
                      widget.navigationOpen == true
                          ? FluentIcons.back_to_window
                          : WindowsIcons.global_nav_button,
                    ),
                    onPressed: widget.onToggleNavigation,
                  ),
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: narrow
                      ? Text(
                          l10n.appTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: FluentTheme.of(context).typography.subtitle,
                        )
                      : SizedBox(
                          width: compact ? 360 : 460,
                          child: const GlobalSearchBox(),
                        ),
                ),
              ),
              if (!narrow) ...[
                const SizedBox(width: 12),
                const SyncStatusBadge(),
              ],
              if (!compact) ...[
                const SizedBox(width: 12),
                const BranchSwitcher(),
              ],
              if (!narrow) ...[
                const SizedBox(width: 8),
                ComboBox<Locale>(
                  value: locale,
                  placeholder: Text(l10n.language),
                  items: [
                    ComboBoxItem(
                      value: const Locale('en'),
                      child: Text(l10n.english),
                    ),
                    ComboBoxItem(
                      value: const Locale('ar'),
                      child: Text(l10n.arabic),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      ref.read(appLocaleProvider.notifier).setLocale(value);
                    }
                  },
                ),
              ],
              const SizedBox(width: 8),
              Tooltip(
                message: l10n.darkMode,
                child: IconButton(
                  icon: Icon(
                    isDark ? FluentIcons.clear_night : FluentIcons.sunny,
                  ),
                  onPressed: () {
                    ref
                        .read(themeModeProvider.notifier)
                        .setThemeMode(
                          isDark ? ThemeMode.light : ThemeMode.dark,
                        );
                  },
                ),
              ),
              if (!narrow) ...[
                const SizedBox(width: 8),
                QuickAddMenu(
                  actions: _quickAddActions(context, l10n, auth),
                  compact: compact,
                ),
                if (auth.hasPermission(PermissionKeys.notificationsView))
                  const NotificationCenterButton(),
              ] else ...[
                const SizedBox(width: 8),
                FlyoutTarget(
                  controller: _toolsFlyoutController,
                  child: Tooltip(
                    message: l10n.quickActions,
                    child: IconButton(
                      icon: const Icon(FluentIcons.more),
                      onPressed: () =>
                          _showCompactTools(context, l10n, auth, locale),
                    ),
                  ),
                ),
              ],
              FlyoutTarget(
                controller: _profileFlyoutController,
                child: Tooltip(
                  message: l10n.userMenu,
                  child: IconButton(
                    icon: const Icon(FluentIcons.contact),
                    onPressed: () {
                      _profileFlyoutController.showFlyout<void>(
                        placementMode: FlyoutPlacementMode.bottomRight.resolve(
                          Directionality.of(context),
                        ),
                        builder: (context) => MenuFlyout(
                          constraints: const BoxConstraints(minWidth: 260),
                          items: [
                            MenuFlyoutItem(
                              leading: const Icon(FluentIcons.contact),
                              text: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(user?.name ?? l10n.userMenu),
                                  if (user?.email.isNotEmpty ?? false)
                                    Text(
                                      user!.email,
                                      style: FluentTheme.of(
                                        context,
                                      ).typography.caption,
                                    ),
                                  if (auth.isOffline)
                                    Text(
                                      l10n.sessionOffline,
                                      style: FluentTheme.of(
                                        context,
                                      ).typography.caption,
                                    ),
                                ],
                              ),
                              onPressed: null,
                            ),
                            MenuFlyoutItem(
                              leading: const Icon(FluentIcons.lock),
                              text: Text(l10n.changePassword),
                              onPressed: auth.isOffline
                                  ? null
                                  : () => showChangePasswordDialog(
                                      context: context,
                                      ref: ref,
                                    ),
                            ),
                            MenuFlyoutItem(
                              leading: const Icon(FluentIcons.sign_out),
                              text: Text(l10n.logout),
                              onPressed: () async {
                                await ref
                                    .read(authControllerProvider.notifier)
                                    .logout();
                                if (context.mounted) {
                                  context.go(RoutePaths.login);
                                }
                              },
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showCompactTools(
    BuildContext context,
    AppLocalizations l10n,
    AuthState auth,
    Locale locale,
  ) {
    _toolsFlyoutController.showFlyout<void>(
      placementMode: FlyoutPlacementMode.bottomRight.resolve(
        Directionality.of(context),
      ),
      builder: (context) => FlyoutContent(
        child: SizedBox(
          width: 320,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const GlobalSearchBox(),
              const SizedBox(height: AppSpacing.sm),
              const SyncStatusBadge(),
              const SizedBox(height: AppSpacing.sm),
              const BranchSwitcher(),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Expanded(
                    child: ComboBox<Locale>(
                      value: locale,
                      placeholder: Text(l10n.language),
                      isExpanded: true,
                      items: [
                        ComboBoxItem(
                          value: const Locale('en'),
                          child: Text(l10n.english),
                        ),
                        ComboBoxItem(
                          value: const Locale('ar'),
                          child: Text(l10n.arabic),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          ref.read(appLocaleProvider.notifier).setLocale(value);
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  QuickAddMenu(
                    actions: _quickAddActions(context, l10n, auth),
                    compact: true,
                  ),
                  if (auth.hasPermission(PermissionKeys.notificationsView))
                    const NotificationCenterButton(),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<QuickAddAction> _quickAddActions(
    BuildContext context,
    AppLocalizations l10n,
    AuthState auth,
  ) {
    final actions = <QuickAddAction>[];

    if (auth.hasPermission(PermissionKeys.patientsCreate)) {
      actions.add(
        QuickAddAction(
          label: l10n.addPatient,
          icon: FluentIcons.people,
          onPressed: () => showPatientFormDialog(context: context, ref: ref),
        ),
      );
    }

    if (auth.hasPermission(PermissionKeys.appointmentsCreate)) {
      actions.add(
        QuickAddAction(
          label: l10n.addAppointment,
          icon: FluentIcons.calendar,
          onPressed: () =>
              showCreateAppointmentDialog(context: context, ref: ref),
        ),
      );
    }

    if (auth.hasPermission(PermissionKeys.visitsCreate)) {
      actions.add(
        QuickAddAction(
          label: l10n.addVisit,
          icon: FluentIcons.clipboard_list,
          onPressed: () => showVisitFormDialog(context: context, ref: ref),
        ),
      );
    }

    if (auth.hasPermission(PermissionKeys.financeInvoicesCreate)) {
      actions.add(
        QuickAddAction(
          label: l10n.createInvoice,
          icon: FluentIcons.invoice,
          onPressed: () => showCreateInvoiceDialog(context: context, ref: ref),
        ),
      );
    }

    if (auth.hasPermission(PermissionKeys.financePaymentsCreate)) {
      actions.add(
        QuickAddAction(
          label: l10n.addPayment,
          icon: FluentIcons.payment_card,
          onPressed: () => showReceivePaymentDialog(context: context, ref: ref),
        ),
      );
    }

    if (auth.hasPermission(PermissionKeys.financeExpensesCreate)) {
      actions.add(
        QuickAddAction(
          label: l10n.addExpense,
          icon: FluentIcons.money,
          onPressed: () => showAddExpenseDialog(context: context, ref: ref),
        ),
      );
    }

    if (auth.hasPermission(PermissionKeys.inventoryCreate)) {
      actions.add(
        QuickAddAction(
          label: l10n.addInventoryItem,
          icon: FluentIcons.product,
          onPressed: () => showInventoryItemDialog(context: context, ref: ref),
        ),
      );
    }

    if (auth.hasPermission(PermissionKeys.purchasesCreate)) {
      actions.add(
        QuickAddAction(
          label: l10n.createPurchase,
          icon: FluentIcons.shopping_cart,
          onPressed: () => showPurchaseDialog(context: context, ref: ref),
        ),
      );
    }

    if (auth.hasPermission(PermissionKeys.suppliersCreate)) {
      actions.add(
        QuickAddAction(
          label: l10n.addSupplier,
          icon: FluentIcons.shop,
          onPressed: () => showSupplierDialog(context: context, ref: ref),
        ),
      );
    }

    if (auth.hasPermission(PermissionKeys.clinicalLabCasesManage)) {
      actions.add(
        QuickAddAction(
          label: l10n.labCase,
          icon: FluentIcons.test_beaker,
          disabledReason: l10n.selectPatientLabCases,
          onPressed: null,
        ),
      );
    }

    if (auth.hasPermission(PermissionKeys.treatmentPlansCreate)) {
      actions.add(
        QuickAddAction(
          label: l10n.newTreatmentPlan,
          icon: FluentIcons.medical_care,
          onPressed: () =>
              showTreatmentPlanFormDialog(context: context, ref: ref),
        ),
      );
    }

    return actions;
  }
}
