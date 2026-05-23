import 'dart:io';

import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/permissions/permission_keys.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_dialog.dart';
import '../../../../shared/widgets/app_empty_state.dart';
import '../../../../shared/widgets/app_form_fields.dart';
import '../../../../shared/widgets/app_status_chip.dart';
import '../../../../shared/widgets/app_table.dart';
import '../../../../shared/widgets/app_toast.dart';
import '../../../../shared/utils/display_name.dart';
import '../../../../shared/utils/localized_code_labels.dart';
import '../../../../shared/services/file_download_service.dart';
import '../../../../shared/services/pdf_print_service.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../patients/data/models/patient_model.dart';
import '../../data/models/dental_chart_clinical_models.dart';
import '../providers/dental_chart_providers.dart';
import 'clinical_workflow_dialogs.dart';

class PatientClinicalAttachmentsTab extends ConsumerStatefulWidget {
  const PatientClinicalAttachmentsTab({required this.patient, super.key});

  final PatientModel patient;

  @override
  ConsumerState<PatientClinicalAttachmentsTab> createState() =>
      _PatientClinicalAttachmentsTabState();
}

class _PatientClinicalAttachmentsTabState
    extends ConsumerState<PatientClinicalAttachmentsTab> {
  String? _type;
  String? _surface;
  DateTime? _filterDate;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final auth = ref.watch(authControllerProvider);
    final query = ClinicalAttachmentsQuery(
      patientUuid: widget.patient.uuid,
      type: _type,
    );
    final attachments = ref.watch(clinicalAttachmentsProvider(query));

    if (!auth.hasPermission(PermissionKeys.dentalChartView)) {
      return AppEmptyState(
        title: l10n.accessDeniedTitle,
        message: l10n.accessDeniedMessage,
        icon: FluentIcons.blocked,
      );
    }

    return _ClinicalTabScaffold(
      title: l10n.imagesAndXrays,
      onRefresh: () => ref.invalidate(clinicalAttachmentsProvider(query)),
      actions: [_attachmentsFilters(context)],
      child: attachments.when(
        loading: () => AppTable<ClinicalAttachmentModel>(
          loading: true,
          rows: const [],
          columns: _attachmentColumns(context, ref, auth),
        ),
        error: (error, _) => AppEmptyState(
          title: l10n.operationFailed,
          message: error.toString(),
          icon: FluentIcons.error,
          actionLabel: l10n.retry,
          onActionPressed: () =>
              ref.invalidate(clinicalAttachmentsProvider(query)),
        ),
        data: (rows) => SingleChildScrollView(
          child: AppTable<ClinicalAttachmentModel>(
            rows: _filterAttachments(rows),
            columns: _attachmentColumns(context, ref, auth),
            emptyState: AppEmptyState(
              title: l10n.imagesAndXrays,
              message: l10n.clinicalAttachmentsEmpty,
              icon: FluentIcons.picture,
            ),
          ),
        ),
      ),
    );
  }

  Widget _attachmentsFilters(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Wrap(
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        SizedBox(
          width: 120,
          child: ComboBox<String>(
            value: _type ?? '',
            isExpanded: true,
            items: [
              ComboBoxItem(value: '', child: Text(l10n.all)),
              ComboBoxItem(value: 'image', child: Text(l10n.image)),
              ComboBoxItem(value: 'xray', child: Text(l10n.xray)),
              ComboBoxItem(value: 'document', child: Text(l10n.document)),
            ],
            onChanged: (value) => setState(
              () => _type = value == null || value.isEmpty ? null : value,
            ),
          ),
        ),
        SizedBox(
          width: 130,
          child: ComboBox<String>(
            value: _surface ?? '',
            isExpanded: true,
            items: [
              ComboBoxItem(value: '', child: Text(l10n.surface)),
              for (final surface in _clinicalSurfaces)
                ComboBoxItem(
                  value: surface,
                  child: Text(_surfaceLabel(context, surface)),
                ),
            ],
            onChanged: (value) => setState(
              () => _surface = value == null || value.isEmpty ? null : value,
            ),
          ),
        ),
        SizedBox(
          width: 160,
          child: DatePicker(
            selected: _filterDate,
            locale: Localizations.localeOf(context),
            onChanged: (date) => setState(() => _filterDate = date),
          ),
        ),
        if (_type != null || _surface != null || _filterDate != null)
          IconButton(
            icon: const Icon(FluentIcons.clear_filter),
            onPressed: () => setState(() {
              _type = null;
              _surface = null;
              _filterDate = null;
            }),
          ),
      ],
    );
  }

  List<ClinicalAttachmentModel> _filterAttachments(
    List<ClinicalAttachmentModel> rows,
  ) {
    return rows.where((attachment) {
      final takenAt = attachment.takenAt ?? attachment.createdAt;
      return (_surface == null || attachment.surface == _surface) &&
          (_filterDate == null || _sameDay(takenAt, _filterDate));
    }).toList();
  }

  List<AppTableColumn<ClinicalAttachmentModel>> _attachmentColumns(
    BuildContext context,
    WidgetRef ref,
    AuthState auth,
  ) {
    final l10n = AppLocalizations.of(context);

    return [
      AppTableColumn(
        label: l10n.title,
        flex: 2,
        cellBuilder: (_, attachment) => Text(attachment.title),
      ),
      AppTableColumn(
        label: l10n.type,
        cellBuilder: (context, attachment) =>
            AppStatusChip(label: localizedCodeLabel(context, attachment.type)),
      ),
      AppTableColumn(
        label: l10n.category,
        cellBuilder: (_, attachment) => Text(_dash(attachment.category)),
      ),
      AppTableColumn(
        label: l10n.tooth,
        cellBuilder: (_, attachment) => Text(_dash(attachment.toothNumber)),
      ),
      AppTableColumn(
        label: l10n.surface,
        cellBuilder: (context, attachment) => Text(
          attachment.surface == null || attachment.surface!.isEmpty
              ? '-'
              : _surfaceLabel(context, attachment.surface!),
        ),
      ),
      AppTableColumn(
        label: l10n.date,
        flex: 2,
        cellBuilder: (_, attachment) =>
            Text(_date(attachment.takenAt ?? attachment.createdAt)),
      ),
      AppTableColumn(
        label: l10n.file,
        flex: 2,
        cellBuilder: (_, attachment) => Text(
          _dash(attachment.originalFilename),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      AppTableColumn(
        label: l10n.actions,
        width: 220,
        cellBuilder: (context, attachment) => Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: [
            AppButton.secondary(
              label: _clinicalText(context, 'فتح', 'Open'),
              icon: FluentIcons.open_file,
              compact: true,
              onPressed: () => _openAttachment(context, attachment),
            ),
            AppButton.secondary(
              label: l10n.download,
              icon: FluentIcons.download,
              compact: true,
              onPressed: attachment.downloadUrl == null
                  ? null
                  : () => _downloadAttachment(context, attachment),
            ),
            if (auth.hasPermission(PermissionKeys.clinicalAttachmentsManage))
              AppButton(
                label: l10n.archive,
                icon: FluentIcons.blocked,
                compact: true,
                variant: AppButtonVariant.danger,
                onPressed: () => _deleteAttachment(context, ref, attachment),
              ),
          ],
        ),
      ),
    ];
  }

  Future<void> _openAttachment(
    BuildContext context,
    ClinicalAttachmentModel attachment,
  ) async {
    final l10n = AppLocalizations.of(context);
    final localPath = attachment.localFilePath;
    final isImage =
        attachment.mimeType?.startsWith('image/') == true ||
        {'image', 'xray'}.contains(attachment.type);

    Widget preview;
    if (isImage && localPath != null && File(localPath).existsSync()) {
      preview = Image.file(File(localPath), fit: BoxFit.contain);
    } else if (isImage && attachment.downloadUrl != null) {
      try {
        final container = ProviderScope.containerOf(context, listen: false);
        final file = await container
            .read(dentalChartRepositoryProvider)
            .downloadAttachment(attachment.uuid);
        if (!context.mounted) return;
        preview = Image.memory(file.bytes, fit: BoxFit.contain);
      } catch (error) {
        if (!context.mounted) return;
        await AppToast.show(
          context,
          title: l10n.operationFailed,
          message: error.toString(),
          type: AppToastType.error,
        );
        return;
      }
    } else {
      preview = AppEmptyState(
        title: attachment.originalFilename ?? attachment.title,
        message: _clinicalText(
          context,
          'هذا الملف ليس صورة قابلة للمعاينة. استخدم زر التحميل.',
          'This file is not previewable. Use Download.',
        ),
        icon: FluentIcons.document,
      );
    }

    if (!context.mounted) return;
    await showAppDialog<void>(
      context: context,
      title: attachment.title,
      icon: FluentIcons.picture,
      maxWidth: 760,
      content: SizedBox(height: 520, child: Center(child: preview)),
      actions: [
        Builder(
          builder: (dialogContext) => AppButton.secondary(
            label: l10n.close,
            onPressed: () => Navigator.of(dialogContext).pop(),
          ),
        ),
      ],
    );
  }

  Future<void> _deleteAttachment(
    BuildContext context,
    WidgetRef ref,
    ClinicalAttachmentModel attachment,
  ) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await ConfirmDialog.show(
      context: context,
      title: l10n.archive,
      message: _clinicalText(
        context,
        'هل تريد أرشفة هذا الملف؟ سيبقى السجل محفوظاً للتدقيق.',
        'Archive this file? The record remains available for audit.',
      ),
      confirmLabel: l10n.archive,
      destructive: true,
    );
    if (!confirmed) return;
    final deleted = await ref
        .read(dentalChartFormControllerProvider.notifier)
        .deleteAttachment(attachment);
    if (!context.mounted) return;
    if (deleted) {
      ref.invalidate(
        clinicalAttachmentsProvider(
          ClinicalAttachmentsQuery(patientUuid: attachment.patientUuid),
        ),
      );
    }
    await AppToast.show(
      context,
      title: deleted ? l10n.archived : l10n.operationFailed,
      message: deleted
          ? null
          : ref.read(dentalChartFormControllerProvider).errorMessage,
      type: deleted ? AppToastType.success : AppToastType.error,
    );
  }

  Future<void> _downloadAttachment(
    BuildContext context,
    ClinicalAttachmentModel attachment,
  ) async {
    final l10n = AppLocalizations.of(context);
    try {
      final container = ProviderScope.containerOf(context, listen: false);
      final file = await container
          .read(dentalChartRepositoryProvider)
          .downloadAttachment(attachment.uuid);
      final saved = await FileDownloadService.save(file);
      if (!context.mounted) return;
      await AppToast.show(
        context,
        title: saved ? l10n.downloadSaved : l10n.operationFailed,
        message: saved ? file.filename : null,
        type: saved ? AppToastType.success : AppToastType.error,
      );
    } catch (error) {
      if (!context.mounted) return;
      await AppToast.show(
        context,
        title: l10n.operationFailed,
        message: error.toString(),
        type: AppToastType.error,
      );
    }
  }
}

