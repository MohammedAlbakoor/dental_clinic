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
import '../../../../shared/utils/localized_code_labels.dart';
import '../../../accounting/presentation/widgets/finance_widgets.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../inventory/presentation/widgets/inventory_widgets.dart';
import '../../data/models/asset_models.dart';
import '../providers/assets_providers.dart';
import '../widgets/asset_dialogs.dart';

class AssetsListPage extends ConsumerWidget {
  const AssetsListPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final auth = ref.watch(authControllerProvider);
    final dashboard = ref.watch(assetsDashboardProvider);
    final assets = ref.watch(assetsProvider);

    return ScaffoldPage(
      header: PageHeader(
        title: Row(
          children: [
            Expanded(child: Text(l10n.assetsDashboard)),
            AppButton.secondary(
              label: l10n.refresh,
              icon: FluentIcons.refresh,
              compact: true,
              onPressed: () {
                ref.invalidate(assetsDashboardProvider);
                ref.invalidate(assetsProvider);
              },
            ),
            if (auth.hasPermission(PermissionKeys.assetsCreate)) ...[
              const SizedBox(width: AppSpacing.sm),
              AppButton.primary(
                label: l10n.addAsset,
                icon: FluentIcons.add,
                compact: true,
                onPressed: () => showAssetDialog(context: context, ref: ref),
              ),
            ],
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
                    title: l10n.totalAssets,
                    value: '${data.totalAssets}',
                    icon: FluentIcons.asset_library,
                  ),
                  _Kpi(
                    title: l10n.activeAssets,
                    value: '${data.activeAssets}',
                    icon: FluentIcons.check_mark,
                    tone: AppStatusTone.success,
                  ),
                  _Kpi(
                    title: l10n.maintenanceAssets,
                    value: '${data.maintenanceAssets}',
                    icon: FluentIcons.repair,
                    tone: AppStatusTone.warning,
                  ),
                  _Kpi(
                    title: l10n.brokenAssets,
                    value: '${data.brokenAssets}',
                    icon: FluentIcons.error,
                    tone: AppStatusTone.danger,
                  ),
                  _Kpi(
                    title: l10n.totalValue,
                    value: inventoryMoney(data.totalValue),
                    icon: FluentIcons.money,
                  ),
                  _Kpi(
                    title: l10n.maintenanceDue,
                    value: '${data.maintenanceDue}',
                    icon: FluentIcons.calendar,
                    tone: AppStatusTone.warning,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            assets.when(
              loading: () => AppTable<AssetModel>(
                loading: true,
                rows: const [],
                columns: _columns(context),
              ),
              error: (error, _) => AppEmptyState(
                title: l10n.operationFailed,
                message: error.toString(),
                icon: FluentIcons.error,
              ),
              data: (rows) => AppTable<AssetModel>(
                rows: rows,
                columns: _columns(context),
                onRowPressed: (asset) =>
                    context.go(RoutePaths.assetDetails(asset.uuid)),
                emptyState: AppEmptyState(
                  title: l10n.noAssetsTitle,
                  message: l10n.noAssetsMessage,
                  icon: FluentIcons.asset_library,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<AppTableColumn<AssetModel>> _columns(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return [
      AppTableColumn(
        label: l10n.name,
        flex: 2,
        cellBuilder: (_, asset) => Text(asset.name),
      ),
      AppTableColumn(
        label: l10n.serialNumber,
        cellBuilder: (_, asset) => Text(asset.serialNumber ?? '-'),
      ),
      AppTableColumn(
        label: l10n.category,
        cellBuilder: (_, asset) =>
            Text(asset.categoryName ?? asset.categoryCode ?? '-'),
      ),
      AppTableColumn(
        label: l10n.location,
        cellBuilder: (_, asset) => Text(asset.location ?? '-'),
      ),
      AppTableColumn(
        label: l10n.purchasePrice,
        cellBuilder: (_, asset) => Text(inventoryMoney(asset.purchasePrice)),
      ),
      AppTableColumn(
        label: l10n.status,
        cellBuilder: (_, asset) => AppStatusChip(
          label: localizedCodeLabel(context, asset.status),
          tone: asset.status == 'broken'
              ? AppStatusTone.danger
              : asset.status == 'maintenance'
              ? AppStatusTone.warning
              : AppStatusTone.success,
        ),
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
      height: 140,
      child: FinanceKpiCard(title: title, value: value, icon: icon, tone: tone),
    );
  }
}
