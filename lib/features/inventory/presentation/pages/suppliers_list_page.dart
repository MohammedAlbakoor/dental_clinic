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
import '../widgets/supplier_dialog.dart';

class SuppliersListPage extends ConsumerStatefulWidget {
  const SuppliersListPage({super.key});

  @override
  ConsumerState<SuppliersListPage> createState() => _SuppliersListPageState();
}

class _SuppliersListPageState extends ConsumerState<SuppliersListPage> {
  String _search = '';
  String? _status;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final auth = ref.watch(authControllerProvider);
    final suppliers = ref.watch(suppliersProvider);

    return ScaffoldPage(
      header: PageHeader(
        title: Row(
          children: [
            Expanded(child: Text(l10n.suppliers)),
            SizedBox(
              width: 220,
              child: TextBox(
                placeholder: l10n.search,
                onChanged: (value) => setState(() => _search = value),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            SizedBox(
              width: 140,
              child: ComboBox<String>(
                value: _status ?? '',
                isExpanded: true,
                items: [
                  ComboBoxItem(value: '', child: Text(l10n.all)),
                  ComboBoxItem(value: 'active', child: Text(l10n.active)),
                  ComboBoxItem(value: 'inactive', child: Text(l10n.inactive)),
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
              onPressed: () => ref.invalidate(suppliersProvider),
            ),
            if (auth.hasPermission(PermissionKeys.suppliersCreate)) ...[
              const SizedBox(width: AppSpacing.sm),
              AppButton.primary(
                label: l10n.addSupplier,
                icon: FluentIcons.add,
                compact: true,
                onPressed: () => showSupplierDialog(context: context, ref: ref),
              ),
            ],
          ],
        ),
      ),
      content: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: suppliers.when(
          loading: () => AppTable<SupplierModel>(
            loading: true,
            rows: const [],
            columns: _columns(context),
          ),
          error: (error, _) => AppEmptyState(
            title: l10n.operationFailed,
            message: error.toString(),
            icon: FluentIcons.error,
          ),
          data: (rows) => AppTable<SupplierModel>(
            rows: _filtered(rows),
            columns: _columns(context),
            onRowPressed: (supplier) =>
                context.go(RoutePaths.supplierDetails(supplier.uuid)),
            emptyState: AppEmptyState(
              title: l10n.noSuppliersTitle,
              message: l10n.noSuppliersMessage,
              icon: FluentIcons.shop,
            ),
          ),
        ),
      ),
    );
  }

  List<SupplierModel> _filtered(List<SupplierModel> rows) {
    final query = _search.trim().toLowerCase();
    return rows.where((row) {
      final matchesStatus = _status == null || row.status == _status;
      final matchesSearch =
          query.isEmpty ||
          row.name.toLowerCase().contains(query) ||
          (row.phone ?? '').toLowerCase().contains(query) ||
          (row.email ?? '').toLowerCase().contains(query) ||
          (row.taxNumber ?? '').toLowerCase().contains(query) ||
          (row.contactName ?? '').toLowerCase().contains(query);
      return matchesStatus && matchesSearch;
    }).toList();
  }

  List<AppTableColumn<SupplierModel>> _columns(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return [
      AppTableColumn(
        label: l10n.name,
        flex: 2,
        cellBuilder: (_, row) => Text(row.name),
      ),
      AppTableColumn(
        label: l10n.contactName,
        cellBuilder: (_, row) => Text(row.contactName ?? '-'),
      ),
      AppTableColumn(
        label: l10n.phone,
        cellBuilder: (_, row) => Text(row.phone ?? '-'),
      ),
      AppTableColumn(
        label: l10n.taxNumber,
        cellBuilder: (_, row) => Text(row.taxNumber ?? '-'),
      ),
      AppTableColumn(
        label: l10n.currentBalance,
        cellBuilder: (_, row) => Text(inventoryMoney(row.currentBalance)),
      ),
      AppTableColumn(
        label: l10n.status,
        cellBuilder: (_, row) => InventoryStatusChip(label: row.status),
      ),
    ];
  }
}
