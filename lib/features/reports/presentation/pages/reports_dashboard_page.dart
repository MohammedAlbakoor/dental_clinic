import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/permissions/permission_keys.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/providers/reference_selector_providers.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_date_time_pickers.dart';
import '../../../../shared/widgets/app_empty_state.dart';
import '../../../../shared/widgets/app_form_fields.dart';
import '../../../../shared/widgets/app_status_chip.dart';
import '../../../../shared/widgets/app_table.dart';
import '../../../../shared/widgets/app_toast.dart';
import '../../../../shared/utils/localized_code_labels.dart';
import '../../../accounting/presentation/widgets/finance_widgets.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../hr/data/models/hr_models.dart';
import '../../../patients/data/models/patient_model.dart';
import '../../data/models/report_models.dart';
import '../permissions/report_export_permissions.dart';
import '../providers/reports_providers.dart';

class ReportsDashboardPage extends ConsumerWidget {
  const ReportsDashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final auth = ref.watch(authControllerProvider);
    final filters = ref.watch(reportFiltersProvider);
    final canExportDashboard = canExportReport(auth.hasPermission, 'dashboard');

    return ScaffoldPage(
      header: PageHeader(
        title: Row(
          children: [
            Expanded(child: Text(l10n.reports)),
            if (canExportDashboard) ...[
              AppButton.secondary(
                label: l10n.printReport,
                icon: FluentIcons.print,
                compact: true,
                onPressed: () =>
                    _export(context, ref, 'dashboard', 'pdf', filters),
              ),
              const SizedBox(width: AppSpacing.sm),
              AppButton.primary(
                label: l10n.exportExcel,
                icon: FluentIcons.report_document,
                compact: true,
                onPressed: () =>
                    _export(context, ref, 'dashboard', 'xlsx', filters),
              ),
            ],
          ],
        ),
      ),
      content: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          const _ReportFilterBar(),
          const SizedBox(height: AppSpacing.md),
          if (filters.hasDateError) ...[
            InfoBar(
              title: Text(l10n.invalidReportRange),
              content: Text(l10n.invalidReportRangeMessage),
              severity: InfoBarSeverity.error,
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          ref
              .watch(reportsDashboardProvider)
              .when(
                loading: () => const Center(child: ProgressRing()),
                error: (error, _) => AppEmptyState(
                  title: l10n.operationFailed,
                  message: error.toString(),
                  icon: FluentIcons.error,
                ),
                data: (report) => _DashboardSummary(report: report),
              ),
          const SizedBox(height: AppSpacing.md),
          _EnterpriseReportingPanel(
            report: ref.watch(enterpriseReportProvider),
            exports: ref.watch(reportExportsProvider),
            schedules: ref.watch(scheduledReportsProvider),
            canExportReport: (report) =>
                canExportReport(auth.hasPermission, report),
            filters: filters,
            onExport: (report, format) =>
                _export(context, ref, report, format, filters),
          ),
          const SizedBox(height: AppSpacing.md),
          if (auth.hasPermission(PermissionKeys.reportsMedicalView))
            _ReportSection(
              title: l10n.medicalReports,
              report: ref.watch(medicalReportProvider),
              metrics: [
                _Metric(l10n.patients, 'patient_count', FluentIcons.people),
                _Metric(l10n.newPatients, 'new_patients', FluentIcons.add),
                _Metric(
                  l10n.visits,
                  'visits_count',
                  FluentIcons.clipboard_list,
                ),
                _Metric(
                  l10n.completedVisits,
                  'completed_visits',
                  FluentIcons.completed,
                  tone: AppStatusTone.success,
                ),
              ],
              countTables: [
                _CountTableSpec(l10n.visitsByStatus, 'visits_by_status'),
                _CountTableSpec(l10n.dentalFindings, 'dental_findings'),
              ],
            ),
          if (auth.hasPermission(PermissionKeys.reportsMedicalView))
            const SizedBox(height: AppSpacing.md),
          _ReportSection(
            title: l10n.appointmentReports,
            report: ref.watch(appointmentReportProvider),
            metrics: [
              _Metric(
                l10n.appointments,
                'appointment_count',
                FluentIcons.calendar,
              ),
              _Metric(
                l10n.emergencyCount,
                'emergency_count',
                FluentIcons.warning,
                tone: AppStatusTone.warning,
              ),
              _Metric(
                l10n.waitingListCount,
                'waiting_list_count',
                FluentIcons.clock,
              ),
            ],
            countTables: [
              _CountTableSpec(l10n.appointmentsByStatus, 'by_status'),
              _CountTableSpec(
                l10n.confirmationsByStatus,
                'by_confirmation_status',
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (auth.hasPermission(PermissionKeys.reportsFinancialView))
            _ReportSection(
              title: l10n.financialReports,
              report: ref.watch(financialReportProvider),
              metrics: [
                _Metric(
                  l10n.revenue,
                  'revenue',
                  FluentIcons.payment_card,
                  money: true,
                  tone: AppStatusTone.success,
                ),
                _Metric(
                  l10n.expenses,
                  'expenses',
                  FluentIcons.money,
                  money: true,
                  tone: AppStatusTone.warning,
                ),
                _Metric(
                  l10n.netProfit,
                  'net_profit',
                  FluentIcons.bank,
                  money: true,
                ),
                _Metric(
                  l10n.pendingDebts,
                  'outstanding_balance',
                  FluentIcons.money,
                  money: true,
                ),
              ],
            ),
          if (auth.hasPermission(PermissionKeys.reportsFinancialView))
            const SizedBox(height: AppSpacing.md),
          if (auth.hasPermission(PermissionKeys.reportsInventoryView))
            _ReportSection(
              title: l10n.inventoryReports,
              report: ref.watch(inventoryReportProvider),
              metrics: [
                _Metric(l10n.items, 'items_count', FluentIcons.package),
                _Metric(
                  l10n.lowStockItems,
                  'low_stock_count',
                  FluentIcons.warning,
                  tone: AppStatusTone.warning,
                ),
                _Metric(
                  l10n.stockValue,
                  'stock_value',
                  FluentIcons.money,
                  money: true,
                ),
                _Metric(
                  l10n.purchaseTotal,
                  'purchase_total',
                  FluentIcons.shopping_cart,
                  money: true,
                ),
              ],
            ),
          if (auth.hasPermission(PermissionKeys.reportsInventoryView))
            const SizedBox(height: AppSpacing.md),
          if (auth.hasPermission(PermissionKeys.reportsHrView))
            _ReportSection(
              title: l10n.hrReports,
              report: ref.watch(hrReportProvider),
              metrics: [
                _Metric(
                  l10n.doctors,
                  'doctors_count',
                  FluentIcons.medical_care,
                ),
                _Metric(
                  l10n.employees,
                  'employees_count',
                  FluentIcons.employee_self_service,
                ),
                _Metric(
                  l10n.payroll,
                  'payroll_total',
                  FluentIcons.money,
                  money: true,
                ),
                _Metric(
                  l10n.commissionDue,
                  'commission_due',
                  FluentIcons.payment_card,
                  money: true,
                ),
              ],
              countTables: [
                _CountTableSpec(
                  l10n.attendanceByStatus,
                  'attendance_by_status',
                ),
              ],
            ),
          if (auth.hasPermission(PermissionKeys.reportsHrView))
            const SizedBox(height: AppSpacing.md),
          if (auth.hasPermission(PermissionKeys.reportsAssetsView))
            _ReportSection(
              title: l10n.assetsReports,
              report: ref.watch(assetReportProvider),
              metrics: [
                _Metric(l10n.assets, 'assets_count', FluentIcons.asset_library),
                _Metric(
                  l10n.purchaseValue,
                  'purchase_value',
                  FluentIcons.money,
                  money: true,
                ),
                _Metric(
                  l10n.maintenanceDue,
                  'maintenance_due_count',
                  FluentIcons.warning,
                  tone: AppStatusTone.warning,
                ),
                _Metric(
                  l10n.maintenanceCost,
                  'maintenance_cost',
                  FluentIcons.repair,
                  money: true,
                ),
              ],
              countTables: [_CountTableSpec(l10n.status, 'by_status')],
            ),
          const SizedBox(height: AppSpacing.md),
          _AdvancedAnalyticsGrid(
            doctor: ref.watch(doctorAnalyticsProvider),
            branch: ref.watch(branchAnalyticsProvider),
            revenue: ref.watch(revenueAnalyticsProvider),
          ),
        ],
      ),
    );
  }

  Future<void> _export(
    BuildContext context,
    WidgetRef ref,
    String report,
    String format,
    ReportFiltersModel filters,
  ) async {
    final l10n = AppLocalizations.of(context);
    final auth = ref.read(authControllerProvider);
    if (filters.hasDateError) {
      await AppToast.show(
        context,
        title: l10n.operationFailed,
        message: AppLocalizations.of(context).reportDateRangeExportBlocked,
        type: AppToastType.error,
      );
      return;
    }
    if (!canExportReport(auth.hasPermission, report)) {
      await AppToast.show(
        context,
        title: l10n.operationFailed,
        message: l10n.accessDeniedMessage,
        type: AppToastType.error,
      );
      return;
    }
    final queued = await ref
        .read(reportsActionControllerProvider.notifier)
        .export(report, format, filters: filters);
    if (!context.mounted) return;
    await AppToast.show(
      context,
      title: queued == null ? l10n.operationFailed : l10n.reportExportQueued,
      message: queued == null
          ? ref.read(reportsActionControllerProvider).errorMessage
          : '${queued.report}.${queued.format}',
      type: queued == null ? AppToastType.error : AppToastType.success,
    );
  }
}

class _ReportFilterBar extends ConsumerStatefulWidget {
  const _ReportFilterBar();

  @override
  ConsumerState<_ReportFilterBar> createState() => _ReportFilterBarState();
}

class _ReportFilterBarState extends ConsumerState<_ReportFilterBar> {
  DateTime? _fromDate;
  DateTime? _toDate;
  int? _doctorId;
  int? _patientId;

  @override
  void initState() {
    super.initState();
    final filters = ref.read(reportFiltersProvider);
    _fromDate = filters.from;
    _toDate = filters.to;
    _doctorId = filters.doctorId;
    _patientId = filters.patientId;
  }

  @override
  Widget build(BuildContext context) {
    final filters = ref.watch(reportFiltersProvider);
    final theme = FluentTheme.of(context);
    final l10n = AppLocalizations.of(context);
    final doctors = ref
        .watch(doctorSelectorProvider)
        .maybeWhen(data: (items) => items, orElse: () => <DoctorModel>[]);
    final patients = ref
        .watch(patientSelectorProvider)
        .maybeWhen(data: (items) => items, orElse: () => <PatientModel>[]);
    final referenceSearch = ref.read(referenceSelectorSearchProvider);

    return FinanceSectionCard(
      title: l10n.reportFilters,
      child: Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        crossAxisAlignment: WrapCrossAlignment.end,
        children: [
          SizedBox(
            width: 150,
            child: AppDatePickerField(
              label: l10n.from,
              selected: _fromDate,
              onChanged: (value) => setState(() {
                _fromDate = value;
              }),
              endDate: _toDate,
            ),
          ),
          SizedBox(
            width: 150,
            child: AppDatePickerField(
              label: l10n.to,
              selected: _toDate,
              onChanged: (value) => setState(() {
                _toDate = value;
              }),
              startDate: _fromDate,
            ),
          ),
          SizedBox(
            width: 220,
            child: AppSelectorField<DoctorModel>(
              label: l10n.doctor,
              value: _doctorId?.toString(),
              items: doctors.where((doctor) => doctor.id != null).toList(),
              search: referenceSearch.doctors,
              filterLocally: false,
              placeholder: l10n.all,
              itemValue: (doctor) => doctor.id?.toString() ?? '',
              itemLabel: (doctor) => doctor.name,
              onChanged: (value) => setState(() {
                _doctorId = int.tryParse(value ?? '');
              }),
              onItemSelected: (doctor) => setState(() {
                _doctorId = doctor?.id;
              }),
            ),
          ),
          SizedBox(
            width: 240,
            child: AppSelectorField<PatientModel>(
              label: l10n.patient,
              value: _patientId?.toString(),
              items: patients.where((patient) => patient.id != null).toList(),
              search: referenceSearch.patients,
              filterLocally: false,
              placeholder: l10n.all,
              itemValue: (patient) => patient.id?.toString() ?? '',
              itemLabel: (patient) => patient.fullName,
              onChanged: (value) => setState(() {
                _patientId = int.tryParse(value ?? '');
              }),
              onItemSelected: (patient) => setState(() {
                _patientId = patient?.id;
              }),
            ),
          ),
          SizedBox(
            width: 132,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.groupBy, style: theme.typography.caption),
                const SizedBox(height: 4),
                ComboBox<String>(
                  value: filters.groupBy,
                  isExpanded: true,
                  items: [
                    ComboBoxItem(value: 'day', child: Text(l10n.dayView)),
                    ComboBoxItem(value: 'week', child: Text(l10n.weekView)),
                    ComboBoxItem(value: 'month', child: Text(l10n.monthView)),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      ref
                          .read(reportFiltersProvider.notifier)
                          .setGroupBy(value);
                    }
                  },
                ),
              ],
            ),
          ),
          AppButton.primary(
            label: l10n.apply,
            icon: FluentIcons.filter,
            compact: true,
            onPressed: _apply,
          ),
          AppButton.secondary(
            label: l10n.clear,
            icon: FluentIcons.clear_filter,
            compact: true,
            onPressed: _clear,
          ),
        ],
      ),
    );
  }

  void _apply() {
    final notifier = ref.read(reportFiltersProvider.notifier);
    notifier.setDateRange(from: _fromDate, to: _toDate);
    notifier.setDoctorId(_doctorId);
    notifier.setPatientId(_patientId);
  }

  void _clear() {
    setState(() {
      _fromDate = null;
      _toDate = null;
      _doctorId = null;
      _patientId = null;
    });
    ref.read(reportFiltersProvider.notifier).clear();
  }
}

