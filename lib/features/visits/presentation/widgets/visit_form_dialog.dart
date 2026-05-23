import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/permissions/permission_keys.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/app_date_time_pickers.dart';
import '../../../../shared/widgets/app_dialog.dart';
import '../../../../shared/widgets/app_form_fields.dart';
import '../../../../shared/widgets/app_status_chip.dart';
import '../../../../shared/widgets/app_toast.dart';
import '../../../../shared/providers/reference_selector_providers.dart';
import '../../../accounting/data/models/invoice_item_model.dart';
import '../../../accounting/data/models/invoice_model.dart';
import '../../../accounting/data/models/service_catalog_item_model.dart';
import '../../../accounting/presentation/providers/accounting_providers.dart';
import '../../../accounting/presentation/widgets/create_invoice_dialog.dart';
import '../../../accounting/presentation/widgets/receive_payment_dialog.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../branches/presentation/providers/branch_context_provider.dart';
import '../../../dental_chart/presentation/widgets/odontogram_chart.dart';
import '../../../dental_chart/presentation/providers/dental_chart_providers.dart';
import '../../../dental_chart/presentation/widgets/clinical_workflow_dialogs.dart';
import '../../../treatment_plans/data/models/treatment_plan_model.dart';
import '../../../treatment_plans/presentation/providers/treatment_plans_providers.dart';
import '../../data/models/visit_model.dart';
import '../../data/models/visit_tooth_model.dart';
import '../providers/visits_providers.dart';
import 'visit_teeth_mini_odontogram.dart';
import 'visit_tooth_labels.dart';

Future<VisitModel?> showVisitFormDialog({
  required BuildContext context,
  required WidgetRef ref,
  VisitModel? visit,
  VisitModel? initialVisit,
}) {
  return showDialog<VisitModel?>(
    context: context,
    barrierDismissible: false,
    builder: (_) => VisitFormDialog(visit: visit, initialVisit: initialVisit),
  );
}

class VisitFormDialog extends ConsumerStatefulWidget {
  const VisitFormDialog({this.visit, this.initialVisit, super.key});

  final VisitModel? visit;
  final VisitModel? initialVisit;

  @override
  ConsumerState<VisitFormDialog> createState() => _VisitFormDialogState();
}

