import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/network/connectivity_service.dart';
import '../../../../core/network/online_scope_guard.dart';
import '../../../../core/permissions/permission_keys.dart';
import '../../../../shared/services/file_download_service.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../branches/presentation/providers/branch_context_provider.dart';
import '../../data/datasources/reports_local_data_source.dart';
import '../../data/datasources/reports_remote_data_source.dart';
import '../../data/models/report_models.dart';
import '../../data/repositories/reports_repository.dart';

final reportsRemoteDataSourceProvider = Provider<ReportsRemoteDataSource>((
  ref,
) {
  return ReportsRemoteDataSource(ref.watch(apiClientProvider));
});

final reportsLocalDataSourceProvider = Provider<ReportsLocalDataSource>((ref) {
  return ReportsLocalDataSource();
});

final reportsRepositoryProvider = Provider<ReportsRepository>((ref) {
  return ReportsRepository(
    remote: ref.watch(reportsRemoteDataSourceProvider),
    local: ref.watch(reportsLocalDataSourceProvider),
    connectivity: ref.watch(connectivityServiceProvider),
  );
});

class ReportFiltersNotifier extends Notifier<ReportFiltersModel> {
  @override
  ReportFiltersModel build() => const ReportFiltersModel();

  void setDateRange({DateTime? from, DateTime? to}) {
    state = state.copyWith(
      from: from,
      to: to,
      clearFrom: from == null,
      clearTo: to == null,
    );
  }

  void setBranchId(int? branchId) {
    state = state.copyWith(branchId: branchId, clearBranch: branchId == null);
  }

  void setDoctorId(int? doctorId) {
    state = state.copyWith(doctorId: doctorId, clearDoctor: doctorId == null);
  }

  void setPatientId(int? patientId) {
    state = state.copyWith(
      patientId: patientId,
      clearPatient: patientId == null,
    );
  }

  void setGroupBy(String groupBy) {
    state = state.copyWith(groupBy: groupBy);
  }

  void clear() {
    state = const ReportFiltersModel();
  }
}

final reportFiltersProvider =
    NotifierProvider<ReportFiltersNotifier, ReportFiltersModel>(
      ReportFiltersNotifier.new,
    );

final reportsDashboardProvider = FutureProvider<ReportDataModel>((ref) async {
  if (!ref
      .watch(authControllerProvider)
      .hasPermission(PermissionKeys.reportsView)) {
    return ReportDataModel.empty();
  }
  final filters = await _branchScopedFilters(ref);
  if (filters.hasDateError) return ReportDataModel.empty();
  return ref
      .watch(reportsRepositoryProvider)
      .report(
        'dashboard',
        filters,
        () => ref
            .watch(reportsRemoteDataSourceProvider)
            .dashboard(filters: filters),
      );
});

final enterpriseReportProvider = FutureProvider<ReportDataModel>((ref) async {
  if (!ref
      .watch(authControllerProvider)
      .hasPermission(PermissionKeys.reportsView)) {
    return ReportDataModel.empty();
  }
  final filters = await _branchScopedFilters(ref);
  if (filters.hasDateError) return ReportDataModel.empty();
  return ref
      .watch(reportsRepositoryProvider)
      .report(
        'enterprise',
        filters,
        () => ref
            .watch(reportsRemoteDataSourceProvider)
            .enterprise(filters: filters),
      );
});

final medicalReportProvider = FutureProvider<ReportDataModel>((ref) async {
  if (!ref
      .watch(authControllerProvider)
      .hasPermission(PermissionKeys.reportsMedicalView)) {
    return ReportDataModel.empty();
  }
  final filters = await _branchScopedFilters(ref);
  if (filters.hasDateError) return ReportDataModel.empty();
  return ref
      .watch(reportsRepositoryProvider)
      .report(
        'medical',
        filters,
        () => ref
            .watch(reportsRemoteDataSourceProvider)
            .medical(filters: filters),
      );
});

