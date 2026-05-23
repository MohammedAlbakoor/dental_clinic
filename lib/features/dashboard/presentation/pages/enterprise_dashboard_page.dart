import 'dart:async';

import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/network/connectivity_service.dart';
import '../../../../core/permissions/permission_keys.dart';
import '../../../../core/routing/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/app_empty_state.dart';
import '../../../../shared/widgets/app_status_chip.dart';
import '../../../../shared/utils/localized_code_labels.dart';
import '../../../accounting/presentation/providers/accounting_providers.dart';
import '../../../accounting/presentation/widgets/finance_widgets.dart';
import '../../../appointments/data/models/appointment_filters.dart';
import '../../../appointments/data/models/appointment_model.dart';
import '../../../appointments/presentation/providers/appointments_providers.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../inventory/data/models/inventory_models.dart';
import '../../../inventory/presentation/providers/inventory_providers.dart';
import '../../../notifications/data/models/notification_models.dart';
import '../../../notifications/presentation/providers/notifications_providers.dart';
import '../../../reports/data/models/report_models.dart';
import '../../../reports/presentation/providers/reports_providers.dart';

final dashboardAppointmentsProvider = FutureProvider<List<AppointmentModel>>((
  ref,
) async {
  final auth = ref.watch(authControllerProvider);
  if (!auth.hasPermission(PermissionKeys.appointmentsView)) {
    return const [];
  }
  final now = DateTime.now();
  return ref
      .watch(appointmentsRepositoryProvider)
      .list(
        AppointmentFilters(
          viewMode: CalendarViewMode.day,
          anchorDate: DateTime(now.year, now.month, now.day),
        ),
      );
});

class EnterpriseDashboardPage extends ConsumerStatefulWidget {
  const EnterpriseDashboardPage({super.key});

  @override
  ConsumerState<EnterpriseDashboardPage> createState() =>
      _EnterpriseDashboardPageState();
}

