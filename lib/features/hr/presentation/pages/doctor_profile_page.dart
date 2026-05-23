import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/permissions/permission_keys.dart';
import '../../../../core/routing/route_names.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/app_empty_state.dart';
import '../../../../shared/widgets/permission_gate.dart';
import '../../../../shared/utils/localized_code_labels.dart';
import '../../../inventory/presentation/widgets/inventory_widgets.dart';
import '../providers/hr_providers.dart';
import '../widgets/hr_dialogs.dart';

class DoctorProfilePage extends ConsumerWidget {
  const DoctorProfilePage({required this.uuid, super.key});

  final String uuid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final doctor = ref.watch(doctorDetailsProvider(uuid));

    return ScaffoldPage(
      header: PageHeader(
        title: Row(
          children: [
            IconButton(
              icon: const Icon(FluentIcons.back),
              onPressed: () => context.go(RoutePaths.doctors),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: Text(l10n.doctorProfile)),
            PermissionGate(
              permission: PermissionKeys.doctorsUpdate,
              child: AppButton.secondary(
                label: l10n.edit,
                icon: FluentIcons.edit,
                compact: true,
                onPressed: () async {
                  final current = doctor.asData?.value;
                  if (current != null) {
                    await showDoctorDialog(context, ref, doctor: current);
                  }
                },
              ),
            ),
          ],
        ),
      ),
      content: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: doctor.when(
          loading: () => const Center(child: ProgressRing()),
          error: (error, _) => AppEmptyState(
            title: l10n.operationFailed,
            message: error.toString(),
            icon: FluentIcons.error,
          ),
          data: (doctor) {
            if (doctor == null) {
              return AppEmptyState(
                title: l10n.noDataTitle,
                message: l10n.noDataMessage,
                icon: FluentIcons.medical_care,
              );
            }
            return AppCard(
              child: Wrap(
                spacing: AppSpacing.xl,
                runSpacing: AppSpacing.md,
                children: [
                  _Detail(label: l10n.name, value: doctor.name),
                  _Detail(
                    label: l10n.specialty,
                    value: doctor.specialty ?? '-',
                  ),
                  _Detail(label: l10n.phone, value: doctor.phone ?? '-'),
                  _Detail(label: l10n.email, value: doctor.email ?? '-'),
                  _Detail(
                    label: l10n.commissionType,
                    value: doctor.commissionType,
                  ),
                  _Detail(
                    label: l10n.commissionValue,
                    value: inventoryNumber(doctor.commissionValue),
                  ),
                  _Detail(
                    label: l10n.status,
                    value: localizedCodeLabel(context, doctor.status),
                  ),
                ],
              ),
            );
          },
        ),
      ),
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
