import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/routing/route_names.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/app_empty_state.dart';
import '../../../../shared/widgets/app_status_chip.dart';
import '../../../../shared/widgets/app_table.dart';
import '../../../../shared/utils/localized_code_labels.dart';
import '../../../inventory/presentation/widgets/inventory_widgets.dart';
import '../../data/models/hr_models.dart';
import '../providers/hr_providers.dart';

class AttendancePage extends ConsumerWidget {
  const AttendancePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final attendance = ref.watch(attendanceProvider);

    return ScaffoldPage(
      header: PageHeader(
        title: Row(
          children: [
            IconButton(
              icon: const Icon(FluentIcons.back),
              onPressed: () => context.go(RoutePaths.employees),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: Text(l10n.attendance)),
          ],
        ),
      ),
      content: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: attendance.when(
          loading: () => AppTable<AttendanceModel>(
            loading: true,
            rows: const [],
            columns: _columns(context),
          ),
          error: (error, _) => AppEmptyState(
            title: l10n.operationFailed,
            message: error.toString(),
            icon: FluentIcons.error,
          ),
          data: (rows) => AppTable<AttendanceModel>(
            rows: rows,
            columns: _columns(context),
            emptyState: AppEmptyState(
              title: l10n.noAttendanceTitle,
              message: l10n.noDataMessage,
              icon: FluentIcons.accept,
            ),
          ),
        ),
      ),
    );
  }

  List<AppTableColumn<AttendanceModel>> _columns(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return [
      AppTableColumn(
        label: l10n.name,
        flex: 2,
        cellBuilder: (_, row) => Text(row.employeeName ?? row.employeeUuid),
      ),
      AppTableColumn(
        label: l10n.attendanceDate,
        cellBuilder: (_, row) => Text(inventoryDate(row.attendanceDate)),
      ),
      AppTableColumn(
        label: l10n.checkIn,
        cellBuilder: (_, row) =>
            Text(row.checkIn == null ? '-' : inventoryDate(row.checkIn)),
      ),
      AppTableColumn(
        label: l10n.checkOut,
        cellBuilder: (_, row) =>
            Text(row.checkOut == null ? '-' : inventoryDate(row.checkOut)),
      ),
      AppTableColumn(
        label: l10n.status,
        cellBuilder: (_, row) => AppStatusChip(
          label: localizedCodeLabel(context, row.status),
          tone: _statusTone(row.status),
        ),
      ),
    ];
  }
}

AppStatusTone _statusTone(String status) {
  return switch (status) {
    'present' => AppStatusTone.success,
    'late' => AppStatusTone.warning,
    'absent' => AppStatusTone.danger,
    'leave' => AppStatusTone.info,
    _ => AppStatusTone.neutral,
  };
}
