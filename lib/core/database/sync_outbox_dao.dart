import 'dart:convert';

import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:uuid/uuid.dart';

import 'app_database.dart';
import 'database_tables.dart';
import 'entity_registry_dao.dart';

class SyncOutboxEntry {
  const SyncOutboxEntry({
    required this.uuid,
    required this.entityTable,
    required this.entityUuid,
    required this.operation,
    required this.payload,
    required this.syncStatus,
    required this.version,
    this.lastSyncedAt,
    this.deletedAt,
    this.deviceId,
    this.createdAt,
    this.updatedAt,
  });

  final String uuid;
  final String entityTable;
  final String entityUuid;
  final String operation;
  final Map<String, dynamic> payload;
  final String syncStatus;
  final int version;
  final DateTime? lastSyncedAt;
  final DateTime? deletedAt;
  final String? deviceId;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory SyncOutboxEntry.fromRow(Map<String, Object?> row) {
    return SyncOutboxEntry(
      uuid: row['uuid']?.toString() ?? '',
      entityTable: row['entity_table']?.toString() ?? '',
      entityUuid: row['entity_uuid']?.toString() ?? '',
      operation: row['operation']?.toString() ?? '',
      payload:
          jsonDecode(row['payload']?.toString() ?? '{}')
              as Map<String, dynamic>,
      syncStatus: row['sync_status']?.toString() ?? 'pending',
      version: int.tryParse(row['version']?.toString() ?? '') ?? 1,
      lastSyncedAt: DateTime.tryParse(row['last_synced_at']?.toString() ?? ''),
      deletedAt: DateTime.tryParse(row['deleted_at']?.toString() ?? ''),
      deviceId: row['device_id']?.toString(),
      createdAt: DateTime.tryParse(row['created_at']?.toString() ?? ''),
      updatedAt: DateTime.tryParse(row['updated_at']?.toString() ?? ''),
    );
  }
}

class SyncOutboxDao {
  SyncOutboxDao({AppDatabase? database})
    : _database = database ?? AppDatabase.instance;

  final AppDatabase _database;
  static const _uuid = Uuid();

  Future<void> enqueue({
    required String entityTable,
    required String entityUuid,
    required String operation,
    required Map<String, Object?> payload,
    int version = 1,
    String? deviceId,
    DatabaseExecutor? executor,
  }) async {
    final db = executor ?? await _database.database;
    final now = DateTime.now();
    await EntityRegistryDao.ensure(
      db,
      uuid: entityUuid,
      entityTable: entityTable,
    );
    await db.insert(DatabaseTables.syncOutbox, {
      'uuid': _uuid.v4(),
      'entity_table': entityTable,
      'entity_uuid': entityUuid,
      'operation': operation,
      'payload': jsonEncode(payload),
      'sync_status': 'pending',
      'version': version,
      'last_synced_at': null,
      'deleted_at': null,
      'device_id': deviceId ?? await _database.deviceId(),
      'created_at': now.toIso8601String(),
      'updated_at': now.toIso8601String(),
      'attempt_count': 0,
      'next_retry_at': null,
      'last_attempt_at': null,
      'locked_at': null,
      'acknowledged_at': null,
      'server_version': null,
      'last_error': null,
    });
  }

  Future<List<SyncOutboxEntry>> pending({int limit = 100}) async {
    final db = await _database.database;
    final rows = await db.query(
      DatabaseTables.syncOutbox,
      where: 'sync_status = ?',
      whereArgs: const ['pending'],
      orderBy: 'created_at ASC',
      limit: limit,
    );
    return rows.map(SyncOutboxEntry.fromRow).toList();
  }

  Future<int> pendingCount() async {
    final db = await _database.database;
    final rows = await db.rawQuery(
      'SELECT COUNT(*) AS count FROM ${DatabaseTables.syncOutbox} WHERE sync_status = ?',
      const ['pending'],
    );
    return int.tryParse(rows.first['count']?.toString() ?? '') ?? 0;
  }
}