class _EnterpriseDashboardPageState
    extends ConsumerState<EnterpriseDashboardPage> {
  Timer? _timer;
  DateTime _lastUpdated = DateTime.now();

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => _refresh());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _refresh() {
    ref.invalidate(enterpriseReportProvider);
    ref.invalidate(appointmentReportProvider);
    ref.invalidate(revenueAnalyticsProvider);
    ref.invalidate(doctorAnalyticsProvider);
    ref.invalidate(branchAnalyticsProvider);
    ref.invalidate(dashboardAppointmentsProvider);
    ref.invalidate(inventoryDashboardProvider);
    ref.invalidate(lowStockItemsProvider);
    ref.invalidate(expiringItemsProvider);
    ref.invalidate(financialSummaryProvider);
    ref.invalidate(recentNotificationsProvider);
    ref.invalidate(notificationStatsProvider);
    if (mounted) {
      setState(() => _lastUpdated = DateTime.now());
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final auth = ref.watch(authControllerProvider);
    final online = ref
        .watch(connectivityStatusProvider)
        .maybeWhen(data: (state) => state.isOnline, orElse: () => true);

    if (!auth.hasPermission(PermissionKeys.reportsView) &&
        !auth.hasPermission(PermissionKeys.financeView) &&
        !auth.hasPermission(PermissionKeys.appointmentsView)) {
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
            Expanded(child: Text(l10n.dashboard)),
            AppStatusChip(
              label: online ? l10n.online : l10n.offline,
              icon: online ? FluentIcons.sync : FluentIcons.warning,
              tone: online ? AppStatusTone.success : AppStatusTone.warning,
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(
              l10n.lastUpdated(_clock(_lastUpdated)),
              style: FluentTheme.of(context).typography.caption,
            ),
            const SizedBox(width: AppSpacing.sm),
            AppButton.secondary(
              label: l10n.refresh,
              icon: FluentIcons.refresh,
              compact: true,
              onPressed: _refresh,
            ),
          ],
        ),
      ),
      content: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          _EnterpriseKpis(report: ref.watch(enterpriseReportProvider)),
          const SizedBox(height: AppSpacing.md),
          _ResponsiveGrid(
            children: [
              _GridChild(
                minWidth: 520,
                flex: 2,
                child: _RevenueOverview(
                  report: ref.watch(revenueAnalyticsProvider),
                  financial: ref.watch(financialSummaryProvider),
                ),
              ),
              _GridChild(
                minWidth: 360,
                child: _AppointmentOverview(
                  report: ref.watch(appointmentReportProvider),
                  appointments: ref.watch(dashboardAppointmentsProvider),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          _ResponsiveGrid(
            children: [
              _GridChild(
                minWidth: 380,
                child: _InventoryAlerts(
                  dashboard: ref.watch(inventoryDashboardProvider),
                  lowStock: ref.watch(lowStockItemsProvider),
                  expiring: ref.watch(expiringItemsProvider),
                ),
              ),
              _GridChild(
                minWidth: 380,
                child: _DoctorPerformance(
                  report: ref.watch(doctorAnalyticsProvider),
                ),
              ),
              _GridChild(
                minWidth: 380,
                child: _BranchMetrics(
                  report: ref.watch(branchAnalyticsProvider),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          _ResponsiveGrid(
            children: [
              _GridChild(
                minWidth: 520,
                flex: 2,
                child: _ActivityTimeline(
                  notifications: ref.watch(recentNotificationsProvider),
                ),
              ),
              _GridChild(minWidth: 360, child: _QuickActions(auth: auth)),
            ],
          ),
        ],
      ),
    );
  }
}

class _EnterpriseKpis extends StatelessWidget {
  const _EnterpriseKpis({required this.report});

  final AsyncValue<ReportDataModel> report;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return report.when(
      loading: () => const _LoadingPanel(height: 152),
      error: (error, _) =>
          _ErrorPanel(title: l10n.enterpriseKpis, error: error),
      data: (data) {
        final summary = data.map('summary');
        final cards = [
          _KpiTile(
            title: l10n.revenue,
            value: money(data.number('revenue', source: summary)),
            icon: FluentIcons.payment_card,
            tone: AppStatusTone.success,
          ),
          _KpiTile(
            title: l10n.netProfit,
            value: money(data.number('net_profit', source: summary)),
            icon: FluentIcons.bank,
            tone: data.number('net_profit', source: summary) >= 0
                ? AppStatusTone.success
                : AppStatusTone.danger,
          ),
          _KpiTile(
            title: l10n.collection,
            value:
                '${data.number('collection_rate', source: summary).toStringAsFixed(1)}%',
            icon: FluentIcons.completed,
          ),
          _KpiTile(
            title: l10n.appointments,
            value: data.number('appointments', source: summary).toString(),
            icon: FluentIcons.calendar,
          ),
          _KpiTile(
            title: l10n.patients,
            value: data.number('patients', source: summary).toString(),
            icon: FluentIcons.people,
          ),
          _KpiTile(
            title: l10n.stockAlerts,
            value: data.number('low_stock_items', source: summary).toString(),
            icon: FluentIcons.warning,
            tone: AppStatusTone.warning,
          ),
        ];
        return LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 1180
                ? 6
                : constraints.maxWidth >= 760
                ? 3
                : 2;
            final width =
                (constraints.maxWidth - AppSpacing.md * (columns - 1)) /
                columns;
            return Wrap(
              spacing: AppSpacing.md,
              runSpacing: AppSpacing.md,
              children: [
                for (final card in cards)
                  SizedBox(width: width, height: 134, child: card),
              ],
            );
          },
        );
      },
    );
  }
}

class _RevenueOverview extends StatelessWidget {
  const _RevenueOverview({required this.report, required this.financial});

  final AsyncValue<ReportDataModel> report;
  final AsyncValue<Object> financial;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return report.when(
      loading: () => const _LoadingPanel(height: 360),
      error: (error, _) =>
          _ErrorPanel(title: l10n.financialOverview, error: error),
      data: (data) => _Panel(
        title: l10n.financialOverview,
        icon: FluentIcons.payment_card,
        trailing: financial.maybeWhen(
          data: (summary) {
            final dynamic value = summary;
            return AppStatusChip(
              label: '${l10n.today} ${money(value.todayIncome as num)}',
              tone: AppStatusTone.success,
            );
          },
          orElse: () => null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                _CompactMetric(
                  label: l10n.revenue,
                  value: money(data.number('revenue')),
                  tone: AppStatusTone.success,
                ),
                _CompactMetric(
                  label: l10n.outstanding,
                  value: money(data.number('outstanding_balance')),
                  tone: AppStatusTone.warning,
                ),
                _CompactMetric(
                  label: l10n.averageInvoice,
                  value: money(data.number('average_invoice')),
                ),
                _CompactMetric(
                  label: l10n.collection,
                  value:
                      '${data.number('collection_rate').toStringAsFixed(1)}%',
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            SizedBox(
              height: 190,
              child: _DashboardChart(
                points: data.chart('revenue_trend'),
                line: true,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            _LegendRow(
              points: data.chart('invoice_status'),
              tone: AppStatusTone.info,
            ),
          ],
        ),
      ),
    );
  }
}

class _AppointmentOverview extends StatelessWidget {
  const _AppointmentOverview({
    required this.report,
    required this.appointments,
  });

  final AsyncValue<ReportDataModel> report;
  final AsyncValue<List<AppointmentModel>> appointments;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _Panel(
      title: l10n.appointmentOverview,
      icon: FluentIcons.calendar,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          report.when(
            loading: () => const Center(
              child: SizedBox(width: 28, height: 28, child: ProgressRing()),
            ),
            error: (error, _) => Text(error.toString()),
            data: (data) => Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                _CompactMetric(
                  label: l10n.today,
                  value: data.number('appointment_count').toString(),
                ),
                _CompactMetric(
                  label: l10n.completion,
                  value:
                      '${data.number('completion_rate').toStringAsFixed(1)}%',
                  tone: AppStatusTone.success,
                ),
                _CompactMetric(
                  label: l10n.cancelled,
                  value:
                      '${data.number('cancellation_rate').toStringAsFixed(1)}%',
                  tone: AppStatusTone.warning,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          appointments.when(
            loading: () => const SizedBox(
              height: 140,
              child: Center(
                child: SizedBox(width: 28, height: 28, child: ProgressRing()),
              ),
            ),
            error: (error, _) => Text(error.toString()),
            data: (items) {
              final upcoming = [...items]
                ..sort((a, b) => a.startAt.compareTo(b.startAt));
              if (upcoming.isEmpty) {
                return Text(l10n.noAppointmentsScheduledToday);
              }
              return Column(
                children: [
                  for (final item in upcoming.take(5))
                    _AppointmentRow(appointment: item),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _InventoryAlerts extends StatelessWidget {
  const _InventoryAlerts({
    required this.dashboard,
    required this.lowStock,
    required this.expiring,
  });

  final AsyncValue<InventoryDashboardModel> dashboard;
  final AsyncValue<List<InventoryItemModel>> lowStock;
  final AsyncValue<List<InventoryItemModel>> expiring;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _Panel(
      title: l10n.inventoryAlerts,
      icon: FluentIcons.package,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          dashboard.when(
            loading: () => const ProgressRing(),
            error: (error, _) => Text(error.toString()),
            data: (data) => Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                _CompactMetric(label: l10n.items, value: '${data.totalItems}'),
                _CompactMetric(
                  label: l10n.lowStock,
                  value: '${data.lowStockCount}',
                  tone: AppStatusTone.warning,
                ),
                _CompactMetric(
                  label: l10n.expiringSoon,
                  value: '${data.expiringSoonCount}',
                  tone: AppStatusTone.warning,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          lowStock.when(
            loading: () => const ProgressRing(),
            error: (error, _) => Text(error.toString()),
            data: (items) => _InventoryList(
              title: l10n.lowStock,
              items: items,
              empty: l10n.noLowStockItems,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          expiring.when(
            loading: () => const SizedBox.shrink(),
            error: (error, _) => Text(error.toString()),
            data: (items) => _InventoryList(
              title: l10n.expiringSoon,
              items: items,
              empty: l10n.noExpiringItems,
            ),
          ),
        ],
      ),
    );
  }
}

class _DoctorPerformance extends StatelessWidget {
  const _DoctorPerformance({required this.report});

  final AsyncValue<ReportDataModel> report;

  @override
  Widget build(BuildContext context) {
    return report.when(
      loading: () => const _LoadingPanel(height: 360),
      error: (error, _) => _ErrorPanel(
        title: AppLocalizations.of(context).doctorPerformance,
        error: error,
      ),
      data: (data) => _Panel(
        title: AppLocalizations.of(context).doctorPerformance,
        icon: FluentIcons.medical_care,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 150,
              child: _DashboardChart(points: data.chart('revenue_by_doctor')),
            ),
            const SizedBox(height: AppSpacing.md),
            for (final row in _rows(data, 'doctor_rows').take(4))
              _DoctorRow(row: row),
          ],
        ),
      ),
    );
  }
}

class _BranchMetrics extends StatelessWidget {
  const _BranchMetrics({required this.report});

  final AsyncValue<ReportDataModel> report;

  @override
  Widget build(BuildContext context) {
    return report.when(
      loading: () => const _LoadingPanel(height: 360),
      error: (error, _) => _ErrorPanel(
        title: AppLocalizations.of(context).branchMetrics,
        error: error,
      ),
      data: (data) => _Panel(
        title: AppLocalizations.of(context).branchMetrics,
        icon: FluentIcons.report_document,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _CompactMetric(
              label: AppLocalizations.of(context).activeBranches,
              value: data.number('branch_count').toString(),
            ),
            const SizedBox(height: AppSpacing.md),
            SizedBox(
              height: 150,
              child: _DashboardChart(points: data.chart('revenue_by_branch')),
            ),
            const SizedBox(height: AppSpacing.sm),
            _LegendRow(points: data.chart('appointments_by_branch')),
          ],
        ),
      ),
    );
  }
}

class _ActivityTimeline extends StatelessWidget {
  const _ActivityTimeline({required this.notifications});

  final AsyncValue<List<AppNotificationModel>> notifications;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      title: AppLocalizations.of(context).activityTimeline,
      icon: FluentIcons.timeline,
      child: notifications.when(
        loading: () => const SizedBox(height: 220, child: ProgressRing()),
        error: (error, _) => Text(error.toString()),
        data: (items) {
          if (items.isEmpty) {
            return Text(AppLocalizations.of(context).noRecentActivity);
          }
          return Column(
            children: [
              for (final item in items.take(8)) _TimelineRow(item: item),
            ],
          );
        },
      ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions({required this.auth});

  final AuthState auth;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _Panel(
      title: l10n.operations,
      icon: FluentIcons.completed,
      child: Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        children: [
          if (auth.hasPermission(PermissionKeys.appointmentsView))
            AppButton.secondary(
              label: l10n.appointments,
              icon: FluentIcons.calendar,
              onPressed: () => context.go(RoutePaths.appointments),
            ),
          if (auth.hasPermission(PermissionKeys.financeView))
            AppButton.secondary(
              label: l10n.accounting,
              icon: FluentIcons.payment_card,
              onPressed: () => context.go(RoutePaths.accounting),
            ),
          if (auth.hasPermission(PermissionKeys.inventoryView))
            AppButton.secondary(
              label: l10n.inventory,
              icon: FluentIcons.package,
              onPressed: () => context.go(RoutePaths.inventory),
            ),
          if (auth.hasPermission(PermissionKeys.reportsView))
            AppButton.primary(
              label: l10n.reports,
              icon: FluentIcons.report_document,
              onPressed: () => context.go(RoutePaths.reports),
            ),
        ],
      ),
    );
  }
}

class _ResponsiveGrid extends StatelessWidget {
  const _ResponsiveGrid({required this.children});

  final List<_GridChild> children;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 980;
        final totalFlex = children.fold<int>(
          0,
          (sum, child) => sum + child.flex,
        );
        return Wrap(
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.md,
          children: [
            for (final child in children)
              SizedBox(
                width: wide
                    ? (constraints.maxWidth -
                              AppSpacing.md * (children.length - 1)) *
                          child.flex /
                          totalFlex
                    : constraints.maxWidth,
                child: child.child,
              ),
          ],
        );
      },
    );
  }
}

class _GridChild {
  const _GridChild({
    required this.child,
    required this.minWidth,
    this.flex = 1,
  });

  final Widget child;
  final double minWidth;
  final int flex;
}

class _Panel extends StatelessWidget {
  const _Panel({
    required this.title,
    required this.child,
    required this.icon,
    this.trailing,
  });

  final String title;
  final Widget child;
  final IconData icon;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = FluentTheme.of(context);
    final dark = theme.brightness == Brightness.dark;
    return AppCard(
      borderRadius: 8,
      backgroundColor: dark ? AppColors.darkSurface : theme.cardColor,
      borderColor: dark
          ? theme.accentColor
                .defaultBrushFor(Brightness.dark)
                .withValues(alpha: 0.22)
          : theme.resources.cardStrokeColorDefault,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: theme.accentColor),
              const SizedBox(width: AppSpacing.xs),
              Expanded(child: Text(title, style: theme.typography.subtitle)),
              ?trailing,
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          child,
        ],
      ),
    );
  }
}

