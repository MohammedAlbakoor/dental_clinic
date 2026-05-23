import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_empty_state.dart';
import '../../../../shared/widgets/app_status_chip.dart';
import '../../../../shared/widgets/app_table.dart';
import '../../../../shared/widgets/app_toast.dart';
import '../../../../shared/utils/display_name.dart';
import '../../../reports/presentation/providers/reports_providers.dart';
import '../../../reports/presentation/permissions/report_export_permissions.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../data/models/financial_summary_model.dart';
import '../providers/accounting_providers.dart';
import '../widgets/finance_widgets.dart';

class FinancialReportsPage extends ConsumerWidget {
  const FinancialReportsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final profitLoss = ref.watch(profitLossProvider);
    final balances = ref.watch(patientBalancesProvider);
    final commissions = ref.watch(doctorCommissionsProvider);
    final auth = ref.watch(authControllerProvider);
    final canExportFinancial = canExportReport(auth.hasPermission, 'financial');

    return ScaffoldPage(
      header: PageHeader(
        title: Row(
          children: [
            Expanded(child: Text(l10n.financialReports)),
            if (canExportFinancial) ...[
              AppButton.secondary(
                label: l10n.exportPdf,
                icon: FluentIcons.print,
                compact: true,
                onPressed: () => _export(context, ref, 'pdf'),
              ),
              const SizedBox(width: AppSpacing.sm),
              AppButton.secondary(
                label: l10n.exportExcel,
                icon: FluentIcons.report_document,
                compact: true,
                onPressed: () => _export(context, ref, 'xlsx'),
              ),
            ],
          ],
        ),
      ),
      content: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          profitLoss.when(
            loading: () => const Center(child: ProgressRing()),
            error: (error, _) => AppEmptyState(
              title: l10n.operationFailed,
              message: error.toString(),
              icon: FluentIcons.error,
            ),
            data: (report) => FinanceSectionCard(
              title: l10n.profitLoss,
              child: Wrap(
                spacing: AppSpacing.md,
                runSpacing: AppSpacing.md,
                children: [
                  FinanceKpiCard(
                    title: l10n.revenue,
                    value: money(report.revenue),
                    icon: FluentIcons.payment_card,
                    tone: AppStatusTone.success,
                  ),
                  FinanceKpiCard(
                    title: l10n.expenses,
                    value: money(report.expenses),
                    icon: FluentIcons.money,
                    tone: AppStatusTone.warning,
                  ),
                  FinanceKpiCard(
                    title: l10n.netProfit,
                    value: money(report.netProfit),
                    icon: FluentIcons.bank,
                    tone: report.netProfit >= 0
                        ? AppStatusTone.success
                        : AppStatusTone.danger,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          balances.when(
            loading: () => const Center(child: ProgressRing()),
            error: (error, _) => AppEmptyState(
              title: l10n.operationFailed,
              message: error.toString(),
              icon: FluentIcons.error,
            ),
            data: (rows) => FinanceSectionCard(
              title: l10n.patientBalances,
              child: AppTable<PatientBalanceModel>(
                rows: rows,
                columns: [
                  AppTableColumn(
                    label: l10n.patient,
                    flex: 2,
                    cellBuilder: (_, row) => Text(row.patientName),
                  ),
                  AppTableColumn(
                    label: l10n.patientUuid,
                    flex: 2,
                    cellBuilder: (_, row) => Text(row.patientUuid),
                  ),
                  AppTableColumn(
                    label: l10n.invoiceCount,
                    cellBuilder: (_, row) => Text(row.invoiceCount.toString()),
                  ),
                  AppTableColumn(
                    label: l10n.balance,
                    cellBuilder: (_, row) => Text(money(row.balance)),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          commissions.when(
            loading: () => const Center(child: ProgressRing()),
            error: (error, _) => AppEmptyState(
              title: l10n.operationFailed,
              message: error.toString(),
              icon: FluentIcons.error,
            ),
            data: (rows) => FinanceSectionCard(
              title: l10n.doctorCommissions,
              child: AppTable<DoctorCommissionModel>(
                rows: rows,
                columns: [
                  AppTableColumn(
                    label: l10n.doctor,
                    cellBuilder: (_, row) => Text(
                      displayNamedReference(
                        l10n.doctor,
                        row.doctorId,
                        row.doctorName,
                      ),
                    ),
                  ),
                  AppTableColumn(
                    label: l10n.revenue,
                    cellBuilder: (_, row) => Text(money(row.revenue)),
                  ),
                  AppTableColumn(
                    label: l10n.commissionRate,
                    cellBuilder: (_, row) => Text(
                      '${(row.commissionRate * 100).toStringAsFixed(0)}%',
                    ),
                  ),
                  AppTableColumn(
                    label: l10n.commissionDue,
                    cellBuilder: (_, row) => Text(money(row.commissionDue)),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _export(
    BuildContext context,
    WidgetRef ref,
    String format,
  ) async {
    final l10n = AppLocalizations.of(context);
    final queued = await ref
        .read(reportsActionControllerProvider.notifier)
        .export('financial', format);
    if (!context.mounted) return;
    await AppToast.show(
      context,
      title: queued == null ? l10n.operationFailed : l10n.reportExportQueued,
      message: queued == null
          ? ref.read(reportsActionControllerProvider).errorMessage
          : '${queued.report}.${queued.format}',
      type: queued == null ? AppToastType.error : AppToastType.success,
    );
  }
}