class PatientPrescriptionsTab extends ConsumerWidget {
  const PatientPrescriptionsTab({required this.patient, super.key});

  final PatientModel patient;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final auth = ref.watch(authControllerProvider);
    final query = ClinicalPrescriptionsQuery(patientUuid: patient.uuid);
    final prescriptions = ref.watch(clinicalPrescriptionsProvider(query));

    if (!auth.hasPermission(PermissionKeys.dentalChartView)) {
      return AppEmptyState(
        title: l10n.accessDeniedTitle,
        message: l10n.accessDeniedMessage,
        icon: FluentIcons.blocked,
      );
    }

    return _ClinicalTabScaffold(
      title: l10n.prescriptions,
      onRefresh: () => ref.invalidate(clinicalPrescriptionsProvider(query)),
      child: prescriptions.when(
        loading: () => AppTable<ClinicalPrescriptionModel>(
          loading: true,
          rows: const [],
          columns: _prescriptionColumns(context, ref, auth),
        ),
        error: (error, _) => AppEmptyState(
          title: l10n.operationFailed,
          message: error.toString(),
          icon: FluentIcons.error,
          actionLabel: l10n.retry,
          onActionPressed: () =>
              ref.invalidate(clinicalPrescriptionsProvider(query)),
        ),
        data: (rows) => SingleChildScrollView(
          child: AppTable<ClinicalPrescriptionModel>(
            rows: rows,
            columns: _prescriptionColumns(context, ref, auth),
            emptyState: AppEmptyState(
              title: l10n.prescriptions,
              message: l10n.clinicalPrescriptionsEmpty,
              icon: FluentIcons.page,
            ),
          ),
        ),
      ),
    );
  }

  List<AppTableColumn<ClinicalPrescriptionModel>> _prescriptionColumns(
    BuildContext context,
    WidgetRef ref,
    AuthState auth,
  ) {
    final l10n = AppLocalizations.of(context);
    final canManage = auth.hasPermission(
      PermissionKeys.clinicalPrescriptionsManage,
    );

    return [
      AppTableColumn(
        label: l10n.date,
        flex: 2,
        cellBuilder: (_, prescription) => Text(_date(prescription.issuedAt)),
      ),
      AppTableColumn(
        label: l10n.number,
        flex: 2,
        cellBuilder: (_, prescription) =>
            Text(_dash(prescription.prescriptionNumber)),
      ),
      AppTableColumn(
        label: l10n.status,
        cellBuilder: (context, prescription) => AppStatusChip(
          label: localizedCodeLabel(context, prescription.status),
        ),
      ),
      AppTableColumn(
        label: l10n.doctor,
        cellBuilder: (_, prescription) => Text(
          displayNamedReference(
            l10n.doctor,
            prescription.doctorId,
            prescription.doctorName,
          ),
        ),
      ),
      AppTableColumn(
        label: l10n.tooth,
        cellBuilder: (_, prescription) => Text(_dash(prescription.toothNumber)),
      ),
      AppTableColumn(
        label: l10n.items,
        flex: 3,
        cellBuilder: (_, prescription) => Text(
          _itemsSummary(prescription.items),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      if (canManage)
        AppTableColumn(
          label: l10n.actions,
          width: 170,
          cellBuilder: (context, prescription) => Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              AppButton.secondary(
                label: l10n.edit,
                icon: FluentIcons.edit,
                compact: true,
                onPressed: () =>
                    _showPrescriptionEditDialog(context, ref, prescription),
              ),
              AppButton.danger(
                label: l10n.archive,
                icon: FluentIcons.blocked,
                compact: true,
                onPressed: () =>
                    _deletePrescription(context, ref, prescription),
              ),
            ],
          ),
        ),
    ];
  }

  Future<void> _deletePrescription(
    BuildContext context,
    WidgetRef ref,
    ClinicalPrescriptionModel prescription,
  ) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await ConfirmDialog.show(
      context: context,
      title: l10n.archive,
      message: prescription.prescriptionNumber ?? l10n.prescription,
      confirmLabel: l10n.archive,
      destructive: true,
    );
    if (!confirmed) return;

    final deleted = await ref
        .read(dentalChartFormControllerProvider.notifier)
        .deletePrescription(prescription);
    if (!context.mounted) return;
    if (deleted) {
      ref.invalidate(
        clinicalPrescriptionsProvider(
          ClinicalPrescriptionsQuery(patientUuid: patient.uuid),
        ),
      );
    }
    await AppToast.show(
      context,
      title: deleted ? l10n.archived : l10n.operationFailed,
      message: deleted
          ? null
          : ref.read(dentalChartFormControllerProvider).errorMessage,
      type: deleted ? AppToastType.success : AppToastType.error,
    );
  }
}

