import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/permissions/permission_keys.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_empty_state.dart';
import '../../../../shared/widgets/app_table.dart';
import '../../../../shared/widgets/permission_gate.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../data/models/treatment_plan_model.dart';
import '../providers/treatment_plans_providers.dart';
import 'treatment_plan_form_dialog.dart';
import 'treatment_plan_widgets.dart';

class PatientTreatmentPlansTab extends ConsumerWidget {
  const PatientTreatmentPlansTab({required this.patientUuid, super.key});

  final String patientUuid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider);
    final plans = ref.watch(patientTreatmentPlansProvider(patientUuid));
    final l10n = AppLocalizations.of(context);

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: Text(l10n.treatmentPlans)),
              AppButton.secondary(
                label: l10n.refresh,
                icon: FluentIcons.refresh,
                compact: true,
                onPressed: () =>
                    ref.invalidate(patientTreatmentPlansProvider(patientUuid)),
              ),
              PermissionGate(
                permission: PermissionKeys.treatmentPlansCreate,
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(
                    start: AppSpacing.sm,
                  ),
                  child: AppButton.primary(
                    label: l10n.createTreatmentPlan,
                    icon: FluentIcons.add,
                    compact: true,
                    onPressed: () => showTreatmentPlanFormDialog(
                      context: context,
                      ref: ref,
                      patientUuid: patientUuid,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Expanded(
            child: plans.when(
              loading: () => AppTable<TreatmentPlanModel>(
                loading: true,
                rows: const [],
                columns: _columns(l10n),
              ),
              error: (error, _) => AppEmptyState(
                title: l10n.unableToLoadTreatmentPlans,
                message: error.toString(),
                icon: FluentIcons.error,
              ),
              data: (rows) => AppTable<TreatmentPlanModel>(
                rows: rows,
                columns: _columns(l10n),
                emptyState: AppEmptyState(
                  title: l10n.noTreatmentPlans,
                  message: l10n.noPatientTreatmentPlansMessage,
                  icon: FluentIcons.test_plan,
                  actionLabel:
                      auth.hasPermission(PermissionKeys.treatmentPlansCreate)
                      ? l10n.createTreatmentPlan
                      : null,
                  onActionPressed:
                      auth.hasPermission(PermissionKeys.treatmentPlansCreate)
                      ? () => showTreatmentPlanFormDialog(
                          context: context,
                          ref: ref,
                          patientUuid: patientUuid,
                        )
                      : null,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<AppTableColumn<TreatmentPlanModel>> _columns(AppLocalizations l10n) {
    return [
      AppTableColumn(
        label: l10n.treatmentPlans,
        flex: 2,
        cellBuilder: (_, plan) => Text(plan.planNumber ?? plan.title),
      ),
      AppTableColumn(
        label: l10n.status,
        cellBuilder: (_, plan) => TreatmentPlanStatusBadge(status: plan.status),
      ),
      AppTableColumn(
        label: l10n.approval,
        cellBuilder: (_, plan) =>
            TreatmentApprovalBadge(status: plan.approvalStatus),
      ),
      AppTableColumn(
        label: l10n.progress,
        flex: 2,
        cellBuilder: (_, plan) =>
            TreatmentProgressBar(progress: plan.progressPercent),
      ),
      AppTableColumn(
        label: l10n.estimate,
        cellBuilder: (_, plan) => Text(money(plan.estimatedTotal)),
      ),
    ];
  }
}
