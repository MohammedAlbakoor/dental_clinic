import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/permissions/permission_keys.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/models/export_file_model.dart';
import '../../../../shared/services/pdf_print_service.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/app_empty_state.dart';
import '../../../../shared/widgets/app_table.dart';
import '../../../../shared/widgets/app_toast.dart';
import '../../../../shared/widgets/permission_gate.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../data/models/treatment_plan_model.dart';
import '../providers/treatment_plans_providers.dart';
import '../widgets/treatment_plan_form_dialog.dart';
import '../widgets/treatment_plan_widgets.dart';

class TreatmentPlansPage extends ConsumerStatefulWidget {
  const TreatmentPlansPage({super.key});

  @override
  ConsumerState<TreatmentPlansPage> createState() => _TreatmentPlansPageState();
}

class _TreatmentPlansPageState extends ConsumerState<TreatmentPlansPage> {
  String? _selectedUuid;

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authControllerProvider);
    final l10n = AppLocalizations.of(context);
    final plans = ref.watch(treatmentPlansProvider);

    if (!auth.hasPermission(PermissionKeys.treatmentPlansView)) {
      return ScaffoldPage(
        content: AppEmptyState(
          title: l10n.accessDeniedTitle,
          message: l10n.accessDeniedMessage,
          icon: FluentIcons.lock,
        ),
      );
    }

    return ScaffoldPage(
      header: PageHeader(
        title: Row(
          children: [
            Expanded(child: Text(l10n.treatmentPlans)),
            AppButton.secondary(
              label: l10n.refresh,
              icon: FluentIcons.refresh,
              compact: true,
              onPressed: () => ref.invalidate(treatmentPlansProvider),
            ),
            PermissionGate(
              permission: PermissionKeys.treatmentPlansCreate,
              child: Padding(
                padding: const EdgeInsets.only(left: AppSpacing.sm),
                child: AppButton.primary(
                  label: l10n.createTreatmentPlan,
                  icon: FluentIcons.add,
                  compact: true,
                  onPressed: () =>
                      showTreatmentPlanFormDialog(context: context, ref: ref),
                ),
              ),
            ),
          ],
        ),
      ),
      content: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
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
          data: (rows) {
            final selected = _selected(rows);
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 3,
                  child: AppTable<TreatmentPlanModel>(
                    rows: rows,
                    columns: _columns(l10n),
                    onRowPressed: (plan) =>
                        setState(() => _selectedUuid = plan.uuid),
                    emptyState: AppEmptyState(
                      title: l10n.noTreatmentPlans,
                      message: l10n.noTreatmentPlansMessage,
                      icon: FluentIcons.test_plan,
                      actionLabel:
                          auth.hasPermission(
                            PermissionKeys.treatmentPlansCreate,
                          )
                          ? l10n.createTreatmentPlan
                          : null,
                      onActionPressed:
                          auth.hasPermission(
                            PermissionKeys.treatmentPlansCreate,
                          )
                          ? () => showTreatmentPlanFormDialog(
                              context: context,
                              ref: ref,
                            )
                          : null,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.lg),
                SizedBox(
                  width: 430,
                  child: selected == null
                      ? AppEmptyState(
                          title: l10n.selectTreatmentPlan,
                          message: l10n.selectTreatmentPlanMessage,
                          icon: FluentIcons.branch_compare,
                        )
                      : _TreatmentPlanDetails(plan: selected),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  TreatmentPlanModel? _selected(List<TreatmentPlanModel> plans) {
    if (plans.isEmpty) {
      return null;
    }
    final existing = plans.where((plan) => plan.uuid == _selectedUuid);
    if (existing.isNotEmpty) {
      return existing.first;
    }
    _selectedUuid = plans.first.uuid;
    return plans.first;
  }

  List<AppTableColumn<TreatmentPlanModel>> _columns(AppLocalizations l10n) {
    return [
      AppTableColumn(
        label: l10n.treatmentPlans,
        flex: 2,
        cellBuilder: (_, plan) => Text(plan.planNumber ?? plan.title),
      ),
      AppTableColumn(
        label: l10n.patient,
        flex: 2,
        cellBuilder: (_, plan) => Text(plan.patientName ?? plan.patientUuid),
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

class _TreatmentPlanDetails extends ConsumerWidget {
  const _TreatmentPlanDetails({required this.plan});

  final TreatmentPlanModel plan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider);
    final controller = ref.watch(treatmentPlanControllerProvider);
    final l10n = AppLocalizations.of(context);
    final hasInvoiceableItems = plan.hasInvoiceableCompletedVisitItems;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(plan.title, style: FluentTheme.of(context).typography.subtitle),
          const SizedBox(height: AppSpacing.xs),
          Text(plan.planNumber ?? plan.uuid),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              TreatmentPlanStatusBadge(status: plan.status),
              TreatmentApprovalBadge(status: plan.approvalStatus),
              if (plan.hasPendingSync)
                InfoBadge(source: Text(l10n.pendingSync)),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          TreatmentProgressBar(progress: plan.progressPercent),
          const SizedBox(height: AppSpacing.md),
          _MetricRow(label: l10n.estimate, value: money(plan.estimatedTotal)),
          _MetricRow(label: l10n.invoiced, value: money(plan.invoicedTotal)),
          _MetricRow(label: l10n.paid, value: money(plan.paidTotal)),
          if (!hasInvoiceableItems) ...[
            const SizedBox(height: AppSpacing.sm),
            InfoBar(
              title: Text(l10n.createInvoice),
              content: Text(
                l10n.treatmentPlanInvoiceRequiresCompletedVisitServices,
              ),
              severity: InfoBarSeverity.info,
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          Text(
            l10n.stages,
            style: FluentTheme.of(context).typography.bodyStrong,
          ),
          const SizedBox(height: AppSpacing.xs),
          for (final stage in plan.stages)
            Text(
              '${stage.sequence}. ${stage.name} - '
              '${treatmentPlanStatusLabel(context, stage.status)}',
            ),
          const SizedBox(height: AppSpacing.md),
          Text(
            l10n.items,
            style: FluentTheme.of(context).typography.bodyStrong,
          ),
          const SizedBox(height: AppSpacing.xs),
          Expanded(
            child: ListView.separated(
              itemCount: plan.items.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.xs),
              itemBuilder: (context, index) {
                final item = plan.items[index];
                return ListTile(
                  title: Text(item.description),
                  subtitle: Text(
                    [
                      if (item.toothNumber != null)
                        '${l10n.tooth} ${item.toothNumber}',
                      treatmentPlanStatusLabel(context, item.status),
                      money(item.estimatedTotal),
                      if (item.invoiceCount > 0)
                        '${l10n.invoiceItems}: ${item.invoiceCount}',
                      if (item.visitUuid != null)
                        '${l10n.visitUuid}: ${item.visitUuid}',
                    ].join(' | '),
                  ),
                  trailing:
                      item.isCompleted ||
                          !auth.hasPermission(
                            PermissionKeys.treatmentPlansUpdate,
                          )
                      ? null
                      : Button(
                          onPressed: controller.isSaving
                              ? null
                              : () => _completeItem(context, ref, item),
                          child: Text(l10n.complete),
                        ),
                );
              },
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              PermissionGate(
                permission: PermissionKeys.treatmentPlansUpdate,
                child: AppButton.secondary(
                  label: l10n.edit,
                  icon: FluentIcons.edit,
                  compact: true,
                  onPressed: controller.isSaving
                      ? null
                      : () => showTreatmentPlanFormDialog(
                          context: context,
                          ref: ref,
                          plan: plan,
                        ),
                ),
              ),
              PermissionGate(
                permission: PermissionKeys.treatmentPlansUpdate,
                child: AppButton.secondary(
                  label: l10n.submit,
                  icon: FluentIcons.send,
                  compact: true,
                  onPressed: controller.isSaving
                      ? null
                      : () => _run(context, ref, () async {
                          return ref
                              .read(treatmentPlanControllerProvider.notifier)
                              .submit(plan);
                        }),
                ),
              ),
              PermissionGate(
                permission: PermissionKeys.treatmentPlansApprove,
                child: AppButton.secondary(
                  label: l10n.approve,
                  icon: FluentIcons.accept,
                  compact: true,
                  onPressed: controller.isSaving
                      ? null
                      : () => _run(context, ref, () async {
                          return ref
                              .read(treatmentPlanControllerProvider.notifier)
                              .approve(plan);
                        }),
                ),
              ),
              PermissionGate(
                permission: PermissionKeys.treatmentPlansApprove,
                child: AppButton.outline(
                  label: l10n.reject,
                  icon: FluentIcons.cancel,
                  compact: true,
                  onPressed: controller.isSaving
                      ? null
                      : () => _run(context, ref, () async {
                          return ref
                              .read(treatmentPlanControllerProvider.notifier)
                              .reject(plan);
                        }),
                ),
              ),
              PermissionGate(
                permission: PermissionKeys.treatmentPlansUpdate,
                child: AppButton.primary(
                  label: l10n.patientApprove,
                  icon: FluentIcons.contact,
                  compact: true,
                  onPressed: controller.isSaving
                      ? null
                      : () => _run(context, ref, () async {
                          return ref
                              .read(treatmentPlanControllerProvider.notifier)
                              .patientAccept(plan);
                        }),
                ),
              ),
              PermissionGate(
                permission: PermissionKeys.financeInvoicesCreate,
                child: AppButton.secondary(
                  label: l10n.createInvoice,
                  icon: FluentIcons.invoice,
                  compact: true,
                  onPressed: controller.isSaving || !hasInvoiceableItems
                      ? null
                      : () => _run(context, ref, () async {
                          return ref
                              .read(treatmentPlanControllerProvider.notifier)
                              .createInvoice(plan);
                        }),
                ),
              ),
              AppButton.secondary(
                label: l10n.pdf,
                icon: FluentIcons.pdf,
                compact: true,
                onPressed: controller.isSaving
                    ? null
                    : () => _pdf(context, ref),
              ),
            ],
          ),
          if (controller.errorMessage != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(controller.errorMessage!, style: TextStyle(color: Colors.red)),
          ],
        ],
      ),
    );
  }

  Future<void> _completeItem(
    BuildContext context,
    WidgetRef ref,
    TreatmentPlanItemModel item,
  ) async {
    await _run(context, ref, () async {
      return ref
          .read(treatmentPlanControllerProvider.notifier)
          .completeItem(plan: plan, item: item, visitUuid: item.visitUuid);
    });
  }

  Future<void> _pdf(BuildContext context, WidgetRef ref) async {
    final pdf = await ref
        .read(treatmentPlanControllerProvider.notifier)
        .pdf(plan);
    if (pdf == null || !context.mounted) {
      return;
    }
    await PdfPrintService.printExport(
      ExportFileModel(
        filename: pdf.filename,
        mimeType: pdf.mimeType,
        contentBase64: pdf.contentBase64,
      ),
    );
    if (!context.mounted) return;
    await AppToast.show(
      context,
      title: AppLocalizations.of(context).treatmentPlanPdfOpened,
      message: pdf.filename,
      type: AppToastType.success,
    );
  }

  Future<void> _run(
    BuildContext context,
    WidgetRef ref,
    Future<TreatmentPlanModel?> Function() action,
  ) async {
    final result = await action();
    if (result != null && context.mounted) {
      await AppToast.show(
        context,
        title: AppLocalizations.of(context).treatmentPlanUpdated,
        type: AppToastType.success,
      );
    }
  }
}

class _MetricRow extends StatelessWidget {
  const _MetricRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          Text(value, style: FluentTheme.of(context).typography.bodyStrong),
        ],
      ),
    );
  }
}
