import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/providers/reference_selector_providers.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_form_fields.dart';
import '../../../../shared/widgets/app_toast.dart';
import '../../../accounting/data/models/service_catalog_item_model.dart';
import '../../../branches/presentation/providers/branch_context_provider.dart';
import '../../../dental_chart/data/models/dental_chart_item_model.dart';
import '../../../dental_chart/presentation/providers/dental_chart_providers.dart';
import '../../../dental_chart/presentation/widgets/odontogram_chart.dart';
import '../../../visits/data/models/visit_model.dart';
import '../../../visits/presentation/widgets/visit_teeth_mini_odontogram.dart';
import '../../data/models/treatment_plan_model.dart';
import '../providers/treatment_plans_providers.dart';

Future<TreatmentPlanModel?> showTreatmentPlanFormDialog({
  required BuildContext context,
  required WidgetRef ref,
  TreatmentPlanModel? plan,
  String? patientUuid,
  String? initialTitle,
  List<TreatmentPlanItemModel> initialItems = const [],
}) {
  return showDialog<TreatmentPlanModel>(
    context: context,
    builder: (_) => TreatmentPlanFormDialog(
      plan: plan,
      patientUuid: patientUuid,
      initialTitle: initialTitle,
      initialItems: initialItems,
    ),
  );
}

final _openDiagnosesForTreatmentPlanProvider =
    FutureProvider.family<List<DentalChartItemModel>, String>((
      ref,
      patientUuid,
    ) async {
      if (patientUuid.trim().isEmpty) return const [];

      final repository = ref.watch(dentalChartRepositoryProvider);
      final byUuid = <String, DentalChartItemModel>{};
      for (final dentition in const ['permanent', 'deciduous', 'mixed']) {
        for (final status in const ['current', 'follow_up']) {
          final chart = await repository.chart(
            patientUuid,
            dentitionType: dentition,
            status: status,
            showHistory: false,
          );
          for (final item in chart.items) {
            if (item.conditionCode == 'healthy') continue;
            if (item.treatmentPlanItemId != null) continue;
            byUuid[item.uuid] = item;
          }
        }
      }

      final items = byUuid.values.toList()
        ..sort((a, b) {
          final severity = _severityRank(
            b.severity,
          ).compareTo(_severityRank(a.severity));
          if (severity != 0) return severity;
          final tooth = a.toothNumber.compareTo(b.toothNumber);
          if (tooth != 0) return tooth;
          return (a.surface ?? '').compareTo(b.surface ?? '');
        });
      return items;
    });

class TreatmentPlanFormDialog extends ConsumerStatefulWidget {
  const TreatmentPlanFormDialog({
    this.plan,
    this.patientUuid,
    this.initialTitle,
    this.initialItems = const [],
    super.key,
  });

  final TreatmentPlanModel? plan;
  final String? patientUuid;
  final String? initialTitle;
  final List<TreatmentPlanItemModel> initialItems;

  @override
  ConsumerState<TreatmentPlanFormDialog> createState() =>
      _TreatmentPlanFormDialogState();
}

