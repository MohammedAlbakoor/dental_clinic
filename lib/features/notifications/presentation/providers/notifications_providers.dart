import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/permissions/permission_keys.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../data/datasources/notifications_local_data_source.dart';
import '../../data/datasources/notifications_remote_data_source.dart';
import '../../data/models/notification_models.dart';
import '../../data/repositories/notifications_repository.dart';

class NotificationsQuery {
  const NotificationsQuery({
    this.status = 'all',
    this.category,
    this.limit = 50,
  });

  final String status;
  final String? category;
  final int limit;

  NotificationsQuery copyWith({
    String? status,
    String? category,
    int? limit,
    bool clearCategory = false,
  }) {
    return NotificationsQuery(
      status: status ?? this.status,
      category: clearCategory ? null : category ?? this.category,
      limit: limit ?? this.limit,
    );
  }
}

class NotificationsQueryNotifier extends Notifier<NotificationsQuery> {
  @override
  NotificationsQuery build() => const NotificationsQuery();

  void setQuery(NotificationsQuery query) {
    state = query;
  }
}

final notificationsQueryProvider =
    NotifierProvider<NotificationsQueryNotifier, NotificationsQuery>(
      NotificationsQueryNotifier.new,
    );

final notificationsRemoteDataSourceProvider =
    Provider<NotificationsRemoteDataSource>((ref) {
      return NotificationsRemoteDataSource(ref.watch(apiClientProvider));
    });

final notificationsLocalDataSourceProvider =
    Provider<NotificationsLocalDataSource>((ref) {
      return NotificationsLocalDataSource();
    });

final notificationsRepositoryProvider = Provider<NotificationsRepository>((
  ref,
) {
  return NotificationsRepository(
    remote: ref.watch(notificationsRemoteDataSourceProvider),
    local: ref.watch(notificationsLocalDataSourceProvider),
  );
});

final notificationStatsProvider = FutureProvider<NotificationStatsModel>((
  ref,
) async {
  final auth = ref.watch(authControllerProvider);
  if (!auth.hasPermission(PermissionKeys.notificationsView)) {
    return const NotificationStatsModel();
  }
  return ref.watch(notificationsRepositoryProvider).stats();
});

final notificationsProvider = FutureProvider<List<AppNotificationModel>>((
  ref,
) async {
  final auth = ref.watch(authControllerProvider);
  if (!auth.hasPermission(PermissionKeys.notificationsView)) {
    return const [];
  }
  final query = ref.watch(notificationsQueryProvider);
  return ref
      .watch(notificationsRepositoryProvider)
      .notifications(
        status: query.status,
        category: query.category,
        limit: query.limit,
      );
});

final recentNotificationsProvider = FutureProvider<List<AppNotificationModel>>((
  ref,
) async {
  final auth = ref.watch(authControllerProvider);
  if (!auth.hasPermission(PermissionKeys.notificationsView)) {
    return const [];
  }
  return ref
      .watch(notificationsRepositoryProvider)
      .notifications(status: 'all', limit: 8);
});

final notificationPreferencesProvider =
    FutureProvider<List<NotificationPreferenceModel>>((ref) async {
      final auth = ref.watch(authControllerProvider);
      if (!auth.hasPermission(PermissionKeys.notificationsView)) {
        return const [];
      }
      return ref.watch(notificationsRepositoryProvider).preferences();
    });

class NotificationActionState {
  const NotificationActionState({this.isSaving = false, this.errorMessage});

  final bool isSaving;
  final String? errorMessage;

  NotificationActionState copyWith({
    bool? isSaving,
    String? errorMessage,
    bool clearError = false,
  }) {
    return NotificationActionState(
      isSaving: isSaving ?? this.isSaving,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }
}

class NotificationActionController extends Notifier<NotificationActionState> {
  @override
  NotificationActionState build() => const NotificationActionState();

  Future<void> markRead(String uuid) async {
    await _run(() => ref.read(notificationsRepositoryProvider).markRead(uuid));
  }

  Future<void> dismiss(String uuid) async {
    await _run(() => ref.read(notificationsRepositoryProvider).dismiss(uuid));
  }

  Future<void> markAllRead() async {
    await _run(() => ref.read(notificationsRepositoryProvider).markAllRead());
  }

  Future<void> create({
    required String title,
    required String category,
    required String body,
    required DateTime scheduledFor,
    String priority = 'normal',
  }) async {
    await _run(
      () => ref
          .read(notificationsRepositoryProvider)
          .create(
            type: 'system.scheduled',
            category: category,
            title: title,
            body: body,
            priority: priority,
            scheduledFor: scheduledFor,
            pushReady: true,
          ),
    );
  }

  Future<void> savePreferences(
    List<NotificationPreferenceModel> preferences,
  ) async {
    await _run(
      () => ref
          .read(notificationsRepositoryProvider)
          .updatePreferences(preferences),
    );
  }

  Future<void> _run(Future<Object?> Function() action) async {
    state = state.copyWith(isSaving: true, clearError: true);
    try {
      await action();
      ref.invalidate(notificationStatsProvider);
      ref.invalidate(notificationsProvider);
      ref.invalidate(recentNotificationsProvider);
      ref.invalidate(notificationPreferencesProvider);
      state = const NotificationActionState();
    } catch (error) {
      state = NotificationActionState(errorMessage: error.toString());
    }
  }
}

final notificationActionControllerProvider =
    NotifierProvider<NotificationActionController, NotificationActionState>(
      NotificationActionController.new,
    );
