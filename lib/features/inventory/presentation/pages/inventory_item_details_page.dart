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
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../data/models/inventory_models.dart';
import '../providers/inventory_providers.dart';
import '../widgets/inventory_item_dialog.dart';
import '../widgets/inventory_widgets.dart';
import '../widgets/stock_action_dialogs.dart';

class InventoryItemDetailsPage extends ConsumerWidget {
  const InventoryItemDetailsPage({required this.uuid, super.key});

  final String uuid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final item = ref.watch(inventoryItemDetailsProvider(uuid));
    final movements = ref.watch(inventoryMovementsProvider(uuid));
    final auth = ref.watch(authControllerProvider);

    return ScaffoldPage(
      header: PageHeader(
        title: Row(
          children: [
            IconButton(
              icon: const Icon(FluentIcons.back),
              onPressed: () => context.go(RoutePaths.inventoryList),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: Text(l10n.inventoryDetails)),
            IconButton(
              icon: const Icon(FluentIcons.refresh),
              onPressed: () {
                ref.invalidate(inventoryItemDetailsProvider(uuid));
                ref.invalidate(inventoryMovementsProvider(uuid));
              },
            ),
          ],
        ),
      ),
      content: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: item.when(
          loading: () => const Center(child: ProgressRing()),
          error: (error, _) => AppEmptyState(
            title: l10n.operationFailed,
            message: error.toString(),
            icon: FluentIcons.error,
          ),
          data: (item) {
            if (item == null) {
              return AppEmptyState(
                title: l10n.noDataTitle,
                message: l10n.noDataMessage,
                icon: FluentIcons.package,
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
                          InventoryStatusChip(
                            label: item.isLowStock
                                ? l10n.lowStock
                                : item.isExpiringSoon
                                ? l10n.expiringSoon
                                : item.status,
                            warning: item.isLowStock,
                            danger: item.isExpiringSoon,
                          ),
                          const Spacer(),
                          if (auth.hasPermission(
                            PermissionKeys.inventoryUpdate,
                          )) ...[
                            AppButton.secondary(
                              label: l10n.edit,
                              icon: FluentIcons.edit,
                              compact: true,
                              onPressed: () => showInventoryItemDialog(
                                context: context,
                                ref: ref,
                                item: item,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            AppButton.secondary(
                              label: l10n.adjustStock,
                              icon: FluentIcons.edit,
                              compact: true,
                              onPressed: () => showStockAdjustmentDialog(
                                context: context,
                                ref: ref,
                                itemUuid: item.uuid,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            AppButton.secondary(
                              label: l10n.transferStock,
                              icon: FluentIcons.switcher_start_end,
                              compact: true,
                              onPressed: () => showBranchTransferDialog(
                                context: context,
                                ref: ref,
                                itemUuid: item.uuid,
                              ),
                            ),
                          ],
                          if (auth.hasPermission(
                            PermissionKeys.inventoryDelete,
                          )) ...[
                            const SizedBox(width: AppSpacing.sm),
                            AppButton.danger(
                              label: l10n.archive,
                              icon: FluentIcons.blocked,
                              compact: true,
                              onPressed: () => _delete(context, ref, item),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Wrap(
                        spacing: AppSpacing.xl,
                        runSpacing: AppSpacing.sm,
                        children: [
                          _Detail(label: l10n.name, value: item.name),
                          _Detail(label: l10n.sku, value: item.sku ?? '-'),
                          _Detail(
                            label: l10n.barcode,
                            value: item.barcode ?? '-',
                          ),
                          _Detail(
                            label: l10n.category,
                            value: item.categoryName ?? '-',
                          ),
                          _Detail(
                            label: l10n.supplier,
                            value: item.supplierName ?? '-',
                          ),
                          _Detail(label: l10n.unit, value: item.unit),
                          _Detail(
                            label: l10n.quantityOnHand,
                            value: inventoryNumber(item.quantityOnHand),
                          ),
                          _Detail(
                            label: l10n.minimumQuantity,
                            value: inventoryNumber(item.minimumQuantity),
                          ),
                          _Detail(
                            label: l10n.expiryDate,
                            value: inventoryDate(item.expiryDate),
                          ),
                          _Detail(
                            label: l10n.purchasePrice,
                            value: inventoryMoney(item.purchasePrice),
                          ),
                          _Detail(
                            label: l10n.stockValue,
                            value: inventoryMoney(item.stockValue),
                          ),
                          _Detail(
                            label: l10n.storageLocation,
                            value: item.storageLocation ?? '-',
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  l10n.stockMovements,
                  style: FluentTheme.of(context).typography.subtitle,
                ),
                const SizedBox(height: AppSpacing.sm),
                movements.when(
                  loading: () => AppTable<InventoryMovementModel>(
                    loading: true,
                    rows: const [],
                    columns: _movementColumns(context),
                  ),
                  error: (error, _) => AppEmptyState(
                    title: l10n.operationFailed,
                    message: error.toString(),
                    icon: FluentIcons.error,
                  ),
                  data: (rows) => AppTable<InventoryMovementModel>(
                    rows: rows,
                    columns: _movementColumns(context),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  List<AppTableColumn<InventoryMovementModel>> _movementColumns(
    BuildContext context,
  ) {
    final l10n = AppLocalizations.of(context);
    return [
      AppTableColumn(
        label: l10n.movementType,
        cellBuilder: (context, row) => Text(movementLabel(context, row.type)),
      ),
      AppTableColumn(
        label: l10n.quantity,
        cellBuilder: (_, row) => Text(inventoryNumber(row.quantity)),
      ),
      AppTableColumn(
        label: l10n.balanceAfter,
        cellBuilder: (_, row) => Text(inventoryNumber(row.balanceAfter)),
      ),
      AppTableColumn(
        label: l10n.date,
        cellBuilder: (_, row) => Text(inventoryDate(row.occurredAt)),
      ),
      AppTableColumn(
        label: l10n.notes,
        flex: 2,
        cellBuilder: (_, row) => Text(row.notes ?? '-'),
      ),
    ];
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    InventoryItemModel item,
  ) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await ConfirmDialog.show(
      context: context,
      title: l10n.archive,
      message: l10n.deleteInventoryItemMessage,
      confirmLabel: l10n.archive,
      destructive: true,
    );
    if (!confirmed) return;
    final deleted = await ref
        .read(inventoryActionControllerProvider.notifier)
        .deleteItem(item);
    if (!context.mounted) return;
    await AppToast.show(
      context,
      title: deleted ? l10n.itemDeleted : l10n.operationFailed,
      message: deleted
          ? null
          : ref.read(inventoryActionControllerProvider).errorMessage,
      type: deleted ? AppToastType.success : AppToastType.error,
    );
    if (deleted && context.mounted) context.go(RoutePaths.inventoryList);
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
