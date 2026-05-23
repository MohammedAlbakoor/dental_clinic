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
import '../../../../shared/services/file_download_service.dart';
import '../../../../shared/services/pdf_print_service.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../data/models/invoice_attachment_model.dart';
import '../../data/models/invoice_item_model.dart';
import '../../data/models/invoice_model.dart';
import '../../data/models/payment_model.dart';
import '../providers/accounting_providers.dart';
import '../widgets/create_invoice_dialog.dart';
import '../widgets/finance_widgets.dart';
import '../widgets/receive_payment_dialog.dart';

class InvoiceDetailPage extends ConsumerWidget {
  const InvoiceDetailPage({required this.uuid, super.key});

  final String uuid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final invoice = ref.watch(invoiceDetailsProvider(uuid));

    return ScaffoldPage(
      header: PageHeader(
        title: Row(
          children: [
            IconButton(
              icon: const Icon(FluentIcons.back),
              onPressed: () {
                if (context.canPop()) {
                  context.pop();
                  return;
                }
                context.go(RoutePaths.invoices);
              },
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: Text(l10n.invoiceDetails)),
            IconButton(
              icon: const Icon(FluentIcons.refresh),
              onPressed: () => ref.invalidate(invoiceDetailsProvider(uuid)),
            ),
          ],
        ),
      ),
      content: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: invoice.when(
          loading: () => const Center(child: ProgressRing()),
          error: (error, _) => AppEmptyState(
            title: l10n.operationFailed,
            message: error.toString(),
            icon: FluentIcons.error,
          ),
          data: (invoice) {
            if (invoice == null) {
              return AppEmptyState(
                title: l10n.noDataTitle,
                message: l10n.noDataMessage,
                icon: FluentIcons.invoice,
              );
            }
            return _InvoiceDetailContent(invoice: invoice);
          },
        ),
      ),
    );
  }
}

class _InvoiceDetailContent extends ConsumerWidget {
  const _InvoiceDetailContent({required this.invoice});

  final InvoiceModel invoice;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final auth = ref.watch(authControllerProvider);
    final canExportInvoice = auth.hasPermission(
      PermissionKeys.financeInvoicesExport,
    );
    final canReceivePayment =
        invoice.remainingAmount > 0 &&
        invoice.status != 'cancelled' &&
        invoice.status != 'voided' &&
        invoice.status != 'refunded';

