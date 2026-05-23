import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_empty_state.dart';
import '../../../../shared/widgets/app_table.dart';
import '../../data/models/bank_account_model.dart';
import '../providers/accounting_providers.dart';
import '../widgets/finance_widgets.dart';

class BankAccountsPage extends ConsumerWidget {
  const BankAccountsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final accounts = ref.watch(bankAccountsProvider);

    return ScaffoldPage(
      header: PageHeader(
        title: Row(
          children: [
            Expanded(child: Text(l10n.bankAccounts)),
            AppButton.secondary(
              label: l10n.refresh,
              icon: FluentIcons.refresh,
              compact: true,
              onPressed: () => ref.invalidate(bankAccountsProvider),
            ),
          ],
        ),
      ),
      content: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: accounts.when(
          loading: () => AppTable<BankAccountModel>(
            loading: true,
            rows: const [],
            columns: _columns(context),
          ),
          error: (error, _) => AppEmptyState(
            title: l10n.operationFailed,
            message: error.toString(),
            icon: FluentIcons.error,
          ),
          data: (rows) => AppTable<BankAccountModel>(
            rows: rows,
            columns: _columns(context),
          ),
        ),
      ),
    );
  }

  List<AppTableColumn<BankAccountModel>> _columns(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return [
      AppTableColumn(
        label: l10n.bankName,
        flex: 2,
        cellBuilder: (_, account) => Text(account.bankName),
      ),
      AppTableColumn(
        label: l10n.accountName,
        flex: 2,
        cellBuilder: (_, account) => Text(account.accountName),
      ),
      AppTableColumn(
        label: l10n.accountNumber,
        flex: 2,
        cellBuilder: (_, account) => Text(account.accountNumber ?? '-'),
      ),
      AppTableColumn(
        label: l10n.currentBalance,
        cellBuilder: (_, account) => Text(money(account.currentBalance)),
      ),
    ];
  }
}
