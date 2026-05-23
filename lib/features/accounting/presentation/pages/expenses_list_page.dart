import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/permissions/permission_keys.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_empty_state.dart';
import '../../../../shared/widgets/app_table.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../data/models/expense_model.dart';
import '../providers/accounting_providers.dart';
import '../widgets/add_expense_dialog.dart';
import '../widgets/finance_widgets.dart';

class ExpensesListPage extends ConsumerWidget {
  const ExpensesListPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final auth = ref.watch(authControllerProvider);
    final expenses = ref.watch(expensesProvider);

    return ScaffoldPage(
      header: PageHeader(
        title: Row(
          children: [
            Expanded(child: Text(l10n.expenses)),
            AppButton.secondary(
              label: l10n.refresh,
              icon: FluentIcons.refresh,
              compact: true,
              onPressed: () => ref.invalidate(expensesProvider),
            ),
            if (auth.hasPermission(PermissionKeys.financeExpensesCreate)) ...[
              const SizedBox(width: AppSpacing.sm),
              AppButton.primary(
                label: l10n.addExpense,
                icon: FluentIcons.add,
                compact: true,
                onPressed: () =>
                    showAddExpenseDialog(context: context, ref: ref),
              ),
            ],
          ],
        ),
      ),
      content: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: expenses.when(
          loading: () => AppTable<ExpenseModel>(
            loading: true,
            rows: const [],
            columns: _columns(context),
          ),
          error: (error, _) => AppEmptyState(
            title: l10n.operationFailed,
            message: error.toString(),
            icon: FluentIcons.error,
          ),
          data: (rows) => AppTable<ExpenseModel>(
            rows: rows,
            columns: _columns(context),
            emptyState: AppEmptyState(
              title: l10n.noExpensesTitle,
              message: l10n.noExpensesMessage,
              icon: FluentIcons.payment_card,
            ),
          ),
        ),
      ),
    );
  }

  List<AppTableColumn<ExpenseModel>> _columns(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return [
      AppTableColumn(
        label: l10n.expenseDate,
        flex: 2,
        cellBuilder: (_, expense) => Text(dateTime(expense.expenseDate)),
      ),
      AppTableColumn(
        label: l10n.expenseCategory,
        flex: 2,
        cellBuilder: (_, expense) => Text(
          expense.expenseCategoryName ?? expense.expenseCategoryCode ?? '-',
        ),
      ),
      AppTableColumn(
        label: l10n.description,
        flex: 3,
        cellBuilder: (_, expense) => Text(expense.description),
      ),
      AppTableColumn(
        label: l10n.paymentMethod,
        cellBuilder: (_, expense) => Text(expense.paymentMethod),
      ),
      AppTableColumn(
        label: l10n.amount,
        cellBuilder: (_, expense) => Text(money(expense.amount)),
      ),
    ];
  }
}