class _KpiTile extends StatelessWidget {
  const _KpiTile({
    required this.title,
    required this.value,
    required this.icon,
    this.tone = AppStatusTone.info,
  });

  final String title;
  final String value;
  final IconData icon;
  final AppStatusTone tone;

  @override
  Widget build(BuildContext context) {
    final theme = FluentTheme.of(context);
    final dark = theme.brightness == Brightness.dark;
    return AppCard(
      borderRadius: 8,
      backgroundColor: dark ? AppColors.darkSurface : theme.cardColor,
      borderColor: _toneColor(tone).withValues(alpha: dark ? 0.38 : 0.22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: _toneColor(tone).withValues(alpha: dark ? 0.18 : 0.10),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 17, color: _toneColor(tone)),
              ),
              const Spacer(),
              AppStatusChip(label: title, tone: tone),
            ],
          ),
          const Spacer(),
          Text(value, style: theme.typography.title),
        ],
      ),
    );
  }
}

class _CompactMetric extends StatelessWidget {
  const _CompactMetric({
    required this.label,
    required this.value,
    this.tone = AppStatusTone.info,
  });

  final String label;
  final String value;
  final AppStatusTone tone;

  @override
  Widget build(BuildContext context) {
    final theme = FluentTheme.of(context);
    return Container(
      constraints: const BoxConstraints(minWidth: 112),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: _toneColor(tone).withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _toneColor(tone).withValues(alpha: 0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: theme.typography.caption),
          const SizedBox(height: 2),
          Text(value, style: theme.typography.bodyStrong),
        ],
      ),
    );
  }
}

