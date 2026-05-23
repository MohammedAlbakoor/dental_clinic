import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_dialog.dart';
import '../../../../shared/widgets/app_form_fields.dart';
import '../../../../shared/widgets/app_toast.dart';
import '../../data/models/inventory_models.dart';
import '../providers/inventory_providers.dart';

Future<SupplierModel?> showSupplierDialog({
  required BuildContext context,
  required WidgetRef ref,
  SupplierModel? supplier,
}) {
  return showDialog<SupplierModel>(
    context: context,
    builder: (context) => _SupplierDialog(ref: ref, supplier: supplier),
  );
}

class _SupplierDialog extends StatefulWidget {
  const _SupplierDialog({required this.ref, this.supplier});

  final WidgetRef ref;
  final SupplierModel? supplier;

  @override
  State<_SupplierDialog> createState() => _SupplierDialogState();
}

class _SupplierDialogState extends State<_SupplierDialog> {
  late final TextEditingController _name;
  late final TextEditingController _contact;
  late final TextEditingController _phone;
  late final TextEditingController _email;
  late final TextEditingController _address;
  late final TextEditingController _taxNumber;
  late final TextEditingController _opening;
  late final TextEditingController _notes;

  @override
  void initState() {
    super.initState();
    final supplier = widget.supplier;
    _name = TextEditingController(text: supplier?.name ?? '');
    _contact = TextEditingController(text: supplier?.contactName ?? '');
    _phone = TextEditingController(text: supplier?.phone ?? '');
    _email = TextEditingController(text: supplier?.email ?? '');
    _address = TextEditingController(text: supplier?.address ?? '');
    _taxNumber = TextEditingController(text: supplier?.taxNumber ?? '');
    _opening = TextEditingController(
      text: supplier == null ? '0' : supplier.openingBalance.toStringAsFixed(2),
    );
    _notes = TextEditingController(text: supplier?.notes ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    _contact.dispose();
    _phone.dispose();
    _email.dispose();
    _address.dispose();
    _taxNumber.dispose();
    _opening.dispose();
    _notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final action = widget.ref.watch(inventoryActionControllerProvider);
    final editing = widget.supplier != null;

    return AppDialog(
      title: editing ? l10n.editSupplier : l10n.addSupplier,
      icon: FluentIcons.shop,
      maxWidth: 620,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: AppTextField(label: l10n.name, controller: _name),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: AppTextField(
                  label: l10n.contactName,
                  controller: _contact,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: AppTextField(label: l10n.phone, controller: _phone),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: AppTextField(label: l10n.email, controller: _email),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(label: l10n.address, controller: _address, maxLines: 2),
          const SizedBox(height: AppSpacing.md),
          AppTextField(label: l10n.taxNumber, controller: _taxNumber),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            label: l10n.openingBalance,
            controller: _opening,
            keyboardType: TextInputType.number,
            inputFormatters: [_decimalFormatter],
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(label: l10n.notes, controller: _notes, maxLines: 3),
        ],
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
    final supplier = SupplierModel(
      id: widget.supplier?.id,
      uuid: widget.supplier?.uuid ?? '',
      name: _name.text.trim(),
      contactName: _emptyToNull(_contact.text),
      phone: _emptyToNull(_phone.text),
      email: _emptyToNull(_email.text),
      address: _emptyToNull(_address.text),
      taxNumber: _emptyToNull(_taxNumber.text),
      openingBalance: double.tryParse(_opening.text) ?? 0,
      currentBalance: widget.supplier?.currentBalance ?? 0,
      status: widget.supplier?.status ?? 'active',
      notes: _emptyToNull(_notes.text),
    );
    final controller = widget.ref.read(
      inventoryActionControllerProvider.notifier,
    );
    final saved = widget.supplier == null
        ? await controller.createSupplier(supplier)
        : await controller.updateSupplier(supplier);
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
      title: l10n.supplierSaved,
      type: AppToastType.success,
    );
    if (mounted) Navigator.of(context, rootNavigator: true).pop(saved);
  }

  String? _emptyToNull(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  static final _decimalFormatter = FilteringTextInputFormatter.allow(
    RegExp(r'^\d*\.?\d{0,2}'),
  );
}
