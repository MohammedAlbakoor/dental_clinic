import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_dialog.dart';
import '../../../../shared/widgets/app_empty_state.dart';
import '../../../../shared/widgets/app_form_fields.dart';
import '../../../../shared/widgets/app_table.dart';
import '../../../../shared/widgets/app_toast.dart';
import '../../../../shared/utils/display_name.dart';
import '../../../branches/presentation/providers/branch_context_provider.dart';
import '../../data/models/cashbox_model.dart';
import '../providers/accounting_providers.dart';
import '../widgets/finance_widgets.dart';

class CashboxPage extends ConsumerWidget {
  const CashboxPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final cashboxes = ref.watch(cashboxesProvider);

    return ScaffoldPage(
      header: PageHeader(
        title: Row(
          children: [
            Expanded(child: Text(l10n.cashboxes)),
            AppButton.secondary(
              label: l10n.refresh,
              icon: FluentIcons.refresh,
              compact: true,
              onPressed: () => ref.invalidate(cashboxesProvider),
            ),
            const SizedBox(width: AppSpacing.sm),
            AppButton.primary(
              label: _cashboxText(context, 'إضافة صندوق', 'Add cashbox'),
              icon: FluentIcons.add,
              compact: true,
              onPressed: () => _showCashboxDialog(context, ref),
            ),
          ],
        ),
      ),
      content: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: cashboxes.when(
          loading: () => AppTable<CashboxModel>(
            loading: true,
            rows: const [],
            columns: _columns(context),
          ),
          error: (error, _) => AppEmptyState(
            title: l10n.operationFailed,
            message: error.toString(),
            icon: FluentIcons.error,
          ),
          data: (rows) =>
              AppTable<CashboxModel>(rows: rows, columns: _columns(context)),
        ),
      ),
    );
  }

  Future<void> _showCashboxDialog(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final name = TextEditingController();
    final opening = TextEditingController(text: '0');
    final branchId = selectedBranchIdValue(ref.read(selectedBranchIdProvider));

    await showAppDialog<void>(
      context: context,
      title: _cashboxText(context, 'إضافة صندوق', 'Add cashbox'),
      icon: FluentIcons.money,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppTextField(label: l10n.name, controller: name),
          const SizedBox(height: AppSpacing.sm),
          AppTextField(
            label: l10n.openingBalance,
            controller: opening,
            keyboardType: TextInputType.number,
          ),
        ],
      ),
      actions: [
        Builder(
          builder: (dialogContext) => AppButton.secondary(
            label: l10n.cancel,
            onPressed: () => Navigator.of(dialogContext).pop(),
          ),
        ),
        Builder(
          builder: (dialogContext) => AppButton.primary(
            label: l10n.save,
            onPressed: () async {
              final saved = await ref
                  .read(accountingActionControllerProvider.notifier)
                  .createCashbox(
                    CashboxModel(
                      uuid: '',
                      name: name.text.trim(),
                      branchId: branchId,
                      openingBalance: double.tryParse(opening.text.trim()) ?? 0,
                      currentBalance: double.tryParse(opening.text.trim()) ?? 0,
                      status: 'active',
                    ),
                  );
              if (!context.mounted) return;
              if (saved == null) {
                await AppToast.show(
                  context,
                  title: l10n.operationFailed,
                  message: ref
                      .read(accountingActionControllerProvider)
                      .errorMessage,
                  type: AppToastType.error,
                );
                return;
              }
              Navigator.of(dialogContext).pop();
              await AppToast.show(
                context,
                title: _cashboxText(
                  context,
                  'تمت إضافة الصندوق',
                  'Cashbox added',
                ),
                type: AppToastType.success,
              );
            },
          ),
        ),
      ],
    );
    name.dispose();
    opening.dispose();
  }

  List<AppTableColumn<CashboxModel>> _columns(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return [
      AppTableColumn(
        label: l10n.name,
        flex: 2,
        cellBuilder: (_, cashbox) => Text(cashbox.name),
      ),
      AppTableColumn(
        label: l10n.branch,
        cellBuilder: (_, cashbox) => Text(
          displayNamedReference(
            l10n.branch,
            cashbox.branchId,
            cashbox.branchName,
          ),
        ),
      ),
      AppTableColumn(
        label: l10n.openingBalance,
        cellBuilder: (_, cashbox) => Text(money(cashbox.openingBalance)),
      ),
      AppTableColumn(
        label: l10n.currentBalance,
        cellBuilder: (_, cashbox) => Text(money(cashbox.currentBalance)),
      ),
      AppTableColumn(
        label: l10n.status,
        cellBuilder: (_, cashbox) => Text(cashbox.status),
      ),
    ];
  }
}

String _cashboxText(BuildContext context, String ar, String en) {
  return AppLocalizations.of(context).localeName == 'ar' ? ar : en;
}