class _DashboardChart extends StatelessWidget {
  const _DashboardChart({required this.points, this.line = false});

  final List<ReportChartPointModel> points;
  final bool line;

  @override
  Widget build(BuildContext context) {
    if (points.isEmpty) {
      return Center(
        child: Text(AppLocalizations.of(context).noDataSelectedPeriod),
      );
    }
    final theme = FluentTheme.of(context);
    return CustomPaint(
      painter: _DashboardChartPainter(
        points: points,
        line: line,
        color: theme.accentColor.defaultBrushFor(theme.brightness),
        textColor: theme.resources.textFillColorSecondary,
        gridColor: theme.resources.cardStrokeColorDefault,
      ),
      child: const SizedBox.expand(),
    );
  }
}

class _DashboardChartPainter extends CustomPainter {
  const _DashboardChartPainter({
    required this.points,
    required this.line,
    required this.color,
    required this.textColor,
    required this.gridColor,
  });

  final List<ReportChartPointModel> points;
  final bool line;
  final Color color;
  final Color textColor;
  final Color gridColor;

  @override
  void paint(Canvas canvas, Size size) {
    final values = points.map((point) => point.value.toDouble()).toList();
    final maxValue = values.fold<double>(
      0,
      (max, value) => value > max ? value : max,
    );
    final chartHeight = size.height - 34;
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2.6
      ..style = line ? PaintingStyle.stroke : PaintingStyle.fill;
    final gridPaint = Paint()
      ..color = gridColor.withValues(alpha: 0.55)
      ..strokeWidth = 1;

    for (var i = 0; i < 4; i++) {
      final y = chartHeight * i / 3;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    if (line) {
      final path = Path();
      for (var i = 0; i < values.length; i++) {
        final x = values.length == 1
            ? size.width / 2
            : i * size.width / (values.length - 1);
        final y =
            chartHeight -
            ((maxValue == 0 ? 0.0 : values[i] / maxValue) * (chartHeight - 8));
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
            : (values[i] / maxValue) * (chartHeight - 8);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x, chartHeight - height, barWidth, height),
            const Radius.circular(4),
          ),
          paint,
        );
      }
    }

    final labelPainter = TextPainter(textDirection: TextDirection.ltr);
    final visible = points.length < 5 ? points.length : 5;
    for (var i = 0; i < visible; i++) {
      labelPainter.text = TextSpan(
        text: points[i].label,
        style: TextStyle(color: textColor, fontSize: 10),
      );
      labelPainter.layout(maxWidth: size.width / visible);
      labelPainter.paint(
        canvas,
        Offset(i * size.width / visible, chartHeight + 10),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DashboardChartPainter oldDelegate) {
    return oldDelegate.points != points ||
        oldDelegate.line != line ||
        oldDelegate.color != color;
  }
}

