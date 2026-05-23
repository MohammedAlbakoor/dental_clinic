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
import '../../data/models/inventory_models.dart';
import '../providers/inventory_providers.dart';

Future<InventoryItemModel?> showInventoryItemDialog({
  required BuildContext context,
  required WidgetRef ref,
  InventoryItemModel? item,
}) {
  return showDialog<InventoryItemModel>(
    context: context,
    builder: (context) => _InventoryItemDialog(ref: ref, item: item),
  );
}

class _InventoryItemDialog extends StatefulWidget {
  const _InventoryItemDialog({required this.ref, this.item});

  final WidgetRef ref;
  final InventoryItemModel? item;

  @override
  State<_InventoryItemDialog> createState() => _InventoryItemDialogState();
}

class _InventoryItemDialogState extends State<_InventoryItemDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _categoryCode;
  late final TextEditingController _supplierUuid;
  late final TextEditingController _sku;
  late final TextEditingController _barcode;
  late final TextEditingController _unit;
  late final TextEditingController _quantity;
  late final TextEditingController _minimum;
  late final TextEditingController _purchasePrice;
  late final TextEditingController _sellingPrice;
  late final TextEditingController _storageLocation;
  DateTime? _expiryDate;

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    _name = TextEditingController(text: item?.name);
    _categoryCode = TextEditingController(text: item?.categoryCode);
    _supplierUuid = TextEditingController(text: item?.supplierUuid);
    _sku = TextEditingController(text: item?.sku);
    _barcode = TextEditingController(text: item?.barcode);
    _unit = TextEditingController(text: item?.unit ?? 'piece');
    _quantity = TextEditingController(
      text: item == null ? '0' : item.quantityOnHand.toStringAsFixed(2),
    );
    _minimum = TextEditingController(
      text: item == null ? '0' : item.minimumQuantity.toStringAsFixed(2),
    );
    _purchasePrice = TextEditingController(
      text: item == null ? '0' : item.purchasePrice.toStringAsFixed(2),
    );
    _sellingPrice = TextEditingController(
      text: item?.sellingPrice?.toStringAsFixed(2),
    );
    _storageLocation = TextEditingController(text: item?.storageLocation);
    _expiryDate = item?.expiryDate;
  }

  @override
  void dispose() {
    _name.dispose();
    _categoryCode.dispose();
    _supplierUuid.dispose();
    _sku.dispose();
    _barcode.dispose();
    _unit.dispose();
    _quantity.dispose();
    _minimum.dispose();
    _purchasePrice.dispose();
    _sellingPrice.dispose();
    _storageLocation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final action = widget.ref.watch(inventoryActionControllerProvider);
    final suppliers = widget.ref
        .watch(supplierSelectorProvider)
        .maybeWhen(data: (items) => items, orElse: () => []);
    final referenceSearch = widget.ref.read(referenceSelectorSearchProvider);
    final editing = widget.item != null;

    return AppDialog(
      title: editing ? l10n.editInventoryItem : l10n.addInventoryItem,
      icon: FluentIcons.package,
      maxWidth: 720,
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: AppTextField(
                    label: l10n.name,
                    controller: _name,
                    validator: (value) => _required(value, l10n),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: AppTextField(
                    label: l10n.category,
                    controller: _categoryCode,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: AppTextField(label: l10n.sku, controller: _sku),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: AppTextField(
                    label: l10n.barcode,
                    controller: _barcode,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: AppTextField(
                    label: l10n.unit,
                    controller: _unit,
                    validator: (value) => _required(value, l10n),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: AppSelectorField(
                    label: l10n.supplier,
                    value: _supplierUuid.text,
                    items: suppliers,
                    search: referenceSearch.suppliers,
                    filterLocally: false,
                    itemValue: (supplier) => supplier.uuid,
                    itemLabel: (supplier) => supplier.name,
                    onChanged: (value) {
                      _supplierUuid.text = value ?? '';
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: AppTextField(
                    label: l10n.quantityOnHand,
                    controller: _quantity,
                    enabled: !editing,
                    keyboardType: TextInputType.number,
                    inputFormatters: [_decimalFormatter],
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: AppTextField(
                    label: l10n.minimumQuantity,
                    controller: _minimum,
                    keyboardType: TextInputType.number,
                    inputFormatters: [_decimalFormatter],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: AppTextField(
                    label: l10n.purchasePrice,
                    controller: _purchasePrice,
                    keyboardType: TextInputType.number,
                    inputFormatters: [_decimalFormatter],
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: AppTextField(
                    label: l10n.sellingPrice,
                    controller: _sellingPrice,
                    keyboardType: TextInputType.number,
                    inputFormatters: [_decimalFormatter],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: AppDatePickerField(
                    label: l10n.expiryDate,
                    selected: _expiryDate,
                    onChanged: (value) => setState(() => _expiryDate = value),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: AppTextField(
                    label: l10n.storageLocation,
                    controller: _storageLocation,
                  ),
                ),
              ],
            ),
          ],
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
    if (!_formKey.currentState!.validate()) return;
    final l10n = AppLocalizations.of(context);
    final existing = widget.item;
    final item = InventoryItemModel(
      uuid: existing?.uuid ?? '',
      name: _name.text.trim(),
      categoryCode: _emptyToNull(_categoryCode.text),
      sku: _emptyToNull(_sku.text),
      barcode: _emptyToNull(_barcode.text),
      supplierUuid: _emptyToNull(_supplierUuid.text),
      unit: _unit.text.trim(),
      quantityOnHand: _toDouble(_quantity.text),
      minimumQuantity: _toDouble(_minimum.text),
      expiryDate: _expiryDate,
      purchasePrice: _toDouble(_purchasePrice.text),
      sellingPrice: _emptyToNull(_sellingPrice.text) == null
          ? null
          : _toDouble(_sellingPrice.text),
      storageLocation: _emptyToNull(_storageLocation.text),
      status: existing?.status ?? 'active',
      syncVersion: existing?.syncVersion ?? 1,
    );
    final saved = existing == null
        ? await widget.ref
              .read(inventoryActionControllerProvider.notifier)
              .createItem(item)
        : await widget.ref
              .read(inventoryActionControllerProvider.notifier)
              .updateItem(item);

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
      title: l10n.itemSaved,
      type: AppToastType.success,
    );
    if (mounted) Navigator.of(context, rootNavigator: true).pop(saved);
  }

  String? _required(String? value, AppLocalizations l10n) =>
      value == null || value.trim().isEmpty ? l10n.requiredField : null;

  String? _emptyToNull(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  double _toDouble(String value) => double.tryParse(value.trim()) ?? 0;

  static final _decimalFormatter = FilteringTextInputFormatter.allow(
    RegExp(r'^\d*\.?\d{0,2}'),
  );
}
