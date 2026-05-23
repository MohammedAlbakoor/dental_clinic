import 'dart:convert';

import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'app_database.dart';
import 'entity_registry_dao.dart';
import 'sync_outbox_dao.dart';

class OfflineEntityCache {
  OfflineEntityCache({AppDatabase? database, SyncOutboxDao? outbox})
    : _database = database ?? AppDatabase.instance,
      _outbox =
          outbox ?? SyncOutboxDao(database: database ?? AppDatabase.instance);

  final AppDatabase _database;
  final SyncOutboxDao _outbox;

  Future<List<Map<String, dynamic>>> payloads(
    String table, {
    String? where,
    List<Object?>? whereArgs,
    String? orderBy,
  }) async {
    final db = await _database.database;
    final rows = await db.query(
      table,
      where: _mergeWhere(where),
      whereArgs: whereArgs,
      orderBy: orderBy,
    );
    return rows.map(_payloadFromRow).toList();
  }

  Future<Map<String, dynamic>?> payload(String table, String uuid) async {
    final db = await _database.database;
    final rows = await db.query(
      table,
      where: 'uuid = ? AND deleted_at IS NULL',
      whereArgs: [uuid],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return _payloadFromRow(rows.first);
  }

  Future<void> upsertSynced(
    String table,
    Iterable<Map<String, dynamic>> payloads, {
    required Map<String, Object?> Function(Map<String, dynamic> payload)
    rowForPayload,
    DatabaseExecutor? executor,
  }) async {
    final db = executor ?? await _database.database;
    final deviceId = await _database.deviceId();
    for (final payload in payloads) {
      final uuid = payload['uuid']?.toString();
      if (uuid == null || uuid.isEmpty) {
        continue;
      }
      if (await _hasProtectedState(db, table, uuid)) {
        continue;
      }
      await EntityRegistryDao.ensure(db, uuid: uuid, entityTable: table);
      final now = DateTime.now().toIso8601String();
      await db.insert(table, {
        ...rowForPayload(payload),
        'uuid': uuid,
        'payload': jsonEncode(payload),
        if (await _hasColumn(db, table, 'conflict_payload'))
          'conflict_payload': null,
        'sync_status': 'synced',
        'version': _int(payload['sync_version']) ?? 1,
        'last_synced_at': now,
        'deleted_at': null,
        'device_id': deviceId,
        'created_at': payload['created_at']?.toString() ?? now,
        'updated_at': payload['updated_at']?.toString() ?? now,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
  }

  Future<void> upsertQueued(
    String table,
    String uuid, {
    required String operation,
    required Map<String, Object?> payload,
    required Map<String, Object?> row,
    int version = 1,
  }) async {
    final deviceId = await _database.deviceId();
    final now = DateTime.now();
    final syncStatus = switch (operation) {
      'create' => 'pending_create',
      'delete' => 'pending_delete',
      _ => 'pending_update',
    };
    await _database.transaction((txn) async {
      await EntityRegistryDao.ensure(txn, uuid: uuid, entityTable: table);
      await txn.insert(table, {
        ...row,
        'uuid': uuid,
        'payload': jsonEncode({...payload, 'uuid': uuid}),
        if (await _hasColumn(txn, table, 'conflict_payload'))
          'conflict_payload': null,
        'sync_status': syncStatus,
        'version': version,
        'last_synced_at': null,
        'deleted_at': operation == 'delete' ? now.toIso8601String() : null,
        'device_id': deviceId,
        'created_at':
            payload['created_at']?.toString() ?? now.toIso8601String(),
        'updated_at': now.toIso8601String(),
      }, conflictAlgorithm: ConflictAlgorithm.replace);
      await _outbox.enqueue(
        entityTable: table,
        entityUuid: uuid,
        operation: operation,
        payload: {...payload, 'uuid': uuid},
        version: version,
        deviceId: deviceId,
        executor: txn,
      );
    });
  }

  Future<void> deleteSynced(String table, String uuid) async {
    final db = await _database.database;
    await db.delete(table, where: 'uuid = ?', whereArgs: [uuid]);
  }

  Map<String, dynamic> _payloadFromRow(Map<String, Object?> row) {
    final payload =
        jsonDecode(row['payload']?.toString() ?? '{}') as Map<String, dynamic>;
    payload['uuid'] = row['uuid']?.toString() ?? payload['uuid'];
    payload['sync_version'] =
        _int(row['version']) ?? _int(payload['sync_version']) ?? 1;
    payload['sync_status'] = row['sync_status']?.toString() ?? 'synced';
    payload['deleted_at'] = row['deleted_at']?.toString();
    return payload;
  }

  String _mergeWhere(String? where) {
    if (where == null || where.trim().isEmpty) {
      return 'deleted_at IS NULL';
    }
    return '($where) AND deleted_at IS NULL';
  }

  Future<bool> _hasProtectedState(
    DatabaseExecutor db,
    String table,
    String uuid,
  ) async {
    final rows = await db.query(
      table,
      columns: const ['sync_status'],
      where: 'uuid = ?',
      whereArgs: [uuid],
      limit: 1,
    );
    if (rows.isEmpty) {
      return false;
    }
    return _protectedStatuses.contains(rows.first['sync_status']?.toString());
  }

  Future<bool> _hasColumn(
    DatabaseExecutor db,
    String table,
    String column,
  ) async {
    final rows = await db.rawQuery('PRAGMA table_info($table)');
    return rows.any((row) => row['name']?.toString() == column);
  }

  int? _int(Object? value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '');
  }
}

const _protectedStatuses = {
  'pending',
  'pending_create',
  'pending_update',
  'pending_delete',
  'pendingCreate',
  'pendingUpdate',
  'pendingDelete',
  'conflict',
  'failed',
};
