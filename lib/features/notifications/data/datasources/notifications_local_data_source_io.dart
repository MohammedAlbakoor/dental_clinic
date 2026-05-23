import 'dart:convert';

import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../../../core/database/database.dart';
import '../models/notification_models.dart';

class NotificationsLocalDataSource {
  NotificationsLocalDataSource({AppDatabase? database})
    : _database = database ?? AppDatabase.instance;

  final AppDatabase _database;

  Future<List<AppNotificationModel>> notifications({
    String status = 'all',
    String? category,
    int limit = 50,
  }) async {
    final db = await _database.database;
    final where = <String>['deleted_at IS NULL'];
    final args = <Object?>[];
    if (category != null && category.isNotEmpty) {
      where.add('category = ?');
      args.add(category);
    }
    switch (status) {
      case 'unread':
        where.add('status = ? AND read_at IS NULL');
        args.add('delivered');
      case 'read':
        where.add('read_at IS NOT NULL');
      case 'scheduled':
        where.add('status = ?');
        args.add('scheduled');
      case 'dismissed':
        where.add('status = ?');
        args.add('dismissed');
    }
    final rows = await db.query(
      DatabaseTables.notifications,
      where: where.join(' AND '),
      whereArgs: args,
      orderBy: 'created_at DESC',
      limit: limit <= 0 ? 50 : limit,
    );
    final notifications = rows.map(_notificationFromRow).toList();
    notifications.sort((a, b) => _sortDate(b).compareTo(_sortDate(a)));
    return notifications.take(limit).toList();
  }

  Future<void> upsertNotifications(
    List<AppNotificationModel> notifications,
  ) async {
    if (notifications.isEmpty) {
      return;
    }
    final deviceId = await _database.deviceId();
    await _database.transaction((txn) async {
      for (final notification in notifications) {
        await _upsertNotificationTxn(txn, notification, deviceId: deviceId);
      }
    });
  }

  Future<void> upsertNotification(AppNotificationModel notification) async {
    await upsertNotifications([notification]);
  }

  Future<NotificationStatsModel> stats() async {
    final db = await _database.database;
    final rows = await db.query(
      DatabaseTables.notifications,
      where: 'deleted_at IS NULL',
    );
    final byCategory = <String, int>{};
    var unread = 0;
    var scheduled = 0;
    var pushReady = 0;

    for (final item in rows.map(_notificationFromRow)) {
      if (item.isUnread) {
        unread += 1;
        byCategory[item.category] = (byCategory[item.category] ?? 0) + 1;
      }
      if (item.isScheduled) {
        scheduled += 1;
      }
      if (item.pushReady) {
        pushReady += 1;
      }
    }

    return NotificationStatsModel(
      unread: unread,
      scheduled: scheduled,
      pushReady: pushReady,
      byCategory: byCategory,
    );
  }

  Future<void> markRead(String uuid, {DateTime? readAt}) async {
    final db = await _database.database;
    final row = await _rowByUuid(db, uuid);
    if (row == null) {
      return;
    }
    final notification = _notificationFromRow(row);
    await _saveLocalState(
      notification.copyWith(
        readAt: readAt ?? DateTime.now(),
        syncStatus: notification.syncStatus,
        updatedAt: DateTime.now(),
      ),
    );
  }

  Future<void> dismiss(String uuid, {DateTime? dismissedAt}) async {
    final db = await _database.database;
    final row = await _rowByUuid(db, uuid);
    if (row == null) {
      return;
    }
    final notification = _notificationFromRow(row);
    await _saveLocalState(
      notification.copyWith(
        status: 'dismissed',
        dismissedAt: dismissedAt ?? DateTime.now(),
        syncStatus: notification.syncStatus,
        updatedAt: DateTime.now(),
      ),
    );
  }

  Future<void> markAllRead() async {
    final now = DateTime.now();
    final db = await _database.database;
    final rows = await db.query(
      DatabaseTables.notifications,
      where: 'status = ? AND read_at IS NULL AND deleted_at IS NULL',
      whereArgs: const ['delivered'],
    );
    for (final row in rows) {
      final notification = _notificationFromRow(row);
      await _saveLocalState(
        notification.copyWith(
          readAt: now,
          syncStatus: notification.syncStatus,
          updatedAt: now,
        ),
      );
    }
  }

