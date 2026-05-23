import 'package:file_selector/file_selector.dart';
import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mime/mime.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/providers/reference_selector_providers.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_date_time_pickers.dart';
import '../../../../shared/widgets/app_dialog.dart';
import '../../../../shared/widgets/app_form_fields.dart';
import '../../../../shared/widgets/app_toast.dart';
import '../../../accounting/data/models/service_catalog_item_model.dart';
import '../../../inventory/data/models/inventory_models.dart';
import '../../data/models/dental_chart_clinical_models.dart';
import '../providers/dental_chart_providers.dart';

Future<ClinicalAttachmentModel?> showClinicalAttachmentDialog({
  required BuildContext context,
  required WidgetRef ref,
  required String patientUuid,
  required String visitUuid,
  int? visitId,
  String? toothNumber,
  String? surface,
}) {
  return showDialog<ClinicalAttachmentModel?>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _ClinicalAttachmentDialog(
      patientUuid: patientUuid,
      visitId: visitId,
      visitUuid: visitUuid,
      toothNumber: toothNumber,
      surface: surface,
    ),
  );
}

Future<ClinicalPrescriptionModel?> showClinicalPrescriptionDialog({
  required BuildContext context,
  required WidgetRef ref,
  required String patientUuid,
  required String visitUuid,
  int? visitId,
  int? doctorId,
  String? toothNumber,
  String? surface,
  String? diagnosis,
}) {
  return showDialog<ClinicalPrescriptionModel?>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _ClinicalPrescriptionDialog(
      patientUuid: patientUuid,
      visitId: visitId,
      visitUuid: visitUuid,
      doctorId: doctorId,
      toothNumber: toothNumber,
      surface: surface,
      diagnosis: diagnosis,
    ),
  );
}

Future<ClinicalLabCaseModel?> showClinicalLabCaseDialog({
  required BuildContext context,
  required WidgetRef ref,
  required String patientUuid,
  String? visitUuid,
  int? visitId,
  int? doctorId,
  String? toothNumber,
  String? surface,
  int? serviceId,
  String? serviceName,
  int? dentalChartItemId,
  String? dentalChartItemUuid,
  int? treatmentPlanId,
  String? treatmentPlanUuid,
  int? treatmentPlanItemId,
  String? treatmentPlanItemUuid,
  String? initialWorkType,
  ClinicalLabCaseModel? labCase,
}) {
  return showDialog<ClinicalLabCaseModel?>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _ClinicalLabCaseDialog(
      patientUuid: patientUuid,
      visitId: visitId,
      visitUuid: visitUuid,
      doctorId: doctorId,
      toothNumber: toothNumber,
      surface: surface,
      serviceId: serviceId,
      serviceName: serviceName,
      dentalChartItemId: dentalChartItemId,
      dentalChartItemUuid: dentalChartItemUuid,
      treatmentPlanId: treatmentPlanId,
      treatmentPlanUuid: treatmentPlanUuid,
      treatmentPlanItemId: treatmentPlanItemId,
      treatmentPlanItemUuid: treatmentPlanItemUuid,
      initialWorkType: initialWorkType,
      labCase: labCase,
    ),
  );
}

Future<ClinicalNoteModel?> showClinicalNoteDialog({
  required BuildContext context,
  required WidgetRef ref,
  required String patientUuid,
  required String visitUuid,
  int? visitId,
  String? toothNumber,
  String? surface,
  String? initialTitle,
  String? initialBody,
}) {
  return showDialog<ClinicalNoteModel?>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _ClinicalNoteDialog(
      patientUuid: patientUuid,
      visitId: visitId,
      visitUuid: visitUuid,
      toothNumber: toothNumber,
      surface: surface,
      initialTitle: initialTitle,
      initialBody: initialBody,
    ),
  );
}

class _ClinicalAttachmentDialog extends ConsumerStatefulWidget {
  const _ClinicalAttachmentDialog({
    required this.patientUuid,
    required this.visitUuid,
    this.visitId,
    this.toothNumber,
    this.surface,
  });

