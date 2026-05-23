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
import '../widgets/inventory_item_dialog.dart';
import '../widgets/inventory_widgets.dart';

class InventoryListPage extends ConsumerStatefulWidget {
  const InventoryListPage({super.key});

  @override
  ConsumerState<InventoryListPage> createState() => _InventoryListPageState();
}

class _InventoryListPageState extends ConsumerState<InventoryListPage> {
  String _search = '';
  String? _status;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final auth = ref.watch(authControllerProvider);
    final items = ref.watch(inventoryItemsProvider);

    return ScaffoldPage(
      header: PageHeader(
        title: Row(
          children: [
            Expanded(child: Text(l10n.inventory)),
            SizedBox(
              width: 220,
              child: TextBox(
                placeholder: l10n.search,
                onChanged: (value) => setState(() => _search = value),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            SizedBox(
              width: 150,
              child: ComboBox<String>(
                value: _status ?? '',
                isExpanded: true,
                items: [
                  ComboBoxItem(value: '', child: Text(l10n.all)),
                  ComboBoxItem(value: 'active', child: Text(l10n.active)),
                  ComboBoxItem(value: 'low_stock', child: Text(l10n.lowStock)),
                  ComboBoxItem(
                    value: 'expiring',
                    child: Text(l10n.expiringSoon),
                  ),
                ],
                onChanged: (value) => setState(
                  () => _status = value == null || value.isEmpty ? null : value,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            AppButton.secondary(
              label: l10n.refresh,
              icon: FluentIcons.refresh,
              compact: true,
              onPressed: () => ref.invalidate(inventoryItemsProvider),
            ),
            if (auth.hasPermission(PermissionKeys.inventoryCreate)) ...[
              const SizedBox(width: AppSpacing.sm),
              AppButton.primary(
                label: l10n.addInventoryItem,
                icon: FluentIcons.add,
                compact: true,
                onPressed: () =>
                    showInventoryItemDialog(context: context, ref: ref),
              ),
            ],
          ],
        ),
      ),
      content: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: items.when(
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
            rows: _filtered(rows),
            columns: _columns(context),
            onRowPressed: (item) =>
                context.go(RoutePaths.inventoryItemDetails(item.uuid)),
            emptyState: AppEmptyState(
              title: l10n.noInventoryTitle,
              message: l10n.noInventoryMessage,
              icon: FluentIcons.package,
            ),
          ),
        ),
      ),
    );
  }

  List<InventoryItemModel> _filtered(List<InventoryItemModel> rows) {
    final query = _search.trim().toLowerCase();
    return rows.where((item) {
      final matchesStatus = switch (_status) {
        null => true,
        'low_stock' => item.isLowStock,
        'expiring' => item.isExpiringSoon,
        _ => item.status == _status,
      };
      final matchesSearch =
          query.isEmpty ||
          item.name.toLowerCase().contains(query) ||
          (item.sku ?? '').toLowerCase().contains(query) ||
          (item.barcode ?? '').toLowerCase().contains(query) ||
          (item.categoryName ?? '').toLowerCase().contains(query);
      return matchesStatus && matchesSearch;
    }).toList();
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
        label: l10n.sku,
        cellBuilder: (_, item) => Text(item.sku ?? '-'),
      ),
      AppTableColumn(
        label: l10n.category,
        cellBuilder: (_, item) =>
            Text(item.categoryName ?? item.categoryCode ?? '-'),
      ),
      AppTableColumn(
        label: l10n.quantityOnHand,
        cellBuilder: (_, item) => Text(inventoryNumber(item.quantityOnHand)),
      ),
      AppTableColumn(
        label: l10n.expiryDate,
        cellBuilder: (_, item) => Text(inventoryDate(item.expiryDate)),
      ),
      AppTableColumn(
        label: l10n.status,
        cellBuilder: (_, item) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (item.isLowStock)
              InventoryStatusChip(label: l10n.lowStock, warning: true)
            else if (item.isExpiringSoon)
              InventoryStatusChip(label: l10n.expiringSoon, danger: true)
            else
              InventoryStatusChip(label: item.status),
          ],
        ),
      ),
    ];
  }
}
