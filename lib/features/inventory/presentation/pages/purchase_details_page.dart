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
import '../../data/models/inventory_models.dart';
import '../providers/inventory_providers.dart';
import '../widgets/inventory_widgets.dart';
import '../widgets/purchase_dialog.dart';

class PurchaseDetailsPage extends ConsumerWidget {
  const PurchaseDetailsPage({required this.uuid, super.key});

  final String uuid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final purchase = ref.watch(purchaseDetailsProvider(uuid));
    final auth = ref.watch(authControllerProvider);

    return ScaffoldPage(
      header: PageHeader(
        title: Row(
          children: [
            IconButton(
              icon: const Icon(FluentIcons.back),
              onPressed: () => context.go(RoutePaths.purchases),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: Text(l10n.purchaseDetails)),
          ],
        ),
      ),
      content: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: purchase.when(
          loading: () => const Center(child: ProgressRing()),
          error: (error, _) => AppEmptyState(
            title: l10n.operationFailed,
            message: error.toString(),
            icon: FluentIcons.error,
          ),
          data: (purchase) {
            if (purchase == null) {
              return AppEmptyState(
                title: l10n.noDataTitle,
                message: l10n.noDataMessage,
                icon: FluentIcons.shopping_cart,
              );
            }
            final hasPayments =
                purchase.supplierPayments.isNotEmpty || purchase.paidAmount > 0;
            final canMutate = !hasPayments && purchase.status != 'cancelled';
            final blockReason = purchase.status == 'cancelled'
                ? l10n.purchaseAlreadyCancelled
                : hasPayments
                ? l10n.purchaseHasSupplierPaymentsLock
                : null;
            return ListView(
              children: [
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: InventoryStatusChip(
                              label: purchase.status,
                              warning: purchase.status == 'partially_paid',
                              danger: purchase.status == 'unpaid',
                            ),
                          ),
                          if (auth.hasPermission(
                            PermissionKeys.purchasesUpdate,
                          )) ...[
                            AppButton.secondary(
                              label: l10n.edit,
                              icon: FluentIcons.edit,
                              compact: true,
                              onPressed: canMutate
                                  ? () async {
                                      final saved = await showPurchaseDialog(
                                        context: context,
                                        ref: ref,
                                        purchase: purchase,
                                      );
                                      if (saved != null && context.mounted) {
                                        ref.invalidate(
                                          purchaseDetailsProvider(uuid),
                                        );
                                      }
                                    }
                                  : null,
                            ),
                          ],
                          if (auth.hasPermission(
                            PermissionKeys.purchasesVoid,
                          )) ...[
                            const SizedBox(width: AppSpacing.sm),
                            AppButton.danger(
                              label: l10n.cancel,
                              icon: FluentIcons.cancel,
                              compact: true,
                              onPressed: canMutate
                                  ? () =>
                                        _cancelPurchase(context, ref, purchase)
                                  : null,
                            ),
                          ],
                        ],
                      ),
                      if (blockReason != null) ...[
                        const SizedBox(height: AppSpacing.md),
                        InfoBar(
                          title: Text(l10n.purchaseLocked),
                          content: Text(blockReason),
                          severity: InfoBarSeverity.warning,
                        ),
                      ],
                      const SizedBox(height: AppSpacing.md),
                      Wrap(
                        spacing: AppSpacing.xl,
                        runSpacing: AppSpacing.sm,
                        children: [
                          _Detail(
                            label: l10n.purchaseNumber,
                            value: purchase.purchaseNumber ?? '-',
                          ),
                          _Detail(
                            label: l10n.supplier,
                            value: purchase.supplierName ?? '-',
                          ),
                          _Detail(
                            label: l10n.purchaseDate,
                            value: inventoryDate(purchase.purchaseDate),
                          ),
                          _Detail(
                            label: l10n.dueDate,
                            value: purchase.dueDate == null
                                ? '-'
                                : inventoryDate(purchase.dueDate!),
                          ),
                          _Detail(
                            label: l10n.subtotal,
                            value: inventoryMoney(purchase.subtotal),
                          ),
                          _Detail(
                            label: l10n.tax,
                            value: inventoryMoney(purchase.taxValue),
                          ),
                          _Detail(
                            label: l10n.total,
                            value: inventoryMoney(purchase.total),
                          ),
                          _Detail(
                            label: l10n.paidAmount,
                            value: inventoryMoney(purchase.paidAmount),
                          ),
                          _Detail(
                            label: l10n.remaining,
                            value: inventoryMoney(purchase.remainingAmount),
                          ),
                          _Detail(
                            label: l10n.status,
                            value: localizedCodeLabel(context, purchase.status),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  l10n.purchaseItems,
                  style: FluentTheme.of(context).typography.subtitle,
                ),
                const SizedBox(height: AppSpacing.sm),
                AppTable<PurchaseItemModel>(
                  rows: purchase.items,
                  columns: [
                    AppTableColumn(
                      label: l10n.description,
                      flex: 3,
                      cellBuilder: (_, item) => Text(item.description),
                    ),
                    AppTableColumn(
                      label: l10n.inventoryDetails,
                      flex: 2,
                      cellBuilder: (_, item) => Text(
                        item.inventoryItemName ?? item.inventoryItemUuid ?? '-',
                      ),
                    ),
                    AppTableColumn(
                      label: l10n.quantity,
                      cellBuilder: (_, item) =>
                          Text(inventoryNumber(item.quantity)),
                    ),
                    AppTableColumn(
                      label: l10n.unitPrice,
                      cellBuilder: (_, item) =>
                          Text(inventoryMoney(item.unitPrice)),
                    ),
                    AppTableColumn(
                      label: l10n.total,
                      cellBuilder: (_, item) => Text(
                        inventoryMoney(item.total ?? item.calculatedTotal),
                      ),
                    ),
                  ],
                ),
                if (purchase.supplierPayments.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    l10n.supplierPayments,
                    style: FluentTheme.of(context).typography.subtitle,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  AppTable<SupplierPaymentModel>(
                    rows: purchase.supplierPayments,
                    columns: [
                      AppTableColumn(
                        label: l10n.date,
                        cellBuilder: (_, payment) =>
                            Text(inventoryDate(payment.paymentDate)),
                      ),
                      AppTableColumn(
                        label: l10n.referenceNumber,
                        flex: 2,
                        cellBuilder: (_, payment) =>
                            Text(payment.referenceNumber ?? payment.uuid),
                      ),
                      AppTableColumn(
                        label: l10n.paymentMethod,
                        cellBuilder: (_, payment) =>
                            Text(payment.paymentMethod),
                      ),
                      AppTableColumn(
                        label: l10n.amount,
                        cellBuilder: (_, payment) =>
                            Text(inventoryMoney(payment.amount)),
                      ),
                    ],
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _cancelPurchase(
    BuildContext context,
    WidgetRef ref,
    PurchaseModel purchase,
  ) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await ConfirmDialog.show(
      context: context,
      title: l10n.cancelPurchase,
      message: l10n.cancelPurchaseMessage,
      destructive: true,
    );
    if (!confirmed) return;
    final ok = await ref
        .read(inventoryActionControllerProvider.notifier)
        .deletePurchase(purchase, reason: l10n.cancelledFromPurchaseDetails);
    if (!context.mounted) return;
    await AppToast.show(
      context,
      title: ok ? l10n.purchaseCancelled : l10n.operationFailed,
      message: ok
          ? null
          : ref.read(inventoryActionControllerProvider).errorMessage,
      type: ok ? AppToastType.success : AppToastType.error,
    );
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
