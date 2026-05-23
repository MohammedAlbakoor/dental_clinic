import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_date_time_pickers.dart';
import '../../../../shared/widgets/app_dialog.dart';
import '../../../../shared/widgets/app_form_fields.dart';
import '../../../../shared/widgets/app_toast.dart';
import '../../../../shared/providers/reference_selector_providers.dart';
import '../../data/models/invoice_model.dart';
import '../../data/models/payment_model.dart';
import '../providers/accounting_providers.dart';
import 'finance_widgets.dart';

Future<PaymentModel?> showReceivePaymentDialog({
  required BuildContext context,
  required WidgetRef ref,
  InvoiceModel? invoice,
  String? patientUuid,
}) {
  return showDialog<PaymentModel?>(
    context: context,
    barrierDismissible: false,
    builder: (_) =>
        ReceivePaymentDialog(invoice: invoice, patientUuid: patientUuid),
  );
}

class ReceivePaymentDialog extends ConsumerStatefulWidget {
  const ReceivePaymentDialog({this.invoice, this.patientUuid, super.key});

  final InvoiceModel? invoice;
  final String? patientUuid;

  @override
  ConsumerState<ReceivePaymentDialog> createState() =>
      _ReceivePaymentDialogState();
}

class _ReceivePaymentDialogState extends ConsumerState<ReceivePaymentDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _patientUuidController;
  late final TextEditingController _amountController;
  late final TextEditingController _cashboxUuidController;
  late final TextEditingController _bankAccountUuidController;
  late final TextEditingController _referenceController;
  late final TextEditingController _notesController;
  late DateTime _paymentDate;
  String _paymentMethod = 'cash';
  String? _selectedInvoiceUuid;
  String? _localErrorMessage;

  @override
  void initState() {
    super.initState();
    _patientUuidController = TextEditingController(
      text: widget.invoice?.patientUuid ?? widget.patientUuid ?? '',
    );
    _amountController = TextEditingController(
      text: widget.invoice == null || widget.invoice!.remainingAmount == 0
          ? ''
          : widget.invoice!.remainingAmount.toStringAsFixed(2),
    );
    _cashboxUuidController = TextEditingController();
    _bankAccountUuidController = TextEditingController();
    _referenceController = TextEditingController();
    _notesController = TextEditingController();
    _paymentDate = DateTime.now();
  }

  @override
  void dispose() {
    _patientUuidController.dispose();
    _amountController.dispose();
    _cashboxUuidController.dispose();
    _bankAccountUuidController.dispose();
    _referenceController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(accountingActionControllerProvider);
    final patients = ref
        .watch(patientSelectorProvider)
        .maybeWhen(data: (items) => items, orElse: () => []);
    final cashboxes = ref
        .watch(cashboxSelectorProvider)
        .maybeWhen(data: (items) => items, orElse: () => []);
    final bankAccounts = ref
        .watch(bankAccountSelectorProvider)
        .maybeWhen(data: (items) => items, orElse: () => []);
    final referenceSearch = ref.read(referenceSelectorSearchProvider);
    final patientUuid = _patientUuidController.text.trim();
    final patientInvoices = widget.invoice == null && patientUuid.isNotEmpty
        ? ref.watch(patientInvoicesProvider(patientUuid))
        : const AsyncValue<List<InvoiceModel>>.data([]);
    final outstandingInvoices = patientInvoices.maybeWhen(
      data: (rows) => rows
          .where(
            (invoice) =>
                invoice.remainingAmount > 0 &&
                invoice.status != 'cancelled' &&
                invoice.status != 'refunded',
          )
          .toList(),
      orElse: () => const <InvoiceModel>[],
    );
    final selectedInvoice =
        widget.invoice ?? _selectedInvoice(outstandingInvoices);
    _primeInvoiceSelection(outstandingInvoices);

    return AppDialog(
      title: l10n.receivePayment,
      icon: FluentIcons.payment_card,
      maxWidth: 620,
      content: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.72,
        ),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (state.errorMessage != null) ...[
                  InfoBar(
                    title: Text(l10n.operationFailed),
                    content: Text(state.errorMessage!),
                    severity: InfoBarSeverity.error,
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                if (_localErrorMessage != null) ...[
                  InfoBar(
                    title: Text(l10n.operationFailed),
                    content: Text(_localErrorMessage!),
                    severity: InfoBarSeverity.error,
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                if (widget.invoice != null) ...[
                  _InvoicePaymentSummary(invoice: widget.invoice!),
                  const SizedBox(height: AppSpacing.md),
                ],
                AppSelectorField(
                  label: l10n.patient,
                  value: _patientUuidController.text,
                  items: patients,
                  search: referenceSearch.patients,
                  filterLocally: false,
                  itemValue: (patient) => patient.uuid,
                  itemLabel: (patient) => patient.fullName,
                  onChanged: (value) {
                    setState(() {
                      _patientUuidController.text = value ?? '';
                      _selectedInvoiceUuid = null;
                      _amountController.clear();
                    });
                  },
                  validator: _required(l10n),
                ),
                const SizedBox(height: AppSpacing.sm),
                if (widget.invoice == null && patientUuid.isNotEmpty) ...[
                  InfoLabel(
                    label: l10n.invoiceNumber,
                    child: ComboBox<String>(
                      value: _selectedInvoiceUuid,
                      isExpanded: true,
                      placeholder: Text(
                        outstandingInvoices.isEmpty
                            ? l10n.noInvoicesTitle
                            : l10n.invoices,
                      ),
                      items: [
                        for (final invoice in outstandingInvoices)
                          ComboBoxItem<String>(
                            value: invoice.uuid,
                            child: Text(
                              '${invoice.invoiceNumber ?? invoice.uuid} - ${l10n.remaining}: ${money(invoice.remainingAmount)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: outstandingInvoices.isEmpty
                          ? null
                          : (value) {
                              final invoice = outstandingInvoices
                                  .where((item) => item.uuid == value)
                                  .firstOrNull;
                              setState(() {
                                _selectedInvoiceUuid = value;
                                if (invoice != null) {
                                  _amountController.text = invoice
                                      .remainingAmount
                                      .toStringAsFixed(2);
                                }
                              });
                            },
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  if (selectedInvoice != null) ...[
                    _InvoicePaymentSummary(invoice: selectedInvoice),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                ],
                AppTextField(
                  label: l10n.amount,
                  controller: _amountController,
                  keyboardType: TextInputType.number,
                  inputFormatters: _decimalInputFormatters,
                  validator: (value) =>
                      _amountValidator(context, value, selectedInvoice),
                ),
                const SizedBox(height: AppSpacing.sm),
                AppDropdownField<String>(
                  label: l10n.paymentMethod,
                  value: _paymentMethod,
                  items: const [
                    'cash',
                    'card',
                    'bank_transfer',
                    'insurance',
                    'installment',
                    'wallet',
                    'other',
                  ],
                  itemLabel: (method) => paymentMethodLabel(l10n, method),
                  onChanged: (value) =>
                      setState(() => _paymentMethod = value ?? 'cash'),
                ),
                const SizedBox(height: AppSpacing.sm),
                AppDatePickerField(
                  label: l10n.paymentDate,
                  selected: _paymentDate,
                  onChanged: (date) => setState(() {
                    _paymentDate = DateTime(
                      date.year,
                      date.month,
                      date.day,
                      _paymentDate.hour,
                      _paymentDate.minute,
                    );
                  }),
                ),
                const SizedBox(height: AppSpacing.sm),
                AppSelectorField(
                  label: l10n.cashboxes,
                  value: _cashboxUuidController.text,
                  items: cashboxes,
                  search: referenceSearch.cashboxes,
                  filterLocally: false,
                  itemValue: (cashbox) => cashbox.uuid,
                  itemLabel: (cashbox) => cashbox.name,
                  onChanged: (value) {
                    setState(() {
                      _cashboxUuidController.text = value ?? '';
                      if ((value ?? '').isNotEmpty) {
                        _bankAccountUuidController.clear();
                      }
                    });
                  },
                ),
                const SizedBox(height: AppSpacing.sm),
                AppSelectorField(
                  label: l10n.bankAccounts,
                  value: _bankAccountUuidController.text,
                  items: bankAccounts,
                  search: referenceSearch.bankAccounts,
                  filterLocally: false,
                  itemValue: (account) => account.uuid,
                  itemLabel: (account) =>
                      '${account.bankName} - ${account.accountName}',
                  onChanged: (value) {
                    setState(() {
                      _bankAccountUuidController.text = value ?? '';
                      if ((value ?? '').isNotEmpty) {
                        _cashboxUuidController.clear();
                      }
                    });
                  },
                ),
                const SizedBox(height: AppSpacing.sm),
                AppTextField(
                  label: l10n.referenceNumber,
                  controller: _referenceController,
                ),
                const SizedBox(height: AppSpacing.sm),
                AppTextField(
                  label: l10n.notes,
                  controller: _notesController,
                  maxLines: 2,
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        AppButton.secondary(
          label: l10n.cancel,
          onPressed: state.isSaving
              ? null
              : () => Navigator.of(context, rootNavigator: true).pop(),
        ),
        AppButton.primary(
          label: l10n.receivePayment,
          icon: FluentIcons.payment_card,
          onPressed: state.isSaving ? null : _save,
        ),
      ],
    );
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    setState(() => _localErrorMessage = null);
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final selectedInvoice =
        widget.invoice ??
        _selectedInvoice(
          ref
              .read(patientInvoicesProvider(_patientUuidController.text.trim()))
              .maybeWhen(
                data: (rows) => rows,
                orElse: () => const <InvoiceModel>[],
              ),
        );
    final validationError = _validatePaymentRules(context, selectedInvoice);
    if (validationError != null) {
      setState(() => _localErrorMessage = validationError);
      return;
    }

    final payment = PaymentModel(
      uuid: '',
      patientUuid: _patientUuidController.text.trim(),
      invoiceId: selectedInvoice?.id,
      invoiceUuid: selectedInvoice?.uuid,
      invoiceNumber: selectedInvoice?.invoiceNumber,
      branchId: selectedInvoice?.branchId,
      cashboxUuid: _cashboxUuidController.text.trim().isEmpty
          ? null
          : _cashboxUuidController.text.trim(),
      bankAccountUuid: _bankAccountUuidController.text.trim().isEmpty
          ? null
          : _bankAccountUuidController.text.trim(),
      amount: double.tryParse(_amountController.text) ?? 0,
      paymentMethod: _paymentMethod,
      paymentDate: _paymentDate,
      referenceNumber: _referenceController.text.trim().isEmpty
          ? null
          : _referenceController.text.trim(),
      notes: _notesController.text.trim().isEmpty
          ? null
          : _notesController.text.trim(),
    );

    final saved = await ref
        .read(accountingActionControllerProvider.notifier)
        .createPayment(payment);
    if (saved != null && mounted) {
      await AppToast.show(
        context,
        title: l10n.paymentReceived,
        type: AppToastType.success,
      );
      if (mounted) Navigator.of(context, rootNavigator: true).pop(saved);
    }
  }

  FormFieldValidator<String> _required(AppLocalizations l10n) {
    return (value) =>
        value == null || value.trim().isEmpty ? l10n.requiredField : null;
  }

  String? _amountValidator(
    BuildContext context,
    String? value,
    InvoiceModel? selectedInvoice,
  ) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) {
      return AppLocalizations.of(context).requiredField;
    }
    final amount = double.tryParse(text);
    if (amount == null || amount <= 0) {
      return _uiText(
        context,
        'Enter an amount greater than zero.',
        'أدخل مبلغًا أكبر من صفر.',
      );
    }
    final remaining = selectedInvoice?.remainingAmount;
    if (remaining != null && amount > remaining) {
      return _uiText(
        context,
        'Payment cannot be greater than the invoice remaining amount.',
        'لا يمكن أن تكون الدفعة أكبر من المبلغ المتبقي في الفاتورة.',
      );
    }
    return null;
  }

  String? _validatePaymentRules(
    BuildContext context,
    InvoiceModel? selectedInvoice,
  ) {
    final cashbox = _cashboxUuidController.text.trim();
    final bank = _bankAccountUuidController.text.trim();
    if (cashbox.isNotEmpty && bank.isNotEmpty) {
      return _uiText(
        context,
        'Select either a cashbox or a bank account, not both.',
        'اختر الصندوق أو الحساب البنكي فقط، وليس الاثنين معًا.',
      );
    }
    final amount = double.tryParse(_amountController.text.trim()) ?? 0;
    if (selectedInvoice != null && amount > selectedInvoice.remainingAmount) {
      return _uiText(
        context,
        'Payment cannot be greater than the invoice remaining amount.',
        'لا يمكن أن تكون الدفعة أكبر من المبلغ المتبقي في الفاتورة.',
      );
    }
    return null;
  }

  InvoiceModel? _selectedInvoice(List<InvoiceModel> invoices) {
    final uuid = _selectedInvoiceUuid;
    if (uuid == null || uuid.isEmpty) return null;
    return invoices.where((invoice) => invoice.uuid == uuid).firstOrNull;
  }

  void _primeInvoiceSelection(List<InvoiceModel> invoices) {
    if (widget.invoice != null ||
        _selectedInvoiceUuid != null ||
        invoices.isEmpty) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _selectedInvoiceUuid != null) return;
      final invoice = invoices.first;
      setState(() {
        _selectedInvoiceUuid = invoice.uuid;
        if (_amountController.text.trim().isEmpty) {
          _amountController.text = invoice.remainingAmount.toStringAsFixed(2);
        }
      });
    });
  }
}

final _decimalInputFormatters = <TextInputFormatter>[
  FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
];

String _uiText(BuildContext context, String en, String ar) {
  final l10n = AppLocalizations.of(context);
  if (en == 'Enter an amount greater than zero.') {
    return l10n.amountGreaterThanZeroRequired;
  }
  if (en == 'Payment cannot be greater than the invoice remaining amount.') {
    return l10n.paymentCannotExceedInvoiceRemaining;
  }
  if (en == 'Select either a cashbox or a bank account, not both.') {
    return l10n.selectCashboxOrBankAccount;
  }
  return Localizations.localeOf(context).languageCode == 'ar' ? ar : en;
}

class _InvoicePaymentSummary extends StatelessWidget {
  const _InvoicePaymentSummary({required this.invoice});

  final InvoiceModel invoice;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = FluentTheme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: theme.resources.subtleFillColorSecondary,
        border: Border.all(color: theme.resources.cardStrokeColorDefault),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Wrap(
        spacing: AppSpacing.lg,
        runSpacing: AppSpacing.xs,
        children: [
          _SummaryValue(
            label: l10n.invoiceNumber,
            value: invoice.invoiceNumber ?? invoice.uuid,
          ),
          _SummaryValue(label: l10n.total, value: money(invoice.total)),
          _SummaryValue(
            label: l10n.paidAmount,
            value: money(invoice.paidAmount),
          ),
          _SummaryValue(
            label: l10n.remaining,
            value: money(invoice.remainingAmount),
          ),
        ],
      ),
    );
  }
}

class _SummaryValue extends StatelessWidget {
  const _SummaryValue({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 130,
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