class PatientClinicalLabWorksTab extends ConsumerWidget {
  const PatientClinicalLabWorksTab({required this.patient, super.key});

  final PatientModel patient;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final auth = ref.watch(authControllerProvider);
    final query = ClinicalLabCasesQuery(patientUuid: patient.uuid);
    final labCases = ref.watch(clinicalLabCasesProvider(query));

    if (!auth.hasPermission(PermissionKeys.dentalChartView)) {
      return AppEmptyState(
        title: l10n.accessDeniedTitle,
        message: l10n.accessDeniedMessage,
        icon: FluentIcons.blocked,
      );
    }

    return _ClinicalTabScaffold(
      title: l10n.labWorks,
      onRefresh: () => ref.invalidate(clinicalLabCasesProvider(query)),
      child: labCases.when(
        loading: () => AppTable<ClinicalLabCaseModel>(
          loading: true,
          rows: const [],
          columns: _labColumns(context, ref, auth),
        ),
        error: (error, _) => AppEmptyState(
          title: l10n.operationFailed,
          message: error.toString(),
          icon: FluentIcons.error,
          actionLabel: l10n.retry,
          onActionPressed: () =>
              ref.invalidate(clinicalLabCasesProvider(query)),
        ),
        data: (rows) => SingleChildScrollView(
          child: AppTable<ClinicalLabCaseModel>(
            rows: rows,
            columns: _labColumns(context, ref, auth),
            emptyState: AppEmptyState(
              title: l10n.labWorks,
              message: l10n.clinicalLabCasesEmpty,
              icon: FluentIcons.test_beaker,
            ),
          ),
        ),
      ),
    );
  }

  List<AppTableColumn<ClinicalLabCaseModel>> _labColumns(
    BuildContext context,
    WidgetRef ref,
    AuthState auth,
  ) {
    final l10n = AppLocalizations.of(context);
    final canManage = auth.hasPermission(PermissionKeys.clinicalLabCasesManage);

    return [
      AppTableColumn(
        label: l10n.workType,
        flex: 2,
        cellBuilder: (_, labCase) => Text(
          labCase.serviceName ?? labCase.workType,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      AppTableColumn(
        label: l10n.status,
        cellBuilder: (context, labCase) =>
            AppStatusChip(label: localizedCodeLabel(context, labCase.status)),
      ),
      AppTableColumn(
        label: l10n.tooth,
        cellBuilder: (_, labCase) => Text(
          labCase.toothNumbers.isEmpty
              ? _dash(labCase.toothNumber)
              : labCase.toothNumbers.join(', '),
        ),
      ),
      AppTableColumn(
        label: l10n.surface,
        cellBuilder: (context, labCase) => Text(
          labCase.surface == null || labCase.surface!.isEmpty
              ? '-'
              : _surfaceLabel(context, labCase.surface!),
        ),
      ),
      AppTableColumn(
        label: l10n.dueDate,
        flex: 2,
        cellBuilder: (_, labCase) => Text(_date(labCase.dueAt)),
      ),
      AppTableColumn(
        label: l10n.cost,
        cellBuilder: (_, labCase) => Text(_money(labCase.cost)),
      ),
      if (canManage)
        AppTableColumn(
          label: l10n.actions,
          width: 170,
          cellBuilder: (context, labCase) => Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              AppButton.secondary(
                label: l10n.edit,
                icon: FluentIcons.edit,
                compact: true,
                onPressed: () => _showLabCaseEditDialog(context, ref, labCase),
              ),
              AppButton.danger(
                label: l10n.archive,
                icon: FluentIcons.blocked,
                compact: true,
                onPressed: () => _deleteLabCase(context, ref, labCase),
              ),
            ],
          ),
        ),
    ];
  }

  Future<void> _deleteLabCase(
    BuildContext context,
    WidgetRef ref,
    ClinicalLabCaseModel labCase,
  ) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await ConfirmDialog.show(
      context: context,
      title: l10n.archive,
      message: labCase.workType,
      confirmLabel: l10n.archive,
      destructive: true,
    );
    if (!confirmed) return;

    final deleted = await ref
        .read(dentalChartFormControllerProvider.notifier)
        .deleteLabCase(labCase);
    if (!context.mounted) return;
    if (deleted) {
      ref.invalidate(
        clinicalLabCasesProvider(
          ClinicalLabCasesQuery(patientUuid: patient.uuid),
        ),
      );
    }
    await AppToast.show(
      context,
      title: deleted ? l10n.archived : l10n.operationFailed,
      message: deleted
          ? null
          : ref.read(dentalChartFormControllerProvider).errorMessage,
      type: deleted ? AppToastType.success : AppToastType.error,
    );
  }
}

