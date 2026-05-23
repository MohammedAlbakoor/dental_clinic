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
import '../widgets/employee_leave_dialog.dart';

class EmployeeLeavesPage extends ConsumerWidget {
  const EmployeeLeavesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final auth = ref.watch(authControllerProvider);
    final leaves = ref.watch(employeeLeavesProvider);

    return ScaffoldPage(
      header: PageHeader(
        title: Row(
          children: [
            IconButton(
              icon: const Icon(FluentIcons.back),
              onPressed: () => context.go(RoutePaths.employees),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: Text(l10n.leaveRequests)),
            if (auth.hasPermission(PermissionKeys.employeeLeavesManage))
              AppButton.primary(
                label: l10n.requestLeave,
                icon: FluentIcons.add,
                compact: true,
                onPressed: () => showEmployeeLeaveDialog(context, ref),
              ),
          ],
        ),
      ),
      content: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: leaves.when(
          loading: () => AppTable<EmployeeLeaveModel>(
            loading: true,
            rows: const [],
            columns: _columns(context, ref, auth),
          ),
          error: (error, _) => AppEmptyState(
            title: l10n.operationFailed,
            message: error.toString(),
            icon: FluentIcons.error,
          ),
          data: (rows) => AppTable<EmployeeLeaveModel>(
            rows: rows,
            columns: _columns(context, ref, auth),
            emptyState: AppEmptyState(
              title: l10n.noLeaveRequestsTitle,
              message: l10n.noLeaveRequestsMessage,
              icon: FluentIcons.calendar,
            ),
          ),
        ),
      ),
    );
  }

  List<AppTableColumn<EmployeeLeaveModel>> _columns(
    BuildContext context,
    WidgetRef ref,
    AuthState auth,
  ) {
    final l10n = AppLocalizations.of(context);
    return [
      AppTableColumn(
        label: l10n.employee,
        flex: 2,
        cellBuilder: (_, row) => Text(row.employeeName ?? row.employeeUuid),
      ),
      AppTableColumn(
        label: l10n.startDate,
        cellBuilder: (_, row) => Text(inventoryDate(row.startDate)),
      ),
      AppTableColumn(
        label: l10n.endDate,
        cellBuilder: (_, row) => Text(inventoryDate(row.endDate)),
      ),
      AppTableColumn(
        label: l10n.leaveType,
        cellBuilder: (_, row) => Text(_typeLabel(l10n, row.type)),
      ),
      AppTableColumn(
        label: l10n.status,
        cellBuilder: (_, row) => AppStatusChip(
          label: localizedCodeLabel(context, row.status),
          tone: _statusTone(row.status),
        ),
      ),
      AppTableColumn(
        label: l10n.actions,
        flex: 2,
        cellBuilder: (_, row) {
          if (!auth.hasPermission(PermissionKeys.employeeLeavesManage) ||
              row.status != 'pending') {
            return const Text('-');
          }
          return Wrap(
            spacing: AppSpacing.xs,
            children: [
              AppButton.secondary(
                label: l10n.approve,
                icon: FluentIcons.accept,
                compact: true,
                onPressed: () => _updateStatus(context, ref, row, true),
              ),
              AppButton.danger(
                label: l10n.reject,
                icon: FluentIcons.cancel,
                compact: true,
                onPressed: () => _updateStatus(context, ref, row, false),
              ),
            ],
          );
        },
      ),
    ];
  }

  Future<void> _updateStatus(
    BuildContext context,
    WidgetRef ref,
    EmployeeLeaveModel row,
    bool approve,
  ) async {
    final l10n = AppLocalizations.of(context);
    final saved = approve
        ? await ref
              .read(hrActionControllerProvider.notifier)
              .approveEmployeeLeave(row.uuid)
        : await ref
              .read(hrActionControllerProvider.notifier)
              .rejectEmployeeLeave(row.uuid);
    if (!context.mounted) return;
    await AppToast.show(
      context,
      title: saved == null ? l10n.operationFailed : l10n.leaveRequestSaved,
      message: saved == null
          ? ref.read(hrActionControllerProvider).errorMessage
          : null,
      type: saved == null ? AppToastType.error : AppToastType.success,
    );
  }
}

String _typeLabel(AppLocalizations l10n, String type) {
  return switch (type) {
    'annual' => l10n.annualLeave,
    'sick' => l10n.sickLeave,
    'unpaid' => l10n.unpaidLeave,
    'emergency' => l10n.emergencyLeave,
    'other' => l10n.otherLeave,
    _ => type,
  };
}

AppStatusTone _statusTone(String status) {
  return switch (status) {
    'approved' => AppStatusTone.success,
    'rejected' => AppStatusTone.danger,
    'pending' => AppStatusTone.warning,
    _ => AppStatusTone.neutral,
  };
}
