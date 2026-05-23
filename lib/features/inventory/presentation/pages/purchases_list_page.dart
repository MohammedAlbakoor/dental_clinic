import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/permissions/permission_keys.dart';
import '../../../../core/routing/route_names.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_empty_state.dart';
import '../../../../shared/widgets/app_table.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../data/models/inventory_models.dart';
import '../providers/inventory_providers.dart';
import '../widgets/inventory_widgets.dart';
import '../widgets/purchase_dialog.dart';

class PurchasesListPage extends ConsumerStatefulWidget {
  const PurchasesListPage({super.key});

  @override
  ConsumerState<PurchasesListPage> createState() => _PurchasesListPageState();
}

class _PurchasesListPageState extends ConsumerState<PurchasesListPage> {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final auth = ref.watch(authControllerProvider);
    final purchases = ref.watch(purchasesProvider);
    final filters = ref.watch(purchaseListFiltersProvider);

    return ScaffoldPage(
      header: PageHeader(
        title: Row(
          children: [
            Expanded(child: Text(l10n.purchases)),
            SizedBox(
              width: 220,
              child: TextBox(
                placeholder: l10n.search,
                onChanged: (value) => ref
                    .read(purchaseListFiltersProvider.notifier)
                    .setSearch(value),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            SizedBox(
              width: 150,
              child: ComboBox<String>(
                value: filters.status ?? '',
                isExpanded: true,
                items: [
                  ComboBoxItem(value: '', child: Text(l10n.all)),
                  ComboBoxItem(value: 'unpaid', child: Text(l10n.unpaid)),
                  ComboBoxItem(
                    value: 'partially_paid',
                    child: Text(l10n.partiallyPaid),
                  ),
                  ComboBoxItem(value: 'paid', child: Text(l10n.paid)),
                ],
                onChanged: (value) => ref
                    .read(purchaseListFiltersProvider.notifier)
                    .setStatus(value),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            AppButton.secondary(
              label: l10n.refresh,
              icon: FluentIcons.refresh,
              compact: true,
              onPressed: () => ref.invalidate(purchasesProvider),
            ),
            if (auth.hasPermission(PermissionKeys.purchasesCreate)) ...[
              const SizedBox(width: AppSpacing.sm),
              AppButton.primary(
                label: l10n.createPurchase,
                icon: FluentIcons.add,
                compact: true,
                onPressed: () => showPurchaseDialog(context: context, ref: ref),
              ),
            ],
          ],
        ),
      ),
      content: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: purchases.when(
          loading: () => AppTable<PurchaseModel>(
            loading: true,
            rows: const [],
            columns: _columns(context),
          ),
          error: (error, _) => AppEmptyState(
            title: l10n.operationFailed,
            message: error.toString(),
            icon: FluentIcons.error,
          ),
          data: (rows) => AppTable<PurchaseModel>(
            rows: rows,
            columns: _columns(context),
            onRowPressed: (purchase) =>
                context.go(RoutePaths.purchaseDetails(purchase.uuid)),
            emptyState: AppEmptyState(
              title: l10n.noPurchasesTitle,
              message: l10n.noPurchasesMessage,
              icon: FluentIcons.shopping_cart,
            ),
          ),
        ),
      ),
    );
  }

  List<AppTableColumn<PurchaseModel>> _columns(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return [
      AppTableColumn(
        label: l10n.purchaseNumber,
        flex: 2,
        cellBuilder: (_, row) => Text(row.purchaseNumber ?? '-'),
      ),
      AppTableColumn(
        label: l10n.supplier,
        flex: 2,
        cellBuilder: (_, row) =>
            Text(row.supplierName ?? row.supplierUuid ?? '-'),
      ),
      AppTableColumn(
        label: l10n.purchaseDate,
        cellBuilder: (_, row) => Text(inventoryDate(row.purchaseDate)),
      ),
      AppTableColumn(
        label: l10n.total,
        cellBuilder: (_, row) => Text(inventoryMoney(row.total)),
      ),
      AppTableColumn(
        label: l10n.remaining,
        cellBuilder: (_, row) => Text(inventoryMoney(row.remainingAmount)),
      ),
      AppTableColumn(
        label: l10n.status,
        cellBuilder: (_, row) => InventoryStatusChip(
          label: row.status,
          warning: row.status == 'partially_paid',
          danger: row.status == 'unpaid',
        ),
      ),
    ];
  }
}