final appointmentReportProvider = FutureProvider<ReportDataModel>((ref) async {
  if (!ref
      .watch(authControllerProvider)
      .hasPermission(PermissionKeys.reportsView)) {
    return ReportDataModel.empty();
  }
  final filters = await _branchScopedFilters(ref);
  if (filters.hasDateError) return ReportDataModel.empty();
  return ref
      .watch(reportsRepositoryProvider)
      .report(
        'appointments',
        filters,
        () => ref
            .watch(reportsRemoteDataSourceProvider)
            .appointments(filters: filters),
      );
});

final financialReportProvider = FutureProvider<ReportDataModel>((ref) async {
  if (!ref
      .watch(authControllerProvider)
      .hasPermission(PermissionKeys.reportsFinancialView)) {
    return ReportDataModel.empty();
  }
  final filters = await _branchScopedFilters(ref);
  if (filters.hasDateError) return ReportDataModel.empty();
  return ref
      .watch(reportsRepositoryProvider)
      .report(
        'financial',
        filters,
        () => ref
            .watch(reportsRemoteDataSourceProvider)
            .financial(filters: filters),
      );
});

final inventoryReportProvider = FutureProvider<ReportDataModel>((ref) async {
  if (!ref
      .watch(authControllerProvider)
      .hasPermission(PermissionKeys.reportsInventoryView)) {
    return ReportDataModel.empty();
  }
  final filters = await _branchScopedFilters(ref);
  if (filters.hasDateError) return ReportDataModel.empty();
  return ref
      .watch(reportsRepositoryProvider)
      .report(
        'inventory',
        filters,
        () => ref
            .watch(reportsRemoteDataSourceProvider)
            .inventory(filters: filters),
      );
});

final hrReportProvider = FutureProvider<ReportDataModel>((ref) async {
  if (!ref
      .watch(authControllerProvider)
      .hasPermission(PermissionKeys.reportsHrView)) {
    return ReportDataModel.empty();
  }
  final filters = await _branchScopedFilters(ref);
  if (filters.hasDateError) return ReportDataModel.empty();
  return ref
      .watch(reportsRepositoryProvider)
      .report(
        'hr',
        filters,
        () => ref.watch(reportsRemoteDataSourceProvider).hr(filters: filters),
      );
});

final assetReportProvider = FutureProvider<ReportDataModel>((ref) async {
  if (!ref
      .watch(authControllerProvider)
      .hasPermission(PermissionKeys.reportsAssetsView)) {
    return ReportDataModel.empty();
  }
  final filters = await _branchScopedFilters(ref);
  if (filters.hasDateError) return ReportDataModel.empty();
  return ref
      .watch(reportsRepositoryProvider)
      .report(
        'assets',
        filters,
        () =>
            ref.watch(reportsRemoteDataSourceProvider).assets(filters: filters),
      );
});

final doctorAnalyticsProvider = FutureProvider<ReportDataModel>((ref) async {
  if (!ref
      .watch(authControllerProvider)
      .hasPermission(PermissionKeys.reportsHrView)) {
    return ReportDataModel.empty();
  }
  final filters = await _branchScopedFilters(ref);
  if (filters.hasDateError) return ReportDataModel.empty();
  return ref
      .watch(reportsRepositoryProvider)
      .report(
        'doctor-analytics',
        filters,
        () => ref
            .watch(reportsRemoteDataSourceProvider)
            .doctorAnalytics(filters: filters),
      );
});

final branchAnalyticsProvider = FutureProvider<ReportDataModel>((ref) async {
  if (!ref
      .watch(authControllerProvider)
      .hasPermission(PermissionKeys.reportsView)) {
    return ReportDataModel.empty();
  }
  final filters = await _branchScopedFilters(ref);
  if (filters.hasDateError) return ReportDataModel.empty();
  return ref
      .watch(reportsRepositoryProvider)
      .report(
        'branch-analytics',
        filters,
        () => ref
            .watch(reportsRemoteDataSourceProvider)
            .branchAnalytics(filters: filters),
      );
});

final revenueAnalyticsProvider = FutureProvider<ReportDataModel>((ref) async {
  if (!ref
      .watch(authControllerProvider)
      .hasPermission(PermissionKeys.reportsFinancialView)) {
    return ReportDataModel.empty();
  }
  final filters = await _branchScopedFilters(ref);
  if (filters.hasDateError) return ReportDataModel.empty();
  return ref
      .watch(reportsRepositoryProvider)
      .report(
        'revenue-analytics',
        filters,
        () => ref
            .watch(reportsRemoteDataSourceProvider)
            .revenueAnalytics(filters: filters),
      );
});

