import '../../../../core/database/database.dart';
import '../models/backup_models.dart';

class BackupLocalDataSource {
  BackupLocalDataSource({OfflineEntityCache? cache})
    : _cache = cache ?? OfflineEntityCache();

  final OfflineEntityCache _cache;

  Future<void> upsertHistory(List<BackupRunModel> runs) {
    return _cache.upsertSynced(
      DatabaseTables.backupRuns,
      runs.map((run) => run.toJsonPayload()),
      rowForPayload: _runRow,
    );
  }

  Future<List<BackupRunModel>> history() async {
    final payloads = await _cache.payloads(
      DatabaseTables.backupRuns,
      orderBy: 'created_at DESC',
    );
    return payloads.map(BackupRunModel.fromJson).toList();
  }

  Future<void> upsertSchedules(List<BackupScheduleModel> schedules) {
    return _cache.upsertSynced(
      DatabaseTables.backupSchedules,
      schedules.map((schedule) => schedule.toJsonPayload()),
      rowForPayload: _scheduleRow,
    );
  }

  Future<List<BackupScheduleModel>> schedules() async {
    final payloads = await _cache.payloads(
      DatabaseTables.backupSchedules,
      orderBy: 'name ASC',
    );
    return payloads.map(BackupScheduleModel.fromJson).toList();
  }

  Future<BackupScheduleModel> savePendingSchedule(
    BackupScheduleModel schedule,
  ) async {
    final payload = schedule.toJsonPayload();
    await _cache.upsertQueued(
      DatabaseTables.backupSchedules,
      schedule.uuid,
      operation: 'create',
      payload: payload,
      row: _scheduleRow(payload),
    );
    return schedule;
  }

  Map<String, Object?> _runRow(Map<String, dynamic> payload) => {
    'type': payload['type']?.toString() ?? '',
    'status': payload['status']?.toString() ?? '',
    'storage_disk': payload['storage_disk']?.toString() ?? 'local',
    'filename': payload['filename']?.toString(),
    'size_bytes': _int(payload['size_bytes']) ?? 0,
    'completed_at': payload['completed_at']?.toString(),
  };

  Map<String, Object?> _scheduleRow(Map<String, dynamic> payload) => {
    'name': payload['name']?.toString() ?? '',
    'enabled': payload['enabled'] == true ? 1 : 0,
    'frequency': payload['frequency']?.toString() ?? 'daily',
    'time_of_day': payload['time_of_day']?.toString() ?? '02:00',
    'timezone': payload['timezone']?.toString() ?? 'UTC',
    'target_disk': payload['target_disk']?.toString() ?? 'local',
  };

  int? _int(Object? value) =>
      value is int ? value : int.tryParse(value?.toString() ?? '');
}

extension BackupRunLocalPayloads on BackupRunModel {
  Map<String, dynamic> toJsonPayload() => {
    'uuid': uuid,
    'type': type,
    'status': status,
    'source_backup_uuid': sourceBackupUuid,
    'storage_disk': storageDisk,
    'storage_path': storagePath,
    'filename': filename,
    'checksum': checksum,
    'size_bytes': sizeBytes,
    'include_attachments': includeAttachments,
    'cloud_enabled': cloudEnabled,
    'cloud_disk': cloudDisk,
    'cloud_path': cloudPath,
    'validation_status': validationStatus,
    'validation_report': validationReport,
    'error_message': errorMessage,
    'restore_mode': restoreMode,
    'requested_by_name': requestedByName,
    'started_at': startedAt?.toIso8601String(),
    'completed_at': completedAt?.toIso8601String(),
    'created_at': createdAt?.toIso8601String(),
  };
}

extension BackupScheduleLocalPayloads on BackupScheduleModel {
  Map<String, dynamic> toJsonPayload() => {
    'uuid': uuid,
    'name': name,
    'enabled': enabled,
    'frequency': frequency,
    'time_of_day': timeOfDay,
    'timezone': timezone,
    'target_disk': targetDisk,
    'cloud_enabled': cloudEnabled,
    'cloud_disk': cloudDisk,
    'include_attachments': includeAttachments,
    'retention_days': retentionDays,
    'next_run_at': nextRunAt?.toIso8601String(),
    'last_run_at': lastRunAt?.toIso8601String(),
    'last_backup_uuid': lastBackupUuid,
  };
}
