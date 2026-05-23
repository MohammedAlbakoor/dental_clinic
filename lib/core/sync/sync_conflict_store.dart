import 'dart:convert';

import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:uuid/uuid.dart';

import '../database/database.dart';
import 'sync_conflict.dart';
import 'sync_conflict_resolver.dart';
import 'sync_operation.dart';

class SyncConflictStore {
  SyncConflictStore({AppDatabase? database})
    : _database = database ?? AppDatabase.instance;

  final AppDatabase _database;
  static const _uuid = Uuid();

  Future<void> recordConflict({
    required SyncOperation operation,
    required Map<String, dynamic> serverPayload,
    required int serverVersion,
    Map<String, dynamic>? basePayload,
  }) async {
    final now = DateTime.now().toIso8601String();
    await _database.transaction((txn) async {
      final existing = await txn.query(
        DatabaseTables.syncConflicts,
        columns: const ['uuid'],
        where: 'operation_uuid = ? AND status = ?',
        whereArgs: [operation.uuid, SyncConflictStatus.open.value],
        limit: 1,
      );
      final conflictUuid = existing.isEmpty
          ? _uuid.v4()
          : existing.first['uuid']?.toString() ?? _uuid.v4();
      final values = {
        'operation_uuid': operation.uuid,
        'entity_table': operation.entityTable,
        'entity_uuid': operation.entityUuid,
        'operation': operation.operation,
        'local_payload': jsonEncode(operation.payload),
        'server_payload': jsonEncode(serverPayload),
        'base_payload': basePayload == null ? null : jsonEncode(basePayload),
        'resolved_payload': null,
        'local_version': operation.version,
        'server_version': serverVersion,
        'status': SyncConflictStatus.open.value,
        'resolution_strategy': null,
        'resolution_note': null,
        'retry_operation_uuid': null,
        'updated_at': now,
        'resolved_at': null,
      };
      if (existing.isEmpty) {
        await txn.insert(DatabaseTables.syncConflicts, {
          'uuid': conflictUuid,
          ...values,
          'created_at': now,
        });
      } else {
        await txn.update(
          DatabaseTables.syncConflicts,
          values,
          where: 'uuid = ?',
          whereArgs: [conflictUuid],
        );
      }
      await _audit(
        txn,
        conflictUuid: conflictUuid,
        action: 'created',
        note: 'Server version is newer than local operation.',
      );
    });
  }

  Future<void> recordRepositoryConflict({
    required String entityTable,
    required String entityUuid,
    required String operation,
    required Map<String, dynamic> localPayload,
    required Map<String, dynamic> serverPayload,
    Map<String, dynamic>? basePayload,
    int? localVersion,
    int? serverVersion,
    String? note,
  }) async {
    final now = DateTime.now().toIso8601String();
    final resolvedLocalVersion =
        localVersion ??
        int.tryParse(localPayload['sync_version']?.toString() ?? '') ??
        1;
    final resolvedServerVersion =
        serverVersion ??
        int.tryParse(serverPayload['sync_version']?.toString() ?? '') ??
        resolvedLocalVersion;
    final deviceId = await _database.deviceId();

    await _database.transaction((txn) async {
      await EntityRegistryDao.ensure(
        txn,
        uuid: entityUuid,
        entityTable: entityTable,
      );
      final existing = await txn.query(
        DatabaseTables.syncConflicts,
        columns: const ['uuid', 'operation_uuid'],
        where:
            'entity_table = ? AND entity_uuid = ? AND operation = ? AND status = ?',
        whereArgs: [
          entityTable,
          entityUuid,
          operation,
          SyncConflictStatus.open.value,
        ],
        limit: 1,
      );
      final conflictUuid = existing.isEmpty
          ? _uuid.v4()
          : existing.first['uuid']?.toString() ?? _uuid.v4();
      final operationUuid = existing.isEmpty
          ? _uuid.v4()
          : existing.first['operation_uuid']?.toString() ?? _uuid.v4();

      await txn.insert(DatabaseTables.syncOutbox, {
        'uuid': operationUuid,
        'entity_table': entityTable,
        'entity_uuid': entityUuid,
        'operation': operation,
        'payload': jsonEncode(localPayload),
        'sync_status': SyncOperationState.conflict.value,
        'version': resolvedLocalVersion,
        'last_synced_at': null,
        'deleted_at': null,
        'device_id': deviceId,
        'created_at': now,
        'updated_at': now,
        'attempt_count': 0,
        'next_retry_at': null,
        'last_attempt_at': null,
        'locked_at': null,
        'acknowledged_at': null,
        'server_version': resolvedServerVersion,
        'last_error': note ?? 'Repository update received server conflict.',
      }, conflictAlgorithm: ConflictAlgorithm.replace);

      final values = {
        'operation_uuid': operationUuid,
        'entity_table': entityTable,
        'entity_uuid': entityUuid,
        'operation': operation,
        'local_payload': jsonEncode(localPayload),
        'server_payload': jsonEncode(serverPayload),
        'base_payload': basePayload == null ? null : jsonEncode(basePayload),
        'resolved_payload': null,
        'local_version': resolvedLocalVersion,
        'server_version': resolvedServerVersion,
        'status': SyncConflictStatus.open.value,
        'resolution_strategy': null,
        'resolution_note': null,
        'retry_operation_uuid': null,
        'updated_at': now,
        'resolved_at': null,
      };
      if (existing.isEmpty) {
        await txn.insert(DatabaseTables.syncConflicts, {
          'uuid': conflictUuid,
          ...values,
          'created_at': now,
        });
      } else {
        await txn.update(
          DatabaseTables.syncConflicts,
          values,
          where: 'uuid = ?',
          whereArgs: [conflictUuid],
        );
      }

      await _audit(
        txn,
        conflictUuid: conflictUuid,
        action: 'created',
        note: note ?? 'Repository update received server conflict.',
      );
    });
  }

