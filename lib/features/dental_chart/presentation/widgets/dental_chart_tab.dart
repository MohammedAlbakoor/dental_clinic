import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mime/mime.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/permissions/permission_keys.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/app_dialog.dart';
import '../../../../shared/widgets/app_empty_state.dart';
import '../../../../shared/widgets/app_status_chip.dart';
import '../../../../shared/widgets/app_toast.dart';
import '../../../../shared/widgets/permission_gate.dart';
import '../../../../shared/utils/localized_code_labels.dart';
import '../../../accounting/data/models/invoice_item_model.dart';
import '../../../accounting/data/models/invoice_model.dart';
import '../../../accounting/presentation/widgets/create_invoice_dialog.dart';
import '../../../treatment_plans/presentation/widgets/treatment_plan_form_dialog.dart';
import '../../../visits/presentation/widgets/visit_tooth_labels.dart';
import '../../data/models/dental_chart_clinical_models.dart';
import '../../data/models/dental_chart_item_model.dart';
import '../../data/models/dental_condition_model.dart';
import '../providers/dental_chart_providers.dart';
import 'clinical_workflow_dialogs.dart';
import 'odontogram_chart.dart';

class DentalChartTab extends ConsumerWidget {
  const DentalChartTab({required this.patientUuid, super.key});

  final String patientUuid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final chart = ref.watch(dentalChartProvider(patientUuid));
    final query = ref.watch(dentalChartQueryProvider);
    final selectedTeeth = ref.watch(selectedTeethProvider);
    final selectedSurface = ref.watch(selectedSurfaceProvider);

