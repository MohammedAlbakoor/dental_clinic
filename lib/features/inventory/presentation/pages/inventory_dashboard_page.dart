import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/permissions/permission_keys.dart';
import '../../../../core/routing/route_names.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_empty_state.dart';
import '../../../../shared/widgets/app_status_chip.dart';
import '../../../../shared/widgets/app_table.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../accounting/presentation/widgets/finance_widgets.dart';
import '../../data/models/inventory_models.dart';
import '../providers/inventory_providers.dart';
import '../widgets/inventory_item_dialog.dart';
import '../widgets/inventory_widgets.dart';

class InventoryDashboardPage extends ConsumerWidget {
  const InventoryDashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final auth = ref.watch(authControllerProvider);
    final dashboard = ref.watch(inventoryDashboardProvider);
    final lowStock = ref.watch(lowStockItemsProvider);
    final expiring = ref.watch(expiringItemsProvider);

    if (!auth.hasPermission(PermissionKeys.inventoryView)) {
      return ScaffoldPage(
        content: AppEmptyState(
          title: l10n.accessDeniedTitle,
          message: l10n.accessDeniedMessage,
          icon: FluentIcons.lock,
        ),
      );
    }

    return ScaffoldPage(
      header: PageHeader(
        title: Row(
          children: [
            Expanded(child: Text(l10n.inventoryDashboard)),
            AppButton.secondary(
              label: l10n.refresh,
              icon: FluentIcons.refresh,
              compact: true,
              onPressed: () {
                ref.invalidate(inventoryDashboardProvider);
                ref.invalidate(lowStockItemsProvider);
                ref.invalidate(expiringItemsProvider);
              },
            ),
          ],
        ),
      ),
      content: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: ListView(
          children: [
            dashboard.when(
              loading: () => const Center(child: ProgressRing()),
              error: (error, _) => AppEmptyState(
                title: l10n.operationFailed,
                message: error.toString(),
                icon: FluentIcons.error,
              ),
              data: (data) => Wrap(
                spacing: AppSpacing.md,
                runSpacing: AppSpacing.md,
                children: [
                  _Kpi(
                    title: l10n.totalItems,
                    value: '${data.totalItems}',
                    icon: FluentIcons.package,
                  ),
                  _Kpi(
                    title: l10n.lowStock,
                    value: '${data.lowStockCount}',
                    icon: FluentIcons.warning,
                    tone: AppStatusTone.warning,
                  ),
                  _Kpi(
                    title: l10n.expiringSoon,
                    value: '${data.expiringSoonCount}',
                    icon: FluentIcons.calendar,
                    tone: AppStatusTone.danger,
                  ),
                  _Kpi(
                    title: l10n.stockValue,
                    value: inventoryMoney(data.stockValue),
                    icon: FluentIcons.money,
                  ),
                  _Kpi(
                    title: l10n.activeItems,
                    value: '${data.activeItems}',
                    icon: FluentIcons.check_mark,
                    tone: AppStatusTone.success,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                if (auth.hasPermission(PermissionKeys.inventoryCreate))
                  AppButton.primary(
                    label: l10n.addInventoryItem,
                    icon: FluentIcons.add,
                    onPressed: () =>
                        showInventoryItemDialog(context: context, ref: ref),
                  ),
                AppButton.secondary(
                  label: l10n.inventory,
                  icon: FluentIcons.package,
                  onPressed: () => context.go(RoutePaths.inventoryList),
                ),
                AppButton.secondary(
                  label: l10n.purchases,
                  icon: FluentIcons.shopping_cart,
                  onPressed: () => context.go(RoutePaths.purchases),
                ),
                AppButton.secondary(
                  label: l10n.suppliers,
                  icon: FluentIcons.shop,
                  onPressed: () => context.go(RoutePaths.suppliers),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              l10n.lowStock,
              style: FluentTheme.of(context).typography.subtitle,
            ),
            const SizedBox(height: AppSpacing.sm),
            lowStock.when(
              loading: () => AppTable<InventoryItemModel>(
                loading: true,
                rows: const [],
                columns: _columns(context),
              ),
              error: (error, _) => AppEmptyState(
                title: l10n.operationFailed,
                message: error.toString(),
                icon: FluentIcons.error,
              ),
              data: (rows) => AppTable<InventoryItemModel>(
                rows: rows,
                columns: _columns(context),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              l10n.expiringSoon,
              style: FluentTheme.of(context).typography.subtitle,
            ),
            const SizedBox(height: AppSpacing.sm),
            expiring.when(
              loading: () => AppTable<InventoryItemModel>(
                loading: true,
                rows: const [],
                columns: _columns(context),
              ),
              error: (error, _) => AppEmptyState(
                title: l10n.operationFailed,
                message: error.toString(),
                icon: FluentIcons.error,
              ),
              data: (rows) => AppTable<InventoryItemModel>(
                rows: rows,
                columns: _columns(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<AppTableColumn<InventoryItemModel>> _columns(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return [
      AppTableColumn(
        label: l10n.name,
        flex: 2,
        cellBuilder: (_, item) => Text(item.name),
      ),
      AppTableColumn(
        label: l10n.quantityOnHand,
        cellBuilder: (_, item) => Text(inventoryNumber(item.quantityOnHand)),
      ),
      AppTableColumn(
        label: l10n.minimumQuantity,
        cellBuilder: (_, item) => Text(inventoryNumber(item.minimumQuantity)),
      ),
      AppTableColumn(
        label: l10n.expiryDate,
        cellBuilder: (_, item) => Text(inventoryDate(item.expiryDate)),
      ),
    ];
  }
}

class _Kpi extends StatelessWidget {
  const _Kpi({
    required this.title,
    required this.value,
    required this.icon,
    this.tone = AppStatusTone.info,
  });

  final String title;
  final String value;
  final IconData icon;
  final AppStatusTone tone;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 240,
      height: 120,
      child: FinanceKpiCard(title: title, value: value, icon: icon, tone: tone),
    );
  }
}
