import 'package:dental_clinic/core/database/database.dart';
import 'package:dental_clinic/features/notifications/data/datasources/notifications_local_data_source_io.dart';
import 'package:dental_clinic/features/notifications/data/models/notification_models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late AppDatabase database;
  late NotificationsLocalDataSource local;

  setUp(() {
    sqfliteFfiInit();
    database = AppDatabase.test(
      factory: databaseFactoryFfi,
      databasePath: inMemoryDatabasePath,
    );
    local = NotificationsLocalDataSource(database: database);
  });

  tearDown(() async {
    await database.close();
  });

  test('persists notifications and computes unread counts', () async {
    await local.upsertNotifications([
      _notification(uuid: 'notification-1', category: 'appointments'),
      _notification(
        uuid: 'notification-2',
        category: 'payments',
        readAt: DateTime.utc(2026, 5, 16, 9),
      ),
      _notification(
        uuid: 'notification-3',
        category: 'system',
        status: 'scheduled',
        scheduledFor: DateTime.utc(2026, 5, 17),
        pushReady: true,
      ),
    ]);

    final reloaded = NotificationsLocalDataSource(database: database);
    final unread = await reloaded.notifications(status: 'unread');
    final stats = await reloaded.stats();

    expect(unread.map((item) => item.uuid), ['notification-1']);
    expect(stats.unread, 1);
    expect(stats.scheduled, 1);
    expect(stats.pushReady, 1);
    expect(stats.byCategory['appointments'], 1);
  });

  test(
    'mark read and dismiss update local notification center state',
    () async {
      await local.upsertNotification(_notification(uuid: 'notification-4'));

      await local.markRead('notification-4', readAt: DateTime.utc(2026, 5, 16));
      var stats = await local.stats();
      var items = await local.notifications(status: 'read');

      expect(stats.unread, 0);
      expect(items.single.uuid, 'notification-4');

      await local.dismiss(
        'notification-4',
        dismissedAt: DateTime.utc(2026, 5, 16, 10),
      );
      items = await local.notifications(status: 'dismissed');
      expect(items.single.status, 'dismissed');
    },
  );

  test(
    'remote cache upsert does not overwrite protected local state',
    () async {
      await local.upsertNotification(
        _notification(
          uuid: 'notification-5',
          title: 'Local state',
        ).copyWith(syncStatus: 'pendingUpdate'),
      );

      await local.upsertNotification(
        _notification(uuid: 'notification-5', title: 'Server state'),
      );

      final saved = await local.notifications(status: 'all');
      expect(saved.single.title, 'Local state');
      expect(saved.single.syncStatus, 'pendingUpdate');
    },
  );
}

AppNotificationModel _notification({
  required String uuid,
  String title = 'Notification',
  String category = 'system',
  String status = 'delivered',
  DateTime? readAt,
  DateTime? scheduledFor,
  bool pushReady = false,
}) {
  return AppNotificationModel(
    uuid: uuid,
    type: 'system.info',
    category: category,
    priority: 'normal',
    status: status,
    channel: 'in_app',
    title: title,
    body: 'Body',
    scheduledFor: scheduledFor,
    deliveredAt: status == 'delivered' ? DateTime.utc(2026, 5, 16, 8) : null,
    readAt: readAt,
    pushReady: pushReady,
    createdAt: DateTime.utc(2026, 5, 16, 8),
    updatedAt: DateTime.utc(2026, 5, 16, 8),
  );
}
