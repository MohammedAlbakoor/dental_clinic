import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/permissions/permission_keys.dart';
import '../../../../core/routing/route_names.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/app_dialog.dart';
import '../../../../shared/widgets/app_empty_state.dart';
import '../../../../shared/widgets/app_form_fields.dart';
import '../../../../shared/widgets/app_status_chip.dart';
import '../../../../shared/widgets/app_toast.dart';
import '../../../../shared/utils/display_name.dart';
import '../../../../shared/utils/localized_code_labels.dart';
import '../../../../shared/providers/reference_selector_providers.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../accounting/data/models/invoice_item_model.dart';
import '../../../accounting/data/models/invoice_model.dart';
import '../../../accounting/data/models/payment_model.dart';
import '../../../accounting/presentation/providers/accounting_providers.dart';
import '../../../accounting/presentation/widgets/create_invoice_dialog.dart';
import '../../../accounting/presentation/widgets/finance_widgets.dart';
import '../../../accounting/presentation/widgets/receive_payment_dialog.dart';
import '../../../dental_chart/data/models/dental_chart_clinical_models.dart';
import '../../../dental_chart/presentation/providers/dental_chart_providers.dart';
import '../../../dental_chart/presentation/widgets/clinical_workflow_dialogs.dart';
import '../../../inventory/data/models/inventory_models.dart';
import '../../../inventory/presentation/widgets/inventory_widgets.dart';
import '../../../patients/presentation/widgets/patient_timeline_widget.dart';
import '../../data/models/visit_model.dart';
import '../../data/models/visit_stock_usage_model.dart';
import '../providers/visits_providers.dart';
import '../widgets/visit_form_dialog.dart';
import '../widgets/visit_status_badge.dart';
import '../widgets/visit_tooth_labels.dart';

class VisitDetailsPage extends ConsumerWidget {
  const VisitDetailsPage({required this.uuid, super.key});

  final String uuid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final auth = ref.watch(authControllerProvider);
    final visit = ref.watch(visitDetailsProvider(uuid));

    if (!auth.hasPermission(PermissionKeys.visitsView)) {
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
            IconButton(
              icon: const Icon(FluentIcons.back),
              onPressed: () {
                if (context.canPop()) {
                  context.pop();
                  return;
                }
                context.go(RoutePaths.visits);
              },
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: Text(l10n.visitDetails)),
            IconButton(
              icon: const Icon(FluentIcons.refresh),
              onPressed: () => ref.invalidate(visitDetailsProvider(uuid)),
            ),
          ],
        ),
      ),
      content: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: visit.when(
          loading: () => const Center(child: ProgressRing()),
          error: (error, _) => AppEmptyState(
            title: l10n.operationFailed,
            message: error.toString(),
            icon: FluentIcons.error,
            actionLabel: l10n.retry,
            onActionPressed: () => ref.invalidate(visitDetailsProvider(uuid)),
          ),
          data: (visit) {
            if (visit == null) {
              return AppEmptyState(
                title: l10n.noDataTitle,
                message: l10n.noDataMessage,
                icon: FluentIcons.clipboard_list,
              );
            }

            return _VisitDetailsContent(visit: visit);
          },
        ),
      ),
    );
  }
}

class _VisitDetailsContent extends ConsumerWidget {
  const _VisitDetailsContent({required this.visit});

  final VisitModel visit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final auth = ref.watch(authControllerProvider);

