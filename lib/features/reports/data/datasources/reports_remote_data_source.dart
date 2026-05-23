import '../../../../core/api/api_client.dart';
import '../../../../core/api/endpoints.dart';
import '../../../../shared/models/export_file_model.dart';
import '../models/report_models.dart';

class ReportsRemoteDataSource {
  const ReportsRemoteDataSource(this._apiClient);

  final ApiClient _apiClient;

  Future<ReportDataModel> dashboard({ReportFiltersModel? filters}) {
    return _get(ApiEndpoints.reportsDashboard, filters: filters);
  }

  Future<ReportDataModel> enterprise({ReportFiltersModel? filters}) {
    return _get(ApiEndpoints.reportsEnterprise, filters: filters);
  }

  Future<ReportDataModel> medical({ReportFiltersModel? filters}) {
    return _get(ApiEndpoints.reportsMedical, filters: filters);
  }

  Future<ReportDataModel> appointments({ReportFiltersModel? filters}) {
    return _get(ApiEndpoints.reportsAppointments, filters: filters);
  }

  Future<ReportDataModel> financial({ReportFiltersModel? filters}) {
    return _get(ApiEndpoints.reportsFinancial, filters: filters);
  }

  Future<ReportDataModel> inventory({ReportFiltersModel? filters}) {
    return _get(ApiEndpoints.reportsInventory, filters: filters);
  }

  Future<ReportDataModel> hr({ReportFiltersModel? filters}) {
    return _get(ApiEndpoints.reportsHr, filters: filters);
  }

  Future<ReportDataModel> assets({ReportFiltersModel? filters}) {
    return _get(ApiEndpoints.reportsAssets, filters: filters);
  }

  Future<ReportDataModel> doctorAnalytics({ReportFiltersModel? filters}) {
    return _get(ApiEndpoints.reportsDoctorAnalytics, filters: filters);
  }

  Future<ReportDataModel> branchAnalytics({ReportFiltersModel? filters}) {
    return _get(ApiEndpoints.reportsBranchAnalytics, filters: filters);
  }

  Future<ReportDataModel> revenueAnalytics({ReportFiltersModel? filters}) {
    return _get(ApiEndpoints.reportsRevenueAnalytics, filters: filters);
  }

  Future<ReportDataModel> accountingAnalytics({ReportFiltersModel? filters}) {
    return _get(ApiEndpoints.reportsAccountingAnalytics, filters: filters);
  }

  Future<ReportDataModel> inventoryAnalytics({ReportFiltersModel? filters}) {
    return _get(ApiEndpoints.reportsInventoryAnalytics, filters: filters);
  }

  Future<ReportDataModel> appointmentAnalytics({ReportFiltersModel? filters}) {
    return _get(ApiEndpoints.reportsAppointmentAnalytics, filters: filters);
  }

  Future<ReportExportModel> export({
    required String report,
    required String format,
    ReportFiltersModel? filters,
  }) async {
    final response = await _apiClient.post<ReportExportModel>(
      ApiEndpoints.reportsExport,
      data: {
        'report': report,
        'format': format,
        if (filters != null) 'filters': filters.toJson(),
      },
      decoder: (json) => ReportExportModel.fromJson(_asMap(json)),
    );
    return response.data!;
  }

  Future<List<ReportExportModel>> exports() async {
    final response = await _apiClient.get<List<ReportExportModel>>(
      ApiEndpoints.reportsExports,
      decoder: (json) => decodeReportList(json, ReportExportModel.fromJson),
    );
    return response.data ?? const [];
  }

  Future<ExportFileModel> downloadExport(String uuid) {
    return _apiClient.download(ApiEndpoints.reportExportDownload(uuid));
  }

  Future<List<ScheduledReportModel>> schedules() async {
    final response = await _apiClient.get<List<ScheduledReportModel>>(
      ApiEndpoints.reportsSchedules,
      decoder: (json) => decodeReportList(json, ScheduledReportModel.fromJson),
    );
    return response.data ?? const [];
  }

  Future<ScheduledReportModel> saveSchedule({
    required String name,
    required String report,
    required String format,
    required String frequency,
    required String timeOfDay,
    required String timezone,
    ReportFiltersModel? filters,
  }) async {
    final response = await _apiClient.post<ScheduledReportModel>(
      ApiEndpoints.reportsSchedules,
      data: {
        'name': name,
        'report': report,
        'format': format,
        'frequency': frequency,
        'time_of_day': timeOfDay,
        'timezone': timezone,
        'enabled': true,
        if (filters != null) 'filters': filters.toJson(),
      },
      decoder: (json) => ScheduledReportModel.fromJson(_asMap(json)),
    );
    return response.data!;
  }

  Future<int> processDueSchedules() async {
    final response = await _apiClient.post<Map<String, dynamic>>(
      ApiEndpoints.reportsSchedulesProcessDue,
      decoder: _asMap,
    );
    return int.tryParse(response.data?['processed']?.toString() ?? '') ?? 0;
  }

  Future<ReportDataModel> _get(
    String endpoint, {
    ReportFiltersModel? filters,
  }) async {
    final response = await _apiClient.get<ReportDataModel>(
      endpoint,
      queryParameters: filters?.toQueryParameters(),
      decoder: (json) => ReportDataModel.fromJson(_asMap(json)),
    );
    return response.data ?? ReportDataModel.empty();
  }

  static Map<String, dynamic> _asMap(Object? json) {
    if (json is Map<String, dynamic>) return json;
    if (json is Map) return Map<String, dynamic>.from(json);
    return const {};
  }
}