  final String patientUuid;
  final int? visitId;
  final String visitUuid;
  final String? toothNumber;
  final String? surface;

  @override
  ConsumerState<_ClinicalAttachmentDialog> createState() =>
      _ClinicalAttachmentDialogState();
}

class _ClinicalAttachmentDialogState
    extends ConsumerState<_ClinicalAttachmentDialog> {
  final _titleController = TextEditingController();
  final _categoryController = TextEditingController();
  final _notesController = TextEditingController();
  XFile? _selectedFile;
  String _type = 'image';

  @override
  void dispose() {
    _titleController.dispose();
    _categoryController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(dentalChartFormControllerProvider);

    return AppDialog(
      title: l10n.addImageXray,
      icon: FluentIcons.photo2,
      maxWidth: 620,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (state.errorMessage != null) ...[
            InfoBar(
              title: Text(l10n.operationFailed),
              content: Text(state.errorMessage!),
              severity: InfoBarSeverity.error,
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          ComboBox<String>(
            value: _type,
            isExpanded: true,
            items: [
              ComboBoxItem(value: 'image', child: Text(l10n.image)),
              ComboBoxItem(value: 'xray', child: Text(l10n.xray)),
            ],
            onChanged: (value) => setState(() => _type = value ?? 'image'),
          ),
          const SizedBox(height: AppSpacing.sm),
          AppTextField(label: l10n.title, controller: _titleController),
          const SizedBox(height: AppSpacing.sm),
          AppTextField(label: l10n.category, controller: _categoryController),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(child: Text(_selectedFile?.name ?? l10n.noDataMessage)),
              AppButton.secondary(
                label: l10n.uploadFile,
                icon: FluentIcons.folder_open,
                compact: true,
                onPressed: _chooseFile,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          AppTextField(
            label: l10n.notes,
            controller: _notesController,
            maxLines: 2,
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
          label: l10n.save,
          icon: FluentIcons.save,
          onPressed: state.isSaving ? null : _save,
        ),
      ],
    );
  }

  Future<void> _chooseFile() async {
    final file = await openFile(
      acceptedTypeGroups: [
        XTypeGroup(
          label: AppLocalizations.of(context).clinicalFiles,
          extensions: const ['jpg', 'jpeg', 'png', 'webp', 'pdf', 'dcm'],
        ),
      ],
    );
    if (file == null) {
      return;
    }

    setState(() {
      _selectedFile = file;
      if (_titleController.text.trim().isEmpty) {
        _titleController.text = file.name;
      }
    });
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final file = _selectedFile;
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
            patientUuid: widget.patientUuid,
            type: _type,
            title: _titleController.text.trim().isEmpty
                ? file.name
                : _titleController.text.trim(),
            toothNumber: _nullIfEmpty(widget.toothNumber),
            dentitionType: _dentitionForTooth(widget.toothNumber),
            surface: _nullIfEmpty(widget.surface),
            visitId: widget.visitId,
            visitUuid: widget.visitUuid,
            category: _nullIfEmpty(_categoryController.text),
            notes: _nullIfEmpty(_notesController.text),
            originalFilename: file.name,
            mimeType: lookupMimeType(file.path),
            fileSize: length,
            takenAt: DateTime.now(),
          ),
          filePath: file.path,
        );

    if (saved != null && mounted) {
      await AppToast.show(
        context,
        title: l10n.imagesAndXrays,
        type: AppToastType.success,
      );
      if (mounted) {
        Navigator.of(context, rootNavigator: true).pop(saved);
      }
    }
  }
}

class _ClinicalPrescriptionDialog extends ConsumerStatefulWidget {
  const _ClinicalPrescriptionDialog({
    required this.patientUuid,
    required this.visitUuid,
    this.visitId,
    this.doctorId,
    this.toothNumber,
    this.surface,
    this.diagnosis,
  });

  final String patientUuid;
  final int? visitId;
  final String visitUuid;
  final int? doctorId;
  final String? toothNumber;
  final String? surface;
  final String? diagnosis;

