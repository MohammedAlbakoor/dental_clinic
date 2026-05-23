import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/permissions/permission_keys.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/app_empty_state.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../patients/data/models/patient_model.dart';
import '../../../patients/presentation/widgets/patient_lookup_panel.dart';
import '../widgets/dental_chart_tab.dart';

class DentalChartPage extends ConsumerStatefulWidget {
  const DentalChartPage({super.key});

  @override
  ConsumerState<DentalChartPage> createState() => _DentalChartPageState();
}

class _DentalChartPageState extends ConsumerState<DentalChartPage> {
  PatientModel? _selectedPatient;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final auth = ref.watch(authControllerProvider);

    if (!auth.hasPermission(PermissionKeys.patientsView) ||
        !auth.hasPermission(PermissionKeys.dentalChartView)) {
      return ScaffoldPage(
        content: AppEmptyState(
          title: l10n.accessDeniedTitle,
          message: l10n.accessDeniedMessage,
          icon: FluentIcons.blocked,
        ),
      );
    }

    return ScaffoldPage(
      header: PageHeader(title: Text(l10n.dentalChart)),
      content: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          0,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final picker = PatientLookupPanel(
              title: l10n.patients,
              selectedPatient: _selectedPatient,
              onSelected: (patient) {
                setState(() => _selectedPatient = patient);
              },
            );
            final chart = _DentalChartWorkspace(patient: _selectedPatient);

            if (constraints.maxWidth < 900) {
              return Column(
                children: [
                  SizedBox(height: 280, child: picker),
                  const SizedBox(height: AppSpacing.md),
                  Expanded(child: chart),
                ],
              );
            }

            return Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(width: 340, child: picker),
                const SizedBox(width: AppSpacing.md),
                Expanded(child: chart),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _DentalChartWorkspace extends StatelessWidget {
  const _DentalChartWorkspace({required this.patient});

  final PatientModel? patient;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final selected = patient;

    if (selected == null) {
      return AppEmptyState(
        title: l10n.dentalChart,
        message: l10n.selectPatientDentalChart,
        icon: FluentIcons.medical_care,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              CircleAvatar(
                child: Text(
                  selected.fullName.isEmpty ? '?' : selected.fullName[0],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      selected.fullName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: FluentTheme.of(context).typography.bodyStrong,
                    ),
                    Text(
                      '${l10n.fileNumber}: ${selected.fileNumber}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Expanded(child: DentalChartTab(patientUuid: selected.uuid)),
      ],
    );
  }
}
