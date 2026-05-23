class BackupRunModel {
  const BackupRunModel({
    required this.uuid,
    required this.type,
    required this.status,
    required this.storageDisk,
    this.sourceBackupUuid,
    this.storagePath,
    this.filename,
    this.checksum,
    this.sizeBytes = 0,
    this.includeAttachments = false,
    this.cloudEnabled = false,
    this.cloudDisk,
    this.cloudPath,
    this.validationStatus,
    this.validationReport = const {},
    this.errorMessage,
    this.restoreMode,
    this.requestedByName,
    this.startedAt,
    this.completedAt,
    this.createdAt,
  });

  final String uuid;
  final String type;
  final String status;
  final String? sourceBackupUuid;
  final String storageDisk;
  final String? storagePath;
  final String? filename;
  final String? checksum;
  final int sizeBytes;
  final bool includeAttachments;
  final bool cloudEnabled;
  final String? cloudDisk;
  final String? cloudPath;
  final String? validationStatus;
  final Map<String, dynamic> validationReport;
  final String? errorMessage;
  final String? restoreMode;
  final String? requestedByName;
  final DateTime? startedAt;
  final DateTime? completedAt;
  final DateTime? createdAt;

  factory BackupRunModel.fromJson(Map<String, dynamic> json) {
    return BackupRunModel(
      uuid: json['uuid']?.toString() ?? '',
      type: json['type']?.toString() ?? '',
      status: json['status']?.toString() ?? '',
      sourceBackupUuid: json['source_backup_uuid']?.toString(),
      storageDisk: json['storage_disk']?.toString() ?? 'local',
      storagePath: json['storage_path']?.toString(),
      filename: json['filename']?.toString(),
      checksum: json['checksum']?.toString(),
      sizeBytes: int.tryParse(json['size_bytes']?.toString() ?? '') ?? 0,
      includeAttachments: json['include_attachments'] == true,
      cloudEnabled: json['cloud_enabled'] == true,
      cloudDisk: json['cloud_disk']?.toString(),
      cloudPath: json['cloud_path']?.toString(),
      validationStatus: json['validation_status']?.toString(),
      validationReport: _asMap(json['validation_report']),
      errorMessage: json['error_message']?.toString(),
      restoreMode: json['restore_mode']?.toString(),
      requestedByName: json['requested_by_name']?.toString(),
      startedAt: _date(json['started_at']),
      completedAt: _date(json['completed_at']),
      createdAt: _date(json['created_at']),
    );
  }

  String get sizeLabel {
    if (sizeBytes <= 0) return '-';
    if (sizeBytes < 1024 * 1024) {
      return '${(sizeBytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(sizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}

class BackupScheduleModel {
  const BackupScheduleModel({
    required this.uuid,
    required this.name,
    required this.enabled,
    required this.frequency,
    required this.timeOfDay,
    required this.timezone,
    required this.targetDisk,
    this.cloudEnabled = false,
    this.cloudDisk,
    this.includeAttachments = false,
    this.retentionDays = 30,
    this.nextRunAt,
    this.lastRunAt,
    this.lastBackupUuid,
  });

  final String uuid;
  final String name;
  final bool enabled;
  final String frequency;
  final String timeOfDay;
  final String timezone;
  final String targetDisk;
  final bool cloudEnabled;
  final String? cloudDisk;
  final bool includeAttachments;
  final int retentionDays;
  final DateTime? nextRunAt;
  final DateTime? lastRunAt;
  final String? lastBackupUuid;

  factory BackupScheduleModel.fromJson(Map<String, dynamic> json) {
    return BackupScheduleModel(
      uuid: json['uuid']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      enabled: json['enabled'] == true,
      frequency: json['frequency']?.toString() ?? 'daily',
      timeOfDay: json['time_of_day']?.toString() ?? '02:00',
      timezone: json['timezone']?.toString() ?? 'UTC',
      targetDisk: json['target_disk']?.toString() ?? 'local',
      cloudEnabled: json['cloud_enabled'] == true,
      cloudDisk: json['cloud_disk']?.toString(),
      includeAttachments: json['include_attachments'] == true,
      retentionDays:
          int.tryParse(json['retention_days']?.toString() ?? '') ?? 30,
      nextRunAt: _date(json['next_run_at']),
      lastRunAt: _date(json['last_run_at']),
      lastBackupUuid: json['last_backup_uuid']?.toString(),
    );
  }
}

Map<String, dynamic> _asMap(Object? value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) return Map<String, dynamic>.from(value);
  return const {};
}

DateTime? _date(Object? value) => DateTime.tryParse(value?.toString() ?? '');

List<T> decodeBackupList<T>(
  Object? json,
  T Function(Map<String, dynamic>) decoder,
) {
  if (json is! List) return const [];
  return json
      .whereType<Map>()
      .map((item) => decoder(Map<String, dynamic>.from(item)))
      .toList();
}