final enterpriseKpisProvider = Provider<AsyncValue<List<ReportKpiModel>>>((
  ref,
) {
  return ref
      .watch(enterpriseReportProvider)
      .whenData((report) => report.kpis());
});

Future<ReportFiltersModel> _branchScopedFilters(Ref ref) async {
  final branchId = await ref.watch(selectedBranchIdProvider.future);
  return ref
      .watch(reportFiltersProvider)
      .copyWith(branchId: branchId, clearBranch: branchId == null);
}

final reportExportsProvider = FutureProvider<List<ReportExportModel>>((
  ref,
) async {
  if (!ref
      .watch(authControllerProvider)
      .hasPermission(PermissionKeys.reportsExport)) {
    return const [];
  }
  return ref.watch(reportsRepositoryProvider).exports();
});

final scheduledReportsProvider = FutureProvider<List<ScheduledReportModel>>((
  ref,
) async {
  if (!ref
      .watch(authControllerProvider)
      .hasPermission(PermissionKeys.reportsExport)) {
    return const [];
  }
  return ref.watch(reportsRepositoryProvider).schedules();
});

class ReportsActionState {
  const ReportsActionState({this.isSaving = false, this.errorMessage});

  final bool isSaving;
  final String? errorMessage;
}

class ReportsActionController extends Notifier<ReportsActionState> {
  @override
  ReportsActionState build() => const ReportsActionState();

  Future<ReportExportModel?> export(
    String report,
    String format, {
    ReportFiltersModel? filters,
  }) async {
    state = const ReportsActionState(isSaving: true);
    try {
      await requireOnline(ref, module: 'Report exports');
      final queued = await ref
          .read(reportsRemoteDataSourceProvider)
          .export(report: report, format: format, filters: filters);
      ref.invalidate(reportExportsProvider);
      state = const ReportsActionState();
      return queued;
    } catch (error) {
      state = ReportsActionState(errorMessage: error.toString());
      return null;
    }
  }

  Future<ScheduledReportModel?> saveSchedule({
    required String name,
    required String report,
    required String format,
    required String frequency,
    required String timeOfDay,
    required String timezone,
    ReportFiltersModel? filters,
  }) async {
    state = const ReportsActionState(isSaving: true);
    try {
      final schedule = await ref
          .read(reportsRepositoryProvider)
          .saveSchedule(
            name: name,
            report: report,
            format: format,
            frequency: frequency,
            timeOfDay: timeOfDay,
            timezone: timezone,
            filters: filters,
          );
      ref.invalidate(scheduledReportsProvider);
      state = const ReportsActionState();
      return schedule;
    } catch (error) {
      state = ReportsActionState(errorMessage: error.toString());
      return null;
    }
  }

  Future<int?> processDueSchedules() async {
    state = const ReportsActionState(isSaving: true);
    try {
      await requireOnline(ref, module: 'Scheduled reports');
      final processed = await ref
          .read(reportsRemoteDataSourceProvider)
          .processDueSchedules();
      ref.invalidate(reportExportsProvider);
      ref.invalidate(scheduledReportsProvider);
      state = const ReportsActionState();
      return processed;
    } catch (error) {
      state = ReportsActionState(errorMessage: error.toString());
      return null;
    }
  }

  Future<bool> downloadExport(String uuid) async {
    state = const ReportsActionState(isSaving: true);
    try {
      await requireOnline(ref, module: 'Report export downloads');
      final file = await ref
          .read(reportsRemoteDataSourceProvider)
          .downloadExport(uuid);
      state = const ReportsActionState();
      ref.invalidate(reportExportsProvider);
      return await FileDownloadService.save(file);
    } catch (error) {
      state = ReportsActionState(errorMessage: error.toString());
      return false;
    }
  }
}

final reportsActionControllerProvider =
    NotifierProvider<ReportsActionController, ReportsActionState>(
      ReportsActionController.new,
    );
