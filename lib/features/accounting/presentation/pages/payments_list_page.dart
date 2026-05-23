import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/permissions/permission_keys.dart';
import '../../../../core/routing/route_names.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_dialog.dart';
import '../../../../shared/widgets/app_empty_state.dart';
import '../../../../shared/widgets/app_table.dart';
import '../../../../shared/widgets/app_toast.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../data/models/payment_model.dart';
import '../providers/accounting_providers.dart';
import '../widgets/finance_widgets.dart';
import '../widgets/receive_payment_dialog.dart';

class PaymentsListPage extends ConsumerWidget {
  const PaymentsListPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final auth = ref.watch(authControllerProvider);
    final payments = ref.watch(paymentsProvider);

    return ScaffoldPage(
      header: PageHeader(
        title: Row(
          children: [
            Expanded(child: Text(l10n.payments)),
            AppButton.secondary(
              label: l10n.refresh,
              icon: FluentIcons.refresh,
              compact: true,
              onPressed: () => ref.invalidate(paymentsProvider),
            ),
            if (auth.hasPermission(PermissionKeys.financePaymentsCreate)) ...[
              const SizedBox(width: AppSpacing.sm),
              AppButton.primary(
                label: l10n.receivePayment,
                icon: FluentIcons.add,
                compact: true,
                onPressed: () =>
                    showReceivePaymentDialog(context: context, ref: ref),
              ),
            ],
          ],
        ),
      ),
      content: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: payments.when(
          loading: () => AppTable<PaymentModel>(
            loading: true,
            rows: const [],
            columns: _columns(context, ref),
          ),
          error: (error, _) => AppEmptyState(
            title: l10n.operationFailed,
            message: error.toString(),
            icon: FluentIcons.error,
          ),
          data: (rows) => AppTable<PaymentModel>(
            rows: rows,
            columns: _columns(context, ref),
            emptyState: AppEmptyState(
              title: l10n.noPaymentsTitle,
              message: l10n.noPaymentsMessage,
              icon: FluentIcons.payment_card,
            ),
          ),
        ),
      ),
    );
  }

  List<AppTableColumn<PaymentModel>> _columns(
    BuildContext context,
    WidgetRef ref,
  ) {
    final l10n = AppLocalizations.of(context);
    final auth = ref.watch(authControllerProvider);
    return [
      AppTableColumn(
        label: l10n.referenceNumber,
        flex: 2,
        cellBuilder: (_, payment) => Text(payment.referenceNumber ?? '-'),
      ),
      AppTableColumn(
        label: l10n.patient,
        flex: 2,
        cellBuilder: (_, payment) =>
            Text(payment.patientName ?? payment.patientUuid),
      ),
      AppTableColumn(
        label: l10n.invoiceNumber,
        flex: 2,
        cellBuilder: (_, payment) => Text(payment.invoiceNumber ?? '-'),
      ),
      AppTableColumn(
        label: l10n.paymentDate,
        flex: 2,
        cellBuilder: (_, payment) => Text(dateTime(payment.paymentDate)),
      ),
      AppTableColumn(
        label: l10n.paymentMethod,
        cellBuilder: (_, payment) => Text(payment.paymentMethod),
      ),
      AppTableColumn(
        label: l10n.amount,
        cellBuilder: (_, payment) => Text(
          money(payment.amount),
          style: TextStyle(color: payment.isRefund ? Colors.red : null),
        ),
      ),
      AppTableColumn(
        label: l10n.total,
        cellBuilder: (_, payment) => Text(
          payment.invoiceTotal == null ? '-' : money(payment.invoiceTotal!),
        ),
      ),
      AppTableColumn(
        label: l10n.remaining,
        cellBuilder: (_, payment) => Text(
          payment.invoiceRemainingAmount == null
              ? '-'
              : money(payment.invoiceRemainingAmount!),
        ),
      ),
      AppTableColumn(
        label: l10n.invoiceDetails,
        width: 112,
        alignment: AlignmentDirectional.centerEnd,
        cellBuilder: (context, payment) {
          final invoiceUuid = payment.invoiceUuid;
          if (invoiceUuid == null || invoiceUuid.isEmpty) {
            return const SizedBox.shrink();
          }
          return AppButton.secondary(
            label: l10n.details,
            icon: FluentIcons.open_in_new_window,
            compact: true,
            onPressed: () => context.go(RoutePaths.invoiceDetails(invoiceUuid)),
          );
        },
      ),
      if (auth.hasPermission(PermissionKeys.financePaymentsRefund))
        AppTableColumn(
          label: '',
          width: 96,
          alignment: AlignmentDirectional.centerEnd,
          cellBuilder: (context, payment) {
            if (payment.isRefund || payment.amount <= 0) {
              return const SizedBox.shrink();
            }
            return Tooltip(
              message: l10n.refundPayment,
              child: IconButton(
                icon: const Icon(FluentIcons.undo),
                onPressed: () => _refund(context, ref, payment),
              ),
            );
          },
        ),
    ];
  }

  Future<void> _refund(
    BuildContext context,
    WidgetRef ref,
    PaymentModel payment,
  ) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await ConfirmDialog.show(
      context: context,
      title: l10n.refundPayment,
      message: l10n.refundPaymentMessage,
      destructive: true,
    );
    if (!confirmed) return;
    final refunded = await ref
        .read(accountingActionControllerProvider.notifier)
        .refundPayment(payment);
    if (!context.mounted) return;
    await AppToast.show(
      context,
      title: refunded == null ? l10n.operationFailed : l10n.paymentRefunded,
      message: refunded == null
          ? ref.read(accountingActionControllerProvider).errorMessage
          : null,
      type: refunded == null ? AppToastType.error : AppToastType.success,
    );
  }
}
