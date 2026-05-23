import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/permissions/permission_keys.dart';
import '../../../../core/routing/route_names.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/app_dialog.dart';
import '../../../../shared/widgets/app_empty_state.dart';
import '../../../../shared/widgets/app_table.dart';
import '../../../../shared/widgets/app_toast.dart';
import '../../../../shared/utils/localized_code_labels.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../inventory/presentation/widgets/inventory_widgets.dart';
import '../../data/models/asset_models.dart';
import '../providers/assets_providers.dart';
import '../widgets/asset_dialogs.dart';

class AssetDetailsPage extends ConsumerWidget {
  const AssetDetailsPage({required this.uuid, super.key});

  final String uuid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final auth = ref.watch(authControllerProvider);
    final asset = ref.watch(assetDetailsProvider(uuid));

    return ScaffoldPage(
      header: PageHeader(
        title: Row(
          children: [
            IconButton(
              icon: const Icon(FluentIcons.back),
              onPressed: () => context.go(RoutePaths.assets),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: Text(l10n.assetDetails)),
          ],
        ),
      ),
      content: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: asset.when(
          loading: () => const Center(child: ProgressRing()),
          error: (error, _) => AppEmptyState(
            title: l10n.operationFailed,
            message: error.toString(),
            icon: FluentIcons.error,
          ),
          data: (asset) {
            if (asset == null) {
              return AppEmptyState(
                title: l10n.noDataTitle,
                message: l10n.noDataMessage,
                icon: FluentIcons.asset_library,
              );
            }
            return ListView(
              children: [
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            asset.name,
                            style: FluentTheme.of(context).typography.subtitle,
                          ),
                          const Spacer(),
                          if (auth.hasPermission(PermissionKeys.assetsUpdate))
                            AppButton.secondary(
                              label: l10n.edit,
                              icon: FluentIcons.edit,
                              compact: true,
                              onPressed: () => showAssetDialog(
                                context: context,
                                ref: ref,
                                asset: asset,
                              ),
                            ),
                          if (auth.hasPermission(
                            PermissionKeys.assetsMaintenanceManage,
                          )) ...[
                            const SizedBox(width: AppSpacing.sm),
                            AppButton.primary(
                              label: l10n.scheduleMaintenance,
                              icon: FluentIcons.calendar,
                              compact: true,
                              onPressed: () => showMaintenanceDialog(
                                context: context,
                                ref: ref,
                                assetUuid: asset.uuid,
                              ),
                            ),
                          ],
                          if (auth.hasPermission(
                            PermissionKeys.assetsDelete,
                          )) ...[
                            const SizedBox(width: AppSpacing.sm),
                            AppButton.danger(
                              label: l10n.archive,
                              icon: FluentIcons.blocked,
                              compact: true,
                              onPressed: () => _delete(context, ref, asset),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Wrap(
                        spacing: AppSpacing.xl,
                        runSpacing: AppSpacing.sm,
                        children: [
                          _Detail(
                            label: l10n.serialNumber,
                            value: asset.serialNumber ?? '-',
                          ),
                          _Detail(
                            label: l10n.category,
                            value: asset.categoryName ?? '-',
                          ),
                          _Detail(
                            label: l10n.location,
                            value: asset.location ?? '-',
                          ),
                          _Detail(
                            label: l10n.purchaseDateAsset,
                            value: inventoryDate(asset.purchaseDate),
                          ),
                          _Detail(
                            label: l10n.purchasePrice,
                            value: inventoryMoney(asset.purchasePrice),
                          ),
                          _Detail(
                            label: l10n.warrantyUntil,
                            value: inventoryDate(asset.warrantyUntil),
                          ),
                          _Detail(
                            label: l10n.annualDepreciation,
                            value: inventoryMoney(asset.annualDepreciation),
                          ),
                          _Detail(
                            label: l10n.bookValue,
                            value: inventoryMoney(asset.bookValue),
                          ),
                          _Detail(
                            label: l10n.status,
                            value: localizedCodeLabel(context, asset.status),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  l10n.maintenanceCalendar,
                  style: FluentTheme.of(context).typography.subtitle,
                ),
                const SizedBox(height: AppSpacing.sm),
                AppTable<AssetMaintenanceModel>(
                  rows: asset.maintenance,
                  columns: [
                    AppTableColumn(
                      label: l10n.scheduledDate,
                      cellBuilder: (_, row) =>
                          Text(inventoryDate(row.scheduledDate)),
                    ),
                    AppTableColumn(
                      label: l10n.completedDate,
                      cellBuilder: (_, row) =>
                          Text(inventoryDate(row.completedDate)),
                    ),
                    AppTableColumn(
                      label: l10n.maintenanceCost,
                      cellBuilder: (_, row) => Text(inventoryMoney(row.cost)),
                    ),
                    AppTableColumn(
                      label: l10n.status,
                      cellBuilder: (_, row) => Text(row.status),
                    ),
                    AppTableColumn(
                      label: l10n.notes,
                      flex: 2,
                      cellBuilder: (_, row) => Text(row.notes ?? '-'),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    AssetModel asset,
  ) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await ConfirmDialog.show(
      context: context,
      title: l10n.archive,
      message: l10n.deleteAssetMessage,
      confirmLabel: l10n.archive,
      destructive: true,
    );
    if (!confirmed) return;
    final deleted = await ref
        .read(assetsActionControllerProvider.notifier)
        .deleteAsset(asset);
    if (!context.mounted) return;
    await AppToast.show(
      context,
      title: deleted ? l10n.assetDeleted : l10n.operationFailed,
      message: deleted
          ? null
          : ref.read(assetsActionControllerProvider).errorMessage,
      type: deleted ? AppToastType.success : AppToastType.error,
    );
    if (deleted && context.mounted) context.go(RoutePaths.assets);
  }
}

class _Detail extends StatelessWidget {
  const _Detail({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 190,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: FluentTheme.of(context).typography.caption),
          const SizedBox(height: AppSpacing.xxs),
          Text(value),
        ],
      ),
    );
  }
}
