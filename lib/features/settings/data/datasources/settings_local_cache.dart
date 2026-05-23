import 'dart:convert';

import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../../../core/database/database.dart';
import '../models/settings_models.dart';

class SettingsLocalCache {
  SettingsLocalCache({AppDatabase? database, SyncOutboxDao? syncOutbox})
    : _database = database ?? AppDatabase.instance,
      _syncOutbox = syncOutbox ?? SyncOutboxDao(database: database);

  final AppDatabase _database;
  final SyncOutboxDao _syncOutbox;

  Future<List<EnterpriseSettingModel>> settings({String? category}) async {
    final db = await _database.database;
    final rows = await db.query(
      DatabaseTables.enterpriseSettings,
      where: category == null ? null : 'category = ?',
      whereArgs: category == null ? null : [category],
      orderBy: 'category ASC, key ASC',
    );
    return rows.map(EnterpriseSettingModel.fromCacheRow).toList();
  }

  Future<SettingsBundleModel> bundle({String? category}) async {
    return SettingsBundleModel.fromSettings(
      await settings(category: category),
      fromCache: true,
    );
  }

  Future<void> upsertMany(
    List<EnterpriseSettingModel> settings, {
    String syncStatus = 'synced',
  }) async {
    if (settings.isEmpty) return;

    final deviceId = await _database.deviceId();
    await _database.transaction((txn) async {
      for (final setting in settings) {
        await _upsert(
          txn,
          setting.copyWith(syncStatus: syncStatus, deviceId: deviceId),
        );
      }
    });
  }

  Future<void> savePendingAndEnqueue(
    List<EnterpriseSettingModel> settings,
  ) async {
    if (settings.isEmpty) return;

    final deviceId = await _database.deviceId();
    await _database.transaction((txn) async {
      for (final setting in settings) {
        final pending = setting.copyWith(
          syncStatus: 'pending',
          syncVersion: setting.syncVersion + 1,
          deviceId: deviceId,
          updatedAt: DateTime.now(),
        );
        await _upsert(txn, pending, force: true);
        await _syncOutbox.enqueue(
          entityTable: DatabaseTables.enterpriseSettings,
          entityUuid: pending.uuid,
          operation: 'upsert',
          payload: pending.toSyncPayload(),
          deviceId: deviceId,
          executor: txn,
        );
      }
    });
  }

  Future<void> _upsert(
    DatabaseExecutor db,
    EnterpriseSettingModel setting, {
    bool force = false,
  }) async {
    final existing = await _rowByUuid(db, setting.uuid);
    if (!force && _isProtected(existing)) {
      return;
    }

    await EntityRegistryDao.ensure(
      db,
      uuid: setting.uuid,
      entityTable: DatabaseTables.enterpriseSettings,
    );
    if (setting.userUuid != null && setting.userUuid!.isNotEmpty) {
      await EntityRegistryDao.ensure(
        db,
        uuid: setting.userUuid!,
        entityTable: 'users',
      );
    }

    final now = DateTime.now();
    final payload = setting.toJson();
    await db.insert(
      DatabaseTables.enterpriseSettings,
      {
        'uuid': setting.uuid,
        'category': setting.category,
        'key': setting.key,
        'scope_type': setting.scopeType,
        'scope_key': setting.scopeKey,
        'clinic_id': setting.clinicId,
        'branch_id': setting.branchId,
        'user_uuid': setting.userUuid,
        'value': jsonEncode(setting.value),
        'value_type': setting.valueType,
        'label': setting.label,
        'description': setting.description,
        'is_sensitive': setting.isSensitive ? 1 : 0,
        'is_overridable': setting.isOverridable ? 1 : 0,
        'payload': jsonEncode(payload),
        'conflict_payload': null,
        'sync_status': setting.syncStatus,
        'version': setting.syncVersion,
        'last_synced_at': setting.lastSyncedAt?.toIso8601String(),
        'deleted_at': setting.deletedAt?.toIso8601String(),
        'device_id': setting.deviceId,
        'created_at': setting.createdAt?.toIso8601String(),
        'updated_at':
            setting.updatedAt?.toIso8601String() ?? now.toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<Map<String, Object?>?> _rowByUuid(
    DatabaseExecutor db,
    String uuid,
  ) async {
    final rows = await db.query(
      DatabaseTables.enterpriseSettings,
      where: 'uuid = ?',
      whereArgs: [uuid],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  bool _isProtected(Map<String, Object?>? row) {
    if (row == null) return false;
    return const {
      'pending',
      'pending_create',
      'pending_update',
      'pending_delete',
      'conflict',
      'failed',
    }.contains(row['sync_status']?.toString());
  }
}