class PatientConsentFormsTab extends ConsumerWidget {
  const PatientConsentFormsTab({required this.patient, super.key});

  final PatientModel patient;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final auth = ref.watch(authControllerProvider);
    final consents = ref.watch(patientConsentsProvider(patient.uuid));
    final templates = ref.watch(consentTemplatesProvider);
    final templateRows = templates.maybeWhen(
      data: (rows) => rows,
      orElse: () => const <ConsentTemplateModel>[],
    );
    final canManage = auth.hasPermission(
      PermissionKeys.clinicalConsentFormsManage,
    );

    if (!auth.hasPermission(PermissionKeys.clinicalConsentFormsView)) {
      return AppEmptyState(
        title: l10n.accessDeniedTitle,
        message: l10n.accessDeniedMessage,
        icon: FluentIcons.blocked,
      );
    }

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: Text(l10n.consentForms)),
              AppButton.secondary(
                label: l10n.refresh,
                icon: FluentIcons.refresh,
                compact: true,
                onPressed: () {
                  ref.invalidate(patientConsentsProvider(patient.uuid));
                  ref.invalidate(consentTemplatesProvider);
                },
              ),
              if (canManage) ...[
                const SizedBox(width: AppSpacing.sm),
                AppButton.primary(
                  label: l10n.createConsent,
                  icon: FluentIcons.add,
                  compact: true,
                  onPressed: templateRows.isEmpty
                      ? null
                      : () => showDialog<void>(
                          context: context,
                          barrierDismissible: false,
                          builder: (_) => _CreateConsentDialog(
                            patientUuid: patient.uuid,
                            templates: templateRows,
                          ),
                        ),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Expanded(
            child: consents.when(
              loading: () => AppTable<PatientConsentModel>(
                loading: true,
                rows: const [],
                columns: _consentColumns(context),
              ),
              error: (error, _) => AppEmptyState(
                title: l10n.operationFailed,
                message: error.toString(),
                icon: FluentIcons.error,
                actionLabel: l10n.retry,
                onActionPressed: () =>
                    ref.invalidate(patientConsentsProvider(patient.uuid)),
              ),
              data: (rows) => Column(
                children: [
                  if (canManage && templateRows.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.md),
                      child: InfoBar(
                        title: Text(l10n.consentTemplates),
                        content: Text(l10n.consentTemplatesEmpty),
                        severity: InfoBarSeverity.warning,
                      ),
                    ),
                  Expanded(
                    child: SingleChildScrollView(
                      child: AppTable<PatientConsentModel>(
                        rows: rows,
                        columns: _consentColumns(context),
                        onRowPressed: (consent) => showDialog<void>(
                          context: context,
                          builder: (_) => _PatientConsentDialog(
                            consent: consent,
                            canManage: canManage,
                          ),
                        ),
                        emptyState: AppEmptyState(
                          title: l10n.consentForms,
                          message: l10n.consentFormsEmpty,
                          icon: FluentIcons.document,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<AppTableColumn<PatientConsentModel>> _consentColumns(
    BuildContext context,
  ) {
    final l10n = AppLocalizations.of(context);

    return [
      AppTableColumn(
        label: l10n.title,
        flex: 3,
        cellBuilder: (_, consent) =>
            Text(consent.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
      AppTableColumn(
        label: l10n.status,
        cellBuilder: (_, consent) =>
            AppStatusChip(label: _consentStatus(l10n, consent.status)),
      ),
      AppTableColumn(
        label: l10n.templateVersion,
        cellBuilder: (_, consent) => Text(_dash(consent.templateVersion)),
      ),
      AppTableColumn(
        label: l10n.signedAt,
        flex: 2,
        cellBuilder: (_, consent) => Text(_date(consent.signedAt)),
      ),
      AppTableColumn(
        label: l10n.revokedAt,
        flex: 2,
        cellBuilder: (_, consent) => Text(_date(consent.revokedAt)),
      ),
      AppTableColumn(
        label: l10n.pdf,
        cellBuilder: (_, consent) =>
            Text(consent.pdfReady ? l10n.downloadReady : '-'),
      ),
    ];
  }
}

Future<void> _showLabCaseEditDialog(
  BuildContext context,
  WidgetRef ref,
  ClinicalLabCaseModel labCase,
) async {
  final saved = await showClinicalLabCaseDialog(
    context: context,
    ref: ref,
    patientUuid: labCase.patientUuid,
    visitUuid: labCase.visitUuid,
    visitId: labCase.visitId,
    doctorId: labCase.doctorId,
    toothNumber: labCase.toothNumber,
    surface: labCase.surface,
    labCase: labCase,
  );

  if (saved != null) {
    ref.invalidate(
      clinicalLabCasesProvider(
        ClinicalLabCasesQuery(patientUuid: labCase.patientUuid),
      ),
    );
  }
}

Future<void> _showPrescriptionEditDialog(
  BuildContext context,
  WidgetRef ref,
  ClinicalPrescriptionModel prescription,
) async {
  final l10n = AppLocalizations.of(context);
  final diagnosis = TextEditingController(text: prescription.diagnosis ?? '');
  final instructions = TextEditingController(
    text: prescription.instructions ?? '',
  );
  final firstItem = prescription.items.firstOrNull;
  final medication = TextEditingController(
    text: firstItem?.medicationName ?? '',
  );
  final dosage = TextEditingController(text: firstItem?.dosage ?? '');
  final frequency = TextEditingController(text: firstItem?.frequency ?? '');
  final duration = TextEditingController(text: firstItem?.duration ?? '');
  var status = prescription.status;

  await showAppDialog<void>(
    context: context,
    title: l10n.prescription,
    icon: FluentIcons.medical,
    maxWidth: 560,
    content: StatefulBuilder(
      builder: (context, setState) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppTextField(label: l10n.diagnosis, controller: diagnosis),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: AppTextField(
                  label: l10n.medication,
                  controller: medication,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: AppTextField(label: l10n.dosage, controller: dosage),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: AppTextField(
                  label: l10n.frequency,
                  controller: frequency,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: AppTextField(label: l10n.duration, controller: duration),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          InfoLabel(
            label: l10n.status,
            child: ComboBox<String>(
              value: status,
              isExpanded: true,
              items: [
                ComboBoxItem(value: 'active', child: Text(l10n.active)),
                ComboBoxItem(value: 'completed', child: Text(l10n.completed)),
                ComboBoxItem(value: 'cancelled', child: Text(l10n.cancelled)),
              ],
              onChanged: (value) =>
                  setState(() => status = value ?? prescription.status),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          AppTextField(
            label: l10n.instructions,
            controller: instructions,
            maxLines: 3,
          ),
        ],
      ),
    ),
    actions: [
      Builder(
        builder: (dialogContext) => AppButton.secondary(
          label: l10n.cancel,
          onPressed: () => Navigator.of(dialogContext).pop(),
        ),
      ),
      Builder(
        builder: (dialogContext) => _ClinicalSavingButton(
          label: l10n.save,
          onPressed: () async {
            final saved = await ref
                .read(dentalChartFormControllerProvider.notifier)
                .updatePrescription(
                  ClinicalPrescriptionModel(
                    uuid: prescription.uuid,
                    patientUuid: prescription.patientUuid,
                    prescriptionNumber: prescription.prescriptionNumber,
                    toothNumber: prescription.toothNumber,
                    dentitionType: prescription.dentitionType,
                    surface: prescription.surface,
                    visitId: prescription.visitId,
                    visitUuid: prescription.visitUuid,
                    doctorId: prescription.doctorId,
                    diagnosis: _emptyToNull(diagnosis.text),
                    instructions: _emptyToNull(instructions.text),
                    status: status,
                    issuedAt: prescription.issuedAt,
                    expiresAt: prescription.expiresAt,
                    notes: prescription.notes,
                    syncVersion: prescription.syncVersion,
                    createdAt: prescription.createdAt,
                    items: [
                      ClinicalPrescriptionItemModel(
                        uuid: firstItem?.uuid ?? '',
                        clinicalPrescriptionUuid: prescription.uuid,
                        medicationName: medication.text.trim(),
                        dosage: _emptyToNull(dosage.text),
                        frequency: _emptyToNull(frequency.text),
                        duration: _emptyToNull(duration.text),
                        quantity: firstItem?.quantity,
                        instructions: firstItem?.instructions,
                        syncVersion: firstItem?.syncVersion ?? 1,
                        createdAt: firstItem?.createdAt,
                        updatedAt: DateTime.now(),
                      ),
                    ],
                  ),
                );
            if (saved != null && dialogContext.mounted) {
              ref.invalidate(
                clinicalPrescriptionsProvider(
                  ClinicalPrescriptionsQuery(
                    patientUuid: prescription.patientUuid,
                  ),
                ),
              );
              Navigator.of(dialogContext).pop();
            }
          },
        ),
      ),
    ],
  );

  diagnosis.dispose();
  instructions.dispose();
  medication.dispose();
  dosage.dispose();
  frequency.dispose();
  duration.dispose();
}

class _ClinicalSavingButton extends StatefulWidget {
  const _ClinicalSavingButton({required this.label, required this.onPressed});

  final String label;
  final Future<void> Function() onPressed;

  @override
  State<_ClinicalSavingButton> createState() => _ClinicalSavingButtonState();
}

class _ClinicalSavingButtonState extends State<_ClinicalSavingButton> {
  bool _saving = false;

  @override
  Widget build(BuildContext context) {
    return AppButton.primary(
      label: widget.label,
      onPressed: _saving
          ? null
          : () async {
              setState(() => _saving = true);
              try {
                await widget.onPressed();
              } finally {
                if (mounted) setState(() => _saving = false);
              }
            },
    );
  }
}

class _CreateConsentDialog extends ConsumerStatefulWidget {
  const _CreateConsentDialog({
    required this.patientUuid,
    required this.templates,
  });

  final String patientUuid;
  final List<ConsentTemplateModel> templates;

  @override
  ConsumerState<_CreateConsentDialog> createState() =>
      _CreateConsentDialogState();
}

class _CreateConsentDialogState extends ConsumerState<_CreateConsentDialog> {
  final _notesController = TextEditingController();
  ConsentTemplateModel? _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.templates.isEmpty ? null : widget.templates.first;
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(dentalChartFormControllerProvider);

    return AppDialog(
      title: l10n.createConsent,
      icon: FluentIcons.document,
      maxWidth: 620,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (state.errorMessage != null) ...[
            InfoBar(
              title: Text(l10n.operationFailed),
              content: Text(state.errorMessage!),
              severity: InfoBarSeverity.error,
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          AppDropdownField<ConsentTemplateModel>(
            label: l10n.selectConsentTemplate,
            value: _selected,
            items: widget.templates,
            itemLabel: (template) => '${template.title} (${template.version})',
            onChanged: (value) => setState(() => _selected = value),
          ),
          if (_selected?.description?.isNotEmpty ?? false) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(_selected!.description!),
          ],
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            label: l10n.notes,
            controller: _notesController,
            maxLines: 3,
          ),
        ],
      ),
      actions: [
        AppButton.secondary(
          label: l10n.cancel,
          onPressed: state.isSaving
              ? null
              : () => Navigator.of(context, rootNavigator: true).pop(),
        ),
        AppButton.primary(
          label: l10n.createConsent,
          icon: FluentIcons.save,
          onPressed: state.isSaving || _selected == null ? null : _save,
        ),
      ],
    );
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final saved = await ref
        .read(dentalChartFormControllerProvider.notifier)
        .createPatientConsent(
          patientUuid: widget.patientUuid,
          templateUuid: _selected!.uuid,
          notes: _notesController.text.trim().isEmpty
              ? null
              : _notesController.text.trim(),
        );
    if (!mounted) return;
    await AppToast.show(
      context,
      title: saved == null ? l10n.operationFailed : l10n.consentCreated,
      message: saved == null
          ? ref.read(dentalChartFormControllerProvider).errorMessage
          : null,
      type: saved == null ? AppToastType.error : AppToastType.success,
    );
    if (saved != null && mounted) {
      Navigator.of(context, rootNavigator: true).pop();
    }
  }
}

class _PatientConsentDialog extends ConsumerWidget {
  const _PatientConsentDialog({required this.consent, required this.canManage});

  final PatientConsentModel consent;
  final bool canManage;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(dentalChartFormControllerProvider);

    return AppDialog(
      title: consent.title,
      icon: FluentIcons.document,
      maxWidth: 720,
      content: SizedBox(
        height: 520,
        child: ListView(
          children: [
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                AppStatusChip(label: _consentStatus(l10n, consent.status)),
                AppStatusChip(
                  label:
                      '${l10n.templateVersion}: ${_dash(consent.templateVersion)}',
                ),
                if (consent.signatureMethod != null)
                  AppStatusChip(label: consent.signatureMethod!),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            _DetailLine(label: l10n.signedAt, value: _date(consent.signedAt)),
            _DetailLine(label: l10n.revokedAt, value: _date(consent.revokedAt)),
            if (consent.notes?.isNotEmpty ?? false)
              _DetailLine(label: l10n.notes, value: consent.notes!),
            const SizedBox(height: AppSpacing.md),
            Text(consent.body),
          ],
        ),
      ),
      actions: [
        AppButton.secondary(
          label: l10n.cancel,
          onPressed: state.isSaving
              ? null
              : () => Navigator.of(context, rootNavigator: true).pop(),
        ),
        AppButton.secondary(
          label: l10n.printConsentPdf,
          icon: FluentIcons.print,
          onPressed: state.isSaving ? null : () => _print(context, ref),
        ),
        if (canManage && !consent.isSigned && !consent.isRevoked)
          AppButton.primary(
            label: l10n.recordPaperSignature,
            icon: FluentIcons.edit,
            onPressed: state.isSaving
                ? null
                : () => _recordSignature(context, ref),
          ),
        if (canManage && !consent.isRevoked)
          AppButton(
            label: l10n.revokeConsent,
            icon: FluentIcons.blocked,
            variant: AppButtonVariant.danger,
            onPressed: state.isSaving ? null : () => _revoke(context, ref),
          ),
      ],
    );
  }

  Future<void> _print(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final file = await ref
        .read(dentalChartFormControllerProvider.notifier)
        .patientConsentPdf(consent);
    if (!context.mounted) return;
    if (file == null) {
      await AppToast.show(
        context,
        title: l10n.operationFailed,
        message: ref.read(dentalChartFormControllerProvider).errorMessage,
        type: AppToastType.error,
      );
      return;
    }
    await PdfPrintService.printExport(file);
  }

  Future<void> _recordSignature(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final result = await showDialog<_SignatureCaptureResult>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _SignatureCaptureDialog(consent: consent),
    );
    if (result == null) return;
    final saved = await ref
        .read(dentalChartFormControllerProvider.notifier)
        .recordConsentSignature(
          consent,
          signerName: result.signerName,
          signaturePayload: result.signaturePayload,
        );
    if (!context.mounted) return;
    await AppToast.show(
      context,
      title: saved == null ? l10n.operationFailed : l10n.consentUpdated,
      message: saved == null
          ? ref.read(dentalChartFormControllerProvider).errorMessage
          : null,
      type: saved == null ? AppToastType.error : AppToastType.success,
    );
    if (saved != null && context.mounted) {
      Navigator.of(context, rootNavigator: true).pop();
    }
  }

  Future<void> _revoke(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await ConfirmDialog.show(
      context: context,
      title: l10n.revokeConsent,
      message: l10n.revokeConsent,
      confirmLabel: l10n.revokeConsent,
      destructive: true,
    );
    if (!confirmed) return;
    final saved = await ref
        .read(dentalChartFormControllerProvider.notifier)
        .revokePatientConsent(consent);
    if (!context.mounted) return;
    await AppToast.show(
      context,
      title: saved == null ? l10n.operationFailed : l10n.consentUpdated,
      message: saved == null
          ? ref.read(dentalChartFormControllerProvider).errorMessage
          : null,
      type: saved == null ? AppToastType.error : AppToastType.success,
    );
    if (saved != null && context.mounted) {
      Navigator.of(context, rootNavigator: true).pop();
    }
  }
}

class _SignatureCaptureResult {
  const _SignatureCaptureResult({
    required this.signerName,
    required this.signaturePayload,
  });

  final String signerName;
  final Map<String, Object?> signaturePayload;
}

class _SignatureCaptureDialog extends StatefulWidget {
  const _SignatureCaptureDialog({required this.consent});

  final PatientConsentModel consent;

  @override
  State<_SignatureCaptureDialog> createState() =>
      _SignatureCaptureDialogState();
}

class _SignatureCaptureDialogState extends State<_SignatureCaptureDialog> {
  final _signerController = TextEditingController();
  final _padKey = GlobalKey();
  final _strokes = <List<Offset>>[];
  String? _error;

  @override
  void dispose() {
    _signerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = FluentTheme.of(context);

    return AppDialog(
      title: l10n.recordPaperSignature,
      icon: FluentIcons.edit,
      maxWidth: 620,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppTextField(label: l10n.signerName, controller: _signerController),
          const SizedBox(height: AppSpacing.md),
          InfoLabel(
            label: l10n.signature,
            child: Container(
              key: _padKey,
              height: 220,
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(
                  color: theme.resources.cardStrokeColorDefault,
                ),
              ),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onPanStart: (details) => _startStroke(context, details),
                onPanUpdate: (details) => _appendPoint(context, details),
                child: CustomPaint(
                  painter: _SignaturePainter(_strokes),
                  child: const SizedBox.expand(),
                ),
              ),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              _error!,
              style: theme.typography.caption?.copyWith(color: Colors.red),
            ),
          ],
        ],
      ),
      actions: [
        AppButton.secondary(
          label: l10n.cancel,
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
        ),
        AppButton.secondary(
          label: l10n.clear,
          icon: FluentIcons.clear,
          onPressed: _strokes.isEmpty
              ? null
              : () => setState(() {
                  _strokes.clear();
                  _error = null;
                }),
        ),
        AppButton.primary(
          label: l10n.save,
          icon: FluentIcons.save,
          onPressed: _save,
        ),
      ],
    );
  }

  void _startStroke(BuildContext context, DragStartDetails details) {
    final box = _signatureBox();
    if (box == null) return;
    setState(() {
      _error = null;
      _strokes.add([box.globalToLocal(details.globalPosition)]);
    });
  }

  void _appendPoint(BuildContext context, DragUpdateDetails details) {
    if (_strokes.isEmpty) return;
    final box = _signatureBox();
    if (box == null) return;
    setState(
      () => _strokes.last.add(box.globalToLocal(details.globalPosition)),
    );
  }

  void _save() {
    final l10n = AppLocalizations.of(context);
    final signerName = _signerController.text.trim();
    if (signerName.isEmpty || _strokes.every((stroke) => stroke.length < 2)) {
      setState(() => _error = l10n.signatureCaptureUnavailable);
      return;
    }
    final size = _signatureBox()?.size ?? const Size(1, 1);

    Navigator.of(context, rootNavigator: true).pop(
      _SignatureCaptureResult(
        signerName: signerName,
        signaturePayload: {
          'strokes': _strokes
              .where((stroke) => stroke.length > 1)
              .map(
                (stroke) => stroke
                    .map(
                      (point) => {
                        'x': (point.dx / size.width).clamp(0.0, 1.0),
                        'y': (point.dy / size.height).clamp(0.0, 1.0),
                      },
                    )
                    .toList(),
              )
              .toList(),
        },
      ),
    );
  }

  RenderBox? _signatureBox() {
    return _padKey.currentContext?.findRenderObject() as RenderBox?;
  }
}

class _SignaturePainter extends CustomPainter {
  const _SignaturePainter(this.strokes);

  final List<List<Offset>> strokes;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.black
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    for (final stroke in strokes) {
      if (stroke.length < 2) continue;
      final path = Path()..moveTo(stroke.first.dx, stroke.first.dy);
      for (final point in stroke.skip(1)) {
        path.lineTo(point.dx, point.dy);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _SignaturePainter oldDelegate) {
    return oldDelegate.strokes != strokes;
  }
}

class _DetailLine extends StatelessWidget {
  const _DetailLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xxs),
      child: Text('$label: $value'),
    );
  }
}

class _ClinicalTabScaffold extends StatelessWidget {
  const _ClinicalTabScaffold({
    required this.title,
    required this.onRefresh,
    required this.child,
    this.actions = const [],
  });

  final String title;
  final VoidCallback onRefresh;
  final Widget child;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: Text(title)),
              ...actions,
              if (actions.isNotEmpty) const SizedBox(width: AppSpacing.sm),
              AppButton.secondary(
                label: l10n.refresh,
                icon: FluentIcons.refresh,
                compact: true,
                onPressed: onRefresh,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Expanded(child: child),
        ],
      ),
    );
  }
}

