import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/providers/reference_selector_providers.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_date_time_pickers.dart';
import '../../../../shared/widgets/app_dialog.dart';
import '../../../../shared/widgets/app_form_fields.dart';
import '../../../../shared/widgets/app_toast.dart';
import '../../data/models/inventory_models.dart';
import '../providers/inventory_providers.dart';

Future<PurchaseModel?> showPurchaseDialog({
  required BuildContext context,
  required WidgetRef ref,
  PurchaseModel? purchase,
}) {
  return showDialog<PurchaseModel>(
    context: context,
    barrierDismissible: false,
    builder: (context) => _PurchaseDialog(ref: ref, purchase: purchase),
  );
}

class _PurchaseDialog extends StatefulWidget {
  const _PurchaseDialog({required this.ref, this.purchase});

  final WidgetRef ref;
  final PurchaseModel? purchase;

  @override
  State<_PurchaseDialog> createState() => _PurchaseDialogState();
}

class _PurchaseDialogState extends State<_PurchaseDialog> {
  final _formKey = GlobalKey<FormState>();
  final _supplierUuid = TextEditingController();
  final _supplierInvoice = TextEditingController();
  final _discount = TextEditingController(text: '0');
  final _tax = TextEditingController(text: '0');
  final _paid = TextEditingController(text: '0');
  final _notes = TextEditingController();
  final _cashboxUuid = TextEditingController();
  final _bankAccountUuid = TextEditingController();
  late final List<_PurchaseLineDraft> _lines;
  DateTime _purchaseDate = DateTime.now();
  DateTime? _dueDate;
  String _discountType = 'fixed';
  String _paymentMethod = 'other';

  bool get _isEditing => widget.purchase != null;

  @override
  void initState() {
    super.initState();
    final purchase = widget.purchase;
    if (purchase == null) {
      _lines = [_PurchaseLineDraft()];
      return;
    }
    _supplierUuid.text = purchase.supplierUuid ?? '';
    _supplierInvoice.text = purchase.supplierInvoiceNumber ?? '';
    _discount.text = purchase.discountValue.toStringAsFixed(2);
    _tax.text = purchase.taxValue.toStringAsFixed(2);
    _paid.text = purchase.paidAmount.toStringAsFixed(2);
    _notes.text = purchase.notes ?? '';
    _cashboxUuid.text = purchase.cashboxUuid ?? '';
    _bankAccountUuid.text = purchase.bankAccountUuid ?? '';
    _purchaseDate = purchase.purchaseDate;
    _dueDate = purchase.dueDate;
    _paymentMethod = purchase.paymentMethod ?? 'other';
    _lines = purchase.items.isEmpty
        ? [_PurchaseLineDraft()]
        : purchase.items
              .map((item) => _PurchaseLineDraft.fromModel(item))
              .toList();
  }

