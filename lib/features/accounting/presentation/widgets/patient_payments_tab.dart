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
import '../../../patients/data/models/patient_model.dart';
import '../../data/models/payment_model.dart';
import '../providers/accounting_providers.dart';
import 'finance_widgets.dart';
import 'receive_payment_dialog.dart';

class PatientPaymentsTab extends ConsumerWidget {
  const PatientPaymentsTab({required this.patient, super.key});

  final PatientModel patient;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final auth = ref.watch(authControllerProvider);
    final payments = ref.watch(patientPaymentsProvider(patient.uuid));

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
              Expanded(child: Text(l10n.payments)),
              AppButton.secondary(
                label: l10n.refresh,
                icon: FluentIcons.refresh,
                compact: true,
                onPressed: () =>
                    ref.invalidate(patientPaymentsProvider(patient.uuid)),
              ),
              if (auth.hasPermission(PermissionKeys.financePaymentsCreate)) ...[
                const SizedBox(width: AppSpacing.sm),
                AppButton.primary(
                  label: l10n.receivePayment,
                  icon: FluentIcons.add,
                  compact: true,
                  onPressed: () => _receivePayment(context, ref),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Expanded(
            child: payments.when(
              loading: () => AppTable<PaymentModel>(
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
                    ref.invalidate(patientPaymentsProvider(patient.uuid)),
              ),
              data: (rows) => SingleChildScrollView(
                child: AppTable<PaymentModel>(
                  rows: rows,
                  columns: _columns(context),
                  emptyState: AppEmptyState(
                    title: l10n.noPaymentsTitle,
                    message: l10n.noPaymentsMessage,
                    icon: FluentIcons.payment_card,
                    actionLabel:
                        auth.hasPermission(PermissionKeys.financePaymentsCreate)
                        ? l10n.receivePayment
                        : null,
                    onActionPressed:
                        auth.hasPermission(PermissionKeys.financePaymentsCreate)
                        ? () => _receivePayment(context, ref)
                        : null,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<AppTableColumn<PaymentModel>> _columns(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return [
      AppTableColumn(
        label: l10n.paymentDate,
        flex: 2,
        cellBuilder: (_, payment) => Text(dateTime(payment.paymentDate)),
      ),
      AppTableColumn(
        label: l10n.paymentMethod,
        cellBuilder: (_, payment) =>
            Text(paymentMethodLabel(l10n, payment.paymentMethod)),
      ),
      AppTableColumn(
        label: l10n.status,
        cellBuilder: (_, payment) => AppStatusChip(
          label: payment.isRefund ? l10n.refunded : l10n.paymentReceived,
          tone: payment.isRefund
              ? AppStatusTone.warning
              : AppStatusTone.success,
        ),
      ),
      AppTableColumn(
        label: l10n.amount,
        cellBuilder: (_, payment) => Text(
          money(payment.amount),
          style: TextStyle(color: payment.isRefund ? Colors.red : null),
        ),
      ),
      AppTableColumn(
        label: l10n.invoiceNumber,
        flex: 2,
        cellBuilder: (context, payment) {
          final invoiceUuid = payment.invoiceUuid;
          final label = payment.invoiceNumber ?? invoiceUuid ?? '-';
          if (invoiceUuid == null || invoiceUuid.isEmpty) {
            return Text(label);
          }
          return HyperlinkButton(
            onPressed: () =>
                context.push(RoutePaths.invoiceDetails(invoiceUuid)),
            child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
          );
        },
      ),
    ];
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
