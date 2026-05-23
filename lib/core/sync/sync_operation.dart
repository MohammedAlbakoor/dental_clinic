import 'dart:convert';

enum SyncOperationState {
  pending('pending'),
  inFlight('in_flight'),
  conflict('conflict'),
  acknowledged('acknowledged'),
  failed('failed'),
  deadLetter('dead_letter');

  const SyncOperationState(this.value);

  final String value;

  static SyncOperationState fromValue(String? value) {
    return values.firstWhere(
      (state) => state.value == value,
      orElse: () => SyncOperationState.pending,
    );
  }
}

class SyncOperation {
  const SyncOperation({
    required this.uuid,
    required this.entityTable,
    required this.entityUuid,
    required this.operation,
    required this.payload,
    required this.state,
    required this.version,
    required this.attemptCount,
    required this.createdAt,
    required this.updatedAt,
    this.nextRetryAt,
    this.lastAttemptAt,
    this.lockedAt,
    this.acknowledgedAt,
    this.serverVersion,
    this.lastError,
    this.deviceId,
  });

  final String uuid;
  final String entityTable;
  final String entityUuid;
  final String operation;
  final Map<String, dynamic> payload;
  final SyncOperationState state;
  final int version;
  final int attemptCount;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? nextRetryAt;
  final DateTime? lastAttemptAt;
  final DateTime? lockedAt;
  final DateTime? acknowledgedAt;
  final int? serverVersion;
  final String? lastError;
  final String? deviceId;

  bool get canRetry =>
      state == SyncOperationState.pending || state == SyncOperationState.failed;

  Map<String, Object?> toPushJson() {
    return {
      'operation_uuid': uuid,
      'entity_table': entityTable,
      'entity_uuid': entityUuid,
      'operation': operation,
      'payload': payload,
      'version': version,
      'attempt': attemptCount + 1,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory SyncOperation.fromRow(Map<String, Object?> row) {
    return SyncOperation(
      uuid: row['uuid']?.toString() ?? '',
      entityTable: row['entity_table']?.toString() ?? '',
      entityUuid: row['entity_uuid']?.toString() ?? '',
      operation: row['operation']?.toString() ?? '',
      payload:
          jsonDecode(row['payload']?.toString() ?? '{}')
              as Map<String, dynamic>,
      state: SyncOperationState.fromValue(row['sync_status']?.toString()),
      version: int.tryParse(row['version']?.toString() ?? '') ?? 1,
      attemptCount: int.tryParse(row['attempt_count']?.toString() ?? '') ?? 0,
      nextRetryAt: DateTime.tryParse(row['next_retry_at']?.toString() ?? ''),
      lastAttemptAt: DateTime.tryParse(
        row['last_attempt_at']?.toString() ?? '',
      ),
      lockedAt: DateTime.tryParse(row['locked_at']?.toString() ?? ''),
      acknowledgedAt: DateTime.tryParse(
        row['acknowledged_at']?.toString() ?? '',
      ),
      serverVersion: int.tryParse(row['server_version']?.toString() ?? ''),
      lastError: row['last_error']?.toString(),
      deviceId: row['device_id']?.toString(),
      createdAt:
          DateTime.tryParse(row['created_at']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      updatedAt:
          DateTime.tryParse(row['updated_at']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }
}

class SyncPullChange {
  const SyncPullChange({
    required this.entityTable,
    required this.entityUuid,
    required this.operation,
    required this.payload,
    required this.version,
    required this.changedAt,
    this.deletedAt,
  });

  final String entityTable;
  final String entityUuid;
  final String operation;
  final Map<String, dynamic> payload;
  final int version;
  final DateTime changedAt;
  final DateTime? deletedAt;

  factory SyncPullChange.fromJson(Map<String, dynamic> json) {
    return SyncPullChange(
      entityTable: json['entity_table']?.toString() ?? '',
      entityUuid: json['entity_uuid']?.toString() ?? '',
      operation: json['operation']?.toString() ?? 'upsert',
      payload: json['payload'] is Map<String, dynamic>
          ? json['payload'] as Map<String, dynamic>
          : const <String, dynamic>{},
      version: int.tryParse(json['version']?.toString() ?? '') ?? 1,
      changedAt:
          DateTime.tryParse(json['changed_at']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      deletedAt: DateTime.tryParse(json['deleted_at']?.toString() ?? ''),
    );
  }
}

class SyncPushAcknowledgement {
  const SyncPushAcknowledgement({
    required this.operationUuid,
    required this.status,
    required this.entityTable,
    required this.entityUuid,
    this.serverVersion,
    this.error,
    this.retryable = false,
    this.payload,
  });

  final String operationUuid;
  final String status;
  final String entityTable;
  final String entityUuid;
  final int? serverVersion;
  final String? error;
  final bool retryable;
  final Map<String, dynamic>? payload;

  bool get acknowledged => status == 'acknowledged';
  bool get conflict => status == 'conflict';

  factory SyncPushAcknowledgement.fromJson(Map<String, dynamic> json) {
    return SyncPushAcknowledgement(
      operationUuid: json['operation_uuid']?.toString() ?? '',
      status: json['status']?.toString() ?? 'failed',
      entityTable: json['entity_table']?.toString() ?? '',
      entityUuid: json['entity_uuid']?.toString() ?? '',
      serverVersion: int.tryParse(json['server_version']?.toString() ?? ''),
      error: json['error']?.toString(),
      retryable: json['retryable'] == true,
      payload: json['payload'] is Map<String, dynamic>
          ? json['payload'] as Map<String, dynamic>
          : null,
    );
  }
}
