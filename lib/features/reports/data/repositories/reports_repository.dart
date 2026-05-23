import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/network/connectivity_service.dart';
import '../datasources/reports_local_data_source.dart';
import '../datasources/reports_remote_data_source.dart';
import '../models/report_models.dart';

class ReportsRepository {
  const ReportsRepository({
    required ReportsRemoteDataSource remote,
    required ReportsLocalDataSource local,
    required ConnectivityService connectivity,
  }) : _remote = remote,
       _local = local,
       _connectivity = connectivity;

  final ReportsRemoteDataSource _remote;
  final ReportsLocalDataSource _local;
  final ConnectivityService _connectivity;
  static const _uuid = Uuid();

  Future<ReportDataModel> report(
    String name,
    ReportFiltersModel? filters,
    Future<ReportDataModel> Function() remoteCall,
  ) async {
    if (await _isOnline()) {
      try {
        final data = await remoteCall();
        await _local.saveReport(name, filters, data);
        return data;
      } catch (_) {
        return _local.report(name, filters);
      }
    }
    return _local.report(name, filters);
  }

  Future<List<ReportExportModel>> exports() async {
    if (await _isOnline()) {
      try {
        final rows = await _remote.exports();
        await _local.upsertExports(rows);
        return rows;
      } catch (_) {
        return _local.exports();
      }
    }
    return _local.exports();
  }

  Future<List<ScheduledReportModel>> schedules() async {
    if (await _isOnline()) {
      try {
        final rows = await _remote.schedules();
        await _local.upsertSchedules(rows);
        return rows;
      } catch (_) {
        return _local.schedules();
      }
    }
    return _local.schedules();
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
    if (await _isOnline()) {
      try {
        final schedule = await _remote.saveSchedule(
          name: name,
          report: report,
          format: format,
          frequency: frequency,
          timeOfDay: timeOfDay,
          timezone: timezone,
          filters: filters,
        );
        await _local.upsertSchedules([schedule]);
        return schedule;
      } catch (_) {
        return _pendingSchedule(
          name: name,
          report: report,
          format: format,
          frequency: frequency,
          timeOfDay: timeOfDay,
          timezone: timezone,
        );
      }
    }
    return _pendingSchedule(
      name: name,
      report: report,
      format: format,
      frequency: frequency,
      timeOfDay: timeOfDay,
      timezone: timezone,
    );
  }

  Future<ScheduledReportModel> _pendingSchedule({
    required String name,
    required String report,
    required String format,
    required String frequency,
    required String timeOfDay,
    required String timezone,
  }) {
    return _local.savePendingSchedule(
      ScheduledReportModel(
        uuid: _uuid.v4(),
        name: name,
        report: report,
        format: format,
        enabled: true,
        frequency: frequency,
        timeOfDay: timeOfDay,
        timezone: timezone,
      ),
    );
  }

  Future<bool> _isOnline() async {
    try {
      final current = await _connectivity.current();
      return current.isOnline &&
          !current.results.contains(ConnectivityResult.none);
    } catch (_) {
      return false;
    }
  }
}