  Future<List<SyncConflict>> listOpen() async {
    final db = await _database.database;
    final rows = await db.query(
      DatabaseTables.syncConflicts,
      where: 'status = ?',
      whereArgs: [SyncConflictStatus.open.value],
      orderBy: 'created_at DESC',
    );
    return rows.map(SyncConflict.fromRow).toList();
  }

  Future<SyncConflict?> get(String uuid) async {
    final db = await _database.database;
    final rows = await db.query(
      DatabaseTables.syncConflicts,
      where: 'uuid = ?',
      whereArgs: [uuid],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return SyncConflict.fromRow(rows.first);
  }

  Future<List<SyncConflictAuditLog>> auditLogs(String conflictUuid) async {
    final db = await _database.database;
    final rows = await db.query(
      DatabaseTables.syncConflictAuditLogs,
      where: 'conflict_uuid = ?',
      whereArgs: [conflictUuid],
      orderBy: 'created_at DESC',
    );
    return rows.map(SyncConflictAuditLog.fromRow).toList();
  }

  Future<void> resolve({
    required SyncConflict conflict,
    required SyncConflictResolutionStrategy strategy,
    Map<String, dynamic>? manualValues,
    String? note,
  }) async {
    final resolvedPayload = SyncConflictResolver.resolve(
      conflict: conflict,
      strategy: strategy,
      manualValues: manualValues,
    );
    final now = DateTime.now().toIso8601String();
    final retryOperationUuid =
        strategy == SyncConflictResolutionStrategy.serverWins
        ? null
        : conflict.operationUuid;

    await _database.transaction((txn) async {
      await txn.update(
        DatabaseTables.syncConflicts,
        {
          'status': SyncConflictStatus.resolved.value,
          'resolution_strategy': strategy.value,
          'resolution_note': note,
          'resolved_payload': jsonEncode(resolvedPayload),
          'retry_operation_uuid': retryOperationUuid,
          'updated_at': now,
          'resolved_at': now,
        },
        where: 'uuid = ?',
        whereArgs: [conflict.uuid],
      );

      if (strategy == SyncConflictResolutionStrategy.serverWins) {
        await txn.update(
          DatabaseTables.syncOutbox,
          {
            'sync_status': SyncOperationState.acknowledged.value,
            'acknowledged_at': now,
            'last_error': null,
            'locked_at': null,
            'updated_at': now,
          },
          where: 'uuid = ?',
          whereArgs: [conflict.operationUuid],
        );
        await _updateLocalEntityAfterResolution(
          txn,
          conflict,
          resolvedPayload,
          syncStatus: 'synced',
          lastSynced: true,
        );
      } else {
        await txn.update(
          DatabaseTables.syncOutbox,
          {
            'payload': jsonEncode(resolvedPayload),
            'version': conflict.serverVersion,
            'sync_status': SyncOperationState.pending.value,
            'next_retry_at': null,
            'locked_at': null,
            'last_error': null,
            'updated_at': now,
          },
          where: 'uuid = ?',
          whereArgs: [conflict.operationUuid],
        );
        await _updateLocalEntityAfterResolution(
          txn,
          conflict,
          resolvedPayload,
          syncStatus: 'pendingUpdate',
          lastSynced: false,
        );
      }

      await _audit(
        txn,
        conflictUuid: conflict.uuid,
        action: 'resolved',
        strategy: strategy,
        payload: resolvedPayload,
        note: note,
      );
    });
  }

  Future<void> reopen(String conflictUuid, {String? note}) async {
    final now = DateTime.now().toIso8601String();
    await _database.transaction((txn) async {
      await txn.update(
        DatabaseTables.syncConflicts,
        {
          'status': SyncConflictStatus.open.value,
          'resolution_strategy': null,
          'resolution_note': null,
          'resolved_payload': null,
          'retry_operation_uuid': null,
          'updated_at': now,
          'resolved_at': null,
        },
        where: 'uuid = ?',
        whereArgs: [conflictUuid],
      );
      await _audit(
        txn,
        conflictUuid: conflictUuid,
        action: 'reopened',
        note: note,
      );
    });
  }

  Future<int> openCount() async {
    final db = await _database.database;
    final rows = await db.rawQuery(
      'SELECT COUNT(*) AS count FROM ${DatabaseTables.syncConflicts} WHERE status = ?',
      [SyncConflictStatus.open.value],
    );
    return int.tryParse(rows.first['count']?.toString() ?? '') ?? 0;
  }

  Future<SyncConflictDiagnostics> diagnostics() async {
    final db = await _database.database;
    final statusRows = await db.rawQuery('''
      SELECT status, COUNT(*) AS count
      FROM ${DatabaseTables.syncConflicts}
      GROUP BY status
    ''');
    final byStatus = {
      for (final row in statusRows)
        row['status']?.toString() ?? '':
            int.tryParse(row['count']?.toString() ?? '') ?? 0,
    };
    final entityRows = await db.rawQuery(
      '''
      SELECT entity_table, COUNT(*) AS count
      FROM ${DatabaseTables.syncConflicts}
      WHERE status = ?
      GROUP BY entity_table
    ''',
      [SyncConflictStatus.open.value],
    );
    final openRows = await db.query(
      DatabaseTables.syncConflicts,
      where: 'status = ?',
      whereArgs: [SyncConflictStatus.open.value],
      orderBy: 'created_at DESC',
      limit: 25,
    );
    final conflicts = openRows.map(SyncConflict.fromRow).toList();

    return SyncConflictDiagnostics(
      open: byStatus[SyncConflictStatus.open.value] ?? 0,
      resolved: byStatus[SyncConflictStatus.resolved.value] ?? 0,
      ignored: byStatus[SyncConflictStatus.ignored.value] ?? 0,
      byEntityTable: {
        for (final row in entityRows)
          row['entity_table']?.toString() ?? '':
              int.tryParse(row['count']?.toString() ?? '') ?? 0,
      },
      trueConflictFields: conflicts.fold<int>(
        0,
        (sum, conflict) =>
            sum + conflict.fieldDiffs.where((diff) => diff.trueConflict).length,
      ),
      lastOpen: conflicts,
    );
  }

  Future<void> _audit(
    DatabaseExecutor db, {
    required String conflictUuid,
    required String action,
    SyncConflictResolutionStrategy? strategy,
    Map<String, dynamic>? payload,
    String? note,
  }) {
    return db.insert(DatabaseTables.syncConflictAuditLogs, {
      'conflict_uuid': conflictUuid,
      'action': action,
      'strategy': strategy?.value,
      'payload': payload == null ? null : jsonEncode(payload),
      'note': note,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  Future<void> _updateLocalEntityAfterResolution(
    DatabaseExecutor db,
    SyncConflict conflict,
    Map<String, dynamic> payload, {
    required String syncStatus,
    required bool lastSynced,
  }) async {
    final columns = await _columnsFor(db, conflict.entityTable);
    if (!columns.contains('uuid') || !columns.contains('payload')) {
      return;
    }
    final now = DateTime.now().toIso8601String();
    final values = <String, Object?>{
      'payload': jsonEncode(payload),
      if (columns.contains('sync_status')) 'sync_status': syncStatus,
      if (columns.contains('version')) 'version': conflict.serverVersion,
      if (columns.contains('last_synced_at'))
        'last_synced_at': lastSynced ? now : null,
      if (columns.contains('updated_at')) 'updated_at': now,
      if (columns.contains('conflict_payload')) 'conflict_payload': null,
    };

    await db.update(
      conflict.entityTable,
      values,
      where: 'uuid = ?',
      whereArgs: [conflict.entityUuid],
    );
  }

  Future<Set<String>> _columnsFor(DatabaseExecutor db, String table) async {
    final rows = await db.rawQuery('PRAGMA table_info($table)');
    return {
      for (final row in rows)
        if (row['name'] != null) row['name'].toString(),
    };
  }
}