class _VisitFormDialogState extends ConsumerState<VisitFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _patientUuidController;
  late final TextEditingController _doctorIdController;
  late final TextEditingController _doctorUuidController;
  late final TextEditingController _appointmentUuidController;
  late final TextEditingController _branchIdController;
  late final TextEditingController _chiefComplaintController;
  late final TextEditingController _diagnosisController;
  late final TextEditingController _treatmentDoneController;
  late final TextEditingController _clinicalNotesController;
  late final TextEditingController _nextVisitRecommendationController;
  late DateTime _visitDate;
  late DateTime? _nextVisitDate;
  late List<VisitToothModel> _teeth;
  VisitModel? _savedVisit;

  VisitModel? get _source => widget.visit ?? _savedVisit ?? widget.initialVisit;

  @override
  void initState() {
    super.initState();
    final source = _source;
    _patientUuidController = TextEditingController(
      text: source?.patientUuid ?? '',
    );
    _doctorIdController = TextEditingController(
      text: source?.doctorId == null || source?.doctorId == 0
          ? ''
          : source!.doctorId.toString(),
    );
    _doctorUuidController = TextEditingController(
      text: source?.doctorUuid ?? '',
    );
    _appointmentUuidController = TextEditingController(
      text: source?.appointmentUuid ?? '',
    );
    _branchIdController = TextEditingController(
      text:
          source?.branchId?.toString() ??
          selectedBranchIdValue(
            ref.read(selectedBranchIdProvider),
          )?.toString() ??
          '',
    );
    _chiefComplaintController = TextEditingController(
      text: source?.chiefComplaint ?? '',
    );
    _diagnosisController = TextEditingController(text: source?.diagnosis ?? '');
    _treatmentDoneController = TextEditingController(
      text: source?.treatmentDone ?? '',
    );
    _clinicalNotesController = TextEditingController(
      text: source?.clinicalNotes ?? '',
    );
    _nextVisitRecommendationController = TextEditingController(
      text: source?.nextVisitRecommendation ?? '',
    );
    _visitDate = source?.visitDate.toLocal() ?? DateTime.now();
    _nextVisitDate = _parseDateOnly(source?.nextVisitRecommendation);
    _teeth = [...?source?.teeth];
  }

  @override
  void dispose() {
    _patientUuidController.dispose();
    _doctorIdController.dispose();
    _doctorUuidController.dispose();
    _appointmentUuidController.dispose();
    _branchIdController.dispose();
    _chiefComplaintController.dispose();
    _diagnosisController.dispose();
    _treatmentDoneController.dispose();
    _clinicalNotesController.dispose();
    _nextVisitRecommendationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final auth = ref.watch(authControllerProvider);
    final canEmergencyOverride = auth.hasPermission(
      PermissionKeys.visitsEmergencyOverride,
    );
    final state = ref.watch(visitFormControllerProvider);
    final patients = ref
        .watch(patientSelectorProvider)
        .maybeWhen(data: (items) => items, orElse: () => []);
    final doctors = ref
        .watch(doctorSelectorProvider)
        .maybeWhen(data: (items) => items, orElse: () => []);
    final branches = ref
        .watch(branchSelectorProvider)
        .maybeWhen(data: (items) => items, orElse: () => []);
    final services = ref
        .watch(serviceCatalogProvider)
        .maybeWhen(
          data: (items) => items,
          orElse: () => const <ServiceCatalogItemModel>[],
        );
    final appointments = ref
        .watch(
          patientAppointmentSelectorProvider(
            _patientUuidController.text.trim(),
          ),
        )
        .maybeWhen(data: (items) => items, orElse: () => []);
    final patientUuid = _patientUuidController.text.trim();
    final treatmentPlans = patientUuid.isEmpty
        ? const AsyncValue<List<TreatmentPlanModel>>.data([])
        : ref.watch(patientTreatmentPlansProvider(patientUuid));
    final referenceSearch = ref.read(referenceSelectorSearchProvider);
    final editing = widget.visit != null;

    return AppDialog(
      title: editing ? l10n.editVisit : l10n.createVisit,
      icon: FluentIcons.clipboard_list,
      maxWidth: 920,
      content: SizedBox(
        height: 620,
        child: Form(
          key: _formKey,
          child: ListView(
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
                spacing: AppSpacing.md,
                runSpacing: AppSpacing.md,
                children: [
                  SizedBox(
                    width: 270,
                    child: AppSelectorField(
                      label: l10n.patient,
                      value: _patientUuidController.text,
                      items: patients,
                      search: referenceSearch.patients,
                      filterLocally: false,
                      itemValue: (patient) => patient.uuid,
                      itemLabel: (patient) => patient.fullName,
                      onChanged: (value) {
                        setState(() {
                          _patientUuidController.text = value ?? '';
                          _appointmentUuidController.clear();
                        });
                      },
                      validator: _required(l10n),
                    ),
                  ),
                  SizedBox(
                    width: 160,
                    child: AppSelectorField(
                      label: l10n.doctor,
                      value: _doctorSelectorValue(doctors),
                      items: doctors,
                      search: referenceSearch.doctors,
                      filterLocally: false,
                      itemValue: (doctor) => doctor.uuid,
                      itemLabel: (doctor) => doctor.name,
                      onChanged: (value) {
                        _doctorUuidController.text = value ?? '';
                      },
                      onItemSelected: (doctor) {
                        _doctorIdController.text = doctor?.id?.toString() ?? '';
                        _doctorUuidController.text = doctor?.uuid ?? '';
                      },
                      validator: _required(l10n),
                    ),
                  ),
                  SizedBox(
                    width: 220,
                    child: AppSelectorField(
                      label: l10n.appointments,
                      value: _appointmentUuidController.text,
                      items: appointments,
                      itemValue: (appointment) => appointment.uuid,
                      itemLabel: (appointment) =>
                          '${_dateOnly(appointment.startAt)} - ${appointment.title}',
                      onChanged: (value) {
                        _appointmentUuidController.text = value ?? '';
                      },
                    ),
                  ),
                  SizedBox(
                    width: 140,
                    child: AppSelectorField(
                      label: l10n.branch,
                      value: _branchIdController.text,
                      items: branches,
                      search: referenceSearch.branches,
                      filterLocally: false,
                      itemValue: (branch) => branch.id.toString(),
                      itemLabel: (branch) => branch.name,
                      onChanged: (value) {
                        _branchIdController.text = value ?? '';
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Wrap(
                spacing: AppSpacing.md,
                runSpacing: AppSpacing.md,
                children: [
                  SizedBox(
                    width: 250,
                    child: AppDatePickerField(
                      label: l10n.visitDate,
                      selected: _visitDate,
                      onChanged: (date) {
                        setState(() {
                          _visitDate = DateTime(
                            date.year,
                            date.month,
                            date.day,
                            _visitDate.hour,
                            _visitDate.minute,
                          );
                        });
                      },
                    ),
                  ),
                  SizedBox(
                    width: 210,
                    child: AppTimePickerField(
                      label: l10n.startTime,
                      selected: _visitDate,
                      onChanged: (time) {
                        setState(() {
                          _visitDate = DateTime(
                            _visitDate.year,
                            _visitDate.month,
                            _visitDate.day,
                            time.hour,
                            time.minute,
                          );
                        });
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              AppTextField(
                label: l10n.chiefComplaint,
                controller: _chiefComplaintController,
                maxLines: 2,
              ),
              const SizedBox(height: AppSpacing.sm),
              AppTextField(
                label: l10n.diagnosis,
                controller: _diagnosisController,
                maxLines: 2,
              ),
              const SizedBox(height: AppSpacing.sm),
              AppTextField(
                label: l10n.treatmentDone,
                controller: _treatmentDoneController,
                maxLines: 2,
              ),
              const SizedBox(height: AppSpacing.sm),
              AppTextField(
                label: l10n.clinicalNotes,
                controller: _clinicalNotesController,
                maxLines: 3,
              ),
              const SizedBox(height: AppSpacing.md),
              VisitTeethMiniOdontogram(
                selectedTeeth: _selectedTeeth,
                onChanged: _setSelectedTeeth,
              ),
              const SizedBox(height: AppSpacing.sm),
              _VisitTreatmentPlanItemsPanel(
                plans: treatmentPlans,
                selectedItemIds: _teeth
                    .map((tooth) => tooth.treatmentPlanItemId)
                    .whereType<int>()
                    .toSet(),
                onAdd: _addTreatmentPlanItem,
              ),
              const SizedBox(height: AppSpacing.sm),
              _VisitTeethEditor(
                teeth: _teeth,
                services: services,
                serviceSearch: referenceSearch.services,
                doctorId: int.tryParse(_doctorIdController.text.trim()),
                branchId: int.tryParse(_branchIdController.text.trim()),
                canEmergencyOverride: canEmergencyOverride,
                onChanged: _replaceTooth,
              ),
              const SizedBox(height: AppSpacing.md),
              Wrap(
                spacing: AppSpacing.md,
                runSpacing: AppSpacing.sm,
                children: [
                  SizedBox(
                    width: 250,
                    child: AppDatePickerField(
                      label: l10n.nextVisitDate,
                      selected: _nextVisitDate,
                      startDate: DateTime.now(),
                      onChanged: (date) {
                        setState(() {
                          _nextVisitDate = date;
                          _nextVisitRecommendationController.text = _dateOnly(
                            date,
                          );
                        });
                      },
                    ),
                  ),
                  SizedBox(
                    width: 390,
                    child: AppTextField(
                      label: l10n.nextVisitRecommendation,
                      placeholder: l10n.nextVisitRecommendationPlaceholder,
                      controller: _nextVisitRecommendationController,
                      maxLines: 2,
                      onChanged: (value) {
                        _nextVisitDate = _parseDateOnly(value);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              _LinkedWorkflowsCard(
                draftBuilder: _workflowDraft,
                ensureSavedVisit: _ensureSavedVisitForLinks,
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

  Set<String> get _selectedTeeth =>
      _teeth.map((tooth) => tooth.toothNumber).toSet();

  void _setSelectedTeeth(Set<String> selected) {
    final existing = {for (final tooth in _teeth) tooth.toothNumber: tooth};
    setState(() {
      _teeth = [
        for (final toothNumber in selected.toList()..sort())
          existing[toothNumber] ?? VisitToothModel(toothNumber: toothNumber),
      ];
    });
  }

  void _replaceTooth(VisitToothModel tooth) {
    setState(() {
      _teeth = [
        for (final item in _teeth)
          if (_sameVisitToothDraft(item, tooth)) tooth else item,
      ];
    });
  }

  bool _sameVisitToothDraft(VisitToothModel a, VisitToothModel b) {
    if (a.treatmentPlanItemId != null || b.treatmentPlanItemId != null) {
      return a.treatmentPlanItemId != null &&
          a.treatmentPlanItemId == b.treatmentPlanItemId;
    }
    return a.toothNumber == b.toothNumber;
  }

  void _addTreatmentPlanItem(TreatmentPlanItemModel item) {
    if (item.id == null && item.uuid.isEmpty) return;
    if (_teeth.any(
      (tooth) =>
          (item.id != null && tooth.treatmentPlanItemId == item.id) ||
          (item.uuid.isNotEmpty && tooth.treatmentPlanItemUuid == item.uuid),
    )) {
      return;
    }

    final l10n = AppLocalizations.of(context);
    setState(() {
      _teeth.add(
        VisitToothModel(
          toothNumber: item.toothNumber?.trim().isNotEmpty == true
              ? item.toothNumber!
              : 'general',
          treatmentPlanItemId: item.id,
          treatmentPlanItemUuid: item.uuid,
          dentalChartItemId: item.dentalChartItemId,
          dentalChartItemUuid: item.dentalChartItemUuid,
          dentalChartConditionCode: item.dentalChartConditionCode,
          dentalChartConditionLabel: item.dentalChartConditionLabel,
          surface: item.surface,
          surfaceCount: _surfaceCount(item.surface),
          conditionBefore: item.dentalChartConditionCode,
          severity: item.dentalChartSeverity,
          treatmentCode: item.treatmentCode ?? item.serviceCode,
          serviceId: item.serviceId,
          serviceUuid: item.serviceUuid,
          serviceName: item.serviceName,
          proposedUnitPrice: item.unitPrice > 0
              ? item.unitPrice
              : item.serviceDefaultUnitPrice,
          notes: [
            if (item.dentalChartConditionCode != null)
              '${l10n.diagnosis}: ${dentalChartConditionLabel(l10n, item.dentalChartConditionCode, item.dentalChartConditionLabel)}',
            if (item.description.trim().isNotEmpty) item.description,
          ].join(' - '),
        ),
      );
      if (_diagnosisController.text.trim().isEmpty &&
          item.dentalChartConditionCode != null) {
        _diagnosisController.text = dentalChartConditionLabel(
          l10n,
          item.dentalChartConditionCode,
          item.dentalChartConditionLabel,
        );
      }
    });
  }

  Future<void> _save() async {
    await _persistVisit(closeAfterSave: true);
  }

  Future<VisitModel?> _ensureSavedVisitForLinks() async {
    return _persistVisit(closeAfterSave: false, showSavedToast: true);
  }

  Future<VisitModel?> _persistVisit({
    required bool closeAfterSave,
    bool showSavedToast = true,
  }) async {
    final l10n = AppLocalizations.of(context);
    if (!(_formKey.currentState?.validate() ?? false)) {
      return null;
    }
    final canEmergencyOverride = ref
        .read(authControllerProvider)
        .hasPermission(PermissionKeys.visitsEmergencyOverride);
    if (!await _validateEmergencyOverrides(l10n, canEmergencyOverride)) {
      return null;
    }

    final source = _source;
    final visit = VisitModel(
      id: source?.id,
      uuid: source?.uuid ?? '',
      patientId: source?.patientId,
      patientUuid: _patientUuidController.text.trim(),
      patientName: source?.patientName,
      doctorId: int.tryParse(_doctorIdController.text.trim()) ?? 0,
      doctorUuid: _doctorUuidController.text.trim().isEmpty
          ? null
          : _doctorUuidController.text.trim(),
      appointmentId: source?.appointmentId,
      appointmentUuid: _nullIfEmpty(_appointmentUuidController.text),
      branchId:
          int.tryParse(_branchIdController.text.trim()) ??
          selectedBranchIdValue(ref.read(selectedBranchIdProvider)),
      visitDate: _visitDate,
      chiefComplaint: _nullIfEmpty(_chiefComplaintController.text),
      diagnosis: _nullIfEmpty(_diagnosisController.text),
      treatmentDone: _nullIfEmpty(_treatmentDoneController.text),
      clinicalNotes: _nullIfEmpty(_clinicalNotesController.text),
      nextVisitRecommendation: _nullIfEmpty(
        _nextVisitRecommendationController.text,
      ),
      status: source?.status ?? 'draft',
      teeth: _teeth,
      syncVersion: source?.syncVersion ?? 1,
      createdAt: source?.createdAt,
      updatedAt: source?.updatedAt,
      syncStatus: source?.syncStatus ?? VisitSyncStatus.synced,
      serverConflict: source?.serverConflict,
    );

    final saved = source == null || source.uuid.isEmpty
        ? await ref.read(visitFormControllerProvider.notifier).create(visit)
        : await ref.read(visitFormControllerProvider.notifier).update(visit);

    if (saved != null && mounted) {
      setState(() {
        _savedVisit = saved;
      });
      if (showSavedToast) {
        await AppToast.show(
          context,
          title: l10n.visitSaved,
          type: AppToastType.success,
        );
      }
      if (mounted && closeAfterSave) {
        Navigator.of(context, rootNavigator: true).pop(saved);
      }
    }

    return saved;
  }

  Future<bool> _validateEmergencyOverrides(
    AppLocalizations l10n,
    bool canEmergencyOverride,
  ) async {
    final emergencyTeeth = _teeth.where(_requiresEmergencyOverride).toList();
    if (emergencyTeeth.isEmpty) {
      return true;
    }

    if (!canEmergencyOverride) {
      await AppToast.show(
        context,
        title: l10n.operationFailed,
        message: l10n.emergencyOverridePermissionRequired,
        type: AppToastType.warning,
      );
      return false;
    }

    final missingReason = emergencyTeeth.any(
      (tooth) => (tooth.emergencyOverrideReason ?? '').trim().length < 10,
    );
    if (missingReason) {
      await AppToast.show(
        context,
        title: l10n.emergencyTreatmentWithoutPlan,
        message: l10n.emergencyOverrideReasonRequired,
        type: AppToastType.warning,
      );
      return false;
    }

    return true;
  }

  FormFieldValidator<String> _required(AppLocalizations l10n) {
    return (value) =>
        value == null || value.trim().isEmpty ? l10n.requiredField : null;
  }

  String? _nullIfEmpty(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  _VisitWorkflowDraft _workflowDraft() {
    return _VisitWorkflowDraft(
      visit: widget.visit ?? _savedVisit,
      patientUuid: _patientUuidController.text.trim(),
      patientName: _source?.patientName,
      doctorId: int.tryParse(_doctorIdController.text.trim()),
      doctorUuid: _doctorUuidController.text.trim().isEmpty
          ? null
          : _doctorUuidController.text.trim(),
      branchId:
          int.tryParse(_branchIdController.text.trim()) ??
          selectedBranchIdValue(ref.read(selectedBranchIdProvider)),
      diagnosis: _nullIfEmpty(_diagnosisController.text),
      treatmentDone: _nullIfEmpty(_treatmentDoneController.text),
      teeth: _teeth,
    );
  }

  String _doctorSelectorValue(List<dynamic> doctors) {
    if (_doctorUuidController.text.isNotEmpty) {
      return _doctorUuidController.text;
    }
    final doctorId = int.tryParse(_doctorIdController.text.trim());
    if (doctorId == null) {
      return '';
    }
    for (final doctor in doctors) {
      if (doctor.id == doctorId) {
        return doctor.uuid;
      }
    }
    return '';
  }
}

class _VisitTreatmentPlanItemsPanel extends StatelessWidget {
  const _VisitTreatmentPlanItemsPanel({
    required this.plans,
    required this.selectedItemIds,
    required this.onAdd,
  });

  final AsyncValue<List<TreatmentPlanModel>> plans;
  final Set<int> selectedItemIds;
  final ValueChanged<TreatmentPlanItemModel> onAdd;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return plans.when(
      loading: () => InfoBar(
        title: Text(l10n.treatmentPlanItemsForVisit),
        content: const Padding(
          padding: EdgeInsets.only(top: AppSpacing.xs),
          child: ProgressBar(),
        ),
        severity: InfoBarSeverity.info,
      ),
      error: (error, _) => InfoBar(
        title: Text(l10n.operationFailed),
        content: Text(error.toString()),
        severity: InfoBarSeverity.error,
      ),
      data: (plans) {
        final items = _openTreatmentPlanItems(plans);
        if (items.isEmpty) {
          return InfoBar(
            title: Text(l10n.treatmentPlanItemsForVisit),
            content: Text(l10n.noTreatmentPlanItemsForVisit),
            severity: InfoBarSeverity.info,
          );
        }

        return Expander(
          initiallyExpanded: false,
          header: Text(l10n.treatmentPlanItemsForVisit),
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.chooseTreatmentPlanItemsForVisit,
                style: FluentTheme.of(context).typography.caption,
              ),
              const SizedBox(height: AppSpacing.sm),
              for (final item in items)
                _VisitTreatmentPlanItemTile(
                  item: item,
                  selected:
                      item.id != null && selectedItemIds.contains(item.id),
                  onAdd: () => onAdd(item),
                ),
            ],
          ),
        );
      },
    );
  }

  List<TreatmentPlanItemModel> _openTreatmentPlanItems(
    List<TreatmentPlanModel> plans,
  ) {
    final items = <TreatmentPlanItemModel>[];
    for (final plan in plans) {
      if (!_isExecutableVisitTreatmentPlan(plan)) {
        continue;
      }
      for (final item in plan.items) {
        if (item.status == 'completed' ||
            item.status == 'cancelled' ||
            item.serviceId == null) {
          continue;
        }
        items.add(item);
      }
    }
    items.sort((a, b) {
      final priority = _priorityRank(
        b.priority,
      ).compareTo(_priorityRank(a.priority));
      if (priority != 0) return priority;
      final tooth = (a.toothNumber ?? '').compareTo(b.toothNumber ?? '');
      if (tooth != 0) return tooth;
      return a.description.compareTo(b.description);
    });
    return items;
  }
}

class _VisitTreatmentPlanItemTile extends StatelessWidget {
  const _VisitTreatmentPlanItemTile({
    required this.item,
    required this.selected,
    required this.onAdd,
  });

  final TreatmentPlanItemModel item;
  final bool selected;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final diagnosis = item.dentalChartConditionCode == null
        ? null
        : dentalChartConditionLabel(
            l10n,
            item.dentalChartConditionCode,
            item.dentalChartConditionLabel,
          );
    final surface = item.surface == null || item.surface!.trim().isEmpty
        ? null
        : dentalChartSurfaceLabel(l10n, item.surface);
    final title = item.serviceName?.trim().isNotEmpty == true
        ? item.serviceName!
        : item.description;
    final subtitle = [
      if (diagnosis != null) '${l10n.diagnosis}: $diagnosis',
      if (item.toothNumber?.trim().isNotEmpty ?? false)
        '${l10n.tooth} ${item.toothNumber}',
      if (surface != null) '${l10n.surface}: $surface',
      '${l10n.status}: ${_treatmentPlanItemStatusLabel(l10n, item.status)}',
      if (item.unitPrice > 0)
        '${l10n.unitPrice}: ${item.unitPrice.toStringAsFixed(2)}',
    ].join(' - ');

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: FluentTheme.of(context).typography.caption,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          AppButton.secondary(
            label: selected ? l10n.added : l10n.addToVisit,
            icon: selected ? FluentIcons.check_mark : FluentIcons.add,
            compact: true,
            onPressed: selected ? null : onAdd,
          ),
        ],
      ),
    );
  }
}

class _VisitTeethEditor extends StatelessWidget {
  const _VisitTeethEditor({
    required this.teeth,
    required this.services,
    required this.serviceSearch,
    required this.doctorId,
    required this.branchId,
    required this.canEmergencyOverride,
    required this.onChanged,
  });

  final List<VisitToothModel> teeth;
  final List<ServiceCatalogItemModel> services;
  final Future<List<ServiceCatalogItemModel>> Function(String query)
  serviceSearch;
  final int? doctorId;
  final int? branchId;
  final bool canEmergencyOverride;
  final ValueChanged<VisitToothModel> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    if (teeth.isEmpty) {
      return AppCard(
        child: AppStatusChip(
          label: l10n.noTeethSelected,
          tone: AppStatusTone.neutral,
        ),
      );
    }

    return Column(
      children: [
        for (final tooth in teeth) ...[
          Builder(
            builder: (context) {
              final treatmentWithoutPlan = _requiresEmergencyOverride(tooth);
              final serviceSelectionEnabled =
                  tooth.treatmentPlanItemId != null || canEmergencyOverride;
              return AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        AppStatusChip(
                          label: '${l10n.tooth} ${tooth.toothNumber}',
                          tone: AppStatusTone.info,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(child: Text(l10n.surfacesInvolved)),
                      ],
                    ),
                    if (tooth.treatmentPlanItemId == null) ...[
                      const SizedBox(height: AppSpacing.sm),
                      InfoBar(
                        title: Text(l10n.emergencyTreatmentWithoutPlan),
                        content: Text(
                          canEmergencyOverride
                              ? l10n.emergencyOverrideReasonRequired
                              : l10n.emergencyOverridePermissionRequired,
                        ),
                        severity: canEmergencyOverride
                            ? InfoBarSeverity.warning
                            : InfoBarSeverity.error,
                      ),
                    ],
                    if (tooth.serviceRequiresLabWork) ...[
                      const SizedBox(height: AppSpacing.sm),
                      InfoBar(
                        title: Text(
                          tooth.clinicalLabCaseId == null
                              ? l10n.labWorks
                              : l10n.linkedLabCase,
                        ),
                        content: Text(
                          tooth.clinicalLabCaseId == null
                              ? l10n.labCaseRequiredForService
                              : l10n.labCaseLinkedForService,
                        ),
                        severity: tooth.clinicalLabCaseId == null
                            ? InfoBarSeverity.warning
                            : InfoBarSeverity.success,
                      ),
                    ],
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: AppSpacing.md,
                      runSpacing: AppSpacing.sm,
                      children: [
                        SizedBox(
                          width: 170,
                          child: AppDropdownField<String>(
                            label: l10n.surface,
                            value: tooth.surface,
                            placeholder: l10n.select,
                            items: visitDropdownItems(
                              visitToothSurfaces,
                              tooth.surface,
                            ),
                            itemLabel: (item) => visitSurfaceLabel(l10n, item),
                            onChanged: (value) {
                              final updated = tooth.copyWith(
                                surface: value,
                                surfaceCount: 1,
                              );
                              onChanged(
                                _withSuggestedPrice(
                                  updated,
                                  _serviceById(services, updated.serviceId),
                                  doctorId: doctorId,
                                  branchId: branchId,
                                ),
                              );
                            },
                          ),
                        ),
                        SizedBox(
                          width: 110,
                          child: AppTextField(
                            label: l10n.surfaceCount,
                            initialValue: tooth.surfaceCount?.toString() ?? '1',
                            onChanged: (value) {
                              final updated = tooth.copyWith(
                                surfaceCount: int.tryParse(value.trim()) ?? 1,
                              );
                              onChanged(
                                _withSuggestedPrice(
                                  updated,
                                  _serviceById(services, updated.serviceId),
                                  doctorId: doctorId,
                                  branchId: branchId,
                                ),
                              );
                            },
                          ),
                        ),
                        SizedBox(
                          width: 240,
                          child: AppSelectorField<ServiceCatalogItemModel>(
                            label: l10n.treatmentCode,
                            value: tooth.serviceId?.toString() ?? '',
                            placeholder: l10n.select,
                            enabled: serviceSelectionEnabled,
                            items: services,
                            search: serviceSearch,
                            filterLocally: false,
                            itemValue: (service) => service.id.toString(),
                            itemLabel: (service) =>
                                '${service.name} - ${service.defaultUnitPrice.toStringAsFixed(2)} ${service.currency}',
                            onChanged: (value) {
                              final service = _serviceById(
                                services,
                                int.tryParse(value ?? ''),
                              );
                              final updated = tooth.copyWith(
                                serviceId: int.tryParse(value ?? ''),
                                isEmergencyOverride:
                                    tooth.treatmentPlanItemId == null &&
                                    value != null &&
                                    value.isNotEmpty,
                              );
                              onChanged(
                                _withSuggestedPrice(
                                  updated,
                                  service,
                                  doctorId: doctorId,
                                  branchId: branchId,
                                ),
                              );
                            },
                            onItemSelected: (service) {
                              if (service == null) {
                                onChanged(tooth.copyWith(clearService: true));
                                return;
                              }
                              onChanged(
                                _withSuggestedPrice(
                                  tooth.copyWith(
                                    serviceId: service.id,
                                    serviceUuid: service.uuid,
                                    serviceName: service.name,
                                    serviceRequiresLabWork:
                                        service.requiresLabWork,
                                    treatmentCode: service.code,
                                    isEmergencyOverride:
                                        tooth.treatmentPlanItemId == null,
                                  ),
                                  service,
                                  doctorId: doctorId,
                                  branchId: branchId,
                                ),
                              );
                            },
                          ),
                        ),
                        SizedBox(
                          width: 190,
                          child: AppDropdownField<String>(
                            label: l10n.conditionBefore,
                            value: tooth.conditionBefore,
                            placeholder: l10n.conditionBeforeHelp,
                            items: visitDropdownItems(
                              visitConditionBeforeCodes,
                              tooth.conditionBefore,
                            ),
                            itemLabel: (item) =>
                                visitConditionLabel(l10n, item),
                            onChanged: (value) => onChanged(
                              tooth.copyWith(conditionBefore: value),
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 155,
                          child: AppDropdownField<String>(
                            label: l10n.severity,
                            value: tooth.severity,
                            placeholder: l10n.select,
                            items: const ['low', 'medium', 'high', 'urgent'],
                            itemLabel: (item) => _severityLabel(context, item),
                            onChanged: (value) {
                              final updated = tooth.copyWith(severity: value);
                              onChanged(
                                _withSuggestedPrice(
                                  updated,
                                  _serviceById(services, updated.serviceId),
                                  doctorId: doctorId,
                                  branchId: branchId,
                                ),
                              );
                            },
                          ),
                        ),
                        SizedBox(
                          width: 160,
                          child: AppTextField(
                            label: l10n.materialType,
                            initialValue: tooth.materialType,
                            onChanged: (value) {
                              final updated = tooth.copyWith(
                                materialType: value.trim(),
                              );
                              onChanged(
                                _withSuggestedPrice(
                                  updated,
                                  _serviceById(services, updated.serviceId),
                                  doctorId: doctorId,
                                  branchId: branchId,
                                ),
                              );
                            },
                          ),
                        ),
                        SizedBox(
                          width: 190,
                          child: AppDropdownField<String>(
                            label: l10n.conditionAfter,
                            value: tooth.conditionAfter,
                            placeholder: l10n.conditionAfterHelp,
                            items: visitDropdownItems(
                              visitConditionAfterCodes,
                              tooth.conditionAfter,
                            ),
                            itemLabel: (item) =>
                                visitConditionLabel(l10n, item),
                            onChanged: (value) => onChanged(
                              tooth.copyWith(conditionAfter: value),
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (treatmentWithoutPlan) ...[
                      const SizedBox(height: AppSpacing.sm),
                      AppTextField(
                        label: l10n.emergencyOverrideReason,
                        initialValue: tooth.emergencyOverrideReason,
                        enabled: canEmergencyOverride,
                        maxLines: 2,
                        onChanged: (value) => onChanged(
                          tooth.copyWith(
                            isEmergencyOverride:
                                _hasTreatmentWithoutPlan(tooth),
                            emergencyOverrideReason: value.trim(),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.sm),
                    AppTextField(
                      label: l10n.notes,
                      initialValue: tooth.notes,
                      maxLines: 2,
                      onChanged: (value) =>
                          onChanged(tooth.copyWith(notes: value.trim())),
                    ),
                    if (tooth.proposedUnitPrice != null ||
                        tooth.serviceName != null ||
                        tooth.treatmentCode != null) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(_serviceSummary(l10n, tooth)),
                    ],
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
      ],
    );
  }
}

bool _isExecutableVisitTreatmentPlan(TreatmentPlanModel plan) {
  return (plan.status == 'approved' || plan.status == 'in_progress') &&
      (plan.approvalStatus == 'approved' ||
          plan.approvalStatus == 'patient_approved');
}

bool _requiresEmergencyOverride(VisitToothModel tooth) {
  return tooth.treatmentPlanItemId == null && _hasTreatmentWithoutPlan(tooth);
}

bool _hasTreatmentWithoutPlan(VisitToothModel tooth) {
  return tooth.serviceId != null ||
      (tooth.treatmentCode?.trim().isNotEmpty ?? false);
}

String _dateOnly(DateTime date) {
  final local = date.toLocal();
  return '${local.year}-${local.month.toString().padLeft(2, '0')}-${local.day.toString().padLeft(2, '0')}';
}

String _serviceSummary(AppLocalizations l10n, VisitToothModel tooth) {
  final parts = [
    if (tooth.dentalChartConditionCode != null)
      '${l10n.diagnosis}: ${dentalChartConditionLabel(l10n, tooth.dentalChartConditionCode, tooth.dentalChartConditionLabel)}',
    tooth.serviceName ??
        tooth.treatmentLabel ??
        visitTreatmentCodeLabel(l10n, tooth.treatmentCode),
    if (tooth.serviceRequiresLabWork) l10n.lab,
    if (tooth.materialType?.trim().isNotEmpty ?? false) tooth.materialType!,
    if (tooth.proposedUnitPrice != null)
      '${l10n.unitPrice}: ${tooth.proposedUnitPrice!.toStringAsFixed(2)}',
  ];
  return parts
      .where((part) => part.trim().isNotEmpty && part != '-')
      .join(' - ');
}

VisitToothModel _withSuggestedPrice(
  VisitToothModel tooth,
  ServiceCatalogItemModel? service, {
  required int? doctorId,
  required int? branchId,
}) {
  if (service == null) return tooth;
  return tooth.copyWith(
    proposedUnitPrice: service.priceFor(
      toothNumber: tooth.toothNumber,
      surface: tooth.surface,
      surfaceCount: tooth.surfaceCount,
      severity: tooth.severity,
      doctorId: doctorId,
      branchId: branchId,
      materialType: tooth.materialType,
    ),
  );
}

ServiceCatalogItemModel? _serviceById(
  List<ServiceCatalogItemModel> services,
  int? id,
) {
  if (id == null) return null;
  for (final service in services) {
    if (service.id == id) return service;
  }
  return null;
}

String _severityLabel(BuildContext context, String value) {
  final ar = Localizations.localeOf(context).languageCode.startsWith('ar');
  return switch (value) {
    'low' => ar ? 'خفيفة' : 'Low',
    'medium' => ar ? 'متوسطة' : 'Medium',
    'high' => ar ? 'شديدة' : 'High',
    'urgent' => ar ? 'عاجلة' : 'Urgent',
    _ => value,
  };
}

DateTime? _parseDateOnly(String? value) {
  if (value == null) return null;
  final trimmed = value.trim();
  if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(trimmed)) {
    return null;
  }
  return DateTime.tryParse(trimmed);
}

int _surfaceCount(String? surface) {
  if (surface == null || surface.trim().isEmpty) return 1;
  final count = surface
      .split(RegExp(r'[,;\s|]+'))
      .where((part) => part.trim().isNotEmpty)
      .length;
  return count.clamp(1, 6);
}

int _priorityRank(String? priority) {
  return switch (priority) {
    'urgent' => 4,
    'high' => 3,
    'normal' => 2,
    'medium' => 2,
    'low' => 1,
    _ => 0,
  };
}

String _treatmentPlanItemStatusLabel(AppLocalizations l10n, String status) {
  return switch (status) {
    'planned' => l10n.planned,
    'accepted' => l10n.accepted,
    'in_progress' => l10n.inProgress,
    'completed' => l10n.completed,
    'cancelled' => l10n.cancelled,
    _ => status,
  };
}

class _LinkedWorkflowsCard extends ConsumerWidget {
  const _LinkedWorkflowsCard({
    required this.draftBuilder,
    required this.ensureSavedVisit,
  });

  final _VisitWorkflowDraft Function() draftBuilder;
  final Future<VisitModel?> Function() ensureSavedVisit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final auth = ref.watch(authControllerProvider);

    final draft = draftBuilder();
    final hasSavedVisit = draft.hasSavedVisitLink;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!hasSavedVisit) ...[
            InfoBar(
              title: Text(l10n.visitDetails),
              content: Text(l10n.visitLinkedWorkflowsSaveFirstHint),
              severity: InfoBarSeverity.info,
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              if (auth.hasPermission(PermissionKeys.clinicalAttachmentsManage))
                AppButton.secondary(
                  label: l10n.addImageXray,
                  icon: FluentIcons.photo2,
                  compact: true,
                  onPressed: () => _addAttachment(context, ref),
                ),
              if (auth.hasPermission(
                PermissionKeys.clinicalPrescriptionsManage,
              ))
                AppButton.secondary(
                  label: l10n.addPrescription,
                  icon: FluentIcons.edit_note,
                  compact: true,
                  onPressed: () => _addPrescription(context, ref),
                ),
              if (auth.hasPermission(PermissionKeys.clinicalLabCasesManage))
                AppButton.secondary(
                  label: l10n.labWorks,
                  icon: FluentIcons.test_plan,
                  compact: true,
                  onPressed: () => _addLabCase(context, ref),
                ),
              if (auth.hasPermission(PermissionKeys.clinicalNotesManage))
                AppButton.secondary(
                  label: l10n.clinicalNotes,
                  icon: FluentIcons.edit_note,
                  compact: true,
                  onPressed: () => _addClinicalNote(context, ref),
                ),
              if (auth.hasPermission(PermissionKeys.financeInvoicesCreate))
                AppButton.secondary(
                  label: l10n.addInvoiceItem,
                  icon: FluentIcons.invoice,
                  compact: true,
                  onPressed: () => _createInvoice(context, ref),
                ),
              if (auth.hasPermission(PermissionKeys.financePaymentsCreate))
                AppButton.secondary(
                  label: l10n.addPayment,
                  icon: FluentIcons.payment_card,
                  compact: true,
                  onPressed: () => _addPayment(context, ref),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _addAttachment(BuildContext context, WidgetRef ref) async {
    final draft = await _savedDraft(context);
    if (draft == null || !context.mounted) {
      return;
    }
    final tooth = draft.primaryTooth;
    final saved = await showClinicalAttachmentDialog(
      context: context,
      ref: ref,
      patientUuid: draft.patientUuid,
      visitId: draft.visit?.id,
      visitUuid: draft.visit!.uuid,
      toothNumber: tooth?.toothNumber,
      surface: tooth?.surface,
    );
    if (saved != null) {
      final query = ClinicalAttachmentsQuery(
        patientUuid: draft.patientUuid,
        visitId: draft.visit!.id,
        visitUuid: draft.visit!.uuid,
      );
      ref.invalidate(clinicalAttachmentsProvider(query));
    }
  }

  Future<void> _addPrescription(BuildContext context, WidgetRef ref) async {
    final draft = await _savedDraft(context);
    if (draft == null || !context.mounted) {
      return;
    }
    final tooth = draft.primaryTooth;
    final saved = await showClinicalPrescriptionDialog(
      context: context,
      ref: ref,
      patientUuid: draft.patientUuid,
      visitId: draft.visit?.id,
      visitUuid: draft.visit!.uuid,
      doctorId: draft.doctorId,
      toothNumber: tooth?.toothNumber,
      surface: tooth?.surface,
      diagnosis: draft.diagnosis,
    );
    if (saved != null) {
      final query = ClinicalPrescriptionsQuery(
        patientUuid: draft.patientUuid,
        visitId: draft.visit!.id,
        visitUuid: draft.visit!.uuid,
      );
      ref.invalidate(clinicalPrescriptionsProvider(query));
    }
  }

  Future<void> _addLabCase(BuildContext context, WidgetRef ref) async {
    final draft = await _savedDraft(context);
    if (draft == null || !context.mounted) {
      return;
    }
    final tooth = draft.primaryTooth;
    final saved = await showClinicalLabCaseDialog(
      context: context,
      ref: ref,
      patientUuid: draft.patientUuid,
      visitId: draft.visit?.id,
      visitUuid: draft.visit!.uuid,
      toothNumber: tooth?.toothNumber,
      surface: tooth?.surface,
      serviceId: tooth?.serviceId,
      serviceName: tooth?.serviceName,
      dentalChartItemId: tooth?.dentalChartItemId,
      dentalChartItemUuid: tooth?.dentalChartItemUuid,
      treatmentPlanItemId: tooth?.treatmentPlanItemId,
      treatmentPlanItemUuid: tooth?.treatmentPlanItemUuid,
      initialWorkType:
          tooth?.serviceName ?? tooth?.treatmentCode ?? draft.treatmentDone,
    );
    if (saved != null) {
      final query = ClinicalLabCasesQuery(
        patientUuid: draft.patientUuid,
        visitId: draft.visit!.id,
        visitUuid: draft.visit!.uuid,
      );
      ref.invalidate(clinicalLabCasesProvider(query));
    }
  }

  Future<void> _addClinicalNote(BuildContext context, WidgetRef ref) async {
    final draft = await _savedDraft(context);
    if (draft == null || !context.mounted) {
      return;
    }
    final tooth = draft.primaryTooth;
    await showClinicalNoteDialog(
      context: context,
      ref: ref,
      patientUuid: draft.patientUuid,
      visitId: draft.visit?.id,
      visitUuid: draft.visit!.uuid,
      toothNumber: tooth?.toothNumber,
      surface: tooth?.surface,
      initialTitle: draft.diagnosis,
      initialBody: draft.treatmentDone ?? draft.diagnosis,
    );
  }

  Future<void> _createInvoice(BuildContext context, WidgetRef ref) async {
    final draft = await _savedDraft(context);
    if (draft == null || !context.mounted) {
      return;
    }
    if (draft.patientUuid.isEmpty) {
      await AppToast.show(
        context,
        title: AppLocalizations.of(context).patientUuid,
        message: AppLocalizations.of(context).patientUuidRequiredBeforeInvoice,
        type: AppToastType.warning,
      );
      return;
    }

    final saved = await showCreateInvoiceDialog(
      context: context,
      ref: ref,
      initialInvoice: InvoiceModel(
        uuid: '',
        patientUuid: draft.patientUuid,
        patientName: draft.patientName,
        visitId: draft.visit?.id,
        visitUuid: draft.visit?.uuid,
        doctorId: draft.doctorId,
        doctorUuid: draft.doctorUuid,
        branchId: draft.branchId,
        invoiceDate: DateTime.now(),
        status: 'unpaid',
        notes: draft.treatmentDone ?? draft.diagnosis,
        items: draft.invoiceItems(AppLocalizations.of(context)),
      ),
    );
    if (saved != null && draft.visit != null) {
      ref.invalidate(visitInvoicesProvider(draft.visit!.uuid));
      ref.invalidate(visitPaymentsProvider(draft.visit!.uuid));
    }
  }

  Future<void> _addPayment(BuildContext context, WidgetRef ref) async {
    final draft = await _savedDraft(context);
    if (draft == null || !context.mounted) {
      return;
    }

    final invoices = await ref.read(
      visitInvoicesProvider(draft.visit!.uuid).future,
    );
    if (!context.mounted) {
      return;
    }
    InvoiceModel? invoice;
    for (final item in invoices) {
      if (item.remainingAmount > 0) {
        invoice = item;
        break;
      }
    }
    if (invoice == null) {
      await AppToast.show(
        context,
        title: AppLocalizations.of(context).payment,
        message: AppLocalizations.of(context).visitPaymentRequiresInvoice,
        type: AppToastType.warning,
      );
      return;
    }

    final saved = await showReceivePaymentDialog(
      context: context,
      ref: ref,
      invoice: invoice,
    );
    if (saved != null) {
      ref.invalidate(visitInvoicesProvider(draft.visit!.uuid));
      ref.invalidate(visitPaymentsProvider(draft.visit!.uuid));
    }
  }

  Future<_VisitWorkflowDraft?> _savedDraft(BuildContext context) async {
    var draft = draftBuilder();
    if (draft.hasSavedVisitLink) {
      return draft;
    }

    final saved = await ensureSavedVisit();
    if (saved == null || !context.mounted) {
      return null;
    }

    draft = draftBuilder();
    return draft.hasSavedVisitLink ? draft : null;
  }
}

class _VisitWorkflowDraft {
  const _VisitWorkflowDraft({
    required this.visit,
    required this.patientUuid,
    required this.patientName,
    required this.doctorId,
    required this.doctorUuid,
    required this.branchId,
    required this.diagnosis,
    required this.treatmentDone,
    required this.teeth,
  });

  final VisitModel? visit;
  final String patientUuid;
  final String? patientName;
  final int? doctorId;
  final String? doctorUuid;
  final int? branchId;
  final String? diagnosis;
  final String? treatmentDone;
  final List<VisitToothModel> teeth;

  VisitToothModel? get primaryTooth => teeth.isEmpty ? null : teeth.first;
  bool get hasSavedVisitLink =>
      patientUuid.isNotEmpty && (visit?.uuid.isNotEmpty ?? false);

  List<InvoiceItemModel> invoiceItems(AppLocalizations l10n) {
    final billableTeeth = teeth
        .where(
          (tooth) =>
              tooth.serviceId != null ||
              (tooth.treatmentCode?.trim().isNotEmpty ?? false),
        )
        .toList();

    if (teeth.isEmpty) {
      return [
        InvoiceItemModel(
          visitId: visit?.id,
          visitUuid: visit?.uuid,
          description: visitInvoiceDescription(
            l10n,
            treatmentCode: null,
            treatmentDone: treatmentDone,
            diagnosis: diagnosis,
            fallback: l10n.clinicalVisitInvoiceDescription,
          ),
          quantity: 1,
          unitPrice: 0,
        ),
      ];
    }

    if (billableTeeth.isEmpty) {
      return const [];
    }

    return [
      for (final tooth in billableTeeth)
        InvoiceItemModel(
          visitId: visit?.id,
          visitUuid: visit?.uuid,
          treatmentPlanItemId: tooth.treatmentPlanItemId,
          clinicalLabCaseId: tooth.clinicalLabCaseId,
          clinicalLabCaseUuid: tooth.clinicalLabCaseUuid,
          toothNumber: tooth.toothNumber,
          surface: tooth.surface,
          serviceId: tooth.serviceId,
          hasLabWork: tooth.serviceRequiresLabWork,
          description: visitInvoiceDescription(
            l10n,
            treatmentCode: tooth.treatmentCode,
            serviceName: tooth.serviceName,
            treatmentDone: treatmentDone,
            diagnosis: diagnosis,
            fallback: l10n.toothTreatmentInvoiceDescription,
          ),
          quantity: 1,
          unitPrice: tooth.proposedUnitPrice ?? 0,
        ),
    ];
  }
}