class _LegendRow extends StatelessWidget {
  const _LegendRow({required this.points, this.tone = AppStatusTone.info});

  final List<ReportChartPointModel> points;
  final AppStatusTone tone;

  @override
  Widget build(BuildContext context) {
    if (points.isEmpty) return const SizedBox.shrink();
    return Wrap(
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xs,
      children: [
        for (final point in points.take(6))
          AppStatusChip(label: '${point.label}: ${point.value}', tone: tone),
      ],
    );
  }
}

class _AppointmentRow extends StatelessWidget {
  const _AppointmentRow({required this.appointment});

  final AppointmentModel appointment;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        children: [
          SizedBox(
            width: 48,
            child: Text(
              _clock(appointment.startAt),
              style: FluentTheme.of(context).typography.bodyStrong,
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  appointment.patientName ?? appointment.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  appointment.appointmentType,
                  style: FluentTheme.of(context).typography.caption,
                ),
              ],
            ),
          ),
          AppStatusChip(
            label: localizedCodeLabel(context, appointment.status),
            tone: _statusTone(appointment.status),
          ),
        ],
      ),
    );
  }
}

class _InventoryList extends StatelessWidget {
  const _InventoryList({
    required this.title,
    required this.items,
    required this.empty,
  });

  final String title;
  final List<InventoryItemModel> items;
  final String empty;

