import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/permissions/permission_keys.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/app_empty_state.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../data/models/patient_list_query.dart';
import '../../data/models/patient_model.dart';
import '../providers/patients_providers.dart';
import 'patient_status_badge.dart';

final _patientLookupProvider = FutureProvider.autoDispose
    .family<List<PatientModel>, String>((ref, search) async {
      final auth = ref.watch(authControllerProvider);
      if (!auth.hasPermission(PermissionKeys.patientsView)) {
        return const [];
      }

      return ref
          .watch(patientsRepositoryProvider)
          .list(PatientListQuery(search: search, sort: 'name'));
    });

class PatientLookupPanel extends ConsumerStatefulWidget {
  const PatientLookupPanel({
    required this.selectedPatient,
    required this.onSelected,
    this.title,
    super.key,
  });

  final PatientModel? selectedPatient;
  final ValueChanged<PatientModel> onSelected;
  final String? title;

  @override
  ConsumerState<PatientLookupPanel> createState() => _PatientLookupPanelState();
}

class _PatientLookupPanelState extends ConsumerState<PatientLookupPanel> {
  final _searchController = TextEditingController();
  String _search = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final patients = ref.watch(_patientLookupProvider(_search));

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.title ?? l10n.patient,
            style: FluentTheme.of(context).typography.subtitle,
          ),
          const SizedBox(height: AppSpacing.sm),
          TextBox(
            controller: _searchController,
            placeholder: l10n.searchPatientsHint,
            prefix: const Padding(
              padding: EdgeInsetsDirectional.only(start: AppSpacing.sm),
              child: Icon(FluentIcons.search, size: 14),
            ),
            suffix: _search.isEmpty
                ? null
                : IconButton(
                    icon: const Icon(FluentIcons.clear, size: 12),
                    onPressed: () {
                      _searchController.clear();
                      setState(() => _search = '');
                    },
                  ),
            onChanged: (value) => setState(() => _search = value),
          ),
          const SizedBox(height: AppSpacing.md),
          Expanded(
            child: patients.when(
              loading: () => const Center(child: ProgressRing()),
              error: (error, _) => AppEmptyState(
                title: l10n.operationFailed,
                message: error.toString(),
                icon: FluentIcons.error,
              ),
              data: (items) {
                if (items.isEmpty) {
                  return AppEmptyState(
                    title: l10n.noPatientsTitle,
                    message: l10n.noPatientsMessage,
                    icon: FluentIcons.people,
                  );
                }

                return ListView.separated(
                  itemCount: items.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: AppSpacing.xs),
                  itemBuilder: (context, index) {
                    final patient = items[index];
                    return _PatientLookupTile(
                      patient: patient,
                      selected: widget.selectedPatient?.uuid == patient.uuid,
                      onPressed: () => widget.onSelected(patient),
                    );
                  },
                );
              },
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          AppButton.secondary(
            label: l10n.refresh,
            icon: FluentIcons.refresh,
            compact: true,
            onPressed: () => ref.invalidate(_patientLookupProvider(_search)),
          ),
        ],
      ),
    );
  }
}

class _PatientLookupTile extends StatelessWidget {
  const _PatientLookupTile({
    required this.patient,
    required this.selected,
    required this.onPressed,
  });

  final PatientModel patient;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = FluentTheme.of(context);

    return GestureDetector(
      onTap: onPressed,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.sm),
        decoration: BoxDecoration(
          color: selected
              ? theme.accentColor.lightest.withValues(alpha: 0.45)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: selected
                ? theme.accentColor
                : theme.resources.cardStrokeColorDefault,
          ),
        ),
        child: Row(
          children: [
            CircleAvatar(
              child: Text(patient.fullName.isEmpty ? '?' : patient.fullName[0]),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    patient.fullName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.typography.bodyStrong,
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    '${patient.fileNumber} • ${patient.phone}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.typography.caption,
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            PatientStatusBadge(status: patient.status),
          ],
        ),
      ),
    );
  }
}