  @override
  ConsumerState<_ClinicalPrescriptionDialog> createState() =>
      _ClinicalPrescriptionDialogState();
}

class _ClinicalPrescriptionDialogState
    extends ConsumerState<_ClinicalPrescriptionDialog> {
  final _diagnosisController = TextEditingController();
  final _instructionsController = TextEditingController();
  final _medicationController = TextEditingController();
  final _dosageController = TextEditingController();
  final _frequencyController = TextEditingController();
  final _durationController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _diagnosisController.text = widget.diagnosis ?? '';
  }

  @override
  void dispose() {
    _diagnosisController.dispose();
    _instructionsController.dispose();
    _medicationController.dispose();
    _dosageController.dispose();
    _frequencyController.dispose();
    _durationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(dentalChartFormControllerProvider);

    return AppDialog(
      title: l10n.addPrescription,
      icon: FluentIcons.edit_note,
      maxWidth: 620,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (state.errorMessage != null) ...[
            InfoBar(
              title: Text(l10n.operationFailed),
              content: Text(state.errorMessage!),
              severity: InfoBarSeverity.error,
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          AppTextField(
            label: l10n.diagnosis,
            controller: _diagnosisController,
            maxLines: 2,
          ),
          const SizedBox(height: AppSpacing.sm),
          AppTextField(
            label: l10n.medication,
            controller: _medicationController,
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              SizedBox(
                width: 180,
                child: AppTextField(
                  label: l10n.dosage,
                  controller: _dosageController,
                ),
              ),
              SizedBox(
                width: 180,
                child: AppTextField(
                  label: l10n.frequency,
                  controller: _frequencyController,
                ),
              ),
              SizedBox(
                width: 180,
                child: AppTextField(
                  label: l10n.duration,
                  controller: _durationController,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          AppTextField(
            label: l10n.instructions,
            controller: _instructionsController,
            maxLines: 2,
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
          label: l10n.save,
          icon: FluentIcons.save,
          onPressed: state.isSaving ? null : _save,
        ),
      ],
    );
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final medication = _medicationController.text.trim();
    if (medication.isEmpty) {
      await AppToast.show(
        context,
        title: l10n.requiredField,
        type: AppToastType.warning,
      );
      return;
    }

    final saved = await ref
        .read(dentalChartFormControllerProvider.notifier)
        .createPrescription(
          ClinicalPrescriptionModel(
            uuid: '',
            patientUuid: widget.patientUuid,
            toothNumber: _nullIfEmpty(widget.toothNumber),
            dentitionType: _dentitionForTooth(widget.toothNumber),
            surface: _nullIfEmpty(widget.surface),
            visitId: widget.visitId,
            visitUuid: widget.visitUuid,
            doctorId: widget.doctorId,
            diagnosis: _nullIfEmpty(_diagnosisController.text),
            instructions: _nullIfEmpty(_instructionsController.text),
            status: 'active',
            issuedAt: DateTime.now(),
            items: [
              ClinicalPrescriptionItemModel(
                medicationName: medication,
                dosage: _nullIfEmpty(_dosageController.text),
                frequency: _nullIfEmpty(_frequencyController.text),
                duration: _nullIfEmpty(_durationController.text),
              ),
            ],
          ),
        );

    if (saved != null && mounted) {
      await AppToast.show(
        context,
        title: l10n.prescriptions,
        type: AppToastType.success,
      );
      if (mounted) {
        Navigator.of(context, rootNavigator: true).pop(saved);
      }
    }
  }
}

class _ClinicalLabCaseDialog extends ConsumerStatefulWidget {
  const _ClinicalLabCaseDialog({
    required this.patientUuid,
    required this.visitUuid,
    this.visitId,
    this.doctorId,
    this.toothNumber,
    this.surface,
    this.serviceId,
    this.serviceName,
    this.dentalChartItemId,
    this.dentalChartItemUuid,
    this.treatmentPlanId,
    this.treatmentPlanUuid,
    this.treatmentPlanItemId,
    this.treatmentPlanItemUuid,
    this.initialWorkType,
    this.labCase,
  });

  final String patientUuid;
  final int? visitId;
  final String? visitUuid;
  final int? doctorId;
  final String? toothNumber;
  final String? surface;
  final int? serviceId;
  final String? serviceName;
  final int? dentalChartItemId;
  final String? dentalChartItemUuid;
  final int? treatmentPlanId;
  final String? treatmentPlanUuid;
  final int? treatmentPlanItemId;
  final String? treatmentPlanItemUuid;
  final String? initialWorkType;
  final ClinicalLabCaseModel? labCase;

  @override
  ConsumerState<_ClinicalLabCaseDialog> createState() =>
      _ClinicalLabCaseDialogState();
}

class _ClinicalLabCaseDialogState
    extends ConsumerState<_ClinicalLabCaseDialog> {
  late final TextEditingController _workTypeController;
  late final TextEditingController _toothNumbersController;
  final _labNameController = TextEditingController();
  final _shadeController = TextEditingController();
  final _measurementsController = TextEditingController();
  final _costController = TextEditingController(text: '0');
  final _expectedLabCostController = TextEditingController(text: '0');
  final _actualLabCostController = TextEditingController(text: '0');
  final _labInvoiceNumberController = TextEditingController();
  final _labPaidAmountController = TextEditingController(text: '0');
  final _doctorNotesController = TextEditingController();
  final _labNotesController = TextEditingController();
  final _notesController = TextEditingController();
  String _status = 'draft';
  int? _serviceId;
  String? _serviceName;
  int? _labSupplierId;
  String? _labSupplierName;
  String _labPaymentMethod = 'other';
  DateTime? _sentAt;
  DateTime? _dueAt;
  DateTime? _receivedAt;
  DateTime? _fittedAt;

  @override
  void initState() {
    super.initState();
    final labCase = widget.labCase;
    _workTypeController = TextEditingController(
      text:
          labCase?.workType ??
          widget.initialWorkType ??
          widget.serviceName ??
          '',
    );
    _toothNumbersController = TextEditingController(
      text:
          labCase?.toothNumbers.join(', ') ??
          (widget.toothNumber == null ? '' : widget.toothNumber!),
    );
    _labNameController.text = labCase?.labName ?? '';
    _shadeController.text = labCase?.shade ?? '';
    _measurementsController.text = labCase?.measurements ?? '';
    _costController.text = (labCase?.cost ?? 0).toStringAsFixed(2);
    _expectedLabCostController.text = (labCase?.expectedLabCost ?? 0)
        .toStringAsFixed(2);
    _actualLabCostController.text = (labCase?.actualLabCost ?? 0)
        .toStringAsFixed(2);
    _labInvoiceNumberController.text = labCase?.labSupplierInvoiceNumber ?? '';
    _labPaidAmountController.text = '0';
    _doctorNotesController.text = labCase?.doctorNotes ?? '';
    _labNotesController.text = labCase?.labNotes ?? '';
    _notesController.text = labCase?.notes ?? '';
    _status = labCase?.status ?? 'draft';
    _serviceId = labCase?.serviceId ?? widget.serviceId;
    _serviceName = labCase?.serviceName ?? widget.serviceName;
    _labSupplierId = labCase?.labSupplierId;
    _labSupplierName = labCase?.labSupplierName;
    _sentAt = labCase?.sentAt;
    _dueAt = labCase?.dueAt;
    _receivedAt = labCase?.receivedAt ?? labCase?.deliveredAt;
    _fittedAt = labCase?.fittedAt;
  }

  @override
  void dispose() {
    _workTypeController.dispose();
    _toothNumbersController.dispose();
    _labNameController.dispose();
    _shadeController.dispose();
    _measurementsController.dispose();
    _costController.dispose();
    _expectedLabCostController.dispose();
    _actualLabCostController.dispose();
    _labInvoiceNumberController.dispose();
    _labPaidAmountController.dispose();
    _doctorNotesController.dispose();
    _labNotesController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(dentalChartFormControllerProvider);
    final services = ref
        .watch(serviceCatalogProvider)
        .maybeWhen(
          data: (items) => items,
          orElse: () => const <ServiceCatalogItemModel>[],
        );
    final referenceSearch = ref.read(referenceSelectorSearchProvider);
    final suppliers = ref
        .watch(supplierSelectorProvider)
        .maybeWhen(
          data: (items) => items,
          orElse: () => const <SupplierModel>[],
        );

    return AppDialog(
      title: l10n.labWorks,
      icon: FluentIcons.test_plan,
      maxWidth: 760,
      content: SizedBox(
        width: 720,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (state.errorMessage != null) ...[
                InfoBar(
                  title: Text(l10n.operationFailed),
                  content: Text(state.errorMessage!),
                  severity: InfoBarSeverity.error,
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  SizedBox(
                    width: 330,
                    child: AppSelectorField<ServiceCatalogItemModel>(
                      label: l10n.service,
                      value: _serviceId?.toString() ?? '',
                      items: services,
                      search: referenceSearch.services,
                      filterLocally: false,
                      itemValue: (service) => service.id.toString(),
                      itemLabel: (service) => service.name,
                      onChanged: (value) => setState(
                        () => _serviceId = int.tryParse(value ?? ''),
                      ),
                      onItemSelected: (service) {
                        setState(() {
                          _serviceId = service?.id;
                          _serviceName = service?.name;
                          if (service != null &&
                              _workTypeController.text.trim().isEmpty) {
                            _workTypeController.text = service.name;
                          }
                        });
                      },
                    ),
                  ),
                  SizedBox(
                    width: 330,
                    child: AppTextField(
                      label: l10n.workType,
                      controller: _workTypeController,
                    ),
                  ),
                  SizedBox(
                    width: 210,
                    child: AppTextField(
                      label: l10n.tooth,
                      controller: _toothNumbersController,
                    ),
                  ),
                  SizedBox(
                    width: 210,
                    child: AppTextField(
                      label: l10n.lab,
                      controller: _labNameController,
                    ),
                  ),
                  SizedBox(
                    width: 330,
                    child: AppSelectorField<SupplierModel>(
                      label: _txt(context, 'Lab supplier', 'المخبر / المورد'),
                      value: _labSupplierId?.toString() ?? '',
                      items: suppliers,
                      search: referenceSearch.suppliers,
                      filterLocally: false,
                      itemValue: (supplier) => supplier.id?.toString() ?? '',
                      itemLabel: (supplier) => supplier.name,
                      onChanged: (value) => setState(
                        () => _labSupplierId = int.tryParse(value ?? ''),
                      ),
                      onItemSelected: (supplier) {
                        setState(() {
                          _labSupplierId = supplier?.id;
                          _labSupplierName = supplier?.name;
                          if (supplier != null &&
                              _labNameController.text.trim().isEmpty) {
                            _labNameController.text = supplier.name;
                          }
                        });
                      },
                    ),
                  ),
                  SizedBox(
                    width: 120,
                    child: AppTextField(
                      label: l10n.color,
                      controller: _shadeController,
                    ),
                  ),
                  SizedBox(
                    width: 120,
                    child: AppTextField(
                      label: l10n.amount,
                      controller: _costController,
                    ),
                  ),
                  SizedBox(
                    width: 150,
                    child: AppTextField(
                      label: _txt(
                        context,
                        'Expected lab cost',
                        'تكلفة مخبر متوقعة',
                      ),
                      controller: _expectedLabCostController,
                    ),
                  ),
                  SizedBox(
                    width: 150,
                    child: AppTextField(
                      label: _txt(
                        context,
                        'Actual lab cost',
                        'تكلفة مخبر فعلية',
                      ),
                      controller: _actualLabCostController,
                    ),
                  ),
                  SizedBox(
                    width: 170,
                    child: AppTextField(
                      label: _txt(
                        context,
                        'Lab invoice no.',
                        'رقم فاتورة المخبر',
                      ),
                      controller: _labInvoiceNumberController,
                    ),
                  ),
                  SizedBox(
                    width: 140,
                    child: AppTextField(
                      label: _txt(context, 'Lab payment', 'دفعة للمخبر'),
                      controller: _labPaidAmountController,
                    ),
                  ),
                  SizedBox(
                    width: 170,
                    child: InfoLabel(
                      label: l10n.paymentMethod,
                      child: ComboBox<String>(
                        value: _labPaymentMethod,
                        isExpanded: true,
                        items: [
                          ComboBoxItem(
                            value: 'cash',
                            child: Text(_txt(context, 'Cash', 'نقداً')),
                          ),
                          ComboBoxItem(
                            value: 'card',
                            child: Text(_txt(context, 'Card', 'بطاقة')),
                          ),
                          ComboBoxItem(
                            value: 'bank_transfer',
                            child: Text(
                              _txt(context, 'Bank transfer', 'تحويل بنكي'),
                            ),
                          ),
                          ComboBoxItem(
                            value: 'other',
                            child: Text(_txt(context, 'Other', 'أخرى')),
                          ),
                        ],
                        onChanged: (value) => setState(
                          () => _labPaymentMethod = value ?? 'other',
                        ),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 190,
                    child: InfoLabel(
                      label: l10n.status,
                      child: ComboBox<String>(
                        value: _status,
                        isExpanded: true,
                        items: [
                          ComboBoxItem(value: 'draft', child: Text(l10n.draft)),
                          ComboBoxItem(value: 'sent', child: Text(l10n.sent)),
                          ComboBoxItem(
                            value: 'received',
                            child: Text(l10n.received),
                          ),
                          ComboBoxItem(
                            value: 'fitted',
                            child: Text(l10n.fitted),
                          ),
                          ComboBoxItem(
                            value: 'cancelled',
                            child: Text(l10n.cancelled),
                          ),
                        ],
                        onChanged: (value) =>
                            setState(() => _status = value ?? 'draft'),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 160,
                    child: AppDatePickerField(
                      label: l10n.sent,
                      selected: _sentAt,
                      onChanged: (date) => setState(() => _sentAt = date),
                    ),
                  ),
                  SizedBox(
                    width: 160,
                    child: AppDatePickerField(
                      label: l10n.dueDate,
                      selected: _dueAt,
                      onChanged: (date) => setState(() => _dueAt = date),
                    ),
                  ),
                  SizedBox(
                    width: 160,
                    child: AppDatePickerField(
                      label: l10n.received,
                      selected: _receivedAt,
                      onChanged: (date) => setState(() => _receivedAt = date),
                    ),
                  ),
                  SizedBox(
                    width: 160,
                    child: AppDatePickerField(
                      label: l10n.fitted,
                      selected: _fittedAt,
                      onChanged: (date) => setState(() => _fittedAt = date),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              AppTextField(
                label: l10n.measurements,
                controller: _measurementsController,
                maxLines: 2,
              ),
              const SizedBox(height: AppSpacing.sm),
              AppTextField(
                label: l10n.doctorNotes,
                controller: _doctorNotesController,
                maxLines: 2,
              ),
              const SizedBox(height: AppSpacing.sm),
              AppTextField(
                label: l10n.labNotes,
                controller: _labNotesController,
                maxLines: 2,
              ),
              const SizedBox(height: AppSpacing.sm),
              AppTextField(
                label: l10n.notes,
                controller: _notesController,
                maxLines: 2,
              ),
            ],
          ),
        ),
      ),
      actions: [
        AppButton.secondary(
          label: l10n.cancel,
          onPressed: state.isSaving
              ? null
              : () => Navigator.of(context, rootNavigator: true).pop(),
        ),
        AppButton.primary(
          label: l10n.save,
          icon: FluentIcons.save,
          onPressed: state.isSaving ? null : _save,
        ),
      ],
    );
  }

  Future<void> _save() async {
    final workType = _workTypeController.text.trim();
    if (workType.isEmpty) {
      await AppToast.show(
        context,
        title: AppLocalizations.of(context).workTypeRequired,
        type: AppToastType.warning,
      );
      return;
    }

    final toothNumbers = _splitToothNumbers(_toothNumbersController.text);
    final labCase = ClinicalLabCaseModel(
      uuid: widget.labCase?.uuid ?? '',
      patientUuid: widget.patientUuid,
      patientName: widget.labCase?.patientName,
      workType: workType,
      doctorId: widget.doctorId ?? widget.labCase?.doctorId,
      doctorName: widget.labCase?.doctorName,
      toothNumber: toothNumbers.isEmpty
          ? _nullIfEmpty(widget.toothNumber)
          : toothNumbers.first,
      toothNumbers: toothNumbers,
      dentitionType: _dentitionForTooth(
        toothNumbers.isEmpty ? widget.toothNumber : toothNumbers.first,
      ),
      surface: _nullIfEmpty(widget.surface ?? widget.labCase?.surface),
      dentalChartItemId:
          widget.dentalChartItemId ?? widget.labCase?.dentalChartItemId,
      dentalChartItemUuid:
          widget.dentalChartItemUuid ?? widget.labCase?.dentalChartItemUuid,
      visitId: widget.visitId ?? widget.labCase?.visitId,
      visitUuid: widget.visitUuid ?? widget.labCase?.visitUuid,
      treatmentPlanId:
          widget.treatmentPlanId ?? widget.labCase?.treatmentPlanId,
      treatmentPlanUuid:
          widget.treatmentPlanUuid ?? widget.labCase?.treatmentPlanUuid,
      treatmentPlanItemId:
          widget.treatmentPlanItemId ?? widget.labCase?.treatmentPlanItemId,
      treatmentPlanItemUuid:
          widget.treatmentPlanItemUuid ?? widget.labCase?.treatmentPlanItemUuid,
      serviceId: _serviceId,
      serviceName: _serviceName ?? widget.labCase?.serviceName,
      labSupplierId: _labSupplierId,
      labSupplierName: _labSupplierName ?? widget.labCase?.labSupplierName,
      labSupplierInvoiceNumber: _nullIfEmpty(_labInvoiceNumberController.text),
      expectedLabCost:
          double.tryParse(_expectedLabCostController.text.trim()) ?? 0,
      actualLabCost: double.tryParse(_actualLabCostController.text.trim()) ?? 0,
      labInvoicePaidAmount:
          double.tryParse(_labPaidAmountController.text.trim()) ?? 0,
      labInvoicePaymentMethod: _labPaymentMethod,
      labName: _nullIfEmpty(_labNameController.text),
      shade: _nullIfEmpty(_shadeController.text),
      measurements: _nullIfEmpty(_measurementsController.text),
      status: _status,
      cost: double.tryParse(_costController.text.trim()) ?? 0,
      sentAt: _sentAt,
      dueAt: _dueAt,
      receivedAt: _receivedAt,
      deliveredAt: _receivedAt,
      fittedAt: _fittedAt,
      doctorNotes: _nullIfEmpty(_doctorNotesController.text),
      labNotes: _nullIfEmpty(_labNotesController.text),
      notes: _nullIfEmpty(_notesController.text),
      syncVersion: widget.labCase?.syncVersion ?? 1,
      createdAt: widget.labCase?.createdAt,
    );

    final saved = widget.labCase == null
        ? await ref
              .read(dentalChartFormControllerProvider.notifier)
              .createLabCase(labCase)
        : await ref
              .read(dentalChartFormControllerProvider.notifier)
              .updateLabCase(labCase);

    if (saved != null && mounted) {
      await AppToast.show(
        context,
        title: AppLocalizations.of(context).labWorks,
        type: AppToastType.success,
      );
      if (mounted) {
        Navigator.of(context, rootNavigator: true).pop(saved);
      }
    }
  }
}

List<String> _splitToothNumbers(String value) => value
    .split(RegExp(r'[,،\s]+'))
    .map((item) => item.trim())
    .where((item) => item.isNotEmpty)
    .toList();

class _ClinicalNoteDialog extends ConsumerStatefulWidget {
  const _ClinicalNoteDialog({
    required this.patientUuid,
    required this.visitUuid,
    this.visitId,
    this.toothNumber,
    this.surface,
    this.initialTitle,
    this.initialBody,
  });

  final String patientUuid;
  final int? visitId;
  final String visitUuid;
  final String? toothNumber;
  final String? surface;
  final String? initialTitle;
  final String? initialBody;

  @override
  ConsumerState<_ClinicalNoteDialog> createState() =>
      _ClinicalNoteDialogState();
}

class _ClinicalNoteDialogState extends ConsumerState<_ClinicalNoteDialog> {
  late final TextEditingController _titleController;
  late final TextEditingController _bodyController;
  String _noteType = 'clinical';

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.initialTitle ?? '');
    _bodyController = TextEditingController(text: widget.initialBody ?? '');
  }

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(dentalChartFormControllerProvider);

    return AppDialog(
      title: l10n.clinicalNotes,
      icon: FluentIcons.edit_note,
      maxWidth: 620,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (state.errorMessage != null) ...[
            InfoBar(
              title: Text(l10n.operationFailed),
              content: Text(state.errorMessage!),
              severity: InfoBarSeverity.error,
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          ComboBox<String>(
            value: _noteType,
            isExpanded: true,
            items: [
              ComboBoxItem(value: 'clinical', child: Text(l10n.clinical)),
              ComboBoxItem(value: 'follow_up', child: Text(l10n.followUp)),
              ComboBoxItem(value: 'private', child: Text(l10n.private)),
            ],
            onChanged: (value) =>
                setState(() => _noteType = value ?? 'clinical'),
          ),
          const SizedBox(height: AppSpacing.sm),
          AppTextField(label: l10n.title, controller: _titleController),
          const SizedBox(height: AppSpacing.sm),
          AppTextField(
            label: l10n.notes,
            controller: _bodyController,
            maxLines: 4,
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
          label: l10n.save,
          icon: FluentIcons.save,
          onPressed: state.isSaving ? null : _save,
        ),
      ],
    );
  }

  Future<void> _save() async {
    final body = _bodyController.text.trim();
    if (body.isEmpty) {
      await AppToast.show(
        context,
        title: AppLocalizations.of(context).requiredField,
        type: AppToastType.warning,
      );
      return;
    }

    final saved = await ref
        .read(dentalChartFormControllerProvider.notifier)
        .createClinicalNote(
          ClinicalNoteModel(
            uuid: '',
            patientUuid: widget.patientUuid,
            body: body,
            toothNumber: _nullIfEmpty(widget.toothNumber),
            dentitionType: _dentitionForTooth(widget.toothNumber),
            surface: _nullIfEmpty(widget.surface),
            visitId: widget.visitId,
            visitUuid: widget.visitUuid,
            noteType: _noteType,
            title: _nullIfEmpty(_titleController.text),
          ),
        );

    if (saved != null && mounted) {
      await AppToast.show(
        context,
        title: AppLocalizations.of(context).clinicalNotes,
        type: AppToastType.success,
      );
      if (mounted) {
        Navigator.of(context, rootNavigator: true).pop(saved);
      }
    }
  }
}

String? _nullIfEmpty(String? value) {
  final trimmed = value?.trim() ?? '';
  return trimmed.isEmpty ? null : trimmed;
}

String _txt(BuildContext context, String en, String ar) {
  return Localizations.localeOf(context).languageCode == 'ar' ? ar : en;
}

String? _dentitionForTooth(String? toothNumber) {
  if (toothNumber == null || toothNumber.isEmpty) {
    return null;
  }

  final quadrant = int.tryParse(toothNumber.substring(0, 1));
  return quadrant != null && quadrant >= 5 ? 'deciduous' : 'permanent';
}
