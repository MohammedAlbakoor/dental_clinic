import 'package:file_selector/file_selector.dart';
import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mime/mime.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/permissions/permission_keys.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/services/pdf_print_service.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/app_dialog.dart';
import '../../../../shared/widgets/app_empty_state.dart';
import '../../../../shared/widgets/app_status_chip.dart';
import '../../../../shared/widgets/app_toast.dart';
import '../../../../shared/widgets/permission_gate.dart';
import '../../../accounting/presentation/widgets/patient_invoices_tab.dart';
import '../../../accounting/presentation/widgets/patient_payments_tab.dart';
import '../../../accounting/presentation/widgets/receive_payment_dialog.dart';
import '../../../accounting/presentation/providers/accounting_providers.dart';
import '../../../appointments/presentation/providers/appointments_providers.dart';
import '../../../appointments/presentation/widgets/patient_appointments_tab.dart';
import '../../../appointments/presentation/widgets/create_appointment_dialog.dart';
import '../../../dental_chart/presentation/widgets/dental_chart_tab.dart';
import '../../../dental_chart/presentation/widgets/patient_clinical_tabs.dart';
import '../../../dental_chart/data/models/dental_chart_clinical_models.dart';
import '../../../dental_chart/presentation/providers/dental_chart_providers.dart';
import '../../../treatment_plans/presentation/widgets/patient_treatment_plans_tab.dart';
import '../../../visits/data/models/visit_model.dart';
import '../../../visits/presentation/widgets/patient_visits_tab.dart';
import '../../../visits/presentation/widgets/visit_form_dialog.dart';
import '../../data/models/patient_model.dart';
import '../providers/patients_providers.dart';
import '../widgets/medical_history_form.dart';
import '../widgets/patient_form_dialog.dart';
import '../widgets/patient_status_badge.dart';
import '../widgets/patient_timeline_widget.dart';

class PatientProfilePage extends ConsumerStatefulWidget {
  const PatientProfilePage({required this.uuid, super.key});

  final String uuid;

  @override
  ConsumerState<PatientProfilePage> createState() => _PatientProfilePageState();
}

class _PatientProfilePageState extends ConsumerState<PatientProfilePage> {
  int _tabIndex = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final patient = ref.watch(patientDetailsProvider(widget.uuid));

