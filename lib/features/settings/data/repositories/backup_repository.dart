import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/network/connectivity_service.dart';
import '../datasources/backup_local_data_source.dart';
import '../datasources/backup_remote_data_source.dart';
import '../models/backup_models.dart';

class BackupRepository {
  const BackupRepository({
    required BackupRemoteDataSource remote,
    required BackupLocalDataSource local,
    required ConnectivityService connectivity,
  }) : _remote = remote,
       _local = local,
       _connectivity = connectivity;

  final BackupRemoteDataSource _remote;
  final BackupLocalDataSource _local;
  final ConnectivityService _connectivity;
  static const _uuid = Uuid();

  Future<List<BackupRunModel>> history() async {
    if (await _isOnline()) {
      try {
        final rows = await _remote.history();
        await _local.upsertHistory(rows);
        return rows;
      } catch (_) {
        return _local.history();
      }
    }
    return _local.history();
  }

  Future<List<BackupScheduleModel>> schedules() async {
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

  Future<BackupScheduleModel> saveSchedule({
    String? uuid,
    required String name,
    required bool enabled,
    required String frequency,
    required String timeOfDay,
    required String timezone,
    required int retentionDays,
    required bool includeAttachments,
    required bool cloudEnabled,
    String? cloudDisk,
  }) async {
    if (await _isOnline()) {
      try {
        final saved = await _remote.saveSchedule(
          uuid: uuid,
          name: name,
          enabled: enabled,
          frequency: frequency,
          timeOfDay: timeOfDay,
          timezone: timezone,
          retentionDays: retentionDays,
          includeAttachments: includeAttachments,
          cloudEnabled: cloudEnabled,
          cloudDisk: cloudDisk,
        );
        await _local.upsertSchedules([saved]);
        return saved;
      } catch (_) {
        return _pendingSchedule(
          uuid: uuid,
          name: name,
          enabled: enabled,
          frequency: frequency,
          timeOfDay: timeOfDay,
          timezone: timezone,
          retentionDays: retentionDays,
          includeAttachments: includeAttachments,
          cloudEnabled: cloudEnabled,
          cloudDisk: cloudDisk,
        );
      }
    }
    return _pendingSchedule(
      uuid: uuid,
      name: name,
      enabled: enabled,
      frequency: frequency,
      timeOfDay: timeOfDay,
      timezone: timezone,
      retentionDays: retentionDays,
      includeAttachments: includeAttachments,
      cloudEnabled: cloudEnabled,
      cloudDisk: cloudDisk,
    );
  }

  Future<BackupScheduleModel> _pendingSchedule({
    String? uuid,
    required String name,
    required bool enabled,
    required String frequency,
    required String timeOfDay,
    required String timezone,
    required int retentionDays,
    required bool includeAttachments,
    required bool cloudEnabled,
    String? cloudDisk,
  }) {
    return _local.savePendingSchedule(
      BackupScheduleModel(
        uuid: uuid ?? _uuid.v4(),
        name: name,
        enabled: enabled,
        frequency: frequency,
        timeOfDay: timeOfDay,
        timezone: timezone,
        targetDisk: 'local',
        retentionDays: retentionDays,
        includeAttachments: includeAttachments,
        cloudEnabled: cloudEnabled,
        cloudDisk: cloudDisk,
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