  @override
  Widget build(BuildContext context) {
    final theme = FluentTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: theme.typography.bodyStrong),
        const SizedBox(height: AppSpacing.xs),
        if (items.isEmpty)
          Text(empty, style: theme.typography.caption)
        else
          for (final item in items.take(3))
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      item.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  AppStatusChip(
                    label:
                        '${item.quantityOnHand.toStringAsFixed(1)} / ${item.minimumQuantity.toStringAsFixed(1)}',
                    tone: AppStatusTone.warning,
                  ),
                ],
              ),
            ),
      ],
    );
  }
}

class _DoctorRow extends StatelessWidget {
  const _DoctorRow({required this.row});

  final Map<String, Object?> row;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final revenue = num.tryParse(row['revenue']?.toString() ?? '') ?? 0;
    final visits = num.tryParse(row['visits']?.toString() ?? '') ?? 0;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        children: [
          Expanded(
            child: Text(
              row['name']?.toString() ?? l10n.doctor,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          AppStatusChip(label: l10n.visitsCount(visits.toInt())),
          const SizedBox(width: AppSpacing.xs),
          AppStatusChip(label: money(revenue), tone: AppStatusTone.success),
        ],
      ),
    );
  }
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({required this.item});

  final AppNotificationModel item;

  @override
  Widget build(BuildContext context) {
    final theme = FluentTheme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 9,
            height: 9,
            margin: const EdgeInsets.only(top: 6, right: AppSpacing.sm),
            decoration: BoxDecoration(
              color: _priorityColor(item.priority),
              shape: BoxShape.circle,
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                if (item.body != null)
                  Text(
                    item.body!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.typography.caption,
                  ),
              ],
            ),
          ),
          Text(
            item.createdAt == null ? '' : _clock(item.createdAt!),
            style: theme.typography.caption,
          ),
        ],
      ),
    );
  }
}

class _LoadingPanel extends StatelessWidget {
  const _LoadingPanel({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      borderRadius: 8,
      child: SizedBox(
        height: height,
        child: const Center(child: ProgressRing()),
      ),
    );
  }
}

class _ErrorPanel extends StatelessWidget {
  const _ErrorPanel({required this.title, required this.error});

  final String title;
  final Object error;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      title: title,
      icon: FluentIcons.error,
      child: Text(error.toString()),
    );
  }
}

List<Map<String, Object?>> _rows(ReportDataModel data, String key) {
  final value = data.values[key];
  if (value is! List) return const [];
  return [
    for (final item in value)
      if (item is Map) item.cast<String, Object?>(),
  ];
}

String _clock(DateTime value) {
  final local = value.toLocal();
  return '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
}

AppStatusTone _statusTone(String value) {
  return switch (value) {
    'completed' || 'paid' || 'confirmed' => AppStatusTone.success,
    'cancelled' || 'no_show' || 'overdue' => AppStatusTone.danger,
    'pending' || 'scheduled' || 'partially_paid' => AppStatusTone.warning,
    _ => AppStatusTone.info,
  };
}

Color _toneColor(AppStatusTone tone) {
  return switch (tone) {
    AppStatusTone.success => AppColors.success,
    AppStatusTone.warning => AppColors.warning,
    AppStatusTone.danger => AppColors.danger,
    AppStatusTone.neutral => const Color(0xFF7A869A),
    AppStatusTone.info => AppColors.medicalAccent,
  };
}

Color _priorityColor(String priority) {
  return switch (priority) {
    'high' || 'urgent' => AppColors.danger,
    'normal' => AppColors.medicalAccent,
    _ => AppColors.warning,
  };
}
