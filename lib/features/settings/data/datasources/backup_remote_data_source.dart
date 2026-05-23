import '../../../../core/api/api_client.dart';
import '../../../../core/api/endpoints.dart';
import '../models/backup_models.dart';

class BackupRemoteDataSource {
  const BackupRemoteDataSource(this._apiClient);

  final ApiClient _apiClient;

  Future<List<BackupRunModel>> history({String? type, int limit = 25}) async {
    final response = await _apiClient.get<List<BackupRunModel>>(
      ApiEndpoints.backups,
      queryParameters: {
        'limit': limit,
        if (type != null && type.isNotEmpty) 'type': type,
      },
      decoder: (json) => decodeBackupList(json, BackupRunModel.fromJson),
    );
    return response.data ?? const [];
  }

  Future<BackupRunModel> createManualBackup({
    String storageDisk = 'local',
    bool includeAttachments = false,
    bool cloudEnabled = false,
    String? cloudDisk,
  }) async {
    final response = await _apiClient.post<BackupRunModel>(
      ApiEndpoints.backups,
      data: {
        'storage_disk': storageDisk,
        'include_attachments': includeAttachments,
        'cloud_enabled': cloudEnabled,
        'cloud_disk': cloudDisk,
      },
      decoder: (json) => BackupRunModel.fromJson(_asMap(json)),
    );
    return response.data!;
  }

  Future<Map<String, dynamic>> validate(String uuid) async {
    final response = await _apiClient.post<Map<String, dynamic>>(
      ApiEndpoints.backupValidate(uuid),
      decoder: _asMap,
    );
    return response.data ?? const {};
  }

  Future<BackupRunModel> restore(
    String uuid, {
    String mode = 'merge',
    required String confirmationUuid,
  }) async {
    final response = await _apiClient.post<BackupRunModel>(
      ApiEndpoints.backupRestore(uuid),
      data: {
        'mode': mode,
        'backup_uuid': uuid,
        'confirm_backup_uuid': confirmationUuid,
      },
      decoder: (json) => BackupRunModel.fromJson(_asMap(json)),
    );
    return response.data!;
  }

  Future<List<BackupScheduleModel>> schedules() async {
    final response = await _apiClient.get<List<BackupScheduleModel>>(
      ApiEndpoints.backupSchedules,
      decoder: (json) => decodeBackupList(json, BackupScheduleModel.fromJson),
    );
    return response.data ?? const [];
  }

  Future<BackupScheduleModel> saveSchedule({
    String? uuid,
    required String name,
    required bool enabled,
    required String frequency,
    required String timeOfDay,
    required String timezone,
    String targetDisk = 'local',
    bool includeAttachments = false,
    int retentionDays = 30,
    bool cloudEnabled = false,
    String? cloudDisk,
  }) async {
    final response = await _apiClient.post<BackupScheduleModel>(
      ApiEndpoints.backupSchedules,
      data: {
        'uuid': uuid,
        'name': name,
        'enabled': enabled,
        'frequency': frequency,
        'time_of_day': timeOfDay,
        'timezone': timezone,
        'target_disk': targetDisk,
        'include_attachments': includeAttachments,
        'retention_days': retentionDays,
        'cloud_enabled': cloudEnabled,
        'cloud_disk': cloudDisk,
      },
      decoder: (json) => BackupScheduleModel.fromJson(_asMap(json)),
    );
    return response.data!;
  }

  Future<int> processDueSchedules() async {
    final response = await _apiClient.post<Map<String, dynamic>>(
      ApiEndpoints.backupSchedulesProcessDue,
      decoder: _asMap,
    );
    return int.tryParse(response.data?['processed']?.toString() ?? '') ?? 0;
  }

  Map<String, dynamic> _asMap(Object? json) {
    if (json is Map<String, dynamic>) return json;
    if (json is Map) return Map<String, dynamic>.from(json);
    return const {};
  }
}