class _ReportExportOption {
  const _ReportExportOption({required this.value, required this.label});

  final String value;
  final String label;
}

List<_ReportExportOption> _enterpriseExportOptions(BuildContext context) {
  final l10n = AppLocalizations.of(context);
  return [
    _ReportExportOption(value: 'enterprise', label: l10n.enterpriseAnalytics),
    _ReportExportOption(value: 'doctor_analytics', label: l10n.doctors),
    _ReportExportOption(value: 'branch_analytics', label: l10n.branchMetrics),
    _ReportExportOption(value: 'revenue_analytics', label: l10n.revenueTrend),
    _ReportExportOption(value: 'inventory_analytics', label: l10n.inventory),
    _ReportExportOption(
      value: 'appointment_analytics',
      label: l10n.appointments,
    ),
  ];
}

class _EnterpriseReportingPanel extends ConsumerStatefulWidget {
  const _EnterpriseReportingPanel({
    required this.report,
    required this.exports,
    required this.schedules,
    required this.canExportReport,
    required this.filters,
    required this.onExport,
  });

  final AsyncValue<ReportDataModel> report;
  final AsyncValue<List<ReportExportModel>> exports;
  final AsyncValue<List<ScheduledReportModel>> schedules;
  final bool Function(String report) canExportReport;
  final ReportFiltersModel filters;
  final Future<void> Function(String report, String format) onExport;

