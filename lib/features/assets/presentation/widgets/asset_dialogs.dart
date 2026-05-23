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
import '../../data/models/asset_models.dart';
import '../providers/assets_providers.dart';

Future<AssetModel?> showAssetDialog({
  required BuildContext context,
  required WidgetRef ref,
  AssetModel? asset,
}) {
  return showDialog<AssetModel>(
    context: context,
    builder: (context) => _AssetDialog(ref: ref, asset: asset),
  );
}

Future<void> showMaintenanceDialog({
  required BuildContext context,
  required WidgetRef ref,
  required String assetUuid,
}) {
  return showDialog<void>(
    context: context,
    builder: (context) => _MaintenanceDialog(ref: ref, assetUuid: assetUuid),
  );
}

class _AssetDialog extends StatefulWidget {
  const _AssetDialog({required this.ref, this.asset});

  final WidgetRef ref;
  final AssetModel? asset;

  @override
  State<_AssetDialog> createState() => _AssetDialogState();
}

class _AssetDialogState extends State<_AssetDialog> {
  final _name = TextEditingController();
  final _category = TextEditingController();
  final _serial = TextEditingController();
  final _price = TextEditingController(text: '0');
  final _supplier = TextEditingController();
  final _location = TextEditingController();
  final _notes = TextEditingController();
  DateTime? _purchaseDate;
  DateTime? _warrantyUntil;

  @override
  void initState() {
    super.initState();
    final asset = widget.asset;
    _name.text = asset?.name ?? '';
    _category.text = asset?.categoryCode ?? '';
    _serial.text = asset?.serialNumber ?? '';
    _price.text = asset?.purchasePrice.toStringAsFixed(2) ?? '0';
    _supplier.text = asset?.supplierUuid ?? '';
    _location.text = asset?.location ?? '';
    _notes.text = asset?.notes ?? '';
    _purchaseDate = asset?.purchaseDate;
    _warrantyUntil = asset?.warrantyUntil;
  }

  @override
  void dispose() {
    _name.dispose();
    _category.dispose();
    _serial.dispose();
    _price.dispose();
    _supplier.dispose();
    _location.dispose();
    _notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final action = widget.ref.watch(assetsActionControllerProvider);
    final suppliers = widget.ref
        .watch(supplierSelectorProvider)
        .maybeWhen(data: (items) => items, orElse: () => []);
    final referenceSearch = widget.ref.read(referenceSelectorSearchProvider);
    final editing = widget.asset != null;

    return AppDialog(
      title: editing ? l10n.editAsset : l10n.addAsset,
      icon: FluentIcons.asset_library,
      maxWidth: 680,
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
                  label: l10n.category,
                  controller: _category,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: AppTextField(
                  label: l10n.serialNumber,
                  controller: _serial,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: AppTextField(
                  label: l10n.purchasePrice,
                  controller: _price,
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
                  label: l10n.purchaseDateAsset,
                  selected: _purchaseDate,
                  onChanged: (value) => setState(() => _purchaseDate = value),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: AppDatePickerField(
                  label: l10n.warrantyUntil,
                  selected: _warrantyUntil,
                  onChanged: (value) => setState(() => _warrantyUntil = value),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: AppSelectorField(
                  label: l10n.supplier,
                  value: _supplier.text,
                  items: suppliers,
                  search: referenceSearch.suppliers,
                  filterLocally: false,
                  itemValue: (supplier) => supplier.uuid,
                  itemLabel: (supplier) => supplier.name,
                  onChanged: (value) {
                    _supplier.text = value ?? '';
                  },
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: AppTextField(
                  label: l10n.location,
                  controller: _location,
                ),
              ),
            ],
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
    final existing = widget.asset;
    final asset = AssetModel(
      uuid: existing?.uuid ?? '',
      name: _name.text.trim(),
      categoryCode: _emptyToNull(_category.text),
      serialNumber: _emptyToNull(_serial.text),
      purchaseDate: _purchaseDate,
      purchasePrice: double.tryParse(_price.text) ?? 0,
      supplierUuid: _emptyToNull(_supplier.text),
      warrantyUntil: _warrantyUntil,
      location: _emptyToNull(_location.text),
      notes: _emptyToNull(_notes.text),
      status: existing?.status ?? 'active',
      syncVersion: existing?.syncVersion ?? 1,
    );
    final saved = existing == null
        ? await widget.ref
              .read(assetsActionControllerProvider.notifier)
              .createAsset(asset)
        : await widget.ref
              .read(assetsActionControllerProvider.notifier)
              .updateAsset(asset);
    if (!mounted) return;
    if (saved == null) {
      await AppToast.show(
        context,
        title: l10n.operationFailed,
        message: widget.ref.read(assetsActionControllerProvider).errorMessage,
        type: AppToastType.error,
      );
      return;
    }
    await AppToast.show(
      context,
      title: l10n.assetSaved,
      type: AppToastType.success,
    );
    if (mounted) Navigator.of(context, rootNavigator: true).pop(saved);
  }

  String? _emptyToNull(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}

class _MaintenanceDialog extends StatefulWidget {
  const _MaintenanceDialog({required this.ref, required this.assetUuid});

  final WidgetRef ref;
  final String assetUuid;

  @override
  State<_MaintenanceDialog> createState() => _MaintenanceDialogState();
}

class _MaintenanceDialogState extends State<_MaintenanceDialog> {
  final _cost = TextEditingController(text: '0');
  final _notes = TextEditingController();
  DateTime _scheduledDate = DateTime.now().add(const Duration(days: 7));

  @override
  void dispose() {
    _cost.dispose();
    _notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final action = widget.ref.watch(assetsActionControllerProvider);

    return AppDialog(
      title: l10n.scheduleMaintenance,
      icon: FluentIcons.calendar,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppDatePickerField(
            label: l10n.scheduledDate,
            selected: _scheduledDate,
            onChanged: (value) => setState(() => _scheduledDate = value),
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            label: l10n.maintenanceCost,
            controller: _cost,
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
    final saved = await widget.ref
        .read(assetsActionControllerProvider.notifier)
        .scheduleMaintenance(
          widget.assetUuid,
          scheduledDate: _scheduledDate,
          cost: double.tryParse(_cost.text) ?? 0,
          notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
        );
    if (!mounted) return;
    await AppToast.show(
      context,
      title: saved == null ? l10n.operationFailed : l10n.scheduleMaintenance,
      message: saved == null
          ? widget.ref.read(assetsActionControllerProvider).errorMessage
          : null,
      type: saved == null ? AppToastType.error : AppToastType.success,
    );
    if (saved != null && mounted) {
      Navigator.of(context, rootNavigator: true).pop();
    }
  }
}

final _decimalFormatter = FilteringTextInputFormatter.allow(
  RegExp(r'^\d*\.?\d{0,2}'),
);
