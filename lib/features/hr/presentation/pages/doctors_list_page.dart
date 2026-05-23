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
import '../../data/models/hr_models.dart';
import '../providers/hr_providers.dart';
import '../widgets/hr_dialogs.dart';

class DoctorsListPage extends ConsumerWidget {
  const DoctorsListPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final auth = ref.watch(authControllerProvider);
    final doctors = ref.watch(doctorsProvider);
    return ScaffoldPage(
      header: PageHeader(
        title: Row(
          children: [
            Expanded(child: Text(l10n.doctors)),
            if (auth.hasPermission(PermissionKeys.commissionsView)) ...[
              AppButton.secondary(
                label: l10n.commissions,
                icon: FluentIcons.payment_card,
                compact: true,
                onPressed: () => context.go(RoutePaths.commissions),
              ),
              const SizedBox(width: AppSpacing.sm),
            ],
            if (auth.hasPermission(PermissionKeys.doctorsCreate))
              AppButton.primary(
                label: l10n.addDoctor,
                icon: FluentIcons.add,
                compact: true,
                onPressed: () => showDoctorDialog(context, ref),
              ),
          ],
        ),
      ),
      content: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: doctors.when(
          loading: () => AppTable<DoctorModel>(
            loading: true,
            rows: const [],
            columns: _columns(context),
          ),
          error: (error, _) => AppEmptyState(
            title: l10n.operationFailed,
            message: error.toString(),
            icon: FluentIcons.error,
          ),
          data: (rows) => AppTable<DoctorModel>(
            rows: rows,
            columns: _columns(context),
            onRowPressed: (doctor) =>
                context.go(RoutePaths.doctorDetails(doctor.uuid)),
            emptyState: AppEmptyState(
              title: l10n.noDoctorsTitle,
              message: l10n.noDoctorsMessage,
              icon: FluentIcons.medical_care,
            ),
          ),
        ),
      ),
    );
  }

  List<AppTableColumn<DoctorModel>> _columns(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return [
      AppTableColumn(
        label: l10n.name,
        flex: 2,
        cellBuilder: (_, row) => Text(row.name),
      ),
      AppTableColumn(
        label: l10n.specialty,
        cellBuilder: (_, row) => Text(row.specialty ?? '-'),
      ),
      AppTableColumn(
        label: l10n.phone,
        cellBuilder: (_, row) => Text(row.phone ?? '-'),
      ),
      AppTableColumn(
        label: l10n.commissionType,
        cellBuilder: (_, row) => Text(row.commissionType),
      ),
      AppTableColumn(
        label: l10n.commissionValue,
        cellBuilder: (_, row) => Text(row.commissionValue.toStringAsFixed(2)),
      ),
      AppTableColumn(
        label: l10n.status,
        cellBuilder: (_, row) => Text(row.status),
      ),
    ];
  }
}