class _TreatmentPlanFormDialogState
    extends ConsumerState<TreatmentPlanFormDialog> {
  late final TextEditingController _patientUuidController;
  late final TextEditingController _titleController;
  late final TextEditingController _doctorController;
  late final TextEditingController _doctorUuidController;
  late final TextEditingController _branchController;
  late final TextEditingController _diagnosisController;
  late final TextEditingController _summaryController;
  late final TextEditingController _stagesController;
  late final TextEditingController _notesController;
  late String _priority;
  final List<_ItemDraft> _items = [];

  @override
  void initState() {
    super.initState();
    final plan = widget.plan;
    _patientUuidController = TextEditingController(
      text: plan?.patientUuid ?? widget.patientUuid ?? '',
    );
    _titleController = TextEditingController(
      text: plan?.title ?? widget.initialTitle ?? '',
    );
    _doctorController = TextEditingController(
      text: plan?.doctorId?.toString() ?? '',
    );
    _doctorUuidController = TextEditingController(text: plan?.doctorUuid ?? '');
    _branchController = TextEditingController(
      text:
          plan?.branchId?.toString() ??
          selectedBranchIdValue(
            ref.read(selectedBranchIdProvider),
          )?.toString() ??
          '',
    );
    _diagnosisController = TextEditingController(text: plan?.diagnosis ?? '');
    _summaryController = TextEditingController(text: plan?.summary ?? '');
    _stagesController = TextEditingController(
      text: plan?.stages.map((stage) => stage.name).join(', ') ?? 'Treatment',
    );
    _notesController = TextEditingController(text: plan?.notes ?? '');
    _priority = plan?.priority ?? 'normal';
    if (plan?.items.isNotEmpty == true) {
      _items.addAll(plan!.items.map(_ItemDraft.fromModel));
    } else if (widget.initialItems.isNotEmpty) {
      _items.addAll(widget.initialItems.map(_ItemDraft.fromModel));
    } else {
      _items.add(_ItemDraft());
    }
  }

  @override
  void dispose() {
    _patientUuidController.dispose();
    _titleController.dispose();
    _doctorController.dispose();
    _doctorUuidController.dispose();
    _branchController.dispose();
    _diagnosisController.dispose();
    _summaryController.dispose();
    _stagesController.dispose();
    _notesController.dispose();
    for (final item in _items) {
      item.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(treatmentPlanControllerProvider);
    final l10n = AppLocalizations.of(context);
    final patients = ref
        .watch(patientSelectorProvider)
        .maybeWhen(data: (items) => items, orElse: () => []);
    final doctors = ref
        .watch(doctorSelectorProvider)
        .maybeWhen(data: (items) => items, orElse: () => []);
    final branches = ref
        .watch(branchSelectorProvider)
        .maybeWhen(data: (items) => items, orElse: () => []);
    final visits = ref
        .watch(patientVisitSelectorProvider(_patientUuidController.text.trim()))
        .maybeWhen(data: (items) => items, orElse: () => const <VisitModel>[]);
    final patientUuid = _patientUuidController.text.trim();
    final openDiagnoses = patientUuid.isEmpty
        ? const AsyncValue<List<DentalChartItemModel>>.data([])
        : ref.watch(_openDiagnosesForTreatmentPlanProvider(patientUuid));
    final referenceSearch = ref.read(referenceSelectorSearchProvider);
    return ContentDialog(
      title: Text(
        widget.plan == null ? l10n.newTreatmentPlan : l10n.editTreatmentPlan,
      ),
      constraints: const BoxConstraints(maxWidth: 860, maxHeight: 760),
      content: SizedBox(
        width: 820,
        height: 600,
        child: ListView(
          children: [
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: AppSelectorField(
                    label: l10n.patient,
                    value: _patientUuidController.text,
                    items: patients,
                    search: referenceSearch.patients,
                    filterLocally: false,
                    itemValue: (patient) => patient.uuid,
                    itemLabel: (patient) => patient.fullName,
                    onChanged: (value) {
                      setState(() => _patientUuidController.text = value ?? '');
                    },
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  flex: 2,
                  child: InfoLabel(
                    label: l10n.title,
                    child: TextBox(controller: _titleController),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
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
                      _doctorController.text = doctor?.id?.toString() ?? '';
                      _doctorUuidController.text = doctor?.uuid ?? '';
                    },
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: AppSelectorField(
                    label: l10n.branch,
                    value: _branchController.text,
                    items: branches,
                    search: referenceSearch.branches,
                    filterLocally: false,
                    itemValue: (branch) => branch.id.toString(),
                    itemLabel: (branch) => branch.name,
                    onChanged: (value) {
                      _branchController.text = value ?? '';
                    },
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: InfoLabel(
                    label: l10n.priority,
                    child: ComboBox<String>(
                      value: _priority,
                      items: [
                        ComboBoxItem(value: 'low', child: Text(l10n.low)),
                        ComboBoxItem(value: 'normal', child: Text(l10n.medium)),
                        ComboBoxItem(value: 'high', child: Text(l10n.high)),
                        ComboBoxItem(value: 'urgent', child: Text(l10n.urgent)),
                      ],
                      onChanged: (value) =>
                          setState(() => _priority = value ?? 'normal'),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            InfoLabel(
              label: l10n.diagnosis,
              child: TextBox(controller: _diagnosisController, maxLines: 2),
            ),
            const SizedBox(height: AppSpacing.sm),
            _OpenDiagnosesPanel(
              diagnoses: openDiagnoses,
              selectedUuids: _items
                  .map((item) => item.dentalChartItemUuid)
                  .whereType<String>()
                  .toSet(),
              onAdd: _addDiagnosisItem,
            ),
            const SizedBox(height: AppSpacing.md),
            InfoLabel(
              label: l10n.planSummary,
              child: TextBox(controller: _summaryController, maxLines: 2),
            ),
            const SizedBox(height: AppSpacing.md),
            InfoLabel(
              label: l10n.stagesCommaSeparated,
              child: TextBox(controller: _stagesController),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.treatmentItems,
                    style: FluentTheme.of(context).typography.subtitle,
                  ),
                ),
                AppButton.secondary(
                  label: l10n.addItem,
                  icon: FluentIcons.add,
                  compact: true,
                  onPressed: () => setState(() => _items.add(_ItemDraft())),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            for (var index = 0; index < _items.length; index += 1)
              _ItemEditor(
                key: ValueKey(_items[index]),
                index: index,
                item: _items[index],
                visits: visits,
                doctorId: int.tryParse(_doctorController.text.trim()),
                branchId:
                    int.tryParse(_branchController.text.trim()) ??
                    selectedBranchIdValue(ref.read(selectedBranchIdProvider)),
                onChanged: () => setState(() {}),
                onRemove: _items.length == 1
                    ? null
                    : () {
                        setState(() {
                          _items.removeAt(index).dispose();
                        });
                      },
              ),
            const SizedBox(height: AppSpacing.md),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Text(
                '${l10n.total}: ${_items.fold<double>(0, (sum, item) => sum + item.total).toStringAsFixed(2)}',
                style: FluentTheme.of(context).typography.subtitle,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            InfoLabel(
              label: l10n.notes,
              child: TextBox(controller: _notesController, maxLines: 2),
            ),
            if (state.errorMessage != null) ...[
              const SizedBox(height: AppSpacing.md),
              InfoBar(
                title: Text(l10n.unableToSaveTreatmentPlan),
                content: Text(state.errorMessage!),
                severity: InfoBarSeverity.error,
              ),
            ],
          ],
        ),
      ),
      actions: [
        Button(
          onPressed: state.isSaving
              ? null
              : () => Navigator.of(context, rootNavigator: true).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: state.isSaving ? null : _save,
          child: state.isSaving
              ? const ProgressRing()
              : Text(widget.plan == null ? l10n.createPlan : l10n.saveChanges),
        ),
      ],
    );
  }

  Future<void> _save() async {
    if (_patientUuidController.text.trim().isEmpty ||
        _titleController.text.trim().isEmpty ||
        _items.any((item) => item.description.text.trim().isEmpty)) {
      await AppToast.show(
        context,
        title: AppLocalizations.of(context).treatmentPlanIncomplete,
        message: AppLocalizations.of(context).treatmentPlanRequiredFields,
        type: AppToastType.warning,
      );
      return;
    }

    final stageNames = _stagesController.text
        .split(',')
        .map((stage) => stage.trim())
        .where((stage) => stage.isNotEmpty)
        .toList();
    final stages = [
      for (var index = 0; index < stageNames.length; index += 1)
        TreatmentPlanStageModel(
          uuid: widget.plan?.stages.elementAtOrNull(index)?.uuid ?? '',
          name: stageNames[index],
          sequence: index + 1,
          status:
              widget.plan?.stages.elementAtOrNull(index)?.status ?? 'planned',
        ),
    ];
    final firstStage = stages.isEmpty ? null : stages.first.uuid;

    final plan = TreatmentPlanModel(
      uuid: widget.plan?.uuid ?? '',
      patientUuid: _patientUuidController.text.trim(),
      patientName: widget.plan?.patientName,
      doctorId: int.tryParse(_doctorController.text.trim()),
      doctorUuid: _doctorUuidController.text.trim().isEmpty
          ? null
          : _doctorUuidController.text.trim(),
      branchId:
          int.tryParse(_branchController.text.trim()) ??
          selectedBranchIdValue(ref.read(selectedBranchIdProvider)),
      planNumber: widget.plan?.planNumber,
      title: _titleController.text.trim(),
      diagnosis: _nullIfEmpty(_diagnosisController.text),
      summary: _nullIfEmpty(_summaryController.text),
      priority: _priority,
      status: widget.plan?.status ?? 'draft',
      approvalStatus: widget.plan?.approvalStatus ?? 'draft',
      notes: _nullIfEmpty(_notesController.text),
      stages: stages,
      items: [
        for (final draft in _items)
          draft.toModel(
            planUuid: widget.plan?.uuid,
            patientUuid: _patientUuidController.text.trim(),
            stageUuid: firstStage,
          ),
      ],
      syncVersion: widget.plan?.syncVersion ?? 1,
      createdAt: widget.plan?.createdAt,
      updatedAt: DateTime.now(),
    );

    final controller = ref.read(treatmentPlanControllerProvider.notifier);
    final saved = widget.plan == null
        ? await controller.create(plan)
        : await controller.update(plan);
    if (saved != null && mounted) {
      Navigator.of(context, rootNavigator: true).pop(saved);
    }
  }

  void _addDiagnosisItem(DentalChartItemModel diagnosis) {
    if (_items.any((item) => item.dentalChartItemUuid == diagnosis.uuid)) {
      return;
    }
    setState(() {
      if (_items.length == 1 && _items.first.isEmptyDraft) {
        _items.removeAt(0).dispose();
      }
      final item = _ItemDraft.fromDiagnosis(diagnosis);
      final l10n = AppLocalizations.of(context);
      item.description.text =
          '${l10n.treatmentPlans}: ${item.localizedDiagnosisSummary(l10n)}';
      _items.add(item);
      if (_diagnosisController.text.trim().isEmpty) {
        _diagnosisController.text = item.localizedDiagnosisSummary(l10n);
      }
      if (_titleController.text.trim().isEmpty) {
        _titleController.text =
            '${l10n.treatmentPlans} - ${l10n.tooth} ${diagnosis.toothNumber}';
      }
    });
  }

  String? _nullIfEmpty(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  String _doctorSelectorValue(List<dynamic> doctors) {
    if (_doctorUuidController.text.isNotEmpty) {
      return _doctorUuidController.text;
    }
    final doctorId = int.tryParse(_doctorController.text.trim());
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

class _OpenDiagnosesPanel extends StatelessWidget {
  const _OpenDiagnosesPanel({
    required this.diagnoses,
    required this.selectedUuids,
    required this.onAdd,
  });

  final AsyncValue<List<DentalChartItemModel>> diagnoses;
  final Set<String> selectedUuids;
  final ValueChanged<DentalChartItemModel> onAdd;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return diagnoses.when(
      loading: () => InfoBar(
        title: Text(l10n.openDiagnoses),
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
      data: (items) {
        if (items.isEmpty) {
          return InfoBar(
            title: Text(l10n.openDiagnoses),
            content: Text(l10n.noOpenDiagnosesForPlan),
            severity: InfoBarSeverity.info,
          );
        }

        return Expander(
          initiallyExpanded: true,
          header: Text(l10n.openDiagnoses),
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.chooseDiagnosesForTreatmentPlan,
                style: FluentTheme.of(context).typography.caption,
              ),
              const SizedBox(height: AppSpacing.sm),
              for (final item in items)
                _OpenDiagnosisTile(
                  item: item,
                  selected: selectedUuids.contains(item.uuid),
                  onAdd: () => onAdd(item),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _OpenDiagnosisTile extends StatelessWidget {
  const _OpenDiagnosisTile({
    required this.item,
    required this.selected,
    required this.onAdd,
  });

  final DentalChartItemModel item;
  final bool selected;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final surface = item.surface == null || item.surface!.trim().isEmpty
        ? null
        : dentalChartSurfaceLabel(l10n, item.surface);
    final title = dentalChartConditionLabel(
      l10n,
      item.conditionCode,
      item.conditionLabel,
    );
    final subtitle = [
      '${l10n.tooth} ${item.toothNumber}',
      if (surface != null) '${l10n.surface}: $surface',
      '${l10n.severity}: ${dentalChartSeverityLabel(l10n, item.severity)}',
      '${l10n.status}: ${dentalChartStatusLabel(l10n, item.status)}',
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
            label: selected ? l10n.added : l10n.addToTreatmentPlan,
            icon: selected ? FluentIcons.check_mark : FluentIcons.add,
            compact: true,
            onPressed: selected ? null : onAdd,
          ),
        ],
      ),
    );
  }
}

class _ItemEditor extends ConsumerWidget {
  const _ItemEditor({
    required this.index,
    required this.item,
    required this.visits,
    required this.doctorId,
    required this.branchId,
    required this.onChanged,
    required this.onRemove,
    super.key,
  });

  final int index;
  final _ItemDraft item;
  final List<VisitModel> visits;
  final int? doctorId;
  final int? branchId;
  final VoidCallback onChanged;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final services = ref
        .watch(serviceCatalogProvider)
        .maybeWhen(
          data: (items) => items,
          orElse: () => const <ServiceCatalogItemModel>[],
        );
    final referenceSearch = ref.read(referenceSelectorSearchProvider);
    final selectedService = _serviceById(services, item.serviceId);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Expander(
        initiallyExpanded: true,
        header: Text(l10n.itemNumber(index + 1)),
        trailing: onRemove == null
            ? null
            : IconButton(
                icon: const Icon(FluentIcons.delete),
                onPressed: onRemove,
              ),
        content: Column(
          children: [
            if (item.hasLinkedDiagnosis) ...[
              InfoBar(
                title: Text(l10n.diagnosis),
                content: Text(item.localizedDiagnosisSummary(l10n)),
                severity: InfoBarSeverity.info,
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: AppSelectorField<ServiceCatalogItemModel>(
                    label: l10n.serviceCatalog,
                    value: item.serviceId?.toString() ?? '',
                    items: services,
                    search: referenceSearch.services,
                    filterLocally: false,
                    itemValue: (service) => service.id.toString(),
                    itemLabel: (service) => service.name,
                    onChanged: (value) {
                      item.serviceId = int.tryParse(value ?? '');
                      onChanged();
                    },
                    onItemSelected: (service) {
                      item.serviceId = service?.id;
                      if (service != null) {
                        item.applyService(
                          service,
                          doctorId: doctorId,
                          branchId: branchId,
                        );
                      }
                      onChanged();
                    },
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  flex: 3,
                  child: InfoLabel(
                    label: l10n.description,
                    child: TextBox(
                      controller: item.description,
                      onChanged: (_) => onChanged(),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: InfoLabel(
                    label: l10n.tooth,
                    child: Row(
                      children: [
                        Expanded(
                          child: TextBox(
                            controller: item.toothNumber,
                            onChanged: (_) {
                              item.repriceFromService(
                                selectedService,
                                doctorId: doctorId,
                                branchId: branchId,
                              );
                              onChanged();
                            },
                          ),
                        ),
                        IconButton(
                          icon: const Icon(FluentIcons.touch),
                          onPressed: () async {
                            await _pickToothAndSurface(context, item);
                            item.repriceFromService(
                              selectedService,
                              doctorId: doctorId,
                              branchId: branchId,
                            );
                            onChanged();
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: InfoLabel(
                    label: l10n.surface,
                    child: Row(
                      children: [
                        Expanded(
                          child: TextBox(
                            controller: item.surface,
                            onChanged: (_) {
                              item.repriceFromService(
                                selectedService,
                                doctorId: doctorId,
                                branchId: branchId,
                              );
                              onChanged();
                            },
                          ),
                        ),
                        IconButton(
                          icon: const Icon(FluentIcons.touch_pointer),
                          onPressed: item.toothNumber.text.trim().isEmpty
                              ? null
                              : () async {
                                  await _pickSurface(context, item);
                                  item.repriceFromService(
                                    selectedService,
                                    doctorId: doctorId,
                                    branchId: branchId,
                                  );
                                  onChanged();
                                },
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: InfoLabel(
                    label: l10n.treatmentCode,
                    child: TextBox(
                      controller: item.treatmentCode,
                      onChanged: (_) => onChanged(),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: AppSelectorField(
                    label: l10n.visits,
                    value: item.visitUuid.text,
                    items: visits,
                    itemValue: (visit) => visit.uuid,
                    itemLabel: (visit) {
                      final date = visit.visitDate;
                      return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
                    },
                    onChanged: (value) {
                      item.visitUuid.text = value ?? '';
                      onChanged();
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                if (!item.isDentalTreatmentItem) ...[
                  Expanded(
                    child: InfoLabel(
                      label: l10n.quantity,
                      child: Row(
                        children: [
                          IconButton(
                            icon: const Icon(FluentIcons.remove),
                            onPressed: () => item.adjustQuantity(-1),
                          ),
                          Expanded(
                            child: TextBox(
                              controller: item.quantity,
                              onChanged: (_) => onChanged(),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(FluentIcons.add),
                            onPressed: () => item.adjustQuantity(1),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                ],
                Expanded(
                  child: InfoLabel(
                    label: l10n.unitPrice,
                    child: TextBox(
                      controller: item.unitPrice,
                      onChanged: (_) => onChanged(),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    children: [
                      AppDropdownField<String>(
                        label: l10n.discountType,
                        value: item.discountType,
                        items: const ['fixed', 'percentage'],
                        itemLabel: (value) => value == 'percentage'
                            ? l10n.percentage
                            : l10n.fixed,
                        onChanged: (value) {
                          item.discountType = value ?? 'fixed';
                          onChanged();
                        },
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      InfoLabel(
                        label: l10n.discount,
                        child: TextBox(
                          controller: item.discount,
                          onChanged: (_) => onChanged(),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: InfoLabel(
                    label: l10n.tax,
                    child: TextBox(
                      controller: item.tax,
                      onChanged: (_) => onChanged(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Text(
                '${l10n.estimate}: ${item.total.toStringAsFixed(2)}',
                style: FluentTheme.of(context).typography.bodyStrong,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            InfoLabel(
              label: l10n.notes,
              child: TextBox(
                controller: item.notes,
                maxLines: 2,
                onChanged: (_) => onChanged(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> _pickToothAndSurface(BuildContext context, _ItemDraft item) async {
  var selected = <String>{
    if (item.toothNumber.text.trim().isNotEmpty) item.toothNumber.text.trim(),
  };
  var surface = item.surface.text.trim().isEmpty
      ? 'occlusal'
      : item.surface.text.trim();

  await showDialog<void>(
    context: context,
    builder: (dialogContext) {
      final l10n = AppLocalizations.of(dialogContext);
      return ContentDialog(
        title: Text(l10n.selectTeeth),
        constraints: const BoxConstraints(maxWidth: 720),
        content: StatefulBuilder(
          builder: (context, setState) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              VisitTeethMiniOdontogram(
                selectedTeeth: selected,
                onChanged: (value) {
                  setState(
                    () => selected = value.length > 1 ? {value.last} : value,
                  );
                },
              ),
              const SizedBox(height: AppSpacing.md),
              _SurfacePicker(
                value: surface,
                onChanged: (value) => setState(() => surface = value),
              ),
            ],
          ),
        ),
        actions: [
          Button(
            child: Text(l10n.cancel),
            onPressed: () => Navigator.of(dialogContext).pop(),
          ),
          FilledButton(
            child: Text(l10n.confirm),
            onPressed: () {
              if (selected.isNotEmpty) {
                item.toothNumber.text = selected.single;
                item.surface.text = surface;
              }
              Navigator.of(dialogContext).pop();
            },
          ),
        ],
      );
    },
  );
}

Future<void> _pickSurface(BuildContext context, _ItemDraft item) async {
  var surface = item.surface.text.trim().isEmpty
      ? 'occlusal'
      : item.surface.text.trim();
  await showDialog<void>(
    context: context,
    builder: (dialogContext) {
      final l10n = AppLocalizations.of(dialogContext);
      return ContentDialog(
        title: Text(l10n.surface),
        constraints: const BoxConstraints(maxWidth: 360),
        content: StatefulBuilder(
          builder: (context, setState) => _SurfacePicker(
            value: surface,
            onChanged: (value) => setState(() => surface = value),
          ),
        ),
        actions: [
          Button(
            child: Text(l10n.cancel),
            onPressed: () => Navigator.of(dialogContext).pop(),
          ),
          FilledButton(
            child: Text(l10n.confirm),
            onPressed: () {
              item.surface.text = surface;
              Navigator.of(dialogContext).pop();
            },
          ),
        ],
      );
    },
  );
}

class _SurfacePicker extends StatelessWidget {
  const _SurfacePicker({required this.value, required this.onChanged});

  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xs,
      children: [
        for (final surface in _surfaces)
          ToggleButton(
            checked: value == surface,
            onChanged: (_) => onChanged(surface),
            child: Text(_surfaceLabel(context, surface)),
          ),
      ],
    );
  }
}

const _surfaces = [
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

class _ItemDraft {
  _ItemDraft()
    : description = TextEditingController(),
      toothNumber = TextEditingController(),
      surface = TextEditingController(),
      treatmentCode = TextEditingController(),
      visitUuid = TextEditingController(),
      quantity = TextEditingController(text: '1'),
      unitPrice = TextEditingController(text: '0'),
      discount = TextEditingController(text: '0'),
      tax = TextEditingController(text: '0'),
      notes = TextEditingController();

  _ItemDraft.fromModel(TreatmentPlanItemModel item)
    : uuid = item.uuid,
      dentalChartItemId = item.dentalChartItemId,
      dentalChartItemUuid = item.dentalChartItemUuid,
      diagnosisConditionCode = item.dentalChartConditionCode,
      diagnosisConditionLabel = item.dentalChartConditionLabel,
      diagnosisSeverity = item.dentalChartSeverity,
      diagnosisStatus = item.dentalChartStatus,
      serviceId = item.serviceId,
      description = TextEditingController(text: item.description),
      toothNumber = TextEditingController(text: item.toothNumber ?? ''),
      surface = TextEditingController(text: item.surface ?? ''),
      treatmentCode = TextEditingController(text: item.treatmentCode ?? ''),
      visitUuid = TextEditingController(text: item.visitUuid ?? ''),
      quantity = TextEditingController(text: item.quantity.toString()),
      unitPrice = TextEditingController(text: item.unitPrice.toString()),
      discount = TextEditingController(text: item.discountValue.toString()),
      tax = TextEditingController(text: item.taxValue.toString()),
      notes = TextEditingController(text: item.notes ?? '');

  _ItemDraft.fromDiagnosis(DentalChartItemModel diagnosis)
    : dentalChartItemId = diagnosis.id,
      dentalChartItemUuid = diagnosis.uuid,
      diagnosisConditionCode = diagnosis.conditionCode,
      diagnosisConditionLabel = diagnosis.conditionLabel,
      diagnosisSeverity = diagnosis.severity,
      diagnosisStatus = diagnosis.status,
      description = TextEditingController(text: diagnosis.conditionLabel),
      toothNumber = TextEditingController(text: diagnosis.toothNumber),
      surface = TextEditingController(text: diagnosis.surface ?? ''),
      treatmentCode = TextEditingController(),
      visitUuid = TextEditingController(),
      quantity = TextEditingController(text: '1'),
      unitPrice = TextEditingController(text: '0'),
      discount = TextEditingController(text: '0'),
      tax = TextEditingController(text: '0'),
      notes = TextEditingController(text: diagnosis.notes ?? '');

  String? uuid;
  int? dentalChartItemId;
  String? dentalChartItemUuid;
  String? diagnosisConditionCode;
  String? diagnosisConditionLabel;
  String? diagnosisSeverity;
  String? diagnosisStatus;
  int? serviceId;
  final TextEditingController description;
  final TextEditingController toothNumber;
  final TextEditingController surface;
  final TextEditingController treatmentCode;
  final TextEditingController visitUuid;
  final TextEditingController quantity;
  final TextEditingController unitPrice;
  final TextEditingController discount;
  final TextEditingController tax;
  final TextEditingController notes;
  String discountType = 'fixed';

  bool get hasLinkedDiagnosis =>
      diagnosisConditionCode != null || diagnosisConditionLabel != null;

  String localizedDiagnosisSummary(AppLocalizations l10n) {
    final condition = dentalChartConditionLabel(
      l10n,
      diagnosisConditionCode,
      diagnosisConditionLabel,
    );
    final parts = [
      condition,
      if (toothNumber.text.trim().isNotEmpty)
        '${l10n.tooth} ${toothNumber.text.trim()}',
      if (surface.text.trim().isNotEmpty)
        '${l10n.surface}: ${dentalChartSurfaceLabel(l10n, surface.text.trim())}',
      if (diagnosisSeverity?.trim().isNotEmpty ?? false)
        '${l10n.severity}: ${dentalChartSeverityLabel(l10n, diagnosisSeverity)}',
    ];
    return parts.where((part) => part.trim().isNotEmpty).join(' - ');
  }

  bool get isEmptyDraft =>
      serviceId == null &&
      dentalChartItemUuid == null &&
      description.text.trim().isEmpty &&
      toothNumber.text.trim().isEmpty &&
      treatmentCode.text.trim().isEmpty;

  bool get isDentalTreatmentItem =>
      toothNumber.text.trim().isNotEmpty || serviceId != null;
  double get quantityValue =>
      isDentalTreatmentItem ? 1 : double.tryParse(quantity.text.trim()) ?? 1;
  double get unitPriceValue => double.tryParse(unitPrice.text.trim()) ?? 0;
  double get discountInput => double.tryParse(discount.text.trim()) ?? 0;
  double get taxValue => double.tryParse(tax.text.trim()) ?? 0;
  double get subtotal => quantityValue * unitPriceValue;
  double get discountValue => discountType == 'percentage'
      ? subtotal * discountInput.clamp(0, 100) / 100
      : discountInput.clamp(0, subtotal).toDouble();
  double get total => (subtotal - discountValue + taxValue)
      .clamp(0, double.infinity)
      .toDouble();

  void applyService(
    ServiceCatalogItemModel service, {
    int? doctorId,
    int? branchId,
  }) {
    description.text = service.name;
    treatmentCode.text = service.code;
    unitPrice.text = service
        .priceFor(
          toothNumber: toothNumber.text.trim(),
          surface: surface.text.trim().isEmpty ? null : surface.text.trim(),
          doctorId: doctorId,
          branchId: branchId,
        )
        .toStringAsFixed(2);
  }

  void repriceFromService(
    ServiceCatalogItemModel? service, {
    int? doctorId,
    int? branchId,
  }) {
    if (service == null) return;
    unitPrice.text = service
        .priceFor(
          toothNumber: toothNumber.text.trim(),
          surface: surface.text.trim().isEmpty ? null : surface.text.trim(),
          doctorId: doctorId,
          branchId: branchId,
        )
        .toStringAsFixed(2);
  }

  TreatmentPlanItemModel toModel({
    required String? planUuid,
    required String patientUuid,
    required String? stageUuid,
  }) {
    return TreatmentPlanItemModel(
      uuid: uuid ?? '',
      treatmentPlanUuid: planUuid,
      stageUuid: stageUuid,
      patientUuid: patientUuid,
      dentalChartItemId: dentalChartItemId,
      dentalChartItemUuid: dentalChartItemUuid,
      dentalChartConditionCode: diagnosisConditionCode,
      dentalChartConditionLabel: diagnosisConditionLabel,
      dentalChartSeverity: diagnosisSeverity,
      dentalChartStatus: diagnosisStatus,
      serviceId: serviceId,
      toothNumber: _nullIfEmpty(toothNumber.text),
      surface: _nullIfEmpty(surface.text),
      treatmentCode: _nullIfEmpty(treatmentCode.text),
      visitUuid: _nullIfEmpty(visitUuid.text),
      description: description.text.trim(),
      status: 'planned',
      quantity: quantityValue,
      unitPrice: unitPriceValue,
      discountValue: discountValue,
      taxValue: taxValue,
      estimatedTotal: total,
      notes: _nullIfEmpty(notes.text),
    );
  }

  void adjustQuantity(num delta) {
    final current = double.tryParse(quantity.text.trim()) ?? 1;
    final next = (current + delta).clamp(1, double.infinity).toDouble();
    quantity.text = next.toStringAsFixed(
      next.truncateToDouble() == next ? 0 : 2,
    );
  }

  void dispose() {
    description.dispose();
    toothNumber.dispose();
    surface.dispose();
    treatmentCode.dispose();
    visitUuid.dispose();
    quantity.dispose();
    unitPrice.dispose();
    discount.dispose();
    tax.dispose();
    notes.dispose();
  }

  String? _nullIfEmpty(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}

ServiceCatalogItemModel? _serviceById(
  List<ServiceCatalogItemModel> services,
  int? id,
) {
  if (id == null) return null;
  for (final service in services) {
    if (service.id == id) {
      return service;
    }
  }
  return null;
}

int _severityRank(String? severity) {
  return switch (severity) {
    'urgent' => 4,
    'high' => 3,
    'medium' => 2,
    'normal' => 2,
    'low' => 1,
    _ => 0,
  };
}
