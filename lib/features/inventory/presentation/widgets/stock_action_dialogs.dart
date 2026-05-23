import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_dialog.dart';
import '../../../../shared/widgets/app_form_fields.dart';
import '../../../../shared/widgets/app_toast.dart';
import '../providers/inventory_providers.dart';

Future<void> showStockAdjustmentDialog({
  required BuildContext context,
  required WidgetRef ref,
  required String itemUuid,
}) {
  return showDialog<void>(
    context: context,
    builder: (context) => _StockAdjustmentDialog(ref: ref, itemUuid: itemUuid),
  );
}

Future<void> showBranchTransferDialog({
  required BuildContext context,
  required WidgetRef ref,
  required String itemUuid,
}) {
  return showDialog<void>(
    context: context,
    builder: (context) => _BranchTransferDialog(ref: ref, itemUuid: itemUuid),
  );
}

class _StockAdjustmentDialog extends StatefulWidget {
  const _StockAdjustmentDialog({required this.ref, required this.itemUuid});

  final WidgetRef ref;
  final String itemUuid;

  @override
  State<_StockAdjustmentDialog> createState() => _StockAdjustmentDialogState();
}

class _StockAdjustmentDialogState extends State<_StockAdjustmentDialog> {
  final _quantity = TextEditingController();
  final _notes = TextEditingController();
  String _reason = 'count_correction';

  @override
  void dispose() {
    _quantity.dispose();
    _notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final action = widget.ref.watch(inventoryActionControllerProvider);

    return AppDialog(
      title: l10n.adjustStock,
      icon: FluentIcons.edit,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppTextField(
            label: l10n.quantityChange,
            controller: _quantity,
            keyboardType: TextInputType.number,
            inputFormatters: [_signedDecimalFormatter],
          ),
          const SizedBox(height: AppSpacing.md),
          AppDropdownField<String>(
            label: l10n.reason,
            value: _reason,
            items: const [
              'count_correction',
              'damage',
              'expired',
              'lost',
              'usage',
              'other',
            ],
            itemLabel: (item) => item.replaceAll('_', ' '),
            onChanged: (value) => setState(() => _reason = value ?? _reason),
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
        .read(inventoryActionControllerProvider.notifier)
        .adjustStock(
          widget.itemUuid,
          quantityChange: double.tryParse(_quantity.text) ?? 0,
          reason: _reason,
          notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
        );
    if (!mounted) return;
    await AppToast.show(
      context,
      title: saved == null ? l10n.operationFailed : l10n.adjustStock,
      message: saved == null
          ? widget.ref.read(inventoryActionControllerProvider).errorMessage
          : null,
      type: saved == null ? AppToastType.error : AppToastType.success,
    );
    if (saved != null && mounted) {
      Navigator.of(context, rootNavigator: true).pop();
    }
  }
}

class _BranchTransferDialog extends StatefulWidget {
  const _BranchTransferDialog({required this.ref, required this.itemUuid});

  final WidgetRef ref;
  final String itemUuid;

  @override
  State<_BranchTransferDialog> createState() => _BranchTransferDialogState();
}

class _BranchTransferDialogState extends State<_BranchTransferDialog> {
  final _fromBranch = TextEditingController(text: '1');
  final _toBranch = TextEditingController(text: '2');
  final _quantity = TextEditingController();
  final _notes = TextEditingController();

  @override
  void dispose() {
    _fromBranch.dispose();
    _toBranch.dispose();
    _quantity.dispose();
    _notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final action = widget.ref.watch(inventoryActionControllerProvider);

    return AppDialog(
      title: l10n.transferStock,
      icon: FluentIcons.switcher_start_end,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: AppTextField(
                  label: l10n.fromBranch,
                  controller: _fromBranch,
                  keyboardType: TextInputType.number,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: AppTextField(
                  label: l10n.toBranch,
                  controller: _toBranch,
                  keyboardType: TextInputType.number,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            label: l10n.quantity,
            controller: _quantity,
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
        .read(inventoryActionControllerProvider.notifier)
        .transferStock(
          widget.itemUuid,
          fromBranchId: int.tryParse(_fromBranch.text) ?? 1,
          toBranchId: int.tryParse(_toBranch.text) ?? 2,
          quantity: double.tryParse(_quantity.text) ?? 0,
          notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
        );
    if (!mounted) return;
    await AppToast.show(
      context,
      title: saved == null ? l10n.operationFailed : l10n.transferStock,
      message: saved == null
          ? widget.ref.read(inventoryActionControllerProvider).errorMessage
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

final _signedDecimalFormatter = FilteringTextInputFormatter.allow(
  RegExp(r'^-?\d*\.?\d{0,2}'),
);