    return chart.when(
      loading: () => const Center(child: ProgressRing()),
      error: (error, _) => AppEmptyState(
        title: l10n.operationFailed,
        message: error.toString(),
        icon: FluentIcons.error,
      ),
      data: (chart) {
        if (chart.conditions.isEmpty) {
          return AppEmptyState(
            title: l10n.accessDeniedTitle,
            message: l10n.accessDeniedMessage,
            icon: FluentIcons.blocked,
          );
        }

        return Column(
          children: [
            _DentalChartToolbar(
              patientUuid: patientUuid,
              query: query,
              selectedTeeth: selectedTeeth,
              items: chart.items,
              conditions: chart.conditions,
              onQueryChanged: (next) {
                ref.read(dentalChartQueryProvider.notifier).setQuery(next);
              },
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: AppSpacing.md),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: AppCard(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        child: OdontogramChart(
                          items: chart.items,
                          selectedTeeth: selectedTeeth,
                          selectedSurface: _selectedSurfaceFor(
                            selectedTeeth,
                            selectedSurface,
                          ),
                          dentitionType: query.dentitionType,
                          onToothPressed: (tooth) {
                            ref
                                .read(selectedTeethProvider.notifier)
                                .toggle(tooth);
                          },
                          onSurfacePressed: (selection) {
                            ref
                                .read(selectedTeethProvider.notifier)
                                .select(selection.toothNumber);
                            ref
                                .read(selectedSurfaceProvider.notifier)
                                .select(selection.surface);
                          },
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    SizedBox(
                      width: 460,
                      child: _ToothSidePanel(
                        patientUuid: patientUuid,
                        query: query,
                        selectedTeeth: selectedTeeth,
                        selectedSurface: selectedSurface,
                        items: chart.items,
                        conditions: chart.conditions,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  ToothSurfaceSelection? _selectedSurfaceFor(
    Set<String> selectedTeeth,
    String? selectedSurface,
  ) {
    if (selectedTeeth.isEmpty || selectedSurface == null) {
      return null;
    }
    return ToothSurfaceSelection(
      toothNumber: selectedTeeth.last,
      surface: selectedSurface,
    );
  }
}

class _DentalChartToolbar extends ConsumerWidget {
  const _DentalChartToolbar({
    required this.patientUuid,
    required this.query,
    required this.selectedTeeth,
    required this.items,
    required this.conditions,
    required this.onQueryChanged,
  });

  final String patientUuid;
  final DentalChartQuery query;
  final Set<String> selectedTeeth;
  final List<DentalChartItemModel> items;
  final List<DentalConditionModel> conditions;
  final ValueChanged<DentalChartQuery> onQueryChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);

    return AppCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          SizedBox(
            width: 170,
            child: ComboBox<String>(
              value: query.dentitionType,
              isExpanded: true,
              items: [
                ComboBoxItem(value: 'permanent', child: Text(l10n.permanent)),
                ComboBoxItem(value: 'deciduous', child: Text(l10n.deciduous)),
                ComboBoxItem(value: 'mixed', child: Text(l10n.mixedDentition)),
              ],
              onChanged: (value) {
                if (value != null) {
                  onQueryChanged(query.copyWith(dentitionType: value));
                }
              },
            ),
          ),
          SizedBox(
            width: 160,
            child: ComboBox<String>(
              value: query.status ?? '',
              isExpanded: true,
              items: [
                ComboBoxItem(value: '', child: Text(l10n.allStatuses)),
                ComboBoxItem(value: 'current', child: Text(l10n.current)),
                ComboBoxItem(value: 'planned', child: Text(l10n.planned)),
                ComboBoxItem(
                  value: 'in_progress',
                  child: Text(l10n.inProgress),
                ),
                ComboBoxItem(value: 'completed', child: Text(l10n.completed)),
                ComboBoxItem(value: 'historical', child: Text(l10n.historical)),
              ],
              onChanged: (value) => onQueryChanged(
                query.copyWith(status: value, clearStatus: value == ''),
              ),
            ),
          ),
          SizedBox(
            width: 155,
            child: ComboBox<String>(
              value: query.surface ?? '',
              isExpanded: true,
              items: [
                ComboBoxItem(value: '', child: Text(l10n.allSurfaces)),
                for (final surface in dentalChartSurfaces)
                  ComboBoxItem(
                    value: surface,
                    child: Text(dentalChartSurfaceLabel(l10n, surface)),
                  ),
              ],
              onChanged: (value) => onQueryChanged(
                query.copyWith(surface: value, clearSurface: value == ''),
              ),
            ),
          ),
          SizedBox(
            width: 190,
            child: ComboBox<String>(
              value: query.conditionCode ?? '',
              isExpanded: true,
              items: [
                ComboBoxItem(value: '', child: Text(l10n.allConditions)),
                for (final condition in conditions)
                  ComboBoxItem(
                    value: condition.code,
                    child: Text(_conditionLabel(l10n, condition)),
                  ),
              ],
              onChanged: (value) => onQueryChanged(
                query.copyWith(
                  conditionCode: value,
                  clearConditionCode: value == '',
                ),
              ),
            ),
          ),
          ToggleSwitch(
            checked: query.showHistory,
            content: Text(l10n.showHistory),
            onChanged: (value) =>
                onQueryChanged(query.copyWith(showHistory: value)),
          ),
          ToggleSwitch(
            checked: query.hasAttachments,
            content: Text(_chartToggleLabel(l10n, 'attachments')),
            onChanged: (value) =>
                onQueryChanged(query.copyWith(hasAttachments: value)),
          ),
          ToggleSwitch(
            checked: query.hasLabCases,
            content: Text(_chartToggleLabel(l10n, 'labs')),
            onChanged: (value) =>
                onQueryChanged(query.copyWith(hasLabCases: value)),
          ),
          ToggleSwitch(
            checked: query.hasPrescriptions,
            content: Text(_chartToggleLabel(l10n, 'prescriptions')),
            onChanged: (value) =>
                onQueryChanged(query.copyWith(hasPrescriptions: value)),
          ),
          PermissionGate(
            permission: PermissionKeys.dentalChartCreate,
            child: AppButton.primary(
              label: l10n.addDiagnosis,
              icon: FluentIcons.add,
              compact: true,
              onPressed: () => _showItemDialog(
                context: context,
                ref: ref,
                patientUuid: patientUuid,
                selectedTeeth: selectedTeeth,
                conditions: _diagnosisConditions(conditions),
                defaultStatus: 'current',
                title: l10n.addDiagnosis,
              ),
            ),
          ),
          PermissionGate(
            permission: PermissionKeys.dentalChartPrint,
            child: AppButton.secondary(
              label: l10n.printExport,
              icon: FluentIcons.print,
              compact: true,
              onPressed: () => _showExportDialog(
                context: context,
                ref: ref,
                patientUuid: patientUuid,
                items: items,
                selectedTeeth: selectedTeeth,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ToothSidePanel extends ConsumerWidget {
  const _ToothSidePanel({
    required this.patientUuid,
    required this.query,
    required this.selectedTeeth,
    required this.selectedSurface,
    required this.items,
    required this.conditions,
  });

  final String patientUuid;
  final DentalChartQuery query;
  final Set<String> selectedTeeth;
  final String? selectedSurface;
  final List<DentalChartItemModel> items;
  final List<DentalConditionModel> conditions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final selectedTooth = selectedTeeth.isEmpty ? null : selectedTeeth.last;
    final toothItems = items
        .where((item) => item.toothNumber == selectedTooth)
        .toList();
    final completableItems = toothItems
        .where(
          (item) =>
              item.status != 'completed' &&
              item.status != 'historical' &&
              (selectedSurface == null ||
                  _surfacesForItem(item).contains(selectedSurface)),
        )
        .toList();

    if (selectedTooth == null) {
      return AppCard(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(FluentIcons.touch, size: 32),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  l10n.selectToothTitle,
                  textAlign: TextAlign.center,
                  style: FluentTheme.of(context).typography.bodyStrong,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  l10n.selectToothMessage,
                  textAlign: TextAlign.center,
                  style: FluentTheme.of(context).typography.caption,
                ),
              ],
            ),
          ),
        ),
      );
    }

    final args = ToothTimelineArgs(
      patientUuid: patientUuid,
      toothNumber: selectedTooth,
    );
    final contextAsync = ref.watch(toothClinicalContextProvider(args));

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${l10n.tooth} $selectedTooth',
                  style: FluentTheme.of(context).typography.subtitle,
                ),
              ),
              if (selectedSurface != null)
                AppStatusChip(
                  label: dentalChartSurfaceLabel(l10n, selectedSurface),
                  tone: AppStatusTone.info,
                )
              else
                AppStatusChip(
                  label: selectedTeeth.length > 1
                      ? '${selectedTeeth.length} ${l10n.selected}'
                      : l10n.selected,
                  tone: AppStatusTone.info,
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Expanded(
            child: ListView(
              children: [
                _SelectedToothSurfacePanel(
                  selectedSurface: selectedSurface,
                  items: toothItems,
                  onSurfaceSelected: (surface) {
                    ref.read(selectedSurfaceProvider.notifier).select(surface);
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                _SectionTitle(l10n.currentStatus),
                if (toothItems.isEmpty)
                  Text(l10n.healthyNoRecords)
                else
                  for (final item in toothItems.take(3))
                    _ChartItemTile(item: item, patientUuid: patientUuid),
                const SizedBox(height: AppSpacing.md),
                _ItemsSection(
                  title: l10n.currentProblems,
                  emptyLabel: l10n.noCurrentProblems,
                  items: toothItems
                      .where(
                        (item) =>
                            item.status == 'current' &&
                            item.conditionCode != 'healthy',
                      )
                      .toList(),
                  patientUuid: patientUuid,
                ),
                _ItemsSection(
                  title: l10n.plannedTreatments,
                  emptyLabel: l10n.noPlannedTreatments,
                  items: toothItems
                      .where((item) => item.status == 'planned')
                      .toList(),
                  patientUuid: patientUuid,
                ),
                _ItemsSection(
                  title: l10n.previousTreatments,
                  emptyLabel: l10n.noPreviousTreatments,
                  items: toothItems
                      .where(
                        (item) =>
                            item.status == 'completed' ||
                            item.status == 'historical',
                      )
                      .toList(),
                  patientUuid: patientUuid,
                ),
                const SizedBox(height: AppSpacing.md),
                _SectionTitle(l10n.quickActions),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  children: [
                    PermissionGate(
                      permission: PermissionKeys.dentalChartCreate,
                      child: AppButton.secondary(
                        label: l10n.addDiagnosis,
                        icon: FluentIcons.add,
                        compact: true,
                        onPressed: () => _showItemDialog(
                          context: context,
                          ref: ref,
                          patientUuid: patientUuid,
                          selectedTeeth: selectedTeeth,
                          conditions: _diagnosisConditions(conditions),
                          defaultStatus: 'current',
                          title: l10n.addDiagnosis,
                          defaultSurface: selectedSurface,
                        ),
                      ),
                    ),
                    PermissionGate(
                      permission: PermissionKeys.clinicalNotesManage,
                      child: AppButton.secondary(
                        label: l10n.addNote,
                        icon: FluentIcons.edit_note,
                        compact: true,
                        onPressed: () => _showClinicalNoteDialog(
                          context: context,
                          ref: ref,
                          patientUuid: patientUuid,
                          selectedTooth: selectedTooth,
                          selectedSurface: selectedSurface,
                        ),
                      ),
                    ),
                    PermissionGate(
                      permission: PermissionKeys.dentalChartUpdate,
                      child: AppButton.secondary(
                        label: l10n.markCompleted,
                        icon: FluentIcons.completed,
                        compact: true,
                        onPressed: completableItems.isEmpty
                            ? null
                            : () => _markCompleted(ref, completableItems.first),
                      ),
                    ),
                    PermissionGate(
                      permission: PermissionKeys.clinicalAttachmentsManage,
                      child: AppButton.secondary(
                        label: l10n.addImageXray,
                        icon: FluentIcons.photo2,
                        compact: true,
                        onPressed: () => _showAttachmentDialog(
                          context: context,
                          ref: ref,
                          patientUuid: patientUuid,
                          selectedTooth: selectedTooth,
                          selectedSurface: selectedSurface,
                        ),
                      ),
                    ),
                    PermissionGate(
                      permission: PermissionKeys.clinicalLabCasesManage,
                      child: AppButton.secondary(
                        label: l10n.labCase,
                        icon: FluentIcons.test_beaker,
                        compact: true,
                        onPressed: () => _showLabCaseDialog(
                          context: context,
                          ref: ref,
                          patientUuid: patientUuid,
                          selectedTooth: selectedTooth,
                          selectedSurface: selectedSurface,
                        ),
                      ),
                    ),
                    PermissionGate(
                      permission: PermissionKeys.clinicalPrescriptionsManage,
                      child: AppButton.secondary(
                        label: l10n.prescription,
                        icon: FluentIcons.page,
                        compact: true,
                        onPressed: () => _showPrescriptionDialog(
                          context: context,
                          ref: ref,
                          patientUuid: patientUuid,
                          selectedTooth: selectedTooth,
                          selectedSurface: selectedSurface,
                        ),
                      ),
                    ),
                    PermissionGate(
                      permission: PermissionKeys.treatmentPlansCreate,
                      child: AppButton.secondary(
                        label: l10n.addToTreatmentPlan,
                        icon: FluentIcons.test_plan,
                        compact: true,
                        onPressed: () => _openTreatmentPlanFromTooth(
                          context: context,
                          ref: ref,
                          patientUuid: patientUuid,
                          selectedTooth: selectedTooth,
                          selectedSurface: selectedSurface,
                          items: toothItems,
                        ),
                      ),
                    ),
                    PermissionGate(
                      permission: PermissionKeys.financeInvoicesCreate,
                      child: AppButton.secondary(
                        label: l10n.createInvoiceItem,
                        icon: FluentIcons.invoice,
                        compact: true,
                        onPressed: () => _openInvoiceFromTooth(
                          context: context,
                          ref: ref,
                          patientUuid: patientUuid,
                          selectedTooth: selectedTooth,
                          selectedSurface: selectedSurface,
                          items: toothItems,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                contextAsync.when(
                  loading: () => const Center(child: ProgressRing()),
                  error: (error, _) => InfoBar(
                    title: Text(l10n.operationFailed),
                    content: Text(error.toString()),
                    severity: InfoBarSeverity.error,
                  ),
                  data: (context) => _ClinicalContextSections(
                    context: context,
                    query: query,
                    selectedSurface: selectedSurface,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _markCompleted(WidgetRef ref, DentalChartItemModel item) {
    ref
        .read(dentalChartFormControllerProvider.notifier)
        .updateItem(item.copyWith(status: 'completed', severity: 'low'));
  }
}

class _SelectedToothSurfacePanel extends StatelessWidget {
  const _SelectedToothSurfacePanel({
    required this.selectedSurface,
    required this.items,
    required this.onSurfaceSelected,
  });

  final String? selectedSurface;
  final List<DentalChartItemModel> items;
  final ValueChanged<String> onSurfaceSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = FluentTheme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: theme.resources.cardStrokeColorDefault),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _SectionTitle(l10n.surfaceMap),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                for (final surface in dentalChartSurfaces)
                  _SurfaceButton(
                    surface: surface,
                    selected: selectedSurface == surface,
                    item: _surfaceItem(items, surface),
                    onPressed: () => onSurfaceSelected(surface),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SurfaceButton extends StatelessWidget {
  const _SurfaceButton({
    required this.surface,
    required this.selected,
    required this.item,
    required this.onPressed,
  });

  final String surface;
  final bool selected;
  final DentalChartItemModel? item;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = FluentTheme.of(context);
    final color = item == null
        ? theme.resources.controlFillColorSecondary
        : _hexColor(item!.color).withValues(alpha: 0.22);
    return SizedBox(
      width: 94,
      child: Button(
        onPressed: onPressed,
        style: ButtonStyle(
          backgroundColor: WidgetStatePropertyAll(color),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              side: BorderSide(
                color: selected
                    ? theme.accentColor
                    : theme.resources.cardStrokeColorDefault,
                width: selected ? 2 : 1,
              ),
              borderRadius: BorderRadius.circular(6),
            ),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              dentalChartSurfaceLabel(AppLocalizations.of(context), surface),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              item?.conditionLabel ?? AppLocalizations.of(context).clear,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.typography.caption,
            ),
          ],
        ),
      ),
    );
  }
}

class _ClinicalContextSections extends StatelessWidget {
  const _ClinicalContextSections({
    required this.context,
    required this.query,
    required this.selectedSurface,
  });

  final ToothClinicalContextModel context;
  final DentalChartQuery query;
  final String? selectedSurface;

  @override
  Widget build(BuildContext appContext) {
    final hasLinkedRecordFilter =
        query.hasAttachments || query.hasLabCases || query.hasPrescriptions;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _ToothFinancialSummarySection(summary: context.financialSummary),
        const SizedBox(height: AppSpacing.md),
        _DiagnosesSection(
          diagnoses: _filterSurface(
            context.diagnoses,
            selectedSurface,
            (item) => item.surface,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        _ProceduresSection(
          procedures: _filterSurface(
            context.procedures,
            selectedSurface,
            (item) => item.surface,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        _TreatmentPlanItemsSection(items: context.treatmentPlanItems),
        const SizedBox(height: AppSpacing.md),
        _VisitsAppointmentsSection(
          visits: context.visits,
          appointments: context.appointments,
        ),
        const SizedBox(height: AppSpacing.md),
        if (!hasLinkedRecordFilter || query.hasAttachments) ...[
          _AttachmentSection(
            attachments: _filterSurface(
              context.attachments,
              selectedSurface,
              (item) => item.surface,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        if (!hasLinkedRecordFilter || query.hasLabCases) ...[
          _LabCasesSection(
            cases: _filterSurface(
              context.labCases,
              selectedSurface,
              (item) => item.surface,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        if (!hasLinkedRecordFilter || query.hasPrescriptions) ...[
          _PrescriptionsSection(
            prescriptions: _filterSurface(
              context.prescriptions,
              selectedSurface,
              (item) => item.surface,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        _ClinicalNotesSection(
          notes: _filterSurface(
            context.notes,
            selectedSurface,
            (item) => item.surface,
          ),
        ),
        if (query.showHistory) ...[
          const SizedBox(height: AppSpacing.md),
          _HistorySection(history: context.history),
        ],
      ],
    );
  }
}

class _DiagnosesSection extends StatelessWidget {
  const _DiagnosesSection({required this.diagnoses});

  final List<ToothDiagnosisSummaryModel> diagnoses;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _LinkedRecordsSection(
      title: l10n.previousDiagnoses,
      emptyText: l10n.noDataMessage,
      children: [
        for (final item in diagnoses.take(6))
          _CompactRecordTile(
            icon: FluentIcons.diagnostic,
            title: _diagnosisLabel(l10n, item),
            subtitle:
                [
                      item.status == null
                          ? null
                          : dentalChartStatusLabel(l10n, item.status!),
                      item.severity,
                      item.doctorName,
                      _surfaceOrNull(l10n, item.surface),
                      _formatDate(item.updatedAt),
                      item.notes,
                    ]
                    .whereType<String>()
                    .where((value) => value.isNotEmpty && value != '-')
                    .join(' - '),
          ),
      ],
    );
  }
}

class _ProceduresSection extends StatelessWidget {
  const _ProceduresSection({required this.procedures});

  final List<ToothProcedureSummaryModel> procedures;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _LinkedRecordsSection(
      title: l10n.performedProcedures,
      emptyText: l10n.noDataMessage,
      children: [
        for (final item in procedures.take(8))
          _CompactRecordTile(
            icon: FluentIcons.medical,
            title: _procedureTitle(l10n, item),
            subtitle:
                [
                      item.serviceCode,
                      _procedureTreatmentCodeLabel(l10n, item.treatmentCode),
                      item.conditionBefore == null
                          ? null
                          : '${l10n.conditionBefore}: ${visitConditionLabel(l10n, item.conditionBefore)}',
                      item.conditionAfter == null
                          ? null
                          : '${l10n.conditionAfter}: ${visitConditionLabel(l10n, item.conditionAfter)}',
                      _surfaceOrNull(l10n, item.surface),
                      item.doctorName,
                      _formatDate(item.visitDate),
                      item.serviceRequiresLabWork ? l10n.labCases : null,
                    ]
                    .whereType<String>()
                    .where((value) => value.isNotEmpty && value != '-')
                    .join(' - '),
            trailing: item.proposedUnitPrice == null
                ? null
                : AppStatusChip(label: _money(item.proposedUnitPrice!)),
          ),
      ],
    );
  }
}

class _ToothFinancialSummarySection extends StatelessWidget {
  const _ToothFinancialSummarySection({required this.summary});

  final ToothFinancialSummaryModel? summary;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final financial = summary;
    if (financial == null) {
      return const SizedBox.shrink();
    }

    return _LinkedRecordsSection(
      title: l10n.financialSummary,
      emptyText: l10n.noDataMessage,
      children: [
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: [
            AppStatusChip(
              label: '${l10n.total}: ${_money(financial.estimatedTotal)}',
              tone: AppStatusTone.info,
            ),
            AppStatusChip(
              label: '${l10n.paidAmount}: ${_money(financial.paidTotal)}',
              tone: AppStatusTone.success,
            ),
            AppStatusChip(
              label: '${l10n.remaining}: ${_money(financial.remainingTotal)}',
              tone: financial.remainingTotal > 0
                  ? AppStatusTone.warning
                  : AppStatusTone.neutral,
            ),
            AppStatusChip(
              label: '${l10n.invoices}: ${financial.invoiceCount}',
              tone: AppStatusTone.neutral,
            ),
          ],
        ),
        for (final item in financial.invoiceItems.take(4))
          _CompactRecordTile(
            icon: FluentIcons.invoice,
            title: (item.serviceName?.isNotEmpty ?? false)
                ? item.serviceName!
                : item.description.isEmpty
                ? l10n.invoiceDetails
                : item.description,
            subtitle:
                [
                      item.serviceCode,
                      _surfaceOrNull(l10n, item.surface),
                      item.status,
                      item.invoiceNumber ?? item.invoiceUuid,
                      item.remainingAmount > 0
                          ? '${l10n.remaining}: ${_money(item.remainingAmount)}'
                          : null,
                    ]
                    .whereType<String>()
                    .where((value) => value.isNotEmpty)
                    .join(' - '),
            trailing: AppStatusChip(label: _money(item.total)),
          ),
      ],
    );
  }
}

class _TreatmentPlanItemsSection extends StatelessWidget {
  const _TreatmentPlanItemsSection({required this.items});

  final List<ToothTreatmentPlanItemSummaryModel> items;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _LinkedRecordsSection(
      title: l10n.treatmentPlans,
      emptyText: l10n.noPlannedTreatments,
      children: [
        for (final item in items.take(6))
          _CompactRecordTile(
            icon: FluentIcons.test_plan,
            title: item.serviceName?.isNotEmpty == true
                ? item.serviceName!
                : item.description,
            subtitle:
                [
                      item.serviceCode,
                      item.status,
                      item.priority,
                      _surfaceOrNull(l10n, item.surface),
                      item.invoiceCount > 0
                          ? '${l10n.invoices}: ${item.invoiceCount}'
                          : null,
                    ]
                    .whereType<String>()
                    .where((value) => value.isNotEmpty)
                    .join(' - '),
            trailing: item.estimatedTotal <= 0
                ? null
                : AppStatusChip(label: _money(item.estimatedTotal)),
          ),
      ],
    );
  }
}

class _VisitsAppointmentsSection extends StatelessWidget {
  const _VisitsAppointmentsSection({
    required this.visits,
    required this.appointments,
  });

  final List<ToothVisitSummaryModel> visits;
  final List<ToothAppointmentSummaryModel> appointments;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _LinkedRecordsSection(
      title: '${l10n.visits} / ${l10n.appointments}',
      emptyText: l10n.noDataMessage,
      children: [
        for (final visit in visits.take(4))
          _CompactRecordTile(
            icon: FluentIcons.medical,
            title: visit.treatmentDone?.isNotEmpty == true
                ? visit.treatmentDone!
                : l10n.visitDetails,
            subtitle:
                [
                      visit.status,
                      visit.doctorName,
                      _formatDate(visit.visitDate),
                      visit.diagnosis,
                    ]
                    .whereType<String>()
                    .where((value) => value.isNotEmpty && value != '-')
                    .join(' - '),
          ),
        for (final appointment in appointments.take(4))
          _CompactRecordTile(
            icon: FluentIcons.calendar,
            title: appointment.title?.isNotEmpty == true
                ? appointment.title!
                : l10n.appointmentDetails,
            subtitle:
                [
                      appointment.status,
                      appointment.appointmentType,
                      appointment.doctorName,
                      _formatDate(appointment.startAt),
                    ]
                    .whereType<String>()
                    .where((value) => value.isNotEmpty && value != '-')
                    .join(' - '),
          ),
      ],
    );
  }
}

class _AttachmentSection extends StatelessWidget {
  const _AttachmentSection({required this.attachments});

  final List<ClinicalAttachmentModel> attachments;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _LinkedRecordsSection(
      title: l10n.imagesAndXrays,
      emptyText: l10n.noImageOrXrayLinked,
      children: [
        for (final attachment in attachments.take(6))
          _CompactRecordTile(
            icon: attachment.type == 'xray'
                ? FluentIcons.picture
                : FluentIcons.photo2,
            title: attachment.title,
            subtitle:
                [
                      attachment.category,
                      _surfaceOrNull(l10n, attachment.surface),
                      attachment.originalFilename,
                    ]
                    .whereType<String>()
                    .where((value) => value.isNotEmpty)
                    .join(' - '),
            trailing: attachment.downloadUrl == null
                ? null
                : AppStatusChip(label: l10n.downloadReady),
          ),
      ],
    );
  }
}

class _LabCasesSection extends StatelessWidget {
  const _LabCasesSection({required this.cases});

  final List<ClinicalLabCaseModel> cases;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _LinkedRecordsSection(
      title: l10n.labCases,
      emptyText: l10n.noLabCaseLinked,
      children: [
        for (final item in cases.take(6))
          _CompactRecordTile(
            icon: FluentIcons.test_plan,
            title: item.workType,
            subtitle: [
              item.labName,
              item.shade == null ? null : '${l10n.shade} ${item.shade}',
              dentalChartSurfaceLabel(l10n, item.surface),
              item.dueAt == null
                  ? null
                  : '${l10n.due} ${item.dueAt!.toLocal().toString().split(' ').first}',
            ].whereType<String>().where((value) => value.isNotEmpty).join(' - '),
            trailing: AppStatusChip(
              label: _clinicalStatusLabel(l10n, item.status),
            ),
            onTap: () => _showLabCaseDetails(context, item),
          ),
      ],
    );
  }
}

Future<void> _showLabCaseDetails(
  BuildContext context,
  ClinicalLabCaseModel labCase,
) {
  final l10n = AppLocalizations.of(context);
  return showAppDialog<void>(
    context: context,
    title: labCase.workType,
    icon: FluentIcons.test_beaker,
    maxWidth: 520,
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _DetailLine(
          label: l10n.status,
          value: _clinicalStatusLabel(l10n, labCase.status),
        ),
        _DetailLine(label: l10n.lab, value: labCase.labName ?? '-'),
        _DetailLine(label: l10n.color, value: labCase.shade ?? '-'),
        _DetailLine(label: l10n.tooth, value: labCase.toothNumber ?? '-'),
        _DetailLine(
          label: l10n.surface,
          value: dentalChartSurfaceLabel(l10n, labCase.surface),
        ),
        _DetailLine(label: l10n.cost, value: labCase.cost.toStringAsFixed(2)),
        _DetailLine(label: l10n.dueDate, value: _formatDate(labCase.dueAt)),
        if (labCase.notes?.isNotEmpty ?? false)
          _DetailLine(label: l10n.notes, value: labCase.notes!),
      ],
    ),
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

class _DetailLine extends StatelessWidget {
  const _DetailLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: FluentTheme.of(context).typography.caption,
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}

class _PrescriptionsSection extends StatelessWidget {
  const _PrescriptionsSection({required this.prescriptions});

  final List<ClinicalPrescriptionModel> prescriptions;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _LinkedRecordsSection(
      title: l10n.prescriptions,
      emptyText: l10n.noPrescriptionLinked,
      children: [
        for (final item in prescriptions.take(6))
          _CompactRecordTile(
            icon: FluentIcons.medical,
            title:
                item.prescriptionNumber ?? item.diagnosis ?? l10n.prescription,
            subtitle:
                [
                      item.items.map((med) => med.medicationName).join(', '),
                      dentalChartSurfaceLabel(l10n, item.surface),
                      item.issuedAt?.toLocal().toString().split(' ').first,
                    ]
                    .whereType<String>()
                    .where((value) => value.isNotEmpty)
                    .join(' - '),
            trailing: AppStatusChip(
              label: _clinicalStatusLabel(l10n, item.status),
            ),
          ),
      ],
    );
  }
}

class _ClinicalNotesSection extends StatelessWidget {
  const _ClinicalNotesSection({required this.notes});

  final List<ClinicalNoteModel> notes;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _LinkedRecordsSection(
      title: l10n.toothNotes,
      emptyText: l10n.noClinicalNoteLinked,
      children: [
        for (final note in notes.take(6))
          _CompactRecordTile(
            icon: FluentIcons.edit_note,
            title: note.title ?? note.noteType,
            subtitle: [dentalChartSurfaceLabel(l10n, note.surface), note.body]
                .whereType<String>()
                .where((value) => value.isNotEmpty)
                .join(' - '),
            trailing: AppStatusChip(
              label: localizedCodeLabel(context, note.visibility),
            ),
          ),
      ],
    );
  }
}

class _HistorySection extends StatelessWidget {
  const _HistorySection({required this.history});

  final List<ToothHistoryEntryModel> history;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _LinkedRecordsSection(
      title: l10n.toothHistory,
      emptyText: l10n.noLinkedClinicalHistory,
      children: [
        for (final item in history.take(8))
          _CompactRecordTile(
            icon: FluentIcons.timeline,
            title: item.title,
            subtitle:
                [
                      item.type,
                      item.description,
                      item.occurredAt?.toLocal().toString().split(' ').first,
                    ]
                    .whereType<String>()
                    .where((value) => value.isNotEmpty)
                    .join(' - '),
          ),
      ],
    );
  }
}

class _LinkedRecordsSection extends StatelessWidget {
  const _LinkedRecordsSection({
    required this.title,
    required this.emptyText,
    required this.children,
  });

  final String title;
  final String emptyText;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionTitle(title),
        if (children.isEmpty) Text(emptyText) else ...children,
      ],
    );
  }
}

class _CompactRecordTile extends StatelessWidget {
  const _CompactRecordTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.trailing,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final content = Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
                if (subtitle.isNotEmpty)
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: FluentTheme.of(context).typography.caption,
                  ),
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: AppSpacing.xs),
            trailing!,
          ],
        ],
      ),
    );
    if (onTap == null) return content;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(onTap: onTap, child: content),
    );
  }
}

class _ItemsSection extends StatelessWidget {
  const _ItemsSection({
    required this.title,
    required this.emptyLabel,
    required this.items,
    required this.patientUuid,
  });

  final String title;
  final String emptyLabel;
  final List<DentalChartItemModel> items;
  final String patientUuid;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionTitle(title),
        if (items.isEmpty)
          Text(emptyLabel)
        else
          for (final item in items.take(3))
            _ChartItemTile(item: item, patientUuid: patientUuid),
        const SizedBox(height: AppSpacing.md),
      ],
    );
  }
}