  @override
  ConsumerState<_EnterpriseReportingPanel> createState() =>
      _EnterpriseReportingPanelState();
}

class _EnterpriseReportingPanelState
    extends ConsumerState<_EnterpriseReportingPanel> {
  final _scheduleName = TextEditingController(text: 'Weekly enterprise report');
  final _time = TextEditingController(text: '07:00');
  String _report = 'enterprise';
  String _format = 'pdf';
  String _frequency = 'weekly';

  @override
  void dispose() {
    _scheduleName.dispose();
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = FluentTheme.of(context);
    final action = ref.watch(reportsActionControllerProvider);
    final exportOptions = _enterpriseExportOptions(
      context,
    ).where((option) => widget.canExportReport(option.value)).toList();
    final selectedReport =
        exportOptions.any((option) => option.value == _report)
        ? _report
        : exportOptions.isEmpty
        ? null
        : exportOptions.first.value;

    return widget.report.when(
      loading: () => const Center(child: ProgressRing()),
      error: (error, _) => AppEmptyState(
        title: AppLocalizations.of(context).unableToLoadEnterpriseReport,
        message: error.toString(),
        icon: FluentIcons.error,
      ),
      data: (report) => FinanceSectionCard(
        title: AppLocalizations.of(context).enterpriseAnalytics,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: AppSpacing.md,
              runSpacing: AppSpacing.md,
              children: [
                for (final kpi in report.kpis())
                  FinanceKpiCard(
                    title: kpi.label,
                    value: _formatValue(kpi.value, kpi.format),
                    icon: _kpiIcon(kpi.label),
                    tone: _tone(kpi.tone),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth > 920;
                final charts = [
                  _ChartCard(
                    title: AppLocalizations.of(context).revenueTrend,
                    points: report.chart('revenue_trend'),
                    type: _ChartType.line,
                  ),
                  _ChartCard(
                    title: AppLocalizations.of(context).appointmentsByStatus,
                    points: report.chart('appointments_by_status'),
                  ),
                  _ChartCard(
                    title: AppLocalizations.of(context).revenueByBranch,
                    points: report.chart('revenue_by_branch'),
                  ),
                ];
                return Wrap(
                  spacing: AppSpacing.md,
                  runSpacing: AppSpacing.md,
                  children: [
                    for (final chart in charts)
                      SizedBox(
                        width: wide
                            ? (constraints.maxWidth - AppSpacing.md * 2) / 3
                            : constraints.maxWidth,
                        child: chart,
                      ),
                  ],
                );
              },
            ),
            const SizedBox(height: AppSpacing.md),
            if (selectedReport != null)
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  AppButton.secondary(
                    label: AppLocalizations.of(context).exportPdf,
                    icon: FluentIcons.print,
                    compact: true,
                    onPressed: action.isSaving
                        ? null
                        : () => widget.onExport(selectedReport, 'pdf'),
                  ),
                  AppButton.primary(
                    label: AppLocalizations.of(context).exportExcel,
                    icon: FluentIcons.report_document,
                    compact: true,
                    onPressed: action.isSaving
                        ? null
                        : () => widget.onExport(selectedReport, 'xlsx'),
                  ),
                  ComboBox<String>(
                    value: selectedReport,
                    onChanged: (value) =>
                        setState(() => _report = value ?? 'enterprise'),
                    items: [
                      for (final option in exportOptions)
                        ComboBoxItem(
                          value: option.value,
                          child: Text(option.label),
                        ),
                    ],
                  ),
                ],
              ),
            const SizedBox(height: AppSpacing.md),
            if (selectedReport != null)
              Expander(
                header: Text(AppLocalizations.of(context).scheduledReports),
                content: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: [
                        SizedBox(
                          width: 240,
                          child: TextBox(
                            controller: _scheduleName,
                            placeholder: AppLocalizations.of(
                              context,
                            ).scheduleName,
                          ),
                        ),
                        SizedBox(
                          width: 96,
                          child: TextBox(
                            controller: _time,
                            placeholder: '07:00',
                          ),
                        ),
                        ComboBox<String>(
                          value: _frequency,
                          onChanged: (value) =>
                              setState(() => _frequency = value ?? 'weekly'),
                          items: [
                            ComboBoxItem(
                              value: 'daily',
                              child: Text(AppLocalizations.of(context).dayView),
                            ),
                            ComboBoxItem(
                              value: 'weekly',
                              child: Text(
                                AppLocalizations.of(context).weekView,
                              ),
                            ),
                            ComboBoxItem(
                              value: 'monthly',
                              child: Text(
                                AppLocalizations.of(context).monthView,
                              ),
                            ),
                          ],
                        ),
                        ComboBox<String>(
                          value: _format,
                          onChanged: (value) =>
                              setState(() => _format = value ?? 'pdf'),
                          items: [
                            ComboBoxItem(
                              value: 'pdf',
                              child: Text(AppLocalizations.of(context).pdf),
                            ),
                            ComboBoxItem(
                              value: 'xlsx',
                              child: Text(AppLocalizations.of(context).excel),
                            ),
                            ComboBoxItem(
                              value: 'csv',
                              child: Text(AppLocalizations.of(context).csv),
                            ),
                          ],
                        ),
                        AppButton.secondary(
                          label: AppLocalizations.of(context).saveSchedule,
                          icon: FluentIcons.calendar,
                          compact: true,
                          onPressed: action.isSaving
                              ? null
                              : () => _saveSchedule(selectedReport),
                        ),
                        AppButton.outline(
                          label: AppLocalizations.of(context).processDue,
                          icon: FluentIcons.play,
                          compact: true,
                          onPressed: action.isSaving ? null : _processDue,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    widget.schedules.when(
                      loading: () => const ProgressRing(),
                      error: (error, _) => Text(error.toString()),
                      data: (items) => Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: [
                          for (final item in items.take(4))
                            AppStatusChip(
                              label:
                                  '${item.name} - ${item.frequency} - ${_date(item.nextRunAt)}',
                              tone: item.enabled
                                  ? AppStatusTone.success
                                  : AppStatusTone.warning,
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: AppSpacing.md),
            widget.exports.when(
              loading: () => const ProgressRing(),
              error: (error, _) => Text(error.toString()),
              data: (exports) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppLocalizations.of(context).recentExports,
                    style: theme.typography.bodyStrong,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  for (final export in exports.take(4))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${export.report}.${export.format} - ${export.filename ?? export.exportId}',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          AppStatusChip(
                            label: localizedCodeLabel(context, export.status),
                            tone: export.status == 'completed'
                                ? AppStatusTone.success
                                : export.status == 'failed'
                                ? AppStatusTone.danger
                                : AppStatusTone.warning,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          if (widget.canExportReport(export.report))
                            AppButton.secondary(
                              label: AppLocalizations.of(context).download,
                              icon: FluentIcons.download,
                              compact: true,
                              onPressed:
                                  export.status == 'completed' &&
                                      export.exportId.isNotEmpty &&
                                      !action.isSaving
                                  ? () => _downloadExport(export)
                                  : null,
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _saveSchedule(String report) async {
    final schedule = await ref
        .read(reportsActionControllerProvider.notifier)
        .saveSchedule(
          name: _scheduleName.text.trim(),
          report: report,
          format: _format,
          frequency: _frequency,
          timeOfDay: _time.text.trim(),
          timezone: 'UTC',
          filters: widget.filters,
        );
    if (!mounted) return;
    await AppToast.show(
      context,
      title: schedule == null
          ? AppLocalizations.of(context).scheduleFailed
          : AppLocalizations.of(context).scheduleSaved,
      message:
          schedule?.nextRunAt?.toString() ??
          ref.read(reportsActionControllerProvider).errorMessage,
      type: schedule == null ? AppToastType.error : AppToastType.success,
    );
  }

  Future<void> _processDue() async {
    final processed = await ref
        .read(reportsActionControllerProvider.notifier)
        .processDueSchedules();
    if (!mounted) return;
    await AppToast.show(
      context,
      title: processed == null
          ? AppLocalizations.of(context).processingFailed
          : AppLocalizations.of(context).schedulesProcessed,
      message: processed == null
          ? ref.read(reportsActionControllerProvider).errorMessage
          : AppLocalizations.of(context).schedulesProcessedCount(processed),
      type: processed == null ? AppToastType.error : AppToastType.success,
    );
  }

  Future<void> _downloadExport(ReportExportModel export) async {
    final l10n = AppLocalizations.of(context);
    final saved = await ref
        .read(reportsActionControllerProvider.notifier)
        .downloadExport(export.exportId);
    if (!mounted) return;
    await AppToast.show(
      context,
      title: saved ? l10n.downloadSaved : l10n.operationFailed,
      message: saved
          ? export.filename ?? '${export.report}.${export.format}'
          : ref.read(reportsActionControllerProvider).errorMessage,
      type: saved ? AppToastType.success : AppToastType.error,
    );
  }
}

class _AdvancedAnalyticsGrid extends StatelessWidget {
  const _AdvancedAnalyticsGrid({
    required this.doctor,
    required this.branch,
    required this.revenue,
  });

  final AsyncValue<ReportDataModel> doctor;
  final AsyncValue<ReportDataModel> branch;
  final AsyncValue<ReportDataModel> revenue;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth > 920
            ? (constraints.maxWidth - AppSpacing.md * 2) / 3
            : constraints.maxWidth;
        return Wrap(
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.md,
          children: [
            SizedBox(
              width: width,
              child: _AsyncChart(
                title: AppLocalizations.of(context).doctorRevenue,
                report: doctor,
                chartKey: 'revenue_by_doctor',
              ),
            ),
            SizedBox(
              width: width,
              child: _AsyncChart(
                title: AppLocalizations.of(context).revenueByBranch,
                report: branch,
                chartKey: 'revenue_by_branch',
              ),
            ),
            SizedBox(
              width: width,
              child: _AsyncChart(
                title: AppLocalizations.of(context).invoiceDetails,
                report: revenue,
                chartKey: 'invoice_status',
              ),
            ),
          ],
        );
      },
    );
  }
}

class _AsyncChart extends StatelessWidget {
  const _AsyncChart({
    required this.title,
    required this.report,
    required this.chartKey,
  });

  final String title;
  final AsyncValue<ReportDataModel> report;
  final String chartKey;

  @override
  Widget build(BuildContext context) {
    return report.when(
      loading: () => FinanceSectionCard(
        title: title,
        child: const Center(child: ProgressRing()),
      ),
      error: (error, _) =>
          FinanceSectionCard(title: title, child: Text('$error')),
      data: (data) => _ChartCard(title: title, points: data.chart(chartKey)),
    );
  }
}

enum _ChartType { bar, line }

class _ChartCard extends StatelessWidget {
  const _ChartCard({
    required this.title,
    required this.points,
    this.type = _ChartType.bar,
  });

  final String title;
  final List<ReportChartPointModel> points;
  final _ChartType type;

  @override
  Widget build(BuildContext context) {
    return FinanceSectionCard(
      title: title,
      child: SizedBox(
        height: 180,
        child: points.isEmpty
            ? Center(child: Text(AppLocalizations.of(context).noData))
            : CustomPaint(
                painter: _ReportChartPainter(
                  points: points,
                  color: FluentTheme.of(context).accentColor,
                  line: type == _ChartType.line,
                  textColor: FluentTheme.of(
                    context,
                  ).resources.textFillColorSecondary,
                ),
                child: const SizedBox.expand(),
              ),
      ),
    );
  }
}

class _ReportChartPainter extends CustomPainter {
  const _ReportChartPainter({
    required this.points,
    required this.color,
    required this.textColor,
    required this.line,
  });

  final List<ReportChartPointModel> points;
  final AccentColor color;
  final Color textColor;
  final bool line;

  @override
  void paint(Canvas canvas, Size size) {
    final values = points.map((point) => point.value.toDouble()).toList();
    final maxValue = values.fold<double>(
      0,
      (max, value) => value > max ? value : max,
    );
    final chartHeight = size.height - 32;
    final paint = Paint()
      ..color = color.defaultBrushFor(Brightness.light)
      ..strokeWidth = 2
      ..style = line ? PaintingStyle.stroke : PaintingStyle.fill;
    final labelPainter = TextPainter(textDirection: TextDirection.ltr);

    if (line) {
      final path = Path();
      for (var i = 0; i < values.length; i++) {
        final x = values.length == 1
            ? size.width / 2
            : i * size.width / (values.length - 1);
        final y =
            chartHeight -
            ((maxValue == 0 ? 0.0 : values[i] / maxValue) * (chartHeight - 10));
        if (i == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      canvas.drawPath(path, paint);
    } else {
      final barWidth = size.width / (values.length * 1.7);
      for (var i = 0; i < values.length; i++) {
        final x = i * size.width / values.length + barWidth * 0.35;
        final height = maxValue == 0
            ? 0.0
            : (values[i] / maxValue) * (chartHeight - 10);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x, chartHeight - height, barWidth, height),
            const Radius.circular(3),
          ),
          paint,
        );
      }
    }

    for (var i = 0; i < points.length && i < 5; i++) {
      labelPainter.text = TextSpan(
        text: points[i].label,
        style: TextStyle(color: textColor, fontSize: 10),
      );
      labelPainter.layout(maxWidth: size.width / 5);
      labelPainter.paint(canvas, Offset(i * size.width / 5, chartHeight + 8));
    }
  }

  @override
  bool shouldRepaint(covariant _ReportChartPainter oldDelegate) {
    return oldDelegate.points != points ||
        oldDelegate.color != color ||
        oldDelegate.line != line;
  }
}

class _DashboardSummary extends StatelessWidget {
  const _DashboardSummary({required this.report});

  final ReportDataModel report;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final summary = report.map('summary');

    return FinanceSectionCard(
      title: l10n.reportsOverview,
      child: Wrap(
        spacing: AppSpacing.md,
        runSpacing: AppSpacing.md,
        children: [
          FinanceKpiCard(
            title: l10n.patients,
            value: report.number('patients', source: summary).toString(),
            icon: FluentIcons.people,
          ),
          FinanceKpiCard(
            title: l10n.appointments,
            value: report.number('appointments', source: summary).toString(),
            icon: FluentIcons.calendar,
          ),
          FinanceKpiCard(
            title: l10n.visits,
            value: report.number('visits', source: summary).toString(),
            icon: FluentIcons.clipboard_list,
          ),
          FinanceKpiCard(
            title: l10n.revenue,
            value: money(report.number('revenue', source: summary)),
            icon: FluentIcons.payment_card,
            tone: AppStatusTone.success,
          ),
          FinanceKpiCard(
            title: l10n.expenses,
            value: money(report.number('expenses', source: summary)),
            icon: FluentIcons.money,
            tone: AppStatusTone.warning,
          ),
          FinanceKpiCard(
            title: l10n.lowStockItems,
            value: report.number('low_stock_items', source: summary).toString(),
            icon: FluentIcons.warning,
            tone: AppStatusTone.warning,
          ),
        ],
      ),
    );
  }
}

class _ReportSection extends StatelessWidget {
  const _ReportSection({
    required this.title,
    required this.report,
    required this.metrics,
    this.countTables = const [],
  });

  final String title;
  final AsyncValue<ReportDataModel> report;
  final List<_Metric> metrics;
  final List<_CountTableSpec> countTables;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return report.when(
      loading: () => FinanceSectionCard(
        title: title,
        child: const Center(child: ProgressRing()),
      ),
      error: (error, _) => FinanceSectionCard(
        title: title,
        child: AppEmptyState(
          title: l10n.operationFailed,
          message: error.toString(),
          icon: FluentIcons.error,
        ),
      ),
      data: (report) => FinanceSectionCard(
        title: title,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: AppSpacing.md,
              runSpacing: AppSpacing.md,
              children: [
                for (final metric in metrics)
                  FinanceKpiCard(
                    title: metric.label,
                    value: metric.money
                        ? money(report.number(metric.key))
                        : report.number(metric.key).toString(),
                    icon: metric.icon,
                    tone: metric.tone,
                  ),
              ],
            ),
            for (final table in countTables) ...[
              const SizedBox(height: AppSpacing.md),
              Text(
                table.title,
                style: FluentTheme.of(context).typography.bodyStrong,
              ),
              const SizedBox(height: AppSpacing.sm),
              AppTable<ReportCountModel>(
                rows: report.counts(table.key),
                columns: [
                  AppTableColumn(
                    label: l10n.status,
                    flex: 2,
                    cellBuilder: (_, row) => Text(row.label),
                  ),
                  AppTableColumn(
                    label: l10n.count,
                    cellBuilder: (_, row) => Text(row.count.toString()),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Metric {
  const _Metric(
    this.label,
    this.key,
    this.icon, {
    this.money = false,
    this.tone = AppStatusTone.info,
  });

  final String label;
  final String key;
  final IconData icon;
  final bool money;
  final AppStatusTone tone;
}

class _CountTableSpec {
  const _CountTableSpec(this.title, this.key);

  final String title;
  final String key;
}

String _formatValue(num value, String format) {
  if (format == 'money') return money(value);
  if (format == 'percent') return '${value.toStringAsFixed(1)}%';
  return value.toStringAsFixed(value % 1 == 0 ? 0 : 1);
}

IconData _kpiIcon(String label) {
  final normalized = label.toLowerCase();
  if (normalized.contains('revenue') || normalized.contains('paid')) {
    return FluentIcons.payment_card;
  }
  if (normalized.contains('appointment')) return FluentIcons.calendar;
  if (normalized.contains('doctor')) return FluentIcons.medical_care;
  if (normalized.contains('inventory') || normalized.contains('stock')) {
    return FluentIcons.package;
  }
  if (normalized.contains('profit')) return FluentIcons.bank;
  if (normalized.contains('overdue') || normalized.contains('low')) {
    return FluentIcons.warning;
  }
  return FluentIcons.report_document;
}

AppStatusTone _tone(String tone) {
  switch (tone) {
    case 'success':
      return AppStatusTone.success;
    case 'warning':
      return AppStatusTone.warning;
    case 'danger':
      return AppStatusTone.danger;
    default:
      return AppStatusTone.info;
  }
}

String _date(DateTime? value) {
  if (value == null) return 'Not scheduled';
  final month = value.month.toString().padLeft(2, '0');
  final day = value.day.toString().padLeft(2, '0');
  final hour = value.hour.toString().padLeft(2, '0');
  final minute = value.minute.toString().padLeft(2, '0');
  return '${value.year}-$month-$day $hour:$minute';
}
