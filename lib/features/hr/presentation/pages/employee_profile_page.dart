import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/routing/route_names.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/app_empty_state.dart';
import '../../../../shared/widgets/app_toast.dart';
import '../../../../shared/utils/localized_code_labels.dart';
import '../../../inventory/presentation/widgets/inventory_widgets.dart';
import '../providers/hr_providers.dart';

class EmployeeProfilePage extends ConsumerWidget {
  const EmployeeProfilePage({required this.uuid, super.key});

  final String uuid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final employee = ref.watch(employeeDetailsProvider(uuid));

    return ScaffoldPage(
      header: PageHeader(
        title: Row(
          children: [
            IconButton(
              icon: const Icon(FluentIcons.back),
              onPressed: () => context.go(RoutePaths.employees),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: Text(l10n.employeeProfile)),
          ],
        ),
      ),
      content: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: employee.when(
          loading: () => const Center(child: ProgressRing()),
          error: (error, _) => AppEmptyState(
            title: l10n.operationFailed,
            message: error.toString(),
            icon: FluentIcons.error,
          ),
          data: (employee) {
            if (employee == null) {
              return AppEmptyState(
                title: l10n.noDataTitle,
                message: l10n.noDataMessage,
                icon: FluentIcons.employee_self_service,
              );
            }
            return AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          employee.name,
                          style: FluentTheme.of(context).typography.subtitle,
                        ),
                      ),
                      AppButton.primary(
                        label: l10n.recordAttendance,
                        icon: FluentIcons.accept,
                        compact: true,
                        onPressed: () => _record(context, ref, employee.uuid),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Wrap(
                    spacing: AppSpacing.xl,
                    runSpacing: AppSpacing.md,
                    children: [
                      _Detail(
                        label: l10n.jobTitle,
                        value: employee.jobTitle ?? '-',
                      ),
                      _Detail(label: l10n.phone, value: employee.phone ?? '-'),
                      _Detail(label: l10n.email, value: employee.email ?? '-'),
                      _Detail(
                        label: l10n.salary,
                        value: inventoryMoney(employee.salary),
                      ),
                      _Detail(
                        label: l10n.hireDate,
                        value: inventoryDate(employee.hireDate),
                      ),
                      _Detail(
                        label: l10n.status,
                        value: localizedCodeLabel(context, employee.status),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Future<void> _record(
    BuildContext context,
    WidgetRef ref,
    String employeeUuid,
  ) async {
    final l10n = AppLocalizations.of(context);
    final saved = await ref
        .read(hrActionControllerProvider.notifier)
        .createAttendance(employeeUuid);
    if (!context.mounted) return;
    await AppToast.show(
      context,
      title: saved == null ? l10n.operationFailed : l10n.attendanceSaved,
      message: saved == null
          ? ref.read(hrActionControllerProvider).errorMessage
          : null,
      type: saved == null ? AppToastType.error : AppToastType.success,
    );
  }
}

class _Detail extends StatelessWidget {
  const _Detail({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 210,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: FluentTheme.of(context).typography.caption),
          const SizedBox(height: AppSpacing.xxs),
          Text(value),
        ],
      ),
    );
  }
}
