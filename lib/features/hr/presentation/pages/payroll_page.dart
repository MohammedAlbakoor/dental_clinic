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
import '../../../../shared/widgets/app_table.dart';
import '../../../../shared/widgets/app_toast.dart';
import '../../../../shared/utils/localized_code_labels.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../inventory/presentation/widgets/inventory_widgets.dart';
import '../../data/models/hr_models.dart';
import '../providers/hr_providers.dart';

class PayrollPage extends ConsumerWidget {
  const PayrollPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final auth = ref.watch(authControllerProvider);
    final payrolls = ref.watch(payrollsProvider);

    return ScaffoldPage(
      header: PageHeader(
        title: Row(
          children: [
            IconButton(
              icon: const Icon(FluentIcons.back),
              onPressed: () => context.go(RoutePaths.employees),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: Text(l10n.payroll)),
            if (auth.hasPermission(PermissionKeys.payrollManage))
              AppButton.primary(
                label: l10n.createPayroll,
                icon: FluentIcons.add,
                compact: true,
                onPressed: () => _create(context, ref),
              ),
          ],
        ),
      ),
      content: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: payrolls.when(
          loading: () => AppTable<PayrollModel>(
            loading: true,
            rows: const [],
            columns: _columns(context),
          ),
          error: (error, _) => AppEmptyState(
            title: l10n.operationFailed,
            message: error.toString(),
            icon: FluentIcons.error,
          ),
          data: (rows) => AppTable<PayrollModel>(
            rows: rows,
            columns: _columns(context),
            emptyState: AppEmptyState(
              title: l10n.noPayrollTitle,
              message: l10n.noDataMessage,
              icon: FluentIcons.money,
            ),
          ),
        ),
      ),
    );
  }

  List<AppTableColumn<PayrollModel>> _columns(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return [
      AppTableColumn(
        label: l10n.date,
        cellBuilder: (_, row) =>
            Text('${row.year}-${row.month.toString().padLeft(2, '0')}'),
      ),
      AppTableColumn(
        label: l10n.grossTotal,
        cellBuilder: (_, row) => Text(inventoryMoney(row.grossTotal)),
      ),
      AppTableColumn(
        label: l10n.deductions,
        cellBuilder: (_, row) => Text(inventoryMoney(row.deductionsTotal)),
      ),
      AppTableColumn(
        label: l10n.advances,
        cellBuilder: (_, row) => Text(inventoryMoney(row.advancesTotal)),
      ),
      AppTableColumn(
        label: l10n.netTotal,
        cellBuilder: (_, row) => Text(inventoryMoney(row.netTotal)),
      ),
      AppTableColumn(
        label: l10n.status,
        cellBuilder: (_, row) => AppStatusChip(
          label: localizedCodeLabel(context, row.status),
          tone: row.status == 'paid'
              ? AppStatusTone.success
              : AppStatusTone.info,
        ),
      ),
    ];
  }

  Future<void> _create(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final saved = await ref
        .read(hrActionControllerProvider.notifier)
        .createPayroll();
    if (!context.mounted) return;
    await AppToast.show(
      context,
      title: saved == null ? l10n.operationFailed : l10n.payrollSaved,
      message: saved == null
          ? ref.read(hrActionControllerProvider).errorMessage
          : null,
      type: saved == null ? AppToastType.error : AppToastType.success,
    );
  }
}