class _ChartItemTile extends ConsumerWidget {
  const _ChartItemTile({required this.item, required this.patientUuid});

  final DentalChartItemModel item;
  final String patientUuid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final surfaces = _surfacesForItemLabel(l10n, item);

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border.all(
            color: FluentTheme.of(context).resources.cardStrokeColorDefault,
          ),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: _hexColor(item.color),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(child: Text(_chartItemConditionLabel(l10n, item))),
                  AppStatusChip(
                    label: dentalChartStatusLabel(l10n, item.status),
                    tone: item.hasConflict
                        ? AppStatusTone.danger
                        : item.hasPendingSync
                        ? AppStatusTone.warning
                        : AppStatusTone.neutral,
                  ),
                ],
              ),
              Text('${l10n.surface}: $surfaces'),
              if (item.notes != null) Text(item.notes!),
              if (item.linkedCounts.total > 0)
                Text('${l10n.linkedRecords}: ${item.linkedCounts.total}'),
              if (item.hasConflict)
                InfoBar(
                  title: Text(l10n.syncConflict),
                  content: Text(l10n.syncConflictMessage),
                  severity: InfoBarSeverity.error,
                ),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: PermissionGate(
                  permission: PermissionKeys.dentalChartDelete,
                  child: IconButton(
                    icon: const Icon(FluentIcons.blocked),
                    onPressed: () async {
                      final confirmed = await ConfirmDialog.show(
                        context: context,
                        title: l10n.archive,
                        message:
                            '${_chartItemConditionLabel(l10n, item)} - $surfaces',
                        confirmLabel: l10n.archive,
                        destructive: true,
                      );
                      if (!confirmed) return;
                      await ref
                          .read(dentalChartFormControllerProvider.notifier)
                          .deleteItem(item);
                      if (!context.mounted) return;
                      final errorMessage = ref
                          .read(dentalChartFormControllerProvider)
                          .errorMessage;
                      final archived = errorMessage == null;
                      await AppToast.show(
                        context,
                        title: archived ? l10n.archived : l10n.operationFailed,
                        message: archived ? null : errorMessage,
                        type: archived
                            ? AppToastType.success
                            : AppToastType.error,
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Text(label, style: FluentTheme.of(context).typography.bodyStrong),
    );
  }
}

class _SavingPrimaryButton extends StatefulWidget {
  const _SavingPrimaryButton({required this.label, required this.onPressed});

  final String label;
  final Future<void> Function() onPressed;

  @override
  State<_SavingPrimaryButton> createState() => _SavingPrimaryButtonState();
}

class _SavingPrimaryButtonState extends State<_SavingPrimaryButton> {
  bool _isSaving = false;

  @override
  Widget build(BuildContext context) {
    return AppButton.primary(
      label: widget.label,
      onPressed: _isSaving
          ? null
          : () async {
              setState(() => _isSaving = true);
              try {
                await widget.onPressed();
              } finally {
                if (mounted) {
                  setState(() => _isSaving = false);
                }
              }
            },
    );
  }
}

Future<void> _showItemDialog({
  required BuildContext context,
  required WidgetRef ref,
  required String patientUuid,
  required Set<String> selectedTeeth,
  required List<DentalConditionModel> conditions,
  required String defaultStatus,
  required String title,
  String? defaultSurface,
}) async {
  final l10n = AppLocalizations.of(context);
  if (selectedTeeth.isEmpty) {
    await AppToast.show(
      context,
      title: l10n.selectToothTitle,
      message: l10n.selectToothMessage,
      type: AppToastType.warning,
    );
    return;
  }

  final diagnosisConditions = _diagnosisConditions(conditions);
  DentalConditionModel selectedCondition = diagnosisConditions.first;
  String? surface =
      defaultSurface ?? ref.read(selectedSurfaceProvider) ?? 'occlusal';
  String status = defaultStatus;
  String severity = defaultStatus == 'current' ? 'medium' : 'low';
  final notesController = TextEditingController();
  BuildContext? dialogContext;

  void closeDialog() {
    final currentContext = dialogContext;
    if (currentContext != null && currentContext.mounted) {
      final navigator = Navigator.of(currentContext);
      if (navigator.canPop()) {
        navigator.pop();
      }
    }
  }

  await showAppDialog<void>(
    context: context,
    title: title,
    icon: FluentIcons.page,
    maxWidth: 520,
    content: StatefulBuilder(
      builder: (context, setState) {
        dialogContext = context;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            InfoLabel(
              label: l10n.diagnosis,
              child: ComboBox<DentalConditionModel>(
                value: selectedCondition,
                isExpanded: true,
                items: [
                  for (final condition in diagnosisConditions)
                    ComboBoxItem(
                      value: condition,
                      child: Text(_conditionLabel(l10n, condition)),
                    ),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() => selectedCondition = value);
                  }
                },
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: InfoLabel(
                    label: l10n.surface,
                    child: ComboBox<String>(
                      value: surface,
                      isExpanded: true,
                      items: [
                        for (final item in dentalChartSurfaces)
                          ComboBoxItem(
                            value: item,
                            child: Text(dentalChartSurfaceLabel(l10n, item)),
                          ),
                      ],
                      onChanged: (value) => setState(() => surface = value),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: InfoLabel(
                    label: l10n.status,
                    child: ComboBox<String>(
                      value: status,
                      isExpanded: true,
                      items: [
                        for (final item in [
                          'current',
                          'planned',
                          'completed',
                          'follow_up',
                          'cancelled',
                        ])
                          ComboBoxItem(
                            value: item,
                            child: Text(dentalChartStatusLabel(l10n, item)),
                          ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => status = value);
                        }
                      },
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            InfoLabel(
              label: l10n.severity,
              child: ComboBox<String>(
                value: severity,
                isExpanded: true,
                items: [
                  ComboBoxItem(value: 'low', child: Text(l10n.low)),
                  ComboBoxItem(value: 'medium', child: Text(l10n.medium)),
                  ComboBoxItem(value: 'high', child: Text(l10n.high)),
                  ComboBoxItem(value: 'urgent', child: Text(l10n.urgent)),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() => severity = value);
                  }
                },
              ),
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
      AppButton.secondary(label: l10n.cancel, onPressed: closeDialog),
      _SavingPrimaryButton(
        label: l10n.save,
        onPressed: () async {
          for (final toothNumber in selectedTeeth) {
            await ref
                .read(dentalChartFormControllerProvider.notifier)
                .addItem(
                  patientUuid: patientUuid,
                  toothNumber: toothNumber,
                  dentitionType: ref
                      .read(dentalChartQueryProvider)
                      .dentitionType,
                  condition: selectedCondition,
                  status: status,
                  severity: severity,
                  surface: surface,
                  notes: _nullIfEmpty(notesController.text),
                );
          }
          if (context.mounted) {
            closeDialog();
          }
        },
      ),
    ],
  );

  notesController.dispose();
}

Future<void> _showClinicalNoteDialog({
  required BuildContext context,
  required WidgetRef ref,
  required String patientUuid,
  required String selectedTooth,
  required String? selectedSurface,
}) async {
  final l10n = AppLocalizations.of(context);
  final titleController = TextEditingController();
  final bodyController = TextEditingController();
  String noteType = 'clinical';

  await showAppDialog<void>(
    context: context,
    title: l10n.addNote,
    icon: FluentIcons.edit_note,
    content: StatefulBuilder(
      builder: (context, setState) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            InfoLabel(
              label: l10n.type,
              child: ComboBox<String>(
                value: noteType,
                isExpanded: true,
                items: [
                  ComboBoxItem(value: 'clinical', child: Text(l10n.clinical)),
                  ComboBoxItem(value: 'follow_up', child: Text(l10n.followUp)),
                  ComboBoxItem(value: 'private', child: Text(l10n.private)),
                ],
                onChanged: (value) =>
                    setState(() => noteType = value ?? 'clinical'),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            InfoLabel(
              label: l10n.title,
              child: TextBox(controller: titleController),
            ),
            const SizedBox(height: AppSpacing.md),
            InfoLabel(
              label: l10n.notes,
              child: TextBox(controller: bodyController, maxLines: 4),
            ),
          ],
        );
      },
    ),
    actions: [
      AppButton.secondary(
        label: l10n.cancel,
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
      ),
      _SavingPrimaryButton(
        label: l10n.save,
        onPressed: () async {
          final body = bodyController.text.trim();
          if (body.isEmpty) {
            await AppToast.show(
              context,
              title: l10n.requiredField,
              type: AppToastType.warning,
            );
            return;
          }
          await ref
              .read(dentalChartFormControllerProvider.notifier)
              .createClinicalNote(
                ClinicalNoteModel(
                  uuid: '',
                  patientUuid: patientUuid,
                  toothNumber: selectedTooth,
                  dentitionType: _effectiveDentition(ref, selectedTooth),
                  surface: selectedSurface,
                  noteType: noteType,
                  title: _nullIfEmpty(titleController.text),
                  body: body,
                ),
              );
          if (context.mounted) {
            Navigator.of(context, rootNavigator: true).pop();
          }
        },
      ),
    ],
  );

  titleController.dispose();
  bodyController.dispose();
}

Future<void> _showAttachmentDialog({
  required BuildContext context,
  required WidgetRef ref,
  required String patientUuid,
  required String selectedTooth,
  required String? selectedSurface,
}) async {
  final l10n = AppLocalizations.of(context);
  String type = 'image';
  final titleController = TextEditingController();
  final categoryController = TextEditingController();
  final notesController = TextEditingController();
  XFile? selectedFile;

  await showAppDialog<void>(
    context: context,
    title: l10n.addImageXray,
    icon: FluentIcons.photo2,
    maxWidth: 560,
    content: StatefulBuilder(
      builder: (context, setState) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: InfoLabel(
                    label: l10n.type,
                    child: ComboBox<String>(
                      value: type,
                      isExpanded: true,
                      items: [
                        ComboBoxItem(value: 'image', child: Text(l10n.image)),
                        ComboBoxItem(value: 'xray', child: Text(l10n.xray)),
                        ComboBoxItem(
                          value: 'document',
                          child: Text(l10n.document),
                        ),
                      ],
                      onChanged: (value) =>
                          setState(() => type = value ?? 'image'),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: InfoLabel(
                    label: l10n.category,
                    child: TextBox(controller: categoryController),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            InfoLabel(
              label: l10n.title,
              child: TextBox(controller: titleController),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: Text(selectedFile?.name ?? l10n.noFileSelected),
                ),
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
                    if (file != null) {
                      setState(() => selectedFile = file);
                      if (titleController.text.trim().isEmpty) {
                        titleController.text = file.name;
                      }
                    }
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
        builder: (dialogContext) => _SavingPrimaryButton(
          label: l10n.save,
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
            final title = titleController.text.trim();
            final length = await file.length();
            await ref
                .read(dentalChartFormControllerProvider.notifier)
                .createAttachment(
                  attachment: ClinicalAttachmentModel(
                    uuid: '',
                    patientUuid: patientUuid,
                    type: type,
                    title: title.isEmpty ? file.name : title,
                    toothNumber: selectedTooth,
                    dentitionType: _effectiveDentition(ref, selectedTooth),
                    surface: selectedSurface,
                    category: _nullIfEmpty(categoryController.text),
                    notes: _nullIfEmpty(notesController.text),
                    originalFilename: file.name,
                    mimeType: lookupMimeType(file.path),
                    fileSize: length,
                    takenAt: DateTime.now(),
                  ),
                  filePath: file.path,
                );
            if (dialogContext.mounted) {
              Navigator.of(dialogContext).pop();
            }
          },
        ),
      ),
    ],
  );

  titleController.dispose();
  categoryController.dispose();
  notesController.dispose();
}

Future<void> _showLabCaseDialog({
  required BuildContext context,
  required WidgetRef ref,
  required String patientUuid,
  required String selectedTooth,
  required String? selectedSurface,
}) async {
  final saved = await showClinicalLabCaseDialog(
    context: context,
    ref: ref,
    patientUuid: patientUuid,
    toothNumber: selectedTooth,
    surface: selectedSurface,
    initialWorkType: 'Crown',
  );

  if (saved != null) {
    ref.invalidate(dentalChartProvider(patientUuid));
    ref.invalidate(
      toothClinicalContextProvider(
        ToothTimelineArgs(patientUuid: patientUuid, toothNumber: selectedTooth),
      ),
    );
  }
}

Future<void> _showPrescriptionDialog({
  required BuildContext context,
  required WidgetRef ref,
  required String patientUuid,
  required String selectedTooth,
  required String? selectedSurface,
}) async {
  final l10n = AppLocalizations.of(context);
  final diagnosisController = TextEditingController();
  final instructionsController = TextEditingController();
  final medicationController = TextEditingController();
  final dosageController = TextEditingController();
  final frequencyController = TextEditingController();
  final durationController = TextEditingController();
  var selectedFiles = <XFile>[];

  await showAppDialog<void>(
    context: context,
    title: l10n.prescriptions,
    icon: FluentIcons.medical,
    maxWidth: 560,
    content: StatefulBuilder(
      builder: (context, setState) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            InfoLabel(
              label: l10n.diagnosis,
              child: TextBox(controller: diagnosisController),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: InfoLabel(
                    label: l10n.medication,
                    child: TextBox(controller: medicationController),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: InfoLabel(
                    label: l10n.dosage,
                    child: TextBox(controller: dosageController),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: InfoLabel(
                    label: l10n.frequency,
                    child: TextBox(controller: frequencyController),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: InfoLabel(
                    label: l10n.duration,
                    child: TextBox(controller: durationController),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: Text(
                    selectedFiles.isEmpty
                        ? l10n.noFileSelected
                        : selectedFiles.map((file) => file.name).join(', '),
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
                    final files = await openFiles(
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
                    if (files.isEmpty) return;
                    setState(() => selectedFiles = files);
                  },
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            InfoLabel(
              label: l10n.instructions,
              child: TextBox(controller: instructionsController, maxLines: 3),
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
        builder: (dialogContext) => _SavingPrimaryButton(
          label: l10n.save,
          onPressed: () async {
            final medication = medicationController.text.trim();
            if (medication.isEmpty) {
              await AppToast.show(
                context,
                title: l10n.medicationRequired,
                type: AppToastType.warning,
              );
              return;
            }
            final saved = await ref
                .read(dentalChartFormControllerProvider.notifier)
                .createPrescription(
                  ClinicalPrescriptionModel(
                    uuid: '',
                    patientUuid: patientUuid,
                    toothNumber: selectedTooth,
                    dentitionType: _effectiveDentition(ref, selectedTooth),
                    surface: selectedSurface,
                    diagnosis: _nullIfEmpty(diagnosisController.text),
                    instructions: _nullIfEmpty(instructionsController.text),
                    issuedAt: DateTime.now(),
                    items: [
                      ClinicalPrescriptionItemModel(
                        medicationName: medication,
                        dosage: _nullIfEmpty(dosageController.text),
                        frequency: _nullIfEmpty(frequencyController.text),
                        duration: _nullIfEmpty(durationController.text),
                      ),
                    ],
                  ),
                );
            if (saved != null && selectedFiles.isNotEmpty) {
              for (final file in selectedFiles) {
                if (file.path.isEmpty) continue;
                final length = await file.length();
                final mimeType = file.mimeType ?? lookupMimeType(file.path);
                await ref
                    .read(dentalChartFormControllerProvider.notifier)
                    .createAttachment(
                      attachment: ClinicalAttachmentModel(
                        uuid: '',
                        patientUuid: patientUuid,
                        type: mimeType?.startsWith('image/') == true
                            ? 'image'
                            : 'document',
                        title: file.name,
                        toothNumber: selectedTooth,
                        dentitionType: _effectiveDentition(ref, selectedTooth),
                        surface: selectedSurface,
                        category: l10n.prescription,
                        notes: _nullIfEmpty(instructionsController.text),
                        originalFilename: file.name,
                        mimeType: mimeType,
                        fileSize: length,
                        takenAt: DateTime.now(),
                      ),
                      filePath: file.path,
                    );
              }
            }
            if (dialogContext.mounted) {
              Navigator.of(dialogContext).pop();
            }
          },
        ),
      ),
    ],
  );

  diagnosisController.dispose();
  instructionsController.dispose();
  medicationController.dispose();
  dosageController.dispose();
  frequencyController.dispose();
  durationController.dispose();
}

Future<void> _openTreatmentPlanFromTooth({
  required BuildContext context,
  required WidgetRef ref,
  required String patientUuid,
  required String selectedTooth,
  required String? selectedSurface,
  required List<DentalChartItemModel> items,
}) async {
  final l10n = AppLocalizations.of(context);
  final saved = await showTreatmentPlanFormDialog(
    context: context,
    ref: ref,
    patientUuid: patientUuid,
    initialTitle: '${l10n.treatmentPlans} - ${l10n.tooth} $selectedTooth',
  );
  if (saved != null) {
    ref.invalidate(dentalChartProvider(patientUuid));
    ref.invalidate(
      toothClinicalContextProvider(
        ToothTimelineArgs(patientUuid: patientUuid, toothNumber: selectedTooth),
      ),
    );
  }
}

Future<void> _openInvoiceFromTooth({
  required BuildContext context,
  required WidgetRef ref,
  required String patientUuid,
  required String selectedTooth,
  required String? selectedSurface,
  required List<DentalChartItemModel> items,
}) async {
  final item = items.isEmpty ? null : items.first;
  final saved = await showCreateInvoiceDialog(
    context: context,
    ref: ref,
    initialInvoice: InvoiceModel(
      uuid: '',
      patientUuid: patientUuid,
      invoiceDate: DateTime.now(),
      status: 'unpaid',
      notes:
          'Dental chart tooth $selectedTooth'
          '${selectedSurface == null ? '' : ' surface $selectedSurface'}',
      items: [
        InvoiceItemModel(
          toothNumber: selectedTooth,
          description:
              item?.conditionLabel ?? 'Dental treatment tooth $selectedTooth',
          quantity: 1,
          unitPrice: 0,
          total: 0,
        ),
      ],
    ),
  );
  if (saved != null) {
    ref.invalidate(dentalChartProvider(patientUuid));
    ref.invalidate(
      toothClinicalContextProvider(
        ToothTimelineArgs(patientUuid: patientUuid, toothNumber: selectedTooth),
      ),
    );
  }
}

Future<void> _showExportDialog({
  required BuildContext context,
  required WidgetRef ref,
  required String patientUuid,
  required List<DentalChartItemModel> items,
  required Set<String> selectedTeeth,
}) async {
  final l10n = AppLocalizations.of(context);
  await showAppDialog<void>(
    context: context,
    title: l10n.printExport,
    icon: FluentIcons.print,
    maxWidth: 520,
    content: Text(
      selectedTeeth.isEmpty
          ? l10n.chartExportCurrent
          : l10n.chartExportSelected(selectedTeeth.join(', ')),
    ),
    actions: [
      AppButton.secondary(
        label: l10n.cancel,
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
      ),
      AppButton.secondary(
        label: l10n.exportJson,
        icon: FluentIcons.download,
        onPressed: () async {
          await _saveBackendExport(
            context: context,
            ref: ref,
            patientUuid: patientUuid,
            selectedTeeth: selectedTeeth,
            format: 'json',
          );
        },
      ),
      AppButton.secondary(
        label: l10n.exportCsv,
        icon: FluentIcons.excel_document,
        onPressed: () async {
          await _saveBackendExport(
            context: context,
            ref: ref,
            patientUuid: patientUuid,
            selectedTeeth: selectedTeeth,
            format: 'csv',
          );
        },
      ),
      AppButton.primary(
        label: l10n.printPdf,
        icon: FluentIcons.print,
        onPressed: () async {
          await _printChartPdf(
            patientUuid: patientUuid,
            items: items,
            selectedTeeth: selectedTeeth,
            l10n: l10n,
          );
        },
      ),
    ],
  );
}

Future<void> _saveBackendExport({
  required BuildContext context,
  required WidgetRef ref,
  required String patientUuid,
  required Set<String> selectedTeeth,
  required String format,
}) async {
  final l10n = AppLocalizations.of(context);
  final toothNumber = selectedTeeth.length == 1 ? selectedTeeth.single : null;
  final export = await ref
      .read(dentalChartRepositoryProvider)
      .exportChart(patientUuid, format: format, toothNumber: toothNumber);
  final location = await getSaveLocation(
    suggestedName: export.filename,
    acceptedTypeGroups: [
      XTypeGroup(label: format.toUpperCase(), extensions: [format]),
    ],
  );
  if (location == null) {
    return;
  }
  await XFile.fromData(
    Uint8List.fromList(export.bytes),
    name: export.filename,
    mimeType: export.mimeType,
  ).saveTo(location.path);
  if (context.mounted) {
    await AppToast.show(
      context,
      title: l10n.chartExportSaved,
      message: export.filename,
      type: AppToastType.success,
    );
  }
}

Future<void> _printChartPdf({
  required String patientUuid,
  required List<DentalChartItemModel> items,
  required Set<String> selectedTeeth,
  required AppLocalizations l10n,
}) async {
  final filtered = selectedTeeth.isEmpty
      ? items
      : items
            .where((item) => selectedTeeth.contains(item.toothNumber))
            .toList();
  final document = pw.Document();
  document.addPage(
    pw.MultiPage(
      build: (context) => [
        pw.Text(
          l10n.dentalChartTitle,
          style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 8),
        pw.Text('${l10n.patient}: $patientUuid'),
        pw.Text('${l10n.generated}: ${DateTime.now().toIso8601String()}'),
        pw.SizedBox(height: 16),
        pw.TableHelper.fromTextArray(
          headers: [
            l10n.tooth,
            l10n.surfaces,
            l10n.condition,
            l10n.status,
            l10n.severity,
            l10n.notes,
          ],
          data: [
            for (final item in filtered)
              [
                item.toothNumber,
                _surfacesForItem(item)
                    .map((surface) => dentalChartSurfaceLabel(l10n, surface))
                    .join(', '),
                item.conditionLabel,
                dentalChartStatusLabel(l10n, item.status),
                dentalChartSeverityLabel(l10n, item.severity),
                item.notes ?? '',
              ],
          ],
        ),
      ],
    ),
  );
  await Printing.layoutPdf(
    name: 'dental-chart-$patientUuid.pdf',
    onLayout: (_) async => document.save(),
  );
}

DentalChartItemModel? _surfaceItem(
  List<DentalChartItemModel> items,
  String surface,
) {
  for (final item in items) {
    if (_surfacesForItem(item).contains(surface)) {
      return item;
    }
  }
  return null;
}

Set<String> _surfacesForItem(DentalChartItemModel item) {
  final surfaces = <String>{};
  for (final surface in item.surfaces) {
    if (surface.surface.isNotEmpty) {
      surfaces.add(surface.surface);
    }
  }
  if (item.surface != null && item.surface!.isNotEmpty) {
    surfaces.add(item.surface!);
  }
  return surfaces.isEmpty ? {'whole tooth'} : surfaces;
}

String _surfacesForItemLabel(AppLocalizations l10n, DentalChartItemModel item) {
  return _surfacesForItem(
    item,
  ).map((surface) => dentalChartSurfaceLabel(l10n, surface)).join(', ');
}

String? _surfaceOrNull(AppLocalizations l10n, String? surface) {
  if (surface == null || surface.isEmpty) return null;
  return dentalChartSurfaceLabel(l10n, surface);
}

String _conditionLabel(AppLocalizations l10n, DentalConditionModel condition) {
  if (l10n.localeName != 'ar') return condition.label;
  return _conditionLabelsAr[condition.code] ?? condition.label;
}

String _chartItemConditionLabel(
  AppLocalizations l10n,
  DentalChartItemModel item,
) {
  if (l10n.localeName != 'ar') return item.conditionLabel;
  return _conditionLabelsAr[item.conditionCode] ?? item.conditionLabel;
}

String _diagnosisLabel(AppLocalizations l10n, ToothDiagnosisSummaryModel item) {
  final label = item.conditionLabel ?? item.conditionCode ?? l10n.diagnosis;
  if (l10n.localeName != 'ar' || item.conditionCode == null) return label;
  return _conditionLabelsAr[item.conditionCode] ?? label;
}

String _procedureTitle(AppLocalizations l10n, ToothProcedureSummaryModel item) {
  if (item.serviceName?.isNotEmpty == true) return item.serviceName!;
  if (item.treatmentCode?.isNotEmpty == true) {
    return visitTreatmentCodeLabel(l10n, item.treatmentCode);
  }
  return l10n.service;
}

String? _procedureTreatmentCodeLabel(AppLocalizations l10n, String? code) {
  if (code == null || code.isEmpty) return null;
  return visitTreatmentCodeLabel(l10n, code);
}

String _formatDate(DateTime? date) {
  return date == null ? '-' : date.toLocal().toString().split(' ').first;
}

String _money(double value) => value.toStringAsFixed(2);

String _chartToggleLabel(AppLocalizations l10n, String key) {
  final ar = l10n.localeName == 'ar';
  return switch (key) {
    'attachments' => ar ? 'أسنان لها ملفات' : 'With files',
    'labs' => ar ? 'أسنان لها مختبر' : 'With lab',
    'prescriptions' => ar ? 'أسنان لها وصفة' : 'With prescription',
    _ => key,
  };
}

const _conditionLabelsAr = {
  'healthy': 'سليم',
  'caries': 'نخر',
  'deep_caries': 'نخر عميق',
  'temporary_filling': 'حشوة مؤقتة',
  'filling': 'حشوة',
  'root_canal': 'معالجة عصب',
  'pulpitis': 'التهاب لب',
  'crown': 'تاج',
  'veneer': 'قشرة',
  'bridge': 'جسر',
  'implant': 'زرعة',
  'extraction': 'قلع',
  'missing': 'مفقود',
  'fracture': 'كسر',
  'sensitivity': 'حساسية',
  'gingivitis': 'التهاب لثة',
  'periodontal_pocket': 'جيب لثوي',
  'abscess': 'خراج',
  'orthodontic': 'تقويم',
  'tartar_cleaning': 'تنظيف جير',
  'whitening': 'تبييض',
  'retreatment_needed': 'بحاجة لإعادة معالجة',
  'follow_up': 'متابعة',
};

const _diagnosisConditionCodes = {
  'healthy',
  'caries',
  'deep_caries',
  'pulpitis',
  'fracture',
  'sensitivity',
  'gingivitis',
  'periodontal_pocket',
  'abscess',
  'missing',
  'retreatment_needed',
  'follow_up',
};

List<DentalConditionModel> _diagnosisConditions(
  List<DentalConditionModel> conditions,
) {
  final filtered = conditions
      .where((condition) => _diagnosisConditionCodes.contains(condition.code))
      .toList();
  return filtered.isEmpty ? conditions : filtered;
}

String _clinicalStatusLabel(AppLocalizations l10n, String status) {
  return switch (status) {
    'active' => l10n.active,
    'requested' => l10n.requested,
    'sent' => l10n.sent,
    'received' => l10n.received,
    'completed' => l10n.completed,
    'cancelled' => l10n.cancelled,
    _ => dentalChartStatusLabel(l10n, status),
  };
}

List<T> _filterSurface<T>(
  List<T> items,
  String? surface,
  String? Function(T item) getter,
) {
  if (surface == null) return items;
  return items.where((item) {
    final itemSurface = getter(item);
    return itemSurface == null || itemSurface == surface;
  }).toList();
}

String _effectiveDentition(WidgetRef ref, String toothNumber) {
  final query = ref.read(dentalChartQueryProvider);
  if (query.dentitionType != 'mixed') {
    return query.dentitionType;
  }
  final quadrant = int.tryParse(toothNumber.substring(0, 1));
  return quadrant != null && quadrant >= 5 ? 'deciduous' : 'permanent';
}

String? _nullIfEmpty(String value) {
  final trimmed = value.trim();
  return trimmed.isEmpty ? null : trimmed;
}

Color _hexColor(String hex) {
  final value = int.tryParse(hex.replaceFirst('#', ''), radix: 16) ?? 0x64748b;
  return Color(0xff000000 | value);
}