  Future<void> _saveLocalState(AppNotificationModel notification) async {
    final deviceId = await _database.deviceId();
    await _database.transaction((txn) async {
      await _upsertNotificationTxn(
        txn,
        notification,
        deviceId: deviceId,
        force: true,
      );
    });
  }

  Future<void> _upsertNotificationTxn(
    DatabaseExecutor txn,
    AppNotificationModel notification, {
    required String deviceId,
    bool force = false,
  }) async {
    if (notification.uuid.isEmpty) {
      return;
    }
    final existing = await _rowByUuid(txn, notification.uuid);
    if (!force && _hasProtectedLocalState(existing)) {
      return;
    }
    await EntityRegistryDao.ensure(
      txn,
      uuid: notification.uuid,
      entityTable: DatabaseTables.notifications,
    );
    await txn.insert(
      DatabaseTables.notifications,
      _row(notification, deviceId: deviceId),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<Map<String, Object?>?> _rowByUuid(
    DatabaseExecutor db,
    String uuid,
  ) async {
    final rows = await db.query(
      DatabaseTables.notifications,
      where: 'uuid = ?',
      whereArgs: [uuid],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  bool _hasProtectedLocalState(Map<String, Object?>? row) {
    final status = row?['sync_status']?.toString();
    return _protectedSyncStatuses.contains(status);
  }

  Map<String, Object?> _row(
    AppNotificationModel notification, {
    required String deviceId,
  }) {
    final now = DateTime.now();
    final syncedAt = notification.lastSyncedAt ?? now;
    return {
      'uuid': notification.uuid,
      'type': notification.type,
      'category': notification.category,
      'priority': notification.priority,
      'status': notification.status,
      'channel': notification.channel,
      'title': notification.title,
      'body': notification.body,
      'actor_name': notification.actorName,
      'action_url': notification.actionUrl,
      'source_type': notification.sourceType,
      'source_id': notification.sourceId,
      'scheduled_for': notification.scheduledFor?.toIso8601String(),
      'delivered_at': notification.deliveredAt?.toIso8601String(),
      'read_at': notification.readAt?.toIso8601String(),
      'dismissed_at': notification.dismissedAt?.toIso8601String(),
      'expires_at': notification.expiresAt?.toIso8601String(),
      'push_ready': notification.pushReady ? 1 : 0,
      'payload': jsonEncode(notification.toJson()),
      'conflict_payload': null,
      'sync_status': notification.syncStatus,
      'version': notification.syncVersion,
      'last_synced_at': notification.syncStatus == 'synced'
          ? syncedAt.toIso8601String()
          : null,
      'deleted_at': notification.deletedAt?.toIso8601String(),
      'device_id': notification.deviceId ?? deviceId,
      'created_at': notification.createdAt?.toIso8601String(),
      'updated_at':
          notification.updatedAt?.toIso8601String() ?? now.toIso8601String(),
    };
  }

  AppNotificationModel _notificationFromRow(Map<String, Object?> row) {
    final payload =
        jsonDecode(row['payload']?.toString() ?? '{}') as Map<String, dynamic>;
    payload['sync_status'] = row['sync_status']?.toString() ?? 'synced';
    payload['sync_version'] =
        int.tryParse(row['version']?.toString() ?? '') ??
        payload['sync_version'];
    payload['last_synced_at'] = row['last_synced_at']?.toString();
    payload['deleted_at'] = row['deleted_at']?.toString();
    payload['device_id'] = row['device_id']?.toString();
    payload['updated_at'] =
        payload['updated_at'] ?? row['updated_at']?.toString();
    return AppNotificationModel.fromJson(payload);
  }

  DateTime _sortDate(AppNotificationModel item) {
    return item.scheduledFor ??
        item.deliveredAt ??
        item.createdAt ??
        DateTime.fromMillisecondsSinceEpoch(0);
  }
}

const _protectedSyncStatuses = {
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
