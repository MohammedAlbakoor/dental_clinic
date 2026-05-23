import 'dart:convert';

import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../../../core/database/database.dart';
import '../models/report_models.dart';

class ReportsLocalDataSource {
  ReportsLocalDataSource({AppDatabase? database, OfflineEntityCache? cache})
    : _database = database ?? AppDatabase.instance,
      _cache = cache ?? OfflineEntityCache(database: database);

  final AppDatabase _database;
  final OfflineEntityCache _cache;

  Future<void> saveReport(
    String report,
    ReportFiltersModel? filters,
    ReportDataModel data,
  ) async {
    final db = await _database.database;
    final key = _key(report, filters);
    await db.insert(DatabaseTables.reportCache, {
      'cache_key': key,
      'report': report,
      'filters': jsonEncode(filters?.toJson() ?? const {}),
      'payload': jsonEncode(data.values),
      'updated_at': DateTime.now().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<ReportDataModel> report(
    String report,
    ReportFiltersModel? filters,
  ) async {
    final db = await _database.database;
    final rows = await db.query(
      DatabaseTables.reportCache,
      where: 'cache_key = ?',
      whereArgs: [_key(report, filters)],
      limit: 1,
    );
    if (rows.isEmpty) return ReportDataModel.empty();
    return ReportDataModel.fromJson(
      jsonDecode(rows.first['payload']?.toString() ?? '{}')
          as Map<String, dynamic>,
    );
  }

  Future<void> upsertExports(List<ReportExportModel> exports) {
    return _cache.upsertSynced(
      DatabaseTables.reportExports,
      exports.map((item) => item.toJsonPayload()),
      rowForPayload: _exportRow,
    );
  }

  Future<List<ReportExportModel>> exports() async {
    final payloads = await _cache.payloads(
      DatabaseTables.reportExports,
      orderBy: 'updated_at DESC',
    );
    return payloads.map(ReportExportModel.fromJson).toList();
  }

  Future<void> upsertSchedules(List<ScheduledReportModel> schedules) {
    return _cache.upsertSynced(
      DatabaseTables.scheduledReports,
      schedules.map((item) => item.toJsonPayload()),
      rowForPayload: _scheduleRow,
    );
  }

  Future<List<ScheduledReportModel>> schedules() async {
    final payloads = await _cache.payloads(
      DatabaseTables.scheduledReports,
      orderBy: 'name ASC',
    );
    return payloads.map(ScheduledReportModel.fromJson).toList();
  }

  Future<ScheduledReportModel> savePendingSchedule(
    ScheduledReportModel schedule,
  ) async {
    final payload = schedule.toJsonPayload();
    await _cache.upsertQueued(
      DatabaseTables.scheduledReports,
      schedule.uuid,
      operation: 'create',
      payload: payload,
      row: _scheduleRow(payload),
    );
    return schedule;
  }

  String _key(String report, ReportFiltersModel? filters) =>
      '$report:${jsonEncode(filters?.toJson() ?? const {})}';

  Map<String, Object?> _exportRow(Map<String, dynamic> payload) => {
    'report': payload['report']?.toString() ?? '',
    'format': payload['format']?.toString() ?? '',
    'status': payload['status']?.toString() ?? '',
    'filename': payload['filename']?.toString(),
    'size_bytes': _int(payload['size_bytes']) ?? 0,
    'completed_at': payload['completed_at']?.toString(),
  };

  Map<String, Object?> _scheduleRow(Map<String, dynamic> payload) => {
    'name': payload['name']?.toString() ?? '',
    'report': payload['report']?.toString() ?? '',
    'format': payload['format']?.toString() ?? 'pdf',
    'enabled': payload['enabled'] == true ? 1 : 0,
    'frequency': payload['frequency']?.toString() ?? 'weekly',
    'time_of_day': payload['time_of_day']?.toString() ?? '07:00',
    'timezone': payload['timezone']?.toString() ?? 'UTC',
  };

  int? _int(Object? value) =>
      value is int ? value : int.tryParse(value?.toString() ?? '');
}

extension ReportExportLocalPayloads on ReportExportModel {
  Map<String, dynamic> toJsonPayload() => {
    'uuid': exportId,
    'export_id': exportId,
    'report': report,
    'format': format,
    'status': status,
    'filters': filters,
    'filename': filename,
    'size_bytes': sizeBytes,
    'completed_at': completedAt?.toIso8601String(),
  };
}

extension ScheduledReportLocalPayloads on ScheduledReportModel {
  Map<String, dynamic> toJsonPayload() => {
    'uuid': uuid,
    'name': name,
    'report': report,
    'format': format,
    'enabled': enabled,
    'frequency': frequency,
    'time_of_day': timeOfDay,
    'timezone': timezone,
    'next_run_at': nextRunAt?.toIso8601String(),
    'last_run_at': lastRunAt?.toIso8601String(),
    'last_export_uuid': lastExportUuid,
  };
}
