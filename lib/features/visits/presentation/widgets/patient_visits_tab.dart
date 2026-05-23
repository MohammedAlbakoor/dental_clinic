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
import '../../../../shared/utils/display_name.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../data/models/visit_model.dart';
import '../providers/visits_providers.dart';
import 'visit_form_dialog.dart';
import 'visit_status_badge.dart';

class PatientVisitsTab extends ConsumerWidget {
  const PatientVisitsTab({required this.patientUuid, super.key});

  final String patientUuid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final auth = ref.watch(authControllerProvider);
    final visits = ref.watch(patientVisitsProvider(patientUuid));

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: Text(l10n.relatedVisits)),
              AppButton.secondary(
                label: l10n.refresh,
                icon: FluentIcons.refresh,
                compact: true,
                onPressed: () =>
                    ref.invalidate(patientVisitsProvider(patientUuid)),
              ),
              if (auth.hasPermission(PermissionKeys.visitsCreate)) ...[
                const SizedBox(width: AppSpacing.sm),
                AppButton.primary(
                  label: l10n.addVisit,
                  icon: FluentIcons.add,
                  compact: true,
                  onPressed: () => _create(context, ref),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Expanded(
            child: visits.when(
              loading: () => AppTable<VisitModel>(
                loading: true,
                rows: const [],
                columns: _columns(context),
              ),
              error: (error, _) => AppEmptyState(
                title: l10n.operationFailed,
                message: error.toString(),
                icon: FluentIcons.error,
              ),
              data: (rows) => AppTable<VisitModel>(
                rows: rows,
                columns: _columns(context),
                onRowPressed: (visit) =>
                    context.push(RoutePaths.visitDetails(visit.uuid)),
                emptyState: AppEmptyState(
                  title: l10n.noVisitsTitle,
                  message: l10n.noVisitsMessage,
                  icon: FluentIcons.clipboard_list,
                  actionLabel: auth.hasPermission(PermissionKeys.visitsCreate)
                      ? l10n.addVisit
                      : null,
                  onActionPressed:
                      auth.hasPermission(PermissionKeys.visitsCreate)
                      ? () => _create(context, ref)
                      : null,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<AppTableColumn<VisitModel>> _columns(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return [
      AppTableColumn(
        label: l10n.visitDate,
        flex: 2,
        cellBuilder: (_, visit) => Text(_dateTime(visit.visitDate)),
      ),
      AppTableColumn(
        label: l10n.status,
        cellBuilder: (_, visit) => VisitStatusBadge(status: visit.status),
      ),
      AppTableColumn(
        label: l10n.doctor,
        cellBuilder: (_, visit) => Text(
          displayNamedReference(l10n.doctor, visit.doctorId, visit.doctorName),
        ),
      ),
      AppTableColumn(
        label: l10n.teethInvolved,
        flex: 2,
        cellBuilder: (_, visit) => Text(
          visit.teeth.isEmpty
              ? '-'
              : visit.teeth.map((tooth) => tooth.toothNumber).join(', '),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      AppTableColumn(
        label: l10n.treatmentDone,
        flex: 2,
        cellBuilder: (_, visit) => Text(
          visit.treatmentDone ?? '-',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    ];
  }

  Future<void> _create(BuildContext context, WidgetRef ref) async {
    await showVisitFormDialog(
      context: context,
      ref: ref,
      initialVisit: VisitModel(
        uuid: '',
        patientUuid: patientUuid,
        doctorId: 0,
        visitDate: DateTime.now(),
        status: 'draft',
      ),
    );
  }
}

String _dateTime(DateTime date) {
  final local = date.toLocal();
  return '${local.year}-${local.month.toString().padLeft(2, '0')}-${local.day.toString().padLeft(2, '0')} '
      '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
}
