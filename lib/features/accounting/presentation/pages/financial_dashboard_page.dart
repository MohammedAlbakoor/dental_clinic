import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/permissions/permission_keys.dart';
import '../../../../core/routing/route_names.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_empty_state.dart';
import '../../../../shared/widgets/app_status_chip.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../providers/accounting_providers.dart';
import '../widgets/add_expense_dialog.dart';
import '../widgets/create_invoice_dialog.dart';
import '../widgets/finance_widgets.dart';
import '../widgets/receive_payment_dialog.dart';

class FinancialDashboardPage extends ConsumerWidget {
  const FinancialDashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final auth = ref.watch(authControllerProvider);
    final summary = ref.watch(financialSummaryProvider);

    if (!auth.hasPermission(PermissionKeys.financeView)) {
      return ScaffoldPage(
        content: AppEmptyState(
          title: l10n.accessDeniedTitle,
          message: l10n.accessDeniedMessage,
          icon: FluentIcons.lock,
        ),
      );
    }

    return ScaffoldPage(
      header: PageHeader(
        title: Row(
          children: [
            Expanded(child: Text(l10n.accounting)),
            AppButton.secondary(
              label: l10n.refresh,
              icon: FluentIcons.refresh,
              compact: true,
              onPressed: () => ref.invalidate(financialSummaryProvider),
            ),
          ],
        ),
      ),
      content: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: summary.when(
          loading: () => const Center(child: ProgressRing()),
          error: (error, _) => AppEmptyState(
            title: l10n.operationFailed,
            message: error.toString(),
            icon: FluentIcons.error,
          ),
          data: (summary) => ListView(
            children: [
              Wrap(
                spacing: AppSpacing.md,
                runSpacing: AppSpacing.md,
                children: [
                  SizedBox(
                    width: 260,
                    height: 146,
                    child: FinanceKpiCard(
                      title: l10n.todayIncome,
                      value: money(summary.todayIncome),
                      icon: FluentIcons.payment_card,
                      tone: AppStatusTone.success,
                    ),
                  ),
                  SizedBox(
                    width: 260,
                    height: 146,
                    child: FinanceKpiCard(
                      title: l10n.todayExpenses,
                      value: money(summary.todayExpenses),
                      icon: FluentIcons.money,
                      tone: AppStatusTone.warning,
                    ),
                  ),
                  SizedBox(
                    width: 260,
                    height: 146,
                    child: FinanceKpiCard(
                      title: l10n.netProfit,
                      value: money(summary.netProfit),
                      icon: FluentIcons.bank,
                      tone: summary.netProfit >= 0
                          ? AppStatusTone.success
                          : AppStatusTone.danger,
                    ),
                  ),
                  SizedBox(
                    width: 260,
                    height: 146,
                    child: FinanceKpiCard(
                      title: l10n.pendingDebts,
                      value: money(summary.pendingDebts),
                      icon: FluentIcons.warning,
                      tone: AppStatusTone.danger,
                    ),
                  ),
                  SizedBox(
                    width: 260,
                    height: 146,
                    child: FinanceKpiCard(
                      title: l10n.cashboxBalance,
                      value: money(summary.cashboxBalance),
                      icon: FluentIcons.bank,
                    ),
                  ),
                  SizedBox(
                    width: 260,
                    height: 146,
                    child: FinanceKpiCard(
                      title: l10n.bankBalance,
                      value: money(summary.bankBalance),
                      icon: FluentIcons.bank,
                    ),
                  ),
                  SizedBox(
                    width: 260,
                    height: 146,
                    child: FinanceKpiCard(
                      title: l10n.monthlyRevenue,
                      value: money(summary.monthlyRevenue),
                      icon: FluentIcons.report_document,
                    ),
                  ),
                  SizedBox(
                    width: 260,
                    height: 146,
                    child: FinanceKpiCard(
                      title: l10n.doctorCommissionsDue,
                      value: money(summary.doctorCommissionsDue),
                      icon: FluentIcons.medical_care,
                      tone: AppStatusTone.warning,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  if (auth.hasPermission(PermissionKeys.financeInvoicesCreate))
                    AppButton.primary(
                      label: l10n.createInvoice,
                      icon: FluentIcons.invoice,
                      onPressed: () =>
                          showCreateInvoiceDialog(context: context, ref: ref),
                    ),
                  if (auth.hasPermission(PermissionKeys.financePaymentsCreate))
                    AppButton.secondary(
                      label: l10n.receivePayment,
                      icon: FluentIcons.payment_card,
                      onPressed: () =>
                          showReceivePaymentDialog(context: context, ref: ref),
                    ),
                  if (auth.hasPermission(PermissionKeys.financeExpensesCreate))
                    AppButton.secondary(
                      label: l10n.addExpense,
                      icon: FluentIcons.money,
                      onPressed: () =>
                          showAddExpenseDialog(context: context, ref: ref),
                    ),
                  AppButton.secondary(
                    label: l10n.invoices,
                    icon: FluentIcons.invoice,
                    onPressed: () => context.go(RoutePaths.invoices),
                  ),
                  AppButton.secondary(
                    label: l10n.payments,
                    icon: FluentIcons.payment_card,
                    onPressed: () => context.go(RoutePaths.payments),
                  ),
                  AppButton.secondary(
                    label: l10n.financialReports,
                    icon: FluentIcons.report_document,
                    onPressed: () => context.go(RoutePaths.financialReports),
                  ),
                  AppButton.secondary(
                    label: l10n.expenses,
                    icon: FluentIcons.money,
                    onPressed: () => context.go(RoutePaths.expenses),
                  ),
                  AppButton.secondary(
                    label: l10n.cashboxes,
                    icon: FluentIcons.money,
                    onPressed: () => context.go(RoutePaths.cashboxes),
                  ),
                  AppButton.secondary(
                    label: l10n.bankAccounts,
                    icon: FluentIcons.bank,
                    onPressed: () => context.go(RoutePaths.bankAccounts),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              FinanceSectionCard(
                title: l10n.financialCharts,
                child: Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    AppStatusChip(label: l10n.revenueVsExpenses),
                    AppStatusChip(label: l10n.paymentMethods),
                    AppStatusChip(label: l10n.topServices),
                    AppStatusChip(label: l10n.doctorRevenue),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
