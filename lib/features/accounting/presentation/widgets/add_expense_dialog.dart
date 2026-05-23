import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_date_time_pickers.dart';
import '../../../../shared/widgets/app_dialog.dart';
import '../../../../shared/widgets/app_form_fields.dart';
import '../../../../shared/widgets/app_toast.dart';
import '../../../../shared/providers/reference_selector_providers.dart';
import '../../data/models/expense_model.dart';
import '../providers/accounting_providers.dart';

Future<ExpenseModel?> showAddExpenseDialog({
  required BuildContext context,
  required WidgetRef ref,
}) {
  return showDialog<ExpenseModel?>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const AddExpenseDialog(),
  );
}

class AddExpenseDialog extends ConsumerStatefulWidget {
  const AddExpenseDialog({super.key});

  @override
  ConsumerState<AddExpenseDialog> createState() => _AddExpenseDialogState();
}

class _AddExpenseDialogState extends ConsumerState<AddExpenseDialog> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _cashboxUuidController = TextEditingController();
  final _bankAccountUuidController = TextEditingController();
  DateTime _expenseDate = DateTime.now();
  String _category = 'supplies';
  String _paymentMethod = 'cash';

  @override
  void dispose() {
    _amountController.dispose();
    _descriptionController.dispose();
    _cashboxUuidController.dispose();
    _bankAccountUuidController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(accountingActionControllerProvider);
    final cashboxes = ref
        .watch(cashboxSelectorProvider)
        .maybeWhen(data: (items) => items, orElse: () => []);
    final bankAccounts = ref
        .watch(bankAccountSelectorProvider)
        .maybeWhen(data: (items) => items, orElse: () => []);
    final referenceSearch = ref.read(referenceSelectorSearchProvider);

    return AppDialog(
      title: l10n.addExpense,
      icon: FluentIcons.payment_card,
      maxWidth: 560,
      content: Form(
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
            AppDropdownField<String>(
              label: l10n.expenseCategory,
              value: _category,
              items: const [
                'supplies',
                'rent',
                'utilities',
                'salary',
                'lab',
                'marketing',
                'maintenance',
                'other',
              ],
              itemLabel: (category) => category,
              onChanged: (value) =>
                  setState(() => _category = value ?? 'supplies'),
            ),
            const SizedBox(height: AppSpacing.sm),
            AppTextField(
              label: l10n.amount,
              controller: _amountController,
              keyboardType: TextInputType.number,
              validator: _required(l10n),
            ),
            const SizedBox(height: AppSpacing.sm),
            AppDatePickerField(
              label: l10n.expenseDate,
              selected: _expenseDate,
              onChanged: (date) => setState(() {
                _expenseDate = DateTime(date.year, date.month, date.day);
              }),
            ),
            const SizedBox(height: AppSpacing.sm),
            AppDropdownField<String>(
              label: l10n.paymentMethod,
              value: _paymentMethod,
              items: const ['cash', 'card', 'bank_transfer', 'wallet', 'other'],
              itemLabel: (method) => method,
              onChanged: (value) =>
                  setState(() => _paymentMethod = value ?? 'cash'),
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
                _cashboxUuidController.text = value ?? '';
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
                _bankAccountUuidController.text = value ?? '';
              },
            ),
            const SizedBox(height: AppSpacing.sm),
            AppTextField(
              label: l10n.description,
              controller: _descriptionController,
              maxLines: 3,
              validator: _required(l10n),
            ),
          ],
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
          label: l10n.save,
          icon: FluentIcons.save,
          onPressed: state.isSaving ? null : _save,
        ),
      ],
    );
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final expense = ExpenseModel(
      uuid: '',
      expenseCategoryCode: _category,
      amount: double.tryParse(_amountController.text) ?? 0,
      expenseDate: _expenseDate,
      paymentMethod: _paymentMethod,
      cashboxUuid: _cashboxUuidController.text.trim().isEmpty
          ? null
          : _cashboxUuidController.text.trim(),
      bankAccountUuid: _bankAccountUuidController.text.trim().isEmpty
          ? null
          : _bankAccountUuidController.text.trim(),
      description: _descriptionController.text.trim(),
    );
    final saved = await ref
        .read(accountingActionControllerProvider.notifier)
        .createExpense(expense);
    if (saved != null && mounted) {
      await AppToast.show(
        context,
        title: l10n.expenseSaved,
        type: AppToastType.success,
      );
      if (mounted) Navigator.of(context, rootNavigator: true).pop(saved);
    }
  }

  FormFieldValidator<String> _required(AppLocalizations l10n) {
    return (value) =>
        value == null || value.trim().isEmpty ? l10n.requiredField : null;
  }
}
