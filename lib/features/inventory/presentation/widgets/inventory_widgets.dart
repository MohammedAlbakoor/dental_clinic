import 'package:fluent_ui/fluent_ui.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../shared/utils/localized_code_labels.dart';
import '../../../../shared/widgets/app_status_chip.dart';

String inventoryMoney(num value) => value.toStringAsFixed(2);

String inventoryNumber(num value) => value.toStringAsFixed(2);

String inventoryDate(DateTime? date) {
  if (date == null) return '-';
  final local = date.toLocal();
  return '${local.year}-${local.month.toString().padLeft(2, '0')}-${local.day.toString().padLeft(2, '0')}';
}

class InventoryStatusChip extends StatelessWidget {
  const InventoryStatusChip({
    required this.label,
    this.warning = false,
    this.danger = false,
    super.key,
  });

  final String label;
  final bool warning;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    return AppStatusChip(
      label: localizedCodeLabel(context, label),
      tone: danger
          ? AppStatusTone.danger
          : warning
          ? AppStatusTone.warning
          : AppStatusTone.success,
    );
  }
}

String movementLabel(BuildContext context, String type) {
  final l10n = AppLocalizations.of(context);
  return switch (type) {
    'opening' => l10n.opening,
    'purchase' => l10n.purchaseMovement,
    'adjustment' => l10n.adjustment,
    'transfer_out' => l10n.transferOut,
    'transfer_in' => l10n.transferIn,
    'usage' => l10n.usage,
    _ => localizedCodeLabel(context, type),
  };
}
