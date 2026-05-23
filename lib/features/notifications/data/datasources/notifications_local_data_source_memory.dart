import '../models/notification_models.dart';

class NotificationsLocalDataSource {
  final Map<String, AppNotificationModel> _notifications = {};

  Future<List<AppNotificationModel>> notifications({
    String status = 'all',
    String? category,
    int limit = 50,
  }) async {
    final rows = _notifications.values.where((item) {
      final matchesCategory = category == null || item.category == category;
      final matchesStatus = _matchesStatus(item, status);
      return matchesCategory && matchesStatus && item.deletedAt == null;
    }).toList();
    rows.sort((a, b) => _sortDate(b).compareTo(_sortDate(a)));
    return rows.take(limit).toList();
  }

  Future<void> upsertNotifications(
    List<AppNotificationModel> notifications,
  ) async {
    for (final notification in notifications) {
      final existing = _notifications[notification.uuid];
      if (_isProtected(existing)) {
        continue;
      }
      _notifications[notification.uuid] = notification.copyWith(
        syncStatus: 'synced',
        lastSyncedAt: DateTime.now(),
      );
    }
  }

  Future<void> upsertNotification(AppNotificationModel notification) async {
    await upsertNotifications([notification]);
  }

  Future<NotificationStatsModel> stats() async {
    final rows = _notifications.values.where((item) => item.deletedAt == null);
    final byCategory = <String, int>{};
    var unread = 0;
    var scheduled = 0;
    var pushReady = 0;
    for (final item in rows) {
      if (item.isUnread) {
        unread += 1;
        byCategory[item.category] = (byCategory[item.category] ?? 0) + 1;
      }
      if (item.isScheduled) scheduled += 1;
      if (item.pushReady) pushReady += 1;
    }
    return NotificationStatsModel(
      unread: unread,
      scheduled: scheduled,
      pushReady: pushReady,
      byCategory: byCategory,
    );
  }

  Future<void> markRead(String uuid, {DateTime? readAt}) async {
    final item = _notifications[uuid];
    if (item == null) return;
    _notifications[uuid] = item.copyWith(
      readAt: readAt ?? DateTime.now(),
      syncStatus: item.syncStatus,
      updatedAt: DateTime.now(),
    );
  }

  Future<void> dismiss(String uuid, {DateTime? dismissedAt}) async {
    final item = _notifications[uuid];
    if (item == null) return;
    _notifications[uuid] = item.copyWith(
      status: 'dismissed',
      dismissedAt: dismissedAt ?? DateTime.now(),
      syncStatus: item.syncStatus,
      updatedAt: DateTime.now(),
    );
  }

  Future<void> markAllRead() async {
    final now = DateTime.now();
    for (final item in _notifications.values.toList()) {
      if (item.isUnread) {
        _notifications[item.uuid] = item.copyWith(
          readAt: now,
          syncStatus: item.syncStatus,
          updatedAt: now,
        );
      }
    }
  }

  bool _matchesStatus(AppNotificationModel item, String status) {
    return switch (status) {
      'unread' => item.isUnread,
      'read' => item.readAt != null,
      'scheduled' => item.isScheduled,
      'dismissed' => item.status == 'dismissed',
      _ => true,
    };
  }

  DateTime _sortDate(AppNotificationModel item) {
    return item.scheduledFor ??
        item.deliveredAt ??
        item.createdAt ??
        DateTime.fromMillisecondsSinceEpoch(0);
  }

  bool _isProtected(AppNotificationModel? item) {
    return _protectedSyncStatuses.contains(item?.syncStatus);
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
