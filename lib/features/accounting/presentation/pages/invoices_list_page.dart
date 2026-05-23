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
import '../../data/models/invoice_model.dart';
import '../providers/accounting_providers.dart';
import '../widgets/create_invoice_dialog.dart';
import '../widgets/finance_widgets.dart';

class InvoicesListPage extends ConsumerStatefulWidget {
  const InvoicesListPage({super.key});

  @override
  ConsumerState<InvoicesListPage> createState() => _InvoicesListPageState();
}

class _InvoicesListPageState extends ConsumerState<InvoicesListPage> {
  String _search = '';
  String? _status;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final auth = ref.watch(authControllerProvider);
    final invoices = ref.watch(invoicesProvider);

    if (!auth.hasPermission(PermissionKeys.financeView)) {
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
            Expanded(child: Text(l10n.invoices)),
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
                  ComboBoxItem(value: 'draft', child: Text(l10n.draft)),
                  ComboBoxItem(value: 'unpaid', child: Text(l10n.unpaid)),
                  ComboBoxItem(
                    value: 'partially_paid',
                    child: Text(l10n.partiallyPaid),
                  ),
                  ComboBoxItem(value: 'paid', child: Text(l10n.paid)),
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
              onPressed: () => ref.invalidate(invoicesProvider),
            ),
            if (auth.hasPermission(PermissionKeys.financeInvoicesCreate)) ...[
              const SizedBox(width: AppSpacing.sm),
              AppButton.primary(
                label: l10n.createInvoice,
                icon: FluentIcons.add,
                compact: true,
                onPressed: () =>
                    showCreateInvoiceDialog(context: context, ref: ref),
              ),
            ],
          ],
        ),
      ),
      content: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: invoices.when(
          loading: () => AppTable<InvoiceModel>(
            loading: true,
            rows: const [],
            columns: _columns(context),
          ),
          error: (error, _) => AppEmptyState(
            title: l10n.operationFailed,
            message: error.toString(),
            icon: FluentIcons.error,
          ),
          data: (rows) => AppTable<InvoiceModel>(
            rows: _filtered(rows),
            columns: _columns(context),
            onRowPressed: (invoice) =>
                context.go(RoutePaths.invoiceDetails(invoice.uuid)),
            emptyState: AppEmptyState(
              title: l10n.noInvoicesTitle,
              message: l10n.noInvoicesMessage,
              icon: FluentIcons.invoice,
              actionLabel:
                  auth.hasPermission(PermissionKeys.financeInvoicesCreate)
                  ? l10n.createInvoice
                  : null,
              onActionPressed:
                  auth.hasPermission(PermissionKeys.financeInvoicesCreate)
                  ? () => showCreateInvoiceDialog(context: context, ref: ref)
                  : null,
            ),
          ),
        ),
      ),
    );
  }

  List<InvoiceModel> _filtered(List<InvoiceModel> rows) {
    final query = _search.trim().toLowerCase();
    return rows.where((invoice) {
      final matchesStatus = _status == null || invoice.status == _status;
      final matchesSearch =
          query.isEmpty ||
          (invoice.invoiceNumber ?? '').toLowerCase().contains(query) ||
          (invoice.patientName ?? '').toLowerCase().contains(query) ||
          invoice.patientUuid.toLowerCase().contains(query);
      return matchesStatus && matchesSearch;
    }).toList();
  }

  List<AppTableColumn<InvoiceModel>> _columns(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return [
      AppTableColumn(
        label: l10n.invoiceNumber,
        flex: 2,
        cellBuilder: (_, invoice) =>
            Text(invoice.invoiceNumber ?? invoice.uuid),
      ),
      AppTableColumn(
        label: l10n.patient,
        flex: 2,
        cellBuilder: (_, invoice) =>
            Text(invoice.patientName ?? invoice.patientUuid),
      ),
      AppTableColumn(
        label: l10n.invoiceDate,
        flex: 2,
        cellBuilder: (_, invoice) => Text(dateTime(invoice.invoiceDate)),
      ),
      AppTableColumn(
        label: l10n.total,
        cellBuilder: (_, invoice) => Text(money(invoice.total)),
      ),
      AppTableColumn(
        label: l10n.remaining,
        cellBuilder: (_, invoice) => Text(money(invoice.remainingAmount)),
      ),
      AppTableColumn(
        label: l10n.status,
        cellBuilder: (_, invoice) => InvoiceStatusBadge(status: invoice.status),
      ),
    ];
  }
}
