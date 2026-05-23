import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/permissions/permission_keys.dart';
import '../../../../core/routing/route_names.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_empty_state.dart';
import '../../../../shared/widgets/app_table.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../inventory/presentation/widgets/inventory_widgets.dart';
import '../../data/models/hr_models.dart';
import '../providers/hr_providers.dart';
import '../widgets/hr_dialogs.dart';

class EmployeesListPage extends ConsumerWidget {
  const EmployeesListPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final auth = ref.watch(authControllerProvider);
    final employees = ref.watch(employeesProvider);

    return ScaffoldPage(
      header: PageHeader(
        title: Row(
          children: [
            Expanded(child: Text(l10n.employees)),
            AppButton.secondary(
              label: l10n.attendance,
              icon: FluentIcons.accept,
              compact: true,
              onPressed: () => context.go(RoutePaths.attendance),
            ),
            if (auth.hasPermission(PermissionKeys.employeeLeavesView)) ...[
              const SizedBox(width: AppSpacing.sm),
              AppButton.secondary(
                label: l10n.leaveRequests,
                icon: FluentIcons.calendar,
                compact: true,
                onPressed: () => context.go(RoutePaths.employeeLeaves),
              ),
            ],
            if (auth.hasPermission(PermissionKeys.payrollView)) ...[
              const SizedBox(width: AppSpacing.sm),
              AppButton.secondary(
                label: l10n.payroll,
                icon: FluentIcons.money,
                compact: true,
                onPressed: () => context.go(RoutePaths.payroll),
              ),
            ],
            if (auth.hasPermission(PermissionKeys.employeesCreate)) ...[
              const SizedBox(width: AppSpacing.sm),
              AppButton.primary(
                label: l10n.addEmployee,
                icon: FluentIcons.add,
                compact: true,
                onPressed: () => showEmployeeDialog(context, ref),
              ),
            ],
          ],
        ),
      ),
      content: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: employees.when(
          loading: () => AppTable<EmployeeModel>(
            loading: true,
            rows: const [],
            columns: _columns(context),
          ),
          error: (error, _) => AppEmptyState(
            title: l10n.operationFailed,
            message: error.toString(),
            icon: FluentIcons.error,
          ),
          data: (rows) => AppTable<EmployeeModel>(
            rows: rows,
            columns: _columns(context),
            onRowPressed: (employee) =>
                context.go(RoutePaths.employeeDetails(employee.uuid)),
            emptyState: AppEmptyState(
              title: l10n.noEmployeesTitle,
              message: l10n.noEmployeesMessage,
              icon: FluentIcons.employee_self_service,
            ),
          ),
        ),
      ),
    );
  }

  List<AppTableColumn<EmployeeModel>> _columns(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return [
      AppTableColumn(
        label: l10n.name,
        flex: 2,
        cellBuilder: (_, row) => Text(row.name),
      ),
      AppTableColumn(
        label: l10n.jobTitle,
        cellBuilder: (_, row) => Text(row.jobTitle ?? '-'),
      ),
      AppTableColumn(
        label: l10n.phone,
        cellBuilder: (_, row) => Text(row.phone ?? '-'),
      ),
      AppTableColumn(
        label: l10n.salary,
        cellBuilder: (_, row) => Text(inventoryMoney(row.salary)),
      ),
      AppTableColumn(
        label: l10n.status,
        cellBuilder: (_, row) => Text(row.status),
      ),
    ];
  }
}
