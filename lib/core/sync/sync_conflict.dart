import 'dart:convert';

enum SyncConflictStatus {
  open('open'),
  resolved('resolved'),
  ignored('ignored');

  const SyncConflictStatus(this.value);

  final String value;

  static SyncConflictStatus fromValue(String? value) {
    return values.firstWhere(
      (status) => status.value == value,
      orElse: () => SyncConflictStatus.open,
    );
  }
}

enum SyncConflictResolutionStrategy {
  localWins('local_wins'),
  serverWins('server_wins'),
  manualMerge('manual_merge');

  const SyncConflictResolutionStrategy(this.value);

  final String value;

  static SyncConflictResolutionStrategy fromValue(String? value) {
    return values.firstWhere(
      (strategy) => strategy.value == value,
      orElse: () => SyncConflictResolutionStrategy.manualMerge,
    );
  }
}

class SyncConflict {
  const SyncConflict({
    required this.uuid,
    required this.operationUuid,
    required this.entityTable,
    required this.entityUuid,
    required this.operation,
    required this.localPayload,
    required this.serverPayload,
    required this.localVersion,
    required this.serverVersion,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.basePayload,
    this.resolvedPayload,
    this.resolutionStrategy,
    this.resolutionNote,
    this.retryOperationUuid,
    this.resolvedAt,
  });

  final String uuid;
  final String operationUuid;
  final String entityTable;
  final String entityUuid;
  final String operation;
  final Map<String, dynamic> localPayload;
  final Map<String, dynamic> serverPayload;
  final Map<String, dynamic>? basePayload;
  final Map<String, dynamic>? resolvedPayload;
  final int localVersion;
  final int serverVersion;
  final SyncConflictStatus status;
  final SyncConflictResolutionStrategy? resolutionStrategy;
  final String? resolutionNote;
  final String? retryOperationUuid;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? resolvedAt;

  List<SyncConflictFieldDiff> get fieldDiffs {
    return SyncConflictFieldDiff.compare(
      localPayload: localPayload,
      serverPayload: serverPayload,
      basePayload: basePayload,
    );
  }

  factory SyncConflict.fromRow(Map<String, Object?> row) {
    return SyncConflict(
      uuid: row['uuid']?.toString() ?? '',
      operationUuid: row['operation_uuid']?.toString() ?? '',
      entityTable: row['entity_table']?.toString() ?? '',
      entityUuid: row['entity_uuid']?.toString() ?? '',
      operation: row['operation']?.toString() ?? '',
      localPayload: _decodeMap(row['local_payload']),
      serverPayload: _decodeMap(row['server_payload']),
      basePayload: row['base_payload'] == null
          ? null
          : _decodeMap(row['base_payload']),
      resolvedPayload: row['resolved_payload'] == null
          ? null
          : _decodeMap(row['resolved_payload']),
      localVersion: int.tryParse(row['local_version']?.toString() ?? '') ?? 1,
      serverVersion: int.tryParse(row['server_version']?.toString() ?? '') ?? 1,
      status: SyncConflictStatus.fromValue(row['status']?.toString()),
      resolutionStrategy: row['resolution_strategy'] == null
          ? null
          : SyncConflictResolutionStrategy.fromValue(
              row['resolution_strategy']?.toString(),
            ),
      resolutionNote: row['resolution_note']?.toString(),
      retryOperationUuid: row['retry_operation_uuid']?.toString(),
      createdAt:
          DateTime.tryParse(row['created_at']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      updatedAt:
          DateTime.tryParse(row['updated_at']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      resolvedAt: DateTime.tryParse(row['resolved_at']?.toString() ?? ''),
    );
  }

  static Map<String, dynamic> _decodeMap(Object? raw) {
    final decoded = jsonDecode(raw?.toString() ?? '{}');
    if (decoded is Map<String, dynamic>) {
      return decoded;
    }
    return const <String, dynamic>{};
  }
}

class SyncConflictFieldDiff {
  const SyncConflictFieldDiff({
    required this.field,
    required this.localValue,
    required this.serverValue,
    required this.changedLocally,
    required this.changedOnServer,
    this.baseValue,
  });

  final String field;
  final Object? localValue;
  final Object? serverValue;
  final Object? baseValue;
  final bool changedLocally;
  final bool changedOnServer;

  bool get differs => !_deepEquals(localValue, serverValue);
  bool get trueConflict => differs && changedLocally && changedOnServer;

  static List<SyncConflictFieldDiff> compare({
    required Map<String, dynamic> localPayload,
    required Map<String, dynamic> serverPayload,
    Map<String, dynamic>? basePayload,
  }) {
    final fields = <String>{
      ...localPayload.keys,
      ...serverPayload.keys,
      ...?basePayload?.keys,
    }.toList()..sort();

    return [
      for (final field in fields)
        SyncConflictFieldDiff(
          field: field,
          localValue: localPayload[field],
          serverValue: serverPayload[field],
          baseValue: basePayload?[field],
          changedLocally: basePayload == null
              ? !_deepEquals(localPayload[field], serverPayload[field])
              : !_deepEquals(localPayload[field], basePayload[field]),
          changedOnServer: basePayload == null
              ? !_deepEquals(localPayload[field], serverPayload[field])
              : !_deepEquals(serverPayload[field], basePayload[field]),
        ),
    ].where((diff) => diff.differs).toList();
  }

  static bool _deepEquals(Object? a, Object? b) {
    return jsonEncode(a) == jsonEncode(b);
  }
}

class SyncConflictAuditLog {
  const SyncConflictAuditLog({
    required this.action,
    required this.createdAt,
    this.strategy,
    this.payload,
    this.note,
  });

  final String action;
  final String? strategy;
  final Map<String, dynamic>? payload;
  final String? note;
  final DateTime createdAt;

  factory SyncConflictAuditLog.fromRow(Map<String, Object?> row) {
    final rawPayload = row['payload'];
    return SyncConflictAuditLog(
      action: row['action']?.toString() ?? '',
      strategy: row['strategy']?.toString(),
      payload: rawPayload == null ? null : SyncConflict._decodeMap(rawPayload),
      note: row['note']?.toString(),
      createdAt:
          DateTime.tryParse(row['created_at']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }
}

class SyncConflictDiagnostics {
  const SyncConflictDiagnostics({
    required this.open,
    required this.resolved,
    required this.ignored,
    required this.byEntityTable,
    required this.trueConflictFields,
    required this.lastOpen,
  });

  final int open;
  final int resolved;
  final int ignored;
  final Map<String, int> byEntityTable;
  final int trueConflictFields;
  final List<SyncConflict> lastOpen;

  bool get hasOpenConflicts => open > 0;
}