  @override
  void dispose() {
    _supplierUuid.dispose();
    _supplierInvoice.dispose();
    _discount.dispose();
    _tax.dispose();
    _paid.dispose();
    _notes.dispose();
    _cashboxUuid.dispose();
    _bankAccountUuid.dispose();
    for (final line in _lines) {
      line.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final action = widget.ref.watch(inventoryActionControllerProvider);
    final suppliers = widget.ref
        .watch(supplierSelectorProvider)
        .maybeWhen(data: (items) => items, orElse: () => []);
    final inventoryItems = widget.ref
        .watch(inventoryItemSelectorProvider)
        .maybeWhen(
          data: (items) => items,
          orElse: () => const <InventoryItemModel>[],
        );
    final cashboxes = widget.ref
        .watch(cashboxSelectorProvider)
        .maybeWhen(data: (items) => items, orElse: () => []);
    final banks = widget.ref
        .watch(bankAccountSelectorProvider)
        .maybeWhen(data: (items) => items, orElse: () => []);
    final referenceSearch = widget.ref.read(referenceSelectorSearchProvider);

    return AppDialog(
      title: _isEditing ? l10n.edit : l10n.createPurchase,
      icon: FluentIcons.shopping_cart,
      maxWidth: 980,
      content: SizedBox(
        height: 620,
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              Wrap(
                spacing: AppSpacing.md,
                runSpacing: AppSpacing.md,
                children: [
                  SizedBox(
                    width: 300,
                    child: AppSelectorField(
                      label: l10n.supplier,
                      value: _supplierUuid.text,
                      items: suppliers,
                      search: referenceSearch.suppliers,
                      filterLocally: false,
                      itemValue: (supplier) => supplier.uuid,
                      itemLabel: (supplier) => supplier.name,
                      onChanged: (value) => _supplierUuid.text = value ?? '',
                      validator: _required(l10n),
                    ),
                  ),
                  SizedBox(
                    width: 220,
                    child: AppTextField(
                      label: l10n.supplierInvoiceNumber,
                      controller: _supplierInvoice,
                    ),
                  ),
                  SizedBox(
                    width: 180,
                    child: AppDatePickerField(
                      label: l10n.purchaseDate,
                      selected: _purchaseDate,
                      onChanged: (date) => setState(() => _purchaseDate = date),
                    ),
                  ),
                  SizedBox(
                    width: 180,
                    child: AppDatePickerField(
                      label: l10n.dueDate,
                      selected: _dueDate,
                      onChanged: (date) => setState(() => _dueDate = date),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                l10n.purchaseItems,
                style: FluentTheme.of(context).typography.subtitle,
              ),
              const SizedBox(height: AppSpacing.sm),
              for (var index = 0; index < _lines.length; index++) ...[
                _PurchaseLineRow(
                  line: _lines[index],
                  inventoryItems: inventoryItems,
                  referenceSearch: referenceSearch,
                  canRemove: _lines.length > 1,
                  onRemove: () => setState(() {
                    _lines.removeAt(index).dispose();
                  }),
                  onChanged: () => setState(() {}),
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              AppButton.secondary(
                label: l10n.addItem,
                icon: FluentIcons.add,
                compact: true,
                onPressed: () =>
                    setState(() => _lines.add(_PurchaseLineDraft())),
              ),
              const SizedBox(height: AppSpacing.lg),
              Wrap(
                spacing: AppSpacing.md,
                runSpacing: AppSpacing.md,
                children: [
                  SizedBox(
                    width: 180,
                    child: AppDropdownField<String>(
                      label: l10n.discountType,
                      value: _discountType,
                      items: const ['fixed', 'percentage'],
                      itemLabel: (value) =>
                          value == 'percentage' ? l10n.percentage : l10n.fixed,
                      onChanged: (value) =>
                          setState(() => _discountType = value ?? 'fixed'),
                    ),
                  ),
                  SizedBox(
                    width: 150,
                    child: AppTextField(
                      label: l10n.discount,
                      controller: _discount,
                      keyboardType: TextInputType.number,
                      inputFormatters: [_decimalFormatter],
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  SizedBox(
                    width: 150,
                    child: AppTextField(
                      label: l10n.tax,
                      controller: _tax,
                      keyboardType: TextInputType.number,
                      inputFormatters: [_decimalFormatter],
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  if (!_isEditing)
                    SizedBox(
                      width: 150,
                      child: AppTextField(
                        label: l10n.paidAmount,
                        controller: _paid,
                        keyboardType: TextInputType.number,
                        inputFormatters: [_decimalFormatter],
                        validator: _paidValidator,
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              if (!_isEditing)
                Wrap(
                  spacing: AppSpacing.md,
                  runSpacing: AppSpacing.md,
                  children: [
                    SizedBox(
                      width: 180,
                      child: AppDropdownField<String>(
                        label: l10n.paymentMethod,
                        value: _paymentMethod,
                        items: const [
                          'cash',
                          'card',
                          'bank_transfer',
                          'wallet',
                          'other',
                        ],
                        itemLabel: (method) => method,
                        onChanged: (value) =>
                            setState(() => _paymentMethod = value ?? 'other'),
                      ),
                    ),
                    SizedBox(
                      width: 250,
                      child: AppSelectorField(
                        label: l10n.cashboxes,
                        value: _cashboxUuid.text,
                        items: cashboxes,
                        search: referenceSearch.cashboxes,
                        filterLocally: false,
                        itemValue: (cashbox) => cashbox.uuid,
                        itemLabel: (cashbox) => cashbox.name,
                        onChanged: (value) {
                          setState(() {
                            _cashboxUuid.text = value ?? '';
                            if ((value ?? '').isNotEmpty) {
                              _bankAccountUuid.clear();
                            }
                          });
                        },
                      ),
                    ),
                    SizedBox(
                      width: 280,
                      child: AppSelectorField(
                        label: l10n.bankAccounts,
                        value: _bankAccountUuid.text,
                        items: banks,
                        search: referenceSearch.bankAccounts,
                        filterLocally: false,
                        itemValue: (bank) => bank.uuid,
                        itemLabel: (bank) =>
                            '${bank.bankName} - ${bank.accountName}',
                        onChanged: (value) {
                          setState(() {
                            _bankAccountUuid.text = value ?? '';
                            if ((value ?? '').isNotEmpty) _cashboxUuid.clear();
                          });
                        },
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.lg,
                runSpacing: AppSpacing.xs,
                children: [
                  Text('${l10n.subtotal}: ${_money(_subtotal)}'),
                  Text('${l10n.discount}: ${_money(_discountAmount)}'),
                  Text('${l10n.tax}: ${_money(_taxAmount)}'),
                  Text('${l10n.total}: ${_money(_total)}'),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              AppTextField(label: l10n.notes, controller: _notes, maxLines: 3),
            ],
          ),
        ),
      ),
      actions: [
        AppButton.secondary(
          label: l10n.cancel,
          onPressed: action.isSaving
              ? null
              : () => Navigator.of(context, rootNavigator: true).pop(),
        ),
        AppButton.primary(
          label: l10n.save,
          onPressed: action.isSaving ? null : _save,
        ),
      ],
    );
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final purchase = PurchaseModel(
      id: widget.purchase?.id,
      uuid: widget.purchase?.uuid ?? '',
      supplierUuid: _emptyToNull(_supplierUuid.text),
      supplierName: widget.purchase?.supplierName,
      branchId: widget.purchase?.branchId,
      purchaseNumber: widget.purchase?.purchaseNumber,
      supplierInvoiceNumber: _emptyToNull(_supplierInvoice.text),
      purchaseDate: _purchaseDate,
      dueDate: _dueDate,
      discountValue: _discountAmount,
      taxValue: _taxAmount,
      paidAmount: double.tryParse(_paid.text) ?? 0,
      paymentMethod: _paymentMethod,
      cashboxUuid: _emptyToNull(_cashboxUuid.text),
      bankAccountUuid: _emptyToNull(_bankAccountUuid.text),
      notes: _emptyToNull(_notes.text),
      items: _lines.map((line) => line.toModel()).toList(),
      syncVersion: widget.purchase?.syncVersion ?? 1,
    );
    final saved = _isEditing
        ? await widget.ref
              .read(inventoryActionControllerProvider.notifier)
              .updatePurchase(purchase)
        : await widget.ref
              .read(inventoryActionControllerProvider.notifier)
              .createPurchase(purchase);
    if (!mounted) return;
    if (saved == null) {
      await AppToast.show(
        context,
        title: l10n.operationFailed,
        message: widget.ref
            .read(inventoryActionControllerProvider)
            .errorMessage,
        type: AppToastType.error,
      );
      return;
    }
    await AppToast.show(
      context,
      title: l10n.purchaseSaved,
      type: AppToastType.success,
    );
    if (mounted) Navigator.of(context, rootNavigator: true).pop(saved);
  }

  String? _paidValidator(String? value) {
    final l10n = AppLocalizations.of(context);
    final paid = double.tryParse(value ?? '') ?? 0;
    if (paid < 0) return l10n.negativeAmountsNotAllowed;
    if (paid > _total) return l10n.paidAmountCannotExceedPurchaseTotal;
    if (_cashboxUuid.text.trim().isNotEmpty &&
        _bankAccountUuid.text.trim().isNotEmpty) {
      return l10n.selectCashboxOrBankAccount;
    }
    return null;
  }

  FormFieldValidator<String> _required(AppLocalizations l10n) {
    return (value) =>
        value == null || value.trim().isEmpty ? l10n.requiredField : null;
  }

  String? _emptyToNull(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  double get _subtotal =>
      _lines.fold(0, (sum, line) => sum + line.quantity * line.unitPrice);

  double get _discountAmount {
    final value = double.tryParse(_discount.text) ?? 0;
    if (_discountType == 'percentage') {
      return _subtotal * value.clamp(0, 100) / 100;
    }
    return value.clamp(0, _subtotal).toDouble();
  }

  double get _taxAmount => double.tryParse(_tax.text) ?? 0;

  double get _total => (_subtotal - _discountAmount + _taxAmount)
      .clamp(0, double.infinity)
      .toDouble();

  String _money(double value) => value.toStringAsFixed(2);

  static final _decimalFormatter = FilteringTextInputFormatter.allow(
    RegExp(r'^\d*\.?\d{0,2}'),
  );
}

class _PurchaseLineRow extends StatelessWidget {
  const _PurchaseLineRow({
    required this.line,
    required this.inventoryItems,
    required this.referenceSearch,
    required this.canRemove,
    required this.onRemove,
    required this.onChanged,
  });

  final _PurchaseLineDraft line;
  final List<InventoryItemModel> inventoryItems;
  final ReferenceSelectorSearch referenceSearch;
  final bool canRemove;
  final VoidCallback onRemove;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      crossAxisAlignment: WrapCrossAlignment.end,
      children: [
        SizedBox(
          width: 230,
          child: AppSelectorField(
            label: l10n.inventoryDetails,
            value: line.itemUuid.text,
            items: inventoryItems,
            search: referenceSearch.inventoryItems,
            filterLocally: false,
            itemValue: (item) => item.uuid,
            itemLabel: (item) => item.name,
            onChanged: (value) {
              line.itemUuid.text = value ?? '';
              final item = inventoryItems
                  .where((entry) => entry.uuid == value)
                  .firstOrNull;
              if (item != null && line.description.text.trim().isEmpty) {
                line.description.text = item.name;
              }
              onChanged();
            },
          ),
        ),
        SizedBox(
          width: 230,
          child: AppTextField(
            label: l10n.description,
            controller: line.description,
            validator: (value) => value == null || value.trim().isEmpty
                ? l10n.requiredField
                : null,
            onChanged: (_) => onChanged(),
          ),
        ),
        SizedBox(
          width: 90,
          child: AppTextField(
            label: l10n.quantity,
            controller: line.quantityController,
            keyboardType: TextInputType.number,
            inputFormatters: [_PurchaseDialogState._decimalFormatter],
            validator: (value) => _positiveValidator(value, l10n),
            onChanged: (_) => onChanged(),
          ),
        ),
        SizedBox(
          width: 110,
          child: AppTextField(
            label: l10n.unitPrice,
            controller: line.unitPriceController,
            keyboardType: TextInputType.number,
            inputFormatters: [_PurchaseDialogState._decimalFormatter],
            validator: (value) => _nonNegativeValidator(value, l10n),
            onChanged: (_) => onChanged(),
          ),
        ),
        SizedBox(
          width: 120,
          child: Text('${l10n.total}: ${line.total.toStringAsFixed(2)}'),
        ),
        IconButton(
          icon: const Icon(FluentIcons.delete),
          onPressed: canRemove ? onRemove : null,
        ),
      ],
    );
  }

  String? _positiveValidator(String? value, AppLocalizations l10n) {
    final parsed = double.tryParse(value ?? '');
    return parsed == null || parsed <= 0
        ? l10n.amountGreaterThanZeroRequired
        : null;
  }

  String? _nonNegativeValidator(String? value, AppLocalizations l10n) {
    final parsed = double.tryParse(value ?? '');
    return parsed == null || parsed < 0 ? l10n.negativeAmountsNotAllowed : null;
  }
}

class _PurchaseLineDraft {
  final itemUuid = TextEditingController();
  final description = TextEditingController();
  final quantityController = TextEditingController(text: '1');
  final unitPriceController = TextEditingController(text: '0');

  _PurchaseLineDraft();

  _PurchaseLineDraft.fromModel(PurchaseItemModel item) {
    itemUuid.text = item.inventoryItemUuid ?? '';
    description.text = item.description;
    quantityController.text = item.quantity.toStringAsFixed(2);
    unitPriceController.text = item.unitPrice.toStringAsFixed(2);
  }

  double get quantity => double.tryParse(quantityController.text) ?? 0;
  double get unitPrice => double.tryParse(unitPriceController.text) ?? 0;
  double get total => quantity * unitPrice;

  PurchaseItemModel toModel() {
    return PurchaseItemModel(
      inventoryItemUuid: _emptyToNull(itemUuid.text),
      description: description.text.trim(),
      quantity: quantity,
      unitPrice: unitPrice,
    );
  }

  void dispose() {
    itemUuid.dispose();
    description.dispose();
    quantityController.dispose();
    unitPriceController.dispose();
  }

  String? _emptyToNull(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
