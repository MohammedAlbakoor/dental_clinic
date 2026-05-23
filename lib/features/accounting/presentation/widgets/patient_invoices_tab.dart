import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/permissions/permission_keys.dart';
import '../../../../core/routing/route_names.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/app_empty_state.dart';
import '../../../../shared/widgets/app_table.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../patients/data/models/patient_model.dart';
import '../../data/models/invoice_model.dart';
import '../providers/accounting_providers.dart';
import 'create_invoice_dialog.dart';
import 'finance_widgets.dart';
import 'receive_payment_dialog.dart';

class PatientInvoicesTab extends ConsumerWidget {
  const PatientInvoicesTab({required this.patient, super.key});

  final PatientModel patient;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final auth = ref.watch(authControllerProvider);
    final invoices = ref.watch(patientInvoicesProvider(patient.uuid));

    if (!auth.hasPermission(PermissionKeys.financeView)) {
      return AppEmptyState(
        title: l10n.accessDeniedTitle,
        message: l10n.accessDeniedMessage,
        icon: FluentIcons.blocked,
      );
    }

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: Text(l10n.invoices)),
              AppButton.secondary(
                label: l10n.refresh,
                icon: FluentIcons.refresh,
                compact: true,
                onPressed: () =>
                    ref.invalidate(patientInvoicesProvider(patient.uuid)),
              ),
              if (auth.hasPermission(PermissionKeys.financeInvoicesCreate)) ...[
                const SizedBox(width: AppSpacing.sm),
                AppButton.primary(
                  label: l10n.createInvoice,
                  icon: FluentIcons.add,
                  compact: true,
                  onPressed: () => _createInvoice(context, ref),
                ),
              ],
              if (auth.hasPermission(PermissionKeys.financePaymentsCreate)) ...[
                const SizedBox(width: AppSpacing.sm),
                AppButton.secondary(
                  label: l10n.receivePayment,
                  icon: FluentIcons.payment_card,
                  compact: true,
                  onPressed: () => _receivePayment(context, ref),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Expanded(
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
                actionLabel: l10n.retry,
                onActionPressed: () =>
                    ref.invalidate(patientInvoicesProvider(patient.uuid)),
              ),
              data: (rows) => SingleChildScrollView(
                child: Column(
                  children: [
                    _PatientInvoiceSummary(invoices: rows),
                    const SizedBox(height: AppSpacing.md),
                    AppTable<InvoiceModel>(
                      rows: rows,
                      columns: _columns(context),
                      onRowPressed: (invoice) =>
                          context.push(RoutePaths.invoiceDetails(invoice.uuid)),
                      emptyState: AppEmptyState(
                        title: l10n.noInvoicesTitle,
                        message: l10n.noInvoicesMessage,
                        icon: FluentIcons.invoice,
                        actionLabel:
                            auth.hasPermission(
                              PermissionKeys.financeInvoicesCreate,
                            )
                            ? l10n.createInvoice
                            : null,
                        onActionPressed:
                            auth.hasPermission(
                              PermissionKeys.financeInvoicesCreate,
                            )
                            ? () => _createInvoice(context, ref)
                            : null,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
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
        label: l10n.invoiceDate,
        flex: 2,
        cellBuilder: (_, invoice) => Text(dateTime(invoice.invoiceDate)),
      ),
      AppTableColumn(
        label: l10n.status,
        cellBuilder: (_, invoice) => InvoiceStatusBadge(status: invoice.status),
      ),
      AppTableColumn(
        label: l10n.total,
        cellBuilder: (_, invoice) => Text(money(invoice.total)),
      ),
      AppTableColumn(
        label: l10n.paidAmount,
        cellBuilder: (_, invoice) => Text(money(invoice.paidAmount)),
      ),
      AppTableColumn(
        label: l10n.remaining,
        cellBuilder: (_, invoice) => Text(money(invoice.remainingAmount)),
      ),
    ];
  }

  Future<void> _createInvoice(BuildContext context, WidgetRef ref) async {
    final saved = await showCreateInvoiceDialog(
      context: context,
      ref: ref,
      initialInvoice: InvoiceModel(
        uuid: '',
        patientUuid: patient.uuid,
        patientName: patient.fullName,
        invoiceDate: DateTime.now(),
        status: 'unpaid',
      ),
    );
    if (saved != null) {
      ref.invalidate(patientInvoicesProvider(patient.uuid));
    }
  }

  Future<void> _receivePayment(BuildContext context, WidgetRef ref) async {
    final saved = await showReceivePaymentDialog(
      context: context,
      ref: ref,
      patientUuid: patient.uuid,
    );
    if (saved != null) {
      ref.invalidate(patientPaymentsProvider(patient.uuid));
      ref.invalidate(patientInvoicesProvider(patient.uuid));
    }
  }
}

class _PatientInvoiceSummary extends StatelessWidget {
  const _PatientInvoiceSummary({required this.invoices});

  final List<InvoiceModel> invoices;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final total = invoices.fold<double>(
      0,
      (sum, invoice) => sum + invoice.total,
    );
    final paid = invoices.fold<double>(
      0,
      (sum, invoice) => sum + invoice.paidAmount,
    );
    final remaining = invoices.fold<double>(
      0,
      (sum, invoice) => sum + invoice.remainingAmount,
    );
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Wrap(
        spacing: AppSpacing.lg,
        runSpacing: AppSpacing.sm,
        children: [
          _SummaryMetric(
            label: l10n.invoices,
            value: invoices.length.toString(),
          ),
          _SummaryMetric(label: l10n.total, value: money(total)),
          _SummaryMetric(label: l10n.paidAmount, value: money(paid)),
          _SummaryMetric(label: l10n.remaining, value: money(remaining)),
        ],
      ),
    );
  }
}

class _SummaryMetric extends StatelessWidget {
  const _SummaryMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = FluentTheme.of(context);
    return SizedBox(
      width: 150,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: theme.typography.caption),
          const SizedBox(height: AppSpacing.xxs),
          Text(value, style: theme.typography.bodyStrong),
        ],
      ),
    );
  }
}