    return ListView(
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  InvoiceStatusBadge(status: invoice.status),
                  const Spacer(),
                  if (auth.hasPermission(PermissionKeys.financeInvoicesUpdate))
                    AppButton.secondary(
                      label: l10n.edit,
                      icon: FluentIcons.edit,
                      compact: true,
                      onPressed: () => showCreateInvoiceDialog(
                        context: context,
                        ref: ref,
                        invoice: invoice,
                      ),
                    ),
                  if (auth.hasPermission(
                    PermissionKeys.financePaymentsCreate,
                  )) ...[
                    const SizedBox(width: AppSpacing.sm),
                    AppButton.primary(
                      label: l10n.receivePayment,
                      icon: FluentIcons.payment_card,
                      compact: true,
                      onPressed: canReceivePayment
                          ? () => showReceivePaymentDialog(
                              context: context,
                              ref: ref,
                              invoice: invoice,
                            )
                          : null,
                    ),
                  ],
                  if (canExportInvoice) ...[
                    const SizedBox(width: AppSpacing.sm),
                    AppButton.secondary(
                      label: l10n.printInvoicePdf,
                      icon: FluentIcons.print,
                      compact: true,
                      onPressed: () => _printInvoice(context, ref),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    AppButton.secondary(
                      label: l10n.download,
                      icon: FluentIcons.download,
                      compact: true,
                      onPressed: () => _downloadInvoicePdf(context, ref),
                    ),
                  ],
                  if (auth.hasPermission(
                    PermissionKeys.financeInvoicesVoid,
                  )) ...[
                    const SizedBox(width: AppSpacing.sm),
                    AppButton.danger(
                      label: l10n.cancelInvoice,
                      icon: FluentIcons.cancel,
                      compact: true,
                      onPressed: () => _delete(context, ref),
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
                    label: l10n.invoiceNumber,
                    value: invoice.invoiceNumber ?? '-',
                  ),
                  _Detail(
                    label: l10n.patient,
                    value: invoice.patientName ?? invoice.patientUuid,
                  ),
                  _Detail(
                    label: l10n.invoiceDate,
                    value: dateTime(invoice.invoiceDate),
                  ),
                  _Detail(label: l10n.subtotal, value: money(invoice.subtotal)),
                  _Detail(
                    label: l10n.discount,
                    value: money(invoice.discountValue),
                  ),
                  _Detail(label: l10n.tax, value: money(invoice.taxValue)),
                  _Detail(label: l10n.total, value: money(invoice.total)),
                  _Detail(
                    label: l10n.paidAmount,
                    value: money(invoice.paidAmount),
                  ),
                  _Detail(
                    label: l10n.remaining,
                    value: money(invoice.remainingAmount),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        AppTable<InvoiceItemModel>(
          rows: invoice.items,
          columns: [
            AppTableColumn(
              label: l10n.description,
              flex: 3,
              cellBuilder: (_, item) => Text(item.description),
            ),
            AppTableColumn(
              label: l10n.tooth,
              cellBuilder: (_, item) => Text(item.toothNumber ?? '-'),
            ),
            AppTableColumn(
              label: l10n.quantity,
              cellBuilder: (_, item) => Text(
                item.isDentalTreatmentItem
                    ? '-'
                    : item.quantity.toStringAsFixed(2),
              ),
            ),
            AppTableColumn(
              label: l10n.unitPrice,
              cellBuilder: (_, item) => Text(money(item.unitPrice)),
            ),
            AppTableColumn(
              label: l10n.total,
              cellBuilder: (_, item) =>
                  Text(money(item.total ?? item.calculatedTotal)),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        AppTable<InvoiceAttachmentModel>(
          rows: invoice.attachments,
          columns: [
            AppTableColumn(
              label: l10n.invoiceAttachments,
              flex: 3,
              cellBuilder: (_, attachment) => Text(
                attachment.title ??
                    attachment.originalFilename ??
                    attachment.uuid,
              ),
            ),
            AppTableColumn(
              label: l10n.file,
              flex: 2,
              cellBuilder: (_, attachment) =>
                  Text(attachment.originalFilename ?? '-'),
            ),
            if (canExportInvoice)
              AppTableColumn(
                label: l10n.download,
                width: 110,
                alignment: AlignmentDirectional.centerEnd,
                cellBuilder: (context, attachment) => AppButton.secondary(
                  label: l10n.download,
                  icon: FluentIcons.download,
                  compact: true,
                  onPressed: () =>
                      _downloadAttachment(context, ref, attachment),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        AppTable<PaymentModel>(
          rows: invoice.payments,
          columns: [
            AppTableColumn(
              label: l10n.referenceNumber,
              flex: 2,
              cellBuilder: (_, payment) => Text(payment.referenceNumber ?? '-'),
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
          ],
        ),
      ],
    );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await ConfirmDialog.show(
      context: context,
      title: l10n.cancelInvoice,
      message: l10n.deleteInvoiceMessage,
      confirmLabel: l10n.cancelInvoice,
      destructive: true,
    );
    if (!confirmed) return;
    final deleted = await ref
        .read(accountingActionControllerProvider.notifier)
        .deleteInvoice(invoice);
    if (deleted && context.mounted) {
      await AppToast.show(
        context,
        title: l10n.invoiceDeleted,
        type: AppToastType.success,
      );
      if (context.mounted) context.go(RoutePaths.invoices);
    }
  }

  Future<void> _printInvoice(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final file = await ref
        .read(accountingActionControllerProvider.notifier)
        .invoicePdf(invoice);
    if (!context.mounted) return;
    if (file == null) {
      await AppToast.show(
        context,
        title: l10n.operationFailed,
        message: ref.read(accountingActionControllerProvider).errorMessage,
        type: AppToastType.error,
      );
      return;
    }
    await PdfPrintService.printExport(file);
  }

  Future<void> _downloadInvoicePdf(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final file = await ref
        .read(accountingActionControllerProvider.notifier)
        .invoicePdf(invoice);
    if (!context.mounted) return;
    if (file == null) {
      await AppToast.show(
        context,
        title: l10n.operationFailed,
        message: ref.read(accountingActionControllerProvider).errorMessage,
        type: AppToastType.error,
      );
      return;
    }
    final saved = await FileDownloadService.save(file);
    if (!context.mounted || !saved) {
      return;
    }
    await AppToast.show(
      context,
      title: l10n.downloadSaved,
      message: file.filename,
      type: AppToastType.success,
    );
  }

  Future<void> _downloadAttachment(
    BuildContext context,
    WidgetRef ref,
    InvoiceAttachmentModel attachment,
  ) async {
    final l10n = AppLocalizations.of(context);
    final file = await ref
        .read(accountingRepositoryProvider)
        .downloadInvoiceAttachment(attachment.uuid);
    final saved = await FileDownloadService.save(file);
    if (!context.mounted || !saved) {
      return;
    }
    await AppToast.show(
      context,
      title: l10n.downloadSaved,
      message: file.filename,
      type: AppToastType.success,
    );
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