String _dash(String? value) {
  return value == null || value.isEmpty ? '-' : value;
}

String _date(DateTime? date) {
  return date == null ? '-' : date.toLocal().toString().split(' ').first;
}

String _money(double value) {
  return value.toStringAsFixed(2);
}

String _clinicalText(BuildContext context, String ar, String en) {
  return AppLocalizations.of(context).localeName == 'ar' ? ar : en;
}

const _clinicalSurfaces = [
  'occlusal',
  'mesial',
  'distal',
  'buccal',
  'lingual',
  'cervical',
  'root',
];

String _surfaceLabel(BuildContext context, String surface) {
  final ar = AppLocalizations.of(context).localeName == 'ar';
  if (ar) {
    return switch (surface) {
      'occlusal' => 'إطباقي',
      'mesial' => 'أنسي',
      'distal' => 'وحشي',
      'buccal' => 'دهليزي',
      'lingual' => 'لساني',
      'cervical' => 'عنقي',
      'root' => 'الجذر',
      _ => surface,
    };
  }
  return switch (surface) {
    'occlusal' => ar ? 'إطباقي' : 'Occlusal',
    'mesial' => ar ? 'أنسي' : 'Mesial',
    'distal' => ar ? 'وحشي' : 'Distal',
    'buccal' => ar ? 'دهليزي' : 'Buccal',
    'lingual' => ar ? 'لساني' : 'Lingual',
    'cervical' => ar ? 'عنقي' : 'Cervical',
    'root' => ar ? 'الجذر' : 'Root',
    _ => surface,
  };
}

bool _sameDay(DateTime? left, DateTime? right) {
  if (left == null || right == null) return false;
  final local = left.toLocal();
  return local.year == right.year &&
      local.month == right.month &&
      local.day == right.day;
}

String? _emptyToNull(String value) {
  final trimmed = value.trim();
  return trimmed.isEmpty ? null : trimmed;
}

String _consentStatus(AppLocalizations l10n, String status) {
  return switch (status) {
    'signed' => l10n.consentSigned,
    'revoked' => l10n.consentRevoked,
    _ => l10n.consentUnsigned,
  };
}

String _itemsSummary(List<ClinicalPrescriptionItemModel> items) {
  if (items.isEmpty) {
    return '-';
  }

  return items
      .map((item) {
        final parts = [
          item.medicationName,
          item.dosage,
          item.frequency,
          item.duration,
        ].whereType<String>().where((part) => part.isNotEmpty).toList();
        return parts.join(' ');
      })
      .where((part) => part.isNotEmpty)
      .join(', ');
}
