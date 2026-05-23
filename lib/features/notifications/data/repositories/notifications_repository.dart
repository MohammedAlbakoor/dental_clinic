import '../datasources/notifications_local_data_source.dart';
import '../datasources/notifications_remote_data_source.dart';
import '../models/notification_models.dart';

class NotificationsRepository {
  const NotificationsRepository({
    required NotificationsRemoteDataSource remote,
    required NotificationsLocalDataSource local,
  }) : _remote = remote,
       _local = local;

  final NotificationsRemoteDataSource _remote;
  final NotificationsLocalDataSource _local;

  Future<List<AppNotificationModel>> notifications({
    String status = 'all',
    String? category,
    int limit = 50,
  }) async {
    try {
      final notifications = await _remote.notifications(
        status: status,
        category: category,
        limit: limit,
      );
      await _local.upsertNotifications(notifications);
      return notifications;
    } catch (_) {
      return _local.notifications(
        status: status,
        category: category,
        limit: limit,
      );
    }
  }

  Future<NotificationStatsModel> stats() async {
    try {
      return await _remote.stats();
    } catch (_) {
      return _local.stats();
    }
  }

  Future<AppNotificationModel> create({
    required String type,
    required String category,
    required String title,
    String? body,
    String priority = 'normal',
    String? actionUrl,
    DateTime? scheduledFor,
    bool pushReady = false,
  }) async {
    final notification = await _remote.create(
      type: type,
      category: category,
      title: title,
      body: body,
      priority: priority,
      actionUrl: actionUrl,
      scheduledFor: scheduledFor,
      pushReady: pushReady,
    );
    await _local.upsertNotification(notification);
    return notification;
  }

  Future<AppNotificationModel> markRead(String uuid) async {
    final notification = await _remote.markRead(uuid);
    await _local.upsertNotification(notification);
    return notification;
  }

  Future<AppNotificationModel> dismiss(String uuid) async {
    final notification = await _remote.dismiss(uuid);
    await _local.upsertNotification(notification);
    return notification;
  }

  Future<void> markAllRead() async {
    await _remote.markAllRead();
    await _local.markAllRead();
  }

  Future<List<NotificationPreferenceModel>> preferences() {
    return _remote.preferences();
  }

  Future<List<NotificationPreferenceModel>> updatePreferences(
    List<NotificationPreferenceModel> preferences,
  ) {
    return _remote.updatePreferences(preferences);
  }
}