    return patient.when(
      loading: () => const ScaffoldPage(content: Center(child: ProgressRing())),
      error: (error, _) => ScaffoldPage(
        content: AppEmptyState(
          title: l10n.operationFailed,
          message: error.toString(),
          icon: FluentIcons.error,
        ),
      ),
      data: (patient) {
        if (patient == null) {
          return ScaffoldPage(
            content: AppEmptyState(
              title: l10n.noDataTitle,
              message: l10n.noDataMessage,
              icon: FluentIcons.people,
            ),
          );
        }

        return ScaffoldPage(
          content: Column(
            children: [
              const _BackStrip(),
              _ProfileHeader(
                patient: patient,
                onEdit: () => _edit(patient),
                onAddVisit: () => _addVisit(patient),
                onAddAppointment: () => _addAppointment(patient),
                onAddPayment: () => _addPayment(patient),
                onUploadFile: () => _uploadFile(patient),
                onPrintSummary: () => _printSummary(patient),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    0,
                    AppSpacing.lg,
                    AppSpacing.lg,
                  ),
                  child: TabView(
                    currentIndex: _tabIndex,
                    onChanged: (index) => setState(() => _tabIndex = index),
                    tabs: [
                      Tab(
                        text: Text(l10n.overview),
                        body: _OverviewTab(patient: patient),
                      ),
                      Tab(
                        text: Text(l10n.dentalChart),
                        body: DentalChartTab(patientUuid: patient.uuid),
                      ),
                      Tab(
                        text: Text(l10n.visits),
                        body: PatientVisitsTab(patientUuid: patient.uuid),
                      ),
                      Tab(
                        text: Text(l10n.appointments),
                        body: PatientAppointmentsTab(patient: patient),
                      ),
                      Tab(
                        text: Text(l10n.treatmentPlans),
                        body: PatientTreatmentPlansTab(
                          patientUuid: patient.uuid,
                        ),
                      ),
                      Tab(
                        text: Text(l10n.payments),
                        body: PatientPaymentsTab(patient: patient),
                      ),
                      Tab(
                        text: Text(l10n.invoices),
                        body: PatientInvoicesTab(patient: patient),
                      ),
                      Tab(
                        text: Text(l10n.imagesAndXrays),
                        body: PatientClinicalAttachmentsTab(patient: patient),
                      ),
                      Tab(
                        text: Text(l10n.prescriptions),
                        body: PatientPrescriptionsTab(patient: patient),
                      ),
                      Tab(
                        text: Text(l10n.labWorks),
                        body: PatientClinicalLabWorksTab(patient: patient),
                      ),
                      Tab(
                        text: Text(l10n.consentForms),
                        body: PatientConsentFormsTab(patient: patient),
                      ),
                      Tab(
                        text: Text(l10n.notes),
                        body: _NotesTab(patient: patient),
                      ),
                      Tab(
                        text: Text(l10n.timeline),
                        body: PatientTimelineWidget(patientUuid: patient.uuid),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _edit(PatientModel patient) async {
    await showPatientFormDialog(context: context, ref: ref, patient: patient);
  }

  Future<void> _addVisit(PatientModel patient) async {
    await showVisitFormDialog(
      context: context,
      ref: ref,
      initialVisit: VisitModel(
        uuid: '',
        patientUuid: patient.uuid,
        patientName: patient.fullName,
        doctorId: 0,
        visitDate: DateTime.now(),
        status: 'draft',
      ),
    );
  }

  Future<void> _addAppointment(PatientModel patient) async {
    final saved = await showCreateAppointmentDialog(
      context: context,
      ref: ref,
      patientUuid: patient.uuid,
      patientName: patient.fullName,
    );
    if (saved != null) {
      ref.invalidate(patientAppointmentsProvider(patient.uuid));
      setState(() => _tabIndex = 3);
    }
  }

  Future<void> _addPayment(PatientModel patient) async {
    final saved = await showReceivePaymentDialog(
      context: context,
      ref: ref,
      patientUuid: patient.uuid,
    );
    if (saved != null) {
      ref.invalidate(patientPaymentsProvider(patient.uuid));
      setState(() => _tabIndex = 5);
    }
  }

  Future<void> _uploadFile(PatientModel patient) async {
    final l10n = AppLocalizations.of(context);
    final titleController = TextEditingController();
    final categoryController = TextEditingController();
    final notesController = TextEditingController();
    XFile? selectedFile;
    String type = 'image';

    await showAppDialog<void>(
      context: context,
      title: l10n.uploadFile,
      icon: FluentIcons.upload,
      maxWidth: 560,
      content: StatefulBuilder(
        builder: (context, setDialogState) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              InfoLabel(
                label: l10n.type,
                child: ComboBox<String>(
                  value: type,
                  isExpanded: true,
                  items: [
                    ComboBoxItem(value: 'image', child: Text(l10n.image)),
                    ComboBoxItem(value: 'xray', child: Text(l10n.xray)),
                    ComboBoxItem(value: 'document', child: Text(l10n.document)),
                  ],
                  onChanged: (value) =>
                      setDialogState(() => type = value ?? 'image'),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              InfoLabel(
                label: l10n.title,
                child: TextBox(controller: titleController),
              ),
              const SizedBox(height: AppSpacing.md),
              InfoLabel(
                label: l10n.category,
                child: TextBox(controller: categoryController),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      selectedFile?.name ?? l10n.noFileSelected,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  AppButton.secondary(
                    label: l10n.chooseFile,
                    icon: FluentIcons.folder_open,
                    compact: true,
                    onPressed: () async {
                      final file = await openFile(
                        acceptedTypeGroups: [
                          XTypeGroup(
                            label: l10n.clinicalFiles,
                            extensions: const [
                              'jpg',
                              'jpeg',
                              'png',
                              'webp',
                              'pdf',
                              'dcm',
                            ],
                          ),
                        ],
                      );
                      if (file == null) return;
                      setDialogState(() {
                        selectedFile = file;
                        if (titleController.text.trim().isEmpty) {
                          titleController.text = file.name;
                        }
                      });
                    },
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              InfoLabel(
                label: l10n.notes,
                child: TextBox(controller: notesController, maxLines: 3),
              ),
            ],
          );
        },
      ),
      actions: [
        Builder(
          builder: (dialogContext) => AppButton.secondary(
            label: l10n.cancel,
            onPressed: () => Navigator.of(dialogContext).pop(),
          ),
        ),
        Builder(
          builder: (dialogContext) => AppButton.primary(
            label: l10n.save,
            icon: FluentIcons.save,
            onPressed: () async {
              final file = selectedFile;
              if (file == null || file.path.isEmpty) {
                await AppToast.show(
                  context,
                  title: l10n.selectClinicalFileFirst,
                  type: AppToastType.warning,
                );
                return;
              }
              final length = await file.length();
              final saved = await ref
                  .read(dentalChartFormControllerProvider.notifier)
                  .createAttachment(
                    attachment: ClinicalAttachmentModel(
                      uuid: '',
                      patientUuid: patient.uuid,
                      type: type,
                      title: titleController.text.trim().isEmpty
                          ? file.name
                          : titleController.text.trim(),
                      category: _nullIfEmpty(categoryController.text),
                      notes: _nullIfEmpty(notesController.text),
                      originalFilename: file.name,
                      mimeType: lookupMimeType(file.path),
                      fileSize: length,
                      takenAt: DateTime.now(),
                    ),
                    filePath: file.path,
                  );
              if (!mounted) return;
              if (saved == null) {
                await AppToast.show(
                  context,
                  title: l10n.operationFailed,
                  message: ref
                      .read(dentalChartFormControllerProvider)
                      .errorMessage,
                  type: AppToastType.error,
                );
                return;
              }
              ref.invalidate(
                clinicalAttachmentsProvider(
                  ClinicalAttachmentsQuery(patientUuid: patient.uuid),
                ),
              );
              if (dialogContext.mounted) {
                Navigator.of(dialogContext).pop();
              }
              if (!mounted) return;
              setState(() => _tabIndex = 7);
              await AppToast.show(
                context,
                title: l10n.fileUploaded,
                message: file.name,
                type: AppToastType.success,
              );
            },
          ),
        ),
      ],
    );

    titleController.dispose();
    categoryController.dispose();
    notesController.dispose();
  }

  Future<void> _printSummary(PatientModel patient) async {
    try {
      final file = await ref
          .read(patientsRepositoryProvider)
          .summaryPdf(patient.uuid);
      if (!mounted) return;
      await PdfPrintService.printExport(file);
    } catch (error) {
      if (!mounted) return;
      await AppToast.show(
        context,
        title: AppLocalizations.of(context).operationFailed,
        message: error.toString(),
        type: AppToastType.error,
      );
    }
  }
}

class _BackStrip extends StatelessWidget {
  const _BackStrip();

  @override
  Widget build(BuildContext context) {
    final theme = FluentTheme.of(context);
    final l10n = AppLocalizations.of(context);
    final isArabic = l10n.localeName == 'ar';

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        0,
      ),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Tooltip(
          message: l10n.back,
          child: Button(
            style: ButtonStyle(
              padding: const WidgetStatePropertyAll(
                EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 6),
              ),
              backgroundColor: WidgetStatePropertyAll(
                theme.resources.subtleFillColorSecondary,
              ),
            ),
            onPressed: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/patients');
              }
            },
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isArabic
                      ? FluentIcons.chevron_right
                      : FluentIcons.chevron_left,
                  size: 14,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({
    required this.patient,
    required this.onEdit,
    required this.onAddVisit,
    required this.onAddAppointment,
    required this.onAddPayment,
    required this.onUploadFile,
    required this.onPrintSummary,
  });

  final PatientModel patient;
  final VoidCallback onEdit;
  final VoidCallback onAddVisit;
  final VoidCallback onAddAppointment;
  final VoidCallback onAddPayment;
  final VoidCallback onUploadFile;
  final VoidCallback onPrintSummary;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.xxs,
        AppSpacing.lg,
        AppSpacing.xs,
      ),
      child: AppCard(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 26,
                  child: Text(
                    patient.fullName.isEmpty ? '?' : patient.fullName[0],
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              patient.fullName,
                              style: FluentTheme.of(context).typography.title,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          PatientStatusBadge(status: patient.status),
                          if (patient.hasPendingSync) ...[
                            const SizedBox(width: AppSpacing.sm),
                            AppStatusChip(
                              label: l10n.pendingSync,
                              tone: AppStatusTone.warning,
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text('${l10n.fileNumber}: ${patient.fileNumber}'),
                      const SizedBox(height: AppSpacing.xs),
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.xs,
                        children: [
                          AppButton.secondary(
                            label: patient.phone,
                            icon: FluentIcons.phone,
                            compact: true,
                            onPressed: () => _copyContact(
                              context,
                              title: l10n.phone,
                              value: patient.phone,
                            ),
                          ),
                          if (patient.whatsapp != null)
                            AppButton.secondary(
                              label: patient.whatsapp!,
                              icon: FluentIcons.message,
                              compact: true,
                              onPressed: () => _copyContact(
                                context,
                                title: l10n.whatsapp,
                                value: patient.whatsapp!,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Flexible(
                  child: Align(
                    alignment: AlignmentDirectional.topEnd,
                    child: Wrap(
                      alignment: WrapAlignment.end,
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.xs,
                      children: [
                        PermissionGate(
                          permission: PermissionKeys.patientsUpdate,
                          child: AppButton.secondary(
                            label: l10n.edit,
                            icon: FluentIcons.edit,
                            compact: true,
                            onPressed: onEdit,
                          ),
                        ),
                        PermissionGate(
                          permission: PermissionKeys.visitsCreate,
                          child: AppButton.primary(
                            label: l10n.addVisit,
                            icon: FluentIcons.add,
                            compact: true,
                            onPressed: onAddVisit,
                          ),
                        ),
                        PermissionGate(
                          permission: PermissionKeys.appointmentsCreate,
                          child: AppButton.secondary(
                            label: l10n.addAppointment,
                            icon: FluentIcons.calendar,
                            compact: true,
                            onPressed: onAddAppointment,
                          ),
                        ),
                        PermissionGate(
                          permission: PermissionKeys.financePaymentsCreate,
                          child: AppButton.secondary(
                            label: l10n.addPayment,
                            icon: FluentIcons.payment_card,
                            compact: true,
                            onPressed: onAddPayment,
                          ),
                        ),
                        PermissionGate(
                          permission: PermissionKeys.clinicalAttachmentsManage,
                          child: AppButton.secondary(
                            label: l10n.uploadFile,
                            icon: FluentIcons.upload,
                            compact: true,
                            onPressed: onUploadFile,
                          ),
                        ),
                        AppButton.secondary(
                          label: l10n.printSummary,
                          icon: FluentIcons.print,
                          compact: true,
                          onPressed: onPrintSummary,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Align(
              alignment: AlignmentDirectional.bottomEnd,
              child: Wrap(
                alignment: WrapAlignment.end,
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                children: [
                  PermissionGate(
                    permission: PermissionKeys.patientsFinancialView,
                    child: AppStatusChip(
                      label:
                          '${l10n.balance}: ${patient.balance?.toStringAsFixed(2) ?? '0.00'}',
                      tone: patient.hasDebt
                          ? AppStatusTone.warning
                          : AppStatusTone.neutral,
                    ),
                  ),
                  AppStatusChip(
                    label:
                        '${l10n.nextAppointment}: ${patient.nextAppointmentAt == null ? '-' : patient.nextAppointmentAt!.toLocal().toString().split(' ').first}',
                    tone: AppStatusTone.neutral,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _copyContact(
    BuildContext context, {
    required String title,
    required String value,
  }) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (!context.mounted) return;
    return AppToast.show(
      context,
      title: title,
      message: AppLocalizations.of(context).copiedToClipboard,
      type: AppToastType.success,
    );
  }
}

class _OverviewTab extends ConsumerWidget {
  const _OverviewTab({required this.patient});

  final PatientModel patient;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final summary = ref.watch(patientSummaryProvider(patient.uuid));
    final summaryData = summary.maybeWhen(
      data: (value) => value,
      orElse: () => null,
    );
    final currentPlan = summaryData?.currentTreatmentPlan;
    final financial = summaryData?.financialSummary;
    final lastVisit = summaryData?.lastVisit;
    final nextAppointment = summaryData?.nextAppointment;
    final recentImages = summaryData?.recentImages ?? const [];

    return SingleChildScrollView(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: Column(
        children: [
          GridView(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 360,
              mainAxisExtent: 150,
              mainAxisSpacing: AppSpacing.md,
              crossAxisSpacing: AppSpacing.md,
            ),
            children: [
              _OverviewCard(
                title: l10n.medicalAlerts,
                message: patient.medicalAlerts.isEmpty
                    ? l10n.noMedicalAlerts
                    : patient.medicalAlerts
                          .map((alert) => alert['label'])
                          .join(', '),
                tone: patient.medicalAlerts.isEmpty
                    ? AppStatusTone.success
                    : AppStatusTone.warning,
              ),
              _OverviewCard(
                title: l10n.currentTreatmentPlan,
                message: currentPlan == null
                    ? l10n.noDataMessage
                    : [
                            _stringValue(currentPlan, 'title') ??
                                _stringValue(currentPlan, 'plan_number'),
                            _stringValue(currentPlan, 'status'),
                            _percentValue(currentPlan, 'progress_percent'),
                          ]
                          .whereType<String>()
                          .where((value) => value.isNotEmpty)
                          .join('\n'),
                tone: currentPlan == null
                    ? AppStatusTone.neutral
                    : AppStatusTone.info,
              ),
              _OverviewCard(
                title: l10n.financialSummary,
                message: financial == null
                    ? '${l10n.balance}: ${patient.balance?.toStringAsFixed(2) ?? '-'}'
                    : [
                        '${l10n.balance}: ${_numberValue(financial, 'balance')}',
                        '${l10n.paidAmount}: ${_numberValue(financial, 'paid_total')}',
                        '${l10n.invoices}: ${_intValue(financial, 'open_invoice_count')}',
                      ].join('\n'),
                tone:
                    (_doubleValue(financial, 'balance') ??
                            patient.balance ??
                            0) >
                        0
                    ? AppStatusTone.warning
                    : AppStatusTone.neutral,
              ),
              _OverviewCard(
                title: l10n.lastVisit,
                message: lastVisit == null
                    ? _dateValue(patient.lastVisitAt)
                    : [
                            _dateValue(_dateFromMap(lastVisit, 'visit_date')),
                            _stringValue(lastVisit, 'status'),
                            _stringValue(lastVisit, 'doctor_name'),
                          ]
                          .whereType<String>()
                          .where((value) => value.isNotEmpty && value != '-')
                          .join('\n'),
              ),
              _OverviewCard(
                title: l10n.nextAppointment,
                message: nextAppointment == null
                    ? _dateValue(patient.nextAppointmentAt)
                    : [
                            _dateValue(
                              _dateFromMap(nextAppointment, 'start_at'),
                            ),
                            _stringValue(nextAppointment, 'title'),
                            _stringValue(nextAppointment, 'status'),
                          ]
                          .whereType<String>()
                          .where((value) => value.isNotEmpty && value != '-')
                          .join('\n'),
              ),
              _OverviewCard(
                title: l10n.recentImages,
                message: recentImages.isEmpty
                    ? l10n.noImageOrXrayLinked
                    : recentImages
                          .map(
                            (image) =>
                                '${_stringValue(image, 'title') ?? '-'}${_stringValue(image, 'tooth_number') == null ? '' : ' - ${l10n.tooth} ${_stringValue(image, 'tooth_number')}'}',
                          )
                          .join('\n'),
                tone: recentImages.isEmpty
                    ? AppStatusTone.neutral
                    : AppStatusTone.info,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          PermissionGate(
            permission: PermissionKeys.patientsMedicalHistoryView,
            child: MedicalHistoryForm(patient: patient),
          ),
        ],
      ),
    );
  }
}

String? _stringValue(Map<String, dynamic> values, String key) {
  final value = values[key]?.toString();
  return value == null || value.isEmpty ? null : value;
}

String? _percentValue(Map<String, dynamic> values, String key) {
  final value = values[key];
  if (value == null) return null;
  return '${value.toString()}%';
}

String _numberValue(Map<String, dynamic> values, String key) {
  return (double.tryParse(values[key]?.toString() ?? '') ?? 0).toStringAsFixed(
    2,
  );
}

int _intValue(Map<String, dynamic> values, String key) {
  return int.tryParse(values[key]?.toString() ?? '') ?? 0;
}

double? _doubleValue(Map<String, dynamic>? values, String key) {
  if (values == null) return null;
  return double.tryParse(values[key]?.toString() ?? '');
}

DateTime? _dateFromMap(Map<String, dynamic> values, String key) {
  return DateTime.tryParse(values[key]?.toString() ?? '');
}

String _dateValue(DateTime? date) {
  return date == null ? '-' : date.toLocal().toString().split(' ').first;
}

String? _nullIfEmpty(String value) {
  final trimmed = value.trim();
  return trimmed.isEmpty ? null : trimmed;
}

class _OverviewCard extends StatelessWidget {
  const _OverviewCard({
    required this.title,
    required this.message,
    this.tone = AppStatusTone.neutral,
  });

  final String title;
  final String message;
  final AppStatusTone tone;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppStatusChip(label: title, tone: tone),
          const SizedBox(height: AppSpacing.md),
          Expanded(
            child: Text(message, maxLines: 4, overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
    );
  }
}

class _NotesTab extends StatelessWidget {
  const _NotesTab({required this.patient});

  final PatientModel patient;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: AppCard(child: Text(patient.notes ?? '-')),
    );
  }
}