    return ListView(
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  VisitStatusBadge(status: visit.status),
                  if (visit.hasPendingSync) ...[
                    const SizedBox(width: AppSpacing.sm),
                    AppStatusChip(
                      label: visit.hasConflict
                          ? l10n.syncConflict
                          : l10n.pendingSync,
                      tone: visit.hasConflict
                          ? AppStatusTone.danger
                          : AppStatusTone.warning,
                    ),
                  ],
                  const Spacer(),
                  if (auth.hasPermission(PermissionKeys.visitsUpdate))
                    AppButton.secondary(
                      label: l10n.edit,
                      icon: FluentIcons.edit,
                      compact: true,
                      onPressed: () => _edit(context, ref),
                    ),
                  if (auth.hasPermission(PermissionKeys.visitsComplete) &&
                      visit.status != 'completed') ...[
                    const SizedBox(width: AppSpacing.sm),
                    AppButton.primary(
                      label: l10n.completeVisit,
                      icon: FluentIcons.accept,
                      compact: true,
                      onPressed: () => _complete(context, ref),
                    ),
                  ],
                  if (auth.hasPermission(
                    PermissionKeys.financeInvoicesCreate,
                  )) ...[
                    const SizedBox(width: AppSpacing.sm),
                    AppButton.secondary(
                      label: l10n.createInvoice,
                      icon: FluentIcons.invoice,
                      compact: true,
                      onPressed: () => _createInvoice(context, ref),
                    ),
                  ],
                  if (auth.hasPermission(PermissionKeys.visitsDelete)) ...[
                    const SizedBox(width: AppSpacing.sm),
                    AppButton.danger(
                      label: l10n.delete,
                      icon: FluentIcons.delete,
                      compact: true,
                      onPressed: () => _delete(context, ref),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Wrap(
                spacing: AppSpacing.xl,
                runSpacing: AppSpacing.sm,
                children: [
                  _DetailLine(
                    label: l10n.patient,
                    value: visit.patientName ?? visit.patientUuid,
                  ),
                  _DetailLine(
                    label: l10n.patientUuid,
                    value: visit.patientUuid,
                  ),
                  _DetailLine(
                    label: l10n.doctor,
                    value: displayNamedReference(
                      l10n.doctor,
                      visit.doctorId,
                      visit.doctorName,
                    ),
                  ),
                  _DetailLine(
                    label: l10n.visitDate,
                    value: _dateTime(visit.visitDate),
                  ),
                  _DetailLine(
                    label: l10n.appointmentUuid,
                    value: visit.appointmentUuid ?? '-',
                  ),
                  _DetailLine(
                    label: l10n.branch,
                    value: displayNamedReference(
                      l10n.branch,
                      visit.branchId,
                      visit.branchName,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Wrap(
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.md,
          children: [
            _TextSection(
              title: l10n.chiefComplaint,
              value: visit.chiefComplaint,
            ),
            _TextSection(title: l10n.diagnosis, value: visit.diagnosis),
            _TextSection(title: l10n.treatmentDone, value: visit.treatmentDone),
            _TextSection(title: l10n.clinicalNotes, value: visit.clinicalNotes),
            _TextSection(
              title: l10n.nextVisitRecommendation,
              value: visit.nextVisitRecommendation,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        _TeethSection(visit: visit),
        const SizedBox(height: AppSpacing.md),
        _VisitLinkedWorkflows(visit: visit),
        const SizedBox(height: AppSpacing.md),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.clinicalTimeline,
                style: FluentTheme.of(context).typography.subtitle,
              ),
              const SizedBox(height: AppSpacing.md),
              SizedBox(
                height: 420,
                child: PatientTimelineWidget(patientUuid: visit.patientUuid),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _edit(BuildContext context, WidgetRef ref) async {
    await showVisitFormDialog(context: context, ref: ref, visit: visit);
  }

  Future<void> _complete(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final saved = await ref
        .read(visitFormControllerProvider.notifier)
        .complete(visit);
    if (saved != null && context.mounted) {
      await AppToast.show(
        context,
        title: l10n.visitCompleted,
        type: AppToastType.success,
      );
    }
  }

  Future<void> _createInvoice(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final saved = await showCreateInvoiceDialog(
      context: context,
      ref: ref,
      initialInvoice: InvoiceModel(
        uuid: '',
        patientUuid: visit.patientUuid,
        patientName: visit.patientName,
        visitId: visit.id,
        visitUuid: visit.uuid,
        doctorId: visit.doctorId,
        branchId: visit.branchId,
        invoiceDate: DateTime.now(),
        status: 'unpaid',
        notes: visit.treatmentDone ?? visit.diagnosis,
        items: visit.teeth.isEmpty
            ? [
                InvoiceItemModel(
                  visitId: visit.id,
                  visitUuid: visit.uuid,
                  description: visitInvoiceDescription(
                    l10n,
                    treatmentCode: null,
                    treatmentDone: visit.treatmentDone,
                    diagnosis: visit.diagnosis,
                    fallback: l10n.clinicalVisitInvoiceDescription,
                  ),
                  quantity: 1,
                  unitPrice: 0,
                ),
              ]
            : visit.teeth
                  .where(
                    (tooth) =>
                        tooth.serviceId != null ||
                        (tooth.treatmentCode?.trim().isNotEmpty ?? false),
                  )
                  .isEmpty
            ? const []
            : [
                for (final tooth in visit.teeth.where(
                  (tooth) =>
                      tooth.serviceId != null ||
                      (tooth.treatmentCode?.trim().isNotEmpty ?? false),
                ))
                  InvoiceItemModel(
                    toothNumber: tooth.toothNumber,
                    surface: tooth.surface,
                    visitId: visit.id,
                    visitUuid: visit.uuid,
                    treatmentPlanItemId: tooth.treatmentPlanItemId,
                    clinicalLabCaseId: tooth.clinicalLabCaseId,
                    clinicalLabCaseUuid: tooth.clinicalLabCaseUuid,
                    serviceId: tooth.serviceId,
                    hasLabWork: tooth.serviceRequiresLabWork,
                    description: visitInvoiceDescription(
                      l10n,
                      treatmentCode: tooth.treatmentCode,
                      serviceName: tooth.serviceName,
                      treatmentDone: visit.treatmentDone,
                      diagnosis: visit.diagnosis,
                      fallback: l10n.toothTreatmentInvoiceDescription,
                    ),
                    quantity: 1,
                    unitPrice: tooth.proposedUnitPrice ?? 0,
                  ),
              ],
      ),
    );
    if (saved != null && context.mounted) {
      ref.invalidate(visitInvoicesProvider(visit.uuid));
      ref.invalidate(visitPaymentsProvider(visit.uuid));
      context.go(RoutePaths.invoiceDetails(saved.uuid));
    }
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await ConfirmDialog.show(
      context: context,
      title: l10n.delete,
      message: l10n.deleteVisitMessage,
      destructive: true,
    );
    if (!confirmed) return;

    final deleted = await ref
        .read(visitFormControllerProvider.notifier)
        .delete(visit);
    if (deleted && context.mounted) {
      await AppToast.show(
        context,
        title: l10n.visitDeleted,
        type: AppToastType.success,
      );
      if (context.mounted) {
        context.go(RoutePaths.visits);
      }
    }
  }
}

class _DetailLine extends StatelessWidget {
  const _DetailLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = FluentTheme.of(context);

    return SizedBox(
      width: 260,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.typography.caption?.copyWith(
              color: theme.resources.textFillColorSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(value, maxLines: 2, overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }
}

class _TextSection extends StatelessWidget {
  const _TextSection({required this.title, required this.value});

  final String title;
  final String? value;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 390,
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: FluentTheme.of(context).typography.bodyStrong),
            const SizedBox(height: AppSpacing.xs),
            Text(value?.isEmpty ?? true ? '-' : value!),
          ],
        ),
      ),
    );
  }
}

class _TeethSection extends StatelessWidget {
  const _TeethSection({required this.visit});

  final VisitModel visit;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.teethInvolved,
            style: FluentTheme.of(context).typography.subtitle,
          ),
          const SizedBox(height: AppSpacing.md),
          if (visit.teeth.isEmpty)
            Text(l10n.noTeethSelected)
          else
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final tooth in visit.teeth)
                  SizedBox(
                    width: 260,
                    child: AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AppStatusChip(
                            label: '${l10n.tooth} ${tooth.toothNumber}',
                            tone: AppStatusTone.info,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          _SmallLine(
                            label: l10n.surface,
                            value: visitSurfaceLabel(l10n, tooth.surface),
                          ),
                          _SmallLine(
                            label: l10n.severity,
                            value: tooth.severity,
                          ),
                          _SmallLine(
                            label: l10n.materialType,
                            value: tooth.materialType,
                          ),
                          _SmallLine(
                            label: l10n.treatmentCode,
                            value:
                                tooth.serviceName ??
                                tooth.treatmentLabel ??
                                visitTreatmentCodeLabel(
                                  l10n,
                                  tooth.treatmentCode,
                                ),
                          ),
                          _SmallLine(
                            label: l10n.unitPrice,
                            value: tooth.proposedUnitPrice == null
                                ? null
                                : money(tooth.proposedUnitPrice!),
                          ),
                          _SmallLine(
                            label: l10n.conditionBefore,
                            value: visitConditionLabel(
                              l10n,
                              tooth.conditionBefore,
                            ),
                          ),
                          _SmallLine(
                            label: l10n.conditionAfter,
                            value: visitConditionLabel(
                              l10n,
                              tooth.conditionAfter,
                            ),
                          ),
                          _SmallLine(label: l10n.notes, value: tooth.notes),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class _VisitLinkedWorkflows extends ConsumerWidget {
  const _VisitLinkedWorkflows({required this.visit});

  final VisitModel visit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final visitId = visit.id;
    final auth = ref.watch(authControllerProvider);

    final attachmentsQuery = ClinicalAttachmentsQuery(
      patientUuid: visit.patientUuid,
      visitId: visitId,
      visitUuid: visit.uuid,
    );
    final prescriptionsQuery = ClinicalPrescriptionsQuery(
      patientUuid: visit.patientUuid,
      visitId: visitId,
      visitUuid: visit.uuid,
    );
    final labCasesQuery = ClinicalLabCasesQuery(
      patientUuid: visit.patientUuid,
      visitId: visitId,
      visitUuid: visit.uuid,
    );
    final notesQuery = ClinicalNotesQuery(
      patientUuid: visit.patientUuid,
      visitId: visitId,
      visitUuid: visit.uuid,
    );
    final attachments = ref.watch(
      clinicalAttachmentsProvider(attachmentsQuery),
    );
    final prescriptions = ref.watch(
      clinicalPrescriptionsProvider(prescriptionsQuery),
    );
    final labCases = ref.watch(clinicalLabCasesProvider(labCasesQuery));
    final notes = ref.watch(clinicalNotesProvider(notesQuery));
    final invoices = ref.watch(visitInvoicesProvider(visit.uuid));
    final payments = ref.watch(visitPaymentsProvider(visit.uuid));
    final stockUsages = ref.watch(visitStockUsagesProvider(visit.uuid));

    return Wrap(
      spacing: AppSpacing.md,
      runSpacing: AppSpacing.md,
      children: [
        if (auth.hasPermission(PermissionKeys.clinicalLabCasesManage) ||
            auth.hasPermission(PermissionKeys.clinicalNotesManage))
          SizedBox(
            width: 390,
            child: AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.quickActions,
                    style: FluentTheme.of(context).typography.bodyStrong,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      if (auth.hasPermission(
                        PermissionKeys.clinicalLabCasesManage,
                      ))
                        AppButton.secondary(
                          label: l10n.labWorks,
                          icon: FluentIcons.test_plan,
                          compact: true,
                          onPressed: () =>
                              _addLabCase(context, ref, labCasesQuery),
                        ),
                      if (auth.hasPermission(
                        PermissionKeys.clinicalNotesManage,
                      ))
                        AppButton.secondary(
                          label: l10n.clinicalNotes,
                          icon: FluentIcons.edit_note,
                          compact: true,
                          onPressed: () =>
                              _addClinicalNote(context, ref, notesQuery),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        _ClinicalLinkedSection<ClinicalAttachmentModel>(
          title: l10n.relatedFiles,
          records: attachments,
          icon: FluentIcons.picture,
          onRetry: () =>
              ref.invalidate(clinicalAttachmentsProvider(attachmentsQuery)),
          emptyMessage: l10n.noClinicalAttachmentsLinked,
          itemBuilder: (attachment) => _LinkedRecordTile(
            title: attachment.title,
            subtitle:
                [
                      attachment.type,
                      attachment.category,
                      attachment.toothNumber == null
                          ? null
                          : '${l10n.tooth} ${attachment.toothNumber}',
                      attachment.surface == null
                          ? null
                          : visitSurfaceLabel(l10n, attachment.surface),
                      _date(attachment.takenAt ?? attachment.createdAt),
                    ]
                    .whereType<String>()
                    .where((value) => value.isNotEmpty)
                    .join(' - '),
          ),
        ),
        _ClinicalLinkedSection<ClinicalPrescriptionModel>(
          title: l10n.prescriptions,
          records: prescriptions,
          icon: FluentIcons.edit_note,
          onRetry: () =>
              ref.invalidate(clinicalPrescriptionsProvider(prescriptionsQuery)),
          emptyMessage: l10n.noPrescriptionsLinked,
          itemBuilder: (prescription) => _LinkedRecordTile(
            title:
                prescription.prescriptionNumber ??
                prescription.diagnosis ??
                l10n.prescriptions,
            subtitle:
                [
                      _date(prescription.issuedAt),
                      prescription.status,
                      prescription.doctorId == null
                          ? null
                          : '${l10n.doctor} ${prescription.doctorId}',
                      _prescriptionItems(prescription.items),
                    ]
                    .whereType<String>()
                    .where((value) => value.isNotEmpty)
                    .join(' - '),
            trailing: AppStatusChip(
              label: localizedCodeLabel(context, prescription.status),
            ),
          ),
        ),
        _ClinicalLinkedSection<ClinicalLabCaseModel>(
          title: l10n.labWorks,
          records: labCases,
          icon: FluentIcons.test_plan,
          onRetry: () =>
              ref.invalidate(clinicalLabCasesProvider(labCasesQuery)),
          emptyMessage: l10n.noLabCasesLinked,
          itemBuilder: (labCase) => _LinkedRecordTile(
            title: labCase.workType,
            subtitle:
                [
                      labCase.labName,
                      labCase.toothNumber == null
                          ? null
                          : '${l10n.tooth} ${labCase.toothNumber}',
                      labCase.surface == null
                          ? null
                          : visitSurfaceLabel(l10n, labCase.surface),
                      labCase.shade,
                      money(labCase.cost),
                    ]
                    .whereType<String>()
                    .where((value) => value.isNotEmpty)
                    .join(' - '),
            trailing: AppStatusChip(
              label: localizedCodeLabel(context, labCase.status),
            ),
          ),
        ),
        _ClinicalLinkedSection<ClinicalNoteModel>(
          title: l10n.clinicalNotes,
          records: notes,
          icon: FluentIcons.edit_note,
          onRetry: () => ref.invalidate(clinicalNotesProvider(notesQuery)),
          emptyMessage: l10n.noClinicalNotesLinked,
          itemBuilder: (note) => _LinkedRecordTile(
            title: note.title ?? l10n.clinicalNotes,
            subtitle:
                [
                      note.noteType,
                      note.toothNumber == null
                          ? null
                          : '${l10n.tooth} ${note.toothNumber}',
                      note.surface == null
                          ? null
                          : visitSurfaceLabel(l10n, note.surface),
                      _date(note.createdAt),
                    ]
                    .whereType<String>()
                    .where((value) => value.isNotEmpty)
                    .join(' - '),
          ),
        ),
        if (auth.hasPermission(PermissionKeys.inventoryView))
          _VisitStockUsageSection(
            visit: visit,
            records: stockUsages,
            canCreate:
                auth.hasPermission(PermissionKeys.visitsUpdate) &&
                auth.hasPermission(PermissionKeys.inventoryUpdate),
          ),
        _ClinicalLinkedSection<InvoiceModel>(
          title: l10n.invoiceItems,
          records: invoices,
          icon: FluentIcons.invoice,
          onRetry: () => ref.invalidate(visitInvoicesProvider(visit.uuid)),
          emptyMessage: l10n.noInvoicesLinked,
          itemBuilder: (invoice) => _LinkedInvoiceTile(
            invoice: invoice,
            canReceivePayment: auth.hasPermission(
              PermissionKeys.financePaymentsCreate,
            ),
            onReceivePayment: () => _receivePayment(context, ref, invoice),
          ),
        ),
        _ClinicalLinkedSection<PaymentModel>(
          title: l10n.payment,
          records: payments,
          icon: FluentIcons.payment_card,
          onRetry: () => ref.invalidate(visitPaymentsProvider(visit.uuid)),
          emptyMessage: l10n.noPaymentsLinked,
          itemBuilder: (payment) => _LinkedRecordTile(
            title: money(payment.amount),
            subtitle:
                [
                      _date(payment.paymentDate),
                      payment.paymentMethod,
                      payment.invoiceNumber ?? payment.invoiceUuid,
                    ]
                    .whereType<String>()
                    .where((value) => value.isNotEmpty)
                    .join(' - '),
            trailing: AppStatusChip(
              label: payment.isRefund ? l10n.refunded : l10n.paymentReceived,
              tone: payment.isRefund
                  ? AppStatusTone.warning
                  : AppStatusTone.success,
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _receivePayment(
    BuildContext context,
    WidgetRef ref,
    InvoiceModel invoice,
  ) async {
    final saved = await showReceivePaymentDialog(
      context: context,
      ref: ref,
      invoice: invoice,
    );
    if (saved != null) {
      ref.invalidate(visitInvoicesProvider(visit.uuid));
      ref.invalidate(visitPaymentsProvider(visit.uuid));
    }
  }

  Future<void> _addLabCase(
    BuildContext context,
    WidgetRef ref,
    ClinicalLabCasesQuery query,
  ) async {
    final tooth = visit.teeth.isEmpty ? null : visit.teeth.first;
    final saved = await showClinicalLabCaseDialog(
      context: context,
      ref: ref,
      patientUuid: visit.patientUuid,
      visitId: visit.id,
      visitUuid: visit.uuid,
      toothNumber: tooth?.toothNumber,
      surface: tooth?.surface,
      serviceId: tooth?.serviceId,
      serviceName: tooth?.serviceName,
      dentalChartItemId: tooth?.dentalChartItemId,
      dentalChartItemUuid: tooth?.dentalChartItemUuid,
      treatmentPlanItemId: tooth?.treatmentPlanItemId,
      treatmentPlanItemUuid: tooth?.treatmentPlanItemUuid,
      initialWorkType:
          tooth?.serviceName ?? tooth?.treatmentCode ?? visit.treatmentDone,
    );
    if (saved != null) {
      ref.invalidate(clinicalLabCasesProvider(query));
    }
  }

  Future<void> _addClinicalNote(
    BuildContext context,
    WidgetRef ref,
    ClinicalNotesQuery query,
  ) async {
    final tooth = visit.teeth.isEmpty ? null : visit.teeth.first;
    final saved = await showClinicalNoteDialog(
      context: context,
      ref: ref,
      patientUuid: visit.patientUuid,
      visitId: visit.id,
      visitUuid: visit.uuid,
      toothNumber: tooth?.toothNumber,
      surface: tooth?.surface,
      initialTitle: visit.diagnosis,
      initialBody:
          visit.clinicalNotes ?? visit.treatmentDone ?? visit.diagnosis,
    );
    if (saved != null) {
      ref.invalidate(clinicalNotesProvider(query));
    }
  }
}

class _VisitStockUsageSection extends ConsumerWidget {
  const _VisitStockUsageSection({
    required this.visit,
    required this.records,
    required this.canCreate,
  });

  final VisitModel visit;
  final AsyncValue<List<VisitStockUsageModel>> records;
  final bool canCreate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);

    return SizedBox(
      width: 390,
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(FluentIcons.product),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    '${l10n.inventory} - ${l10n.usage}',
                    style: FluentTheme.of(context).typography.bodyStrong,
                  ),
                ),
                IconButton(
                  icon: const Icon(FluentIcons.refresh),
                  onPressed: () =>
                      ref.invalidate(visitStockUsagesProvider(visit.uuid)),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            if (canCreate) ...[
              AppButton.secondary(
                label: l10n.addItem,
                icon: FluentIcons.add,
                compact: true,
                onPressed: () =>
                    showVisitStockUsageDialog(context: context, visit: visit),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
            records.when(
              loading: () => const SizedBox(
                height: 72,
                child: Center(child: ProgressRing()),
              ),
              error: (error, _) => Text(error.toString()),
              data: (items) {
                if (items.isEmpty) {
                  return Text(l10n.noInventoryMessage);
                }

                return Column(
                  children: [
                    for (final usage in items.take(5))
                      _LinkedRecordTile(
                        title:
                            usage.inventoryItemName ?? usage.inventoryItemUuid,
                        subtitle:
                            [
                                  _date(usage.usageDate),
                                  '${l10n.quantity}: ${inventoryNumber(usage.quantity)} ${usage.inventoryItemUnit ?? ''}',
                                  '${l10n.total}: ${inventoryMoney(usage.totalCost)}',
                                  usage.notes,
                                ]
                                .whereType<String>()
                                .where((value) => value.trim().isNotEmpty)
                                .join(' - '),
                        trailing: AppStatusChip(label: l10n.usage),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

Future<VisitStockUsageModel?> showVisitStockUsageDialog({
  required BuildContext context,
  required VisitModel visit,
}) {
  return showDialog<VisitStockUsageModel?>(
    context: context,
    builder: (context) => _VisitStockUsageDialog(visit: visit),
  );
}

class _VisitStockUsageDialog extends ConsumerStatefulWidget {
  const _VisitStockUsageDialog({required this.visit});

  final VisitModel visit;

  @override
  ConsumerState<_VisitStockUsageDialog> createState() =>
      _VisitStockUsageDialogState();
}

class _VisitStockUsageDialogState
    extends ConsumerState<_VisitStockUsageDialog> {
  final _formKey = GlobalKey<FormState>();
  final _quantity = TextEditingController(text: '1');
  final _notes = TextEditingController();
  String? _inventoryItemUuid;

  @override
  void dispose() {
    _quantity.dispose();
    _notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final items = ref
        .watch(inventoryItemSelectorProvider)
        .maybeWhen(
          data: (value) => value,
          orElse: () => const <InventoryItemModel>[],
        );
    final referenceSearch = ref.read(referenceSelectorSearchProvider);
    final action = ref.watch(visitStockUsageFormControllerProvider);

    return ContentDialog(
      title: Text('${l10n.inventory} - ${l10n.usage}'),
      content: SizedBox(
        width: 460,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppSelectorField<InventoryItemModel>(
                label: l10n.inventoryDetails,
                value: _inventoryItemUuid,
                items: items,
                search: referenceSearch.inventoryItems,
                filterLocally: false,
                itemValue: (item) => item.uuid,
                itemLabel: (item) =>
                    '${item.name} (${inventoryNumber(item.quantityOnHand)} ${item.unit})',
                onChanged: (value) => setState(() {
                  _inventoryItemUuid = value;
                }),
                onItemSelected: (item) => setState(() {
                  _inventoryItemUuid = item?.uuid;
                }),
                validator: (value) => value == null || value.trim().isEmpty
                    ? l10n.requiredField
                    : null,
              ),
              const SizedBox(height: AppSpacing.sm),
              AppTextField(
                label: l10n.quantity,
                controller: _quantity,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                validator: (value) {
                  final quantity = double.tryParse(value?.trim() ?? '');
                  if (quantity == null || quantity <= 0) {
                    return l10n.requiredField;
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.sm),
              AppTextField(label: l10n.notes, controller: _notes, maxLines: 3),
              if (action.errorMessage != null) ...[
                const SizedBox(height: AppSpacing.sm),
                InfoBar(
                  title: Text(l10n.operationFailed),
                  content: Text(action.errorMessage!),
                  severity: InfoBarSeverity.error,
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        Button(
          onPressed: action.isSaving ? null : () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: action.isSaving ? null : _save,
          child: action.isSaving
              ? const ProgressRing(strokeWidth: 2)
              : Text(l10n.save),
        ),
      ],
    );
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final l10n = AppLocalizations.of(context);
    final saved = await ref
        .read(visitStockUsageFormControllerProvider.notifier)
        .create(
          widget.visit.uuid,
          VisitStockUsagePayload(
            inventoryItemUuid: _inventoryItemUuid ?? '',
            quantity: double.tryParse(_quantity.text.trim()) ?? 0,
            notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
          ),
        );

    if (saved != null && mounted) {
      await AppToast.show(
        context,
        title: l10n.itemSaved,
        type: AppToastType.success,
      );
      if (mounted) Navigator.of(context).pop(saved);
    }
  }
}

class _ClinicalLinkedSection<T> extends StatelessWidget {
  const _ClinicalLinkedSection({
    required this.title,
    required this.records,
    required this.icon,
    required this.onRetry,
    required this.emptyMessage,
    required this.itemBuilder,
  });

  final String title;
  final AsyncValue<List<T>> records;
  final IconData icon;
  final VoidCallback onRetry;
  final String emptyMessage;
  final Widget Function(T item) itemBuilder;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return SizedBox(
      width: 390,
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    title,
                    style: FluentTheme.of(context).typography.bodyStrong,
                  ),
                ),
                IconButton(
                  icon: const Icon(FluentIcons.refresh),
                  onPressed: onRetry,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            records.when(
              loading: () => const SizedBox(
                height: 72,
                child: Center(child: ProgressRing()),
              ),
              error: (error, _) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(error.toString()),
                  const SizedBox(height: AppSpacing.sm),
                  AppButton.secondary(
                    label: l10n.retry,
                    icon: FluentIcons.refresh,
                    compact: true,
                    onPressed: onRetry,
                  ),
                ],
              ),
              data: (items) {
                if (items.isEmpty) {
                  return Text(emptyMessage);
                }

                return Column(
                  children: [
                    for (final item in items.take(5)) itemBuilder(item),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _LinkedRecordTile extends StatelessWidget {
  const _LinkedRecordTile({
    required this.title,
    required this.subtitle,
    this.trailing,
  });

  final String title;
  final String subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: FluentTheme.of(context).typography.bodyStrong,
                ),
                Text(
                  subtitle.isEmpty ? '-' : subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: AppSpacing.sm),
            trailing!,
          ],
        ],
      ),
    );
  }
}

class _LinkedInvoiceTile extends StatelessWidget {
  const _LinkedInvoiceTile({
    required this.invoice,
    required this.canReceivePayment,
    required this.onReceivePayment,
  });

  final InvoiceModel invoice;
  final bool canReceivePayment;
  final VoidCallback onReceivePayment;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  invoice.invoiceNumber ?? invoice.uuid,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: FluentTheme.of(context).typography.bodyStrong,
                ),
              ),
              InvoiceStatusBadge(status: invoice.status),
            ],
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            [
              _date(invoice.invoiceDate),
              '${l10n.total}: ${money(invoice.total)}',
              '${l10n.remaining}: ${money(invoice.remainingAmount)}',
            ].join(' - '),
          ),
          if (invoice.items.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xxs),
            Text(
              invoice.items
                  .map((item) {
                    final tooth = item.toothNumber == null
                        ? ''
                        : '${l10n.tooth} ${item.toothNumber}: ';
                    return '$tooth${item.description}';
                  })
                  .join(', '),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
          if (canReceivePayment && invoice.remainingAmount > 0) ...[
            const SizedBox(height: AppSpacing.sm),
            AppButton.secondary(
              label: l10n.receivePayment,
              icon: FluentIcons.payment_card,
              compact: true,
              onPressed: onReceivePayment,
            ),
          ],
        ],
      ),
    );
  }
}

class _SmallLine extends StatelessWidget {
  const _SmallLine({required this.label, required this.value});

  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xxs),
      child: Text('$label: ${value?.isEmpty ?? true ? '-' : value!}'),
    );
  }
}

String _dateTime(DateTime date) {
  final local = date.toLocal();
  return '${local.year}-${local.month.toString().padLeft(2, '0')}-${local.day.toString().padLeft(2, '0')} '
      '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
}

String _date(DateTime? date) {
  return date == null ? '-' : date.toLocal().toString().split(' ').first;
}

String _prescriptionItems(List<ClinicalPrescriptionItemModel> items) {
  if (items.isEmpty) {
    return '';
  }

  return items
      .map((item) => item.medicationName)
      .where((item) => item.isNotEmpty)
      .join(', ');
}
