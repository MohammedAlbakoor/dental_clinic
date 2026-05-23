import '../../../../core/api/api_client.dart';
import '../../../../core/api/endpoints.dart';
import '../models/notification_models.dart';

class NotificationsRemoteDataSource {
  const NotificationsRemoteDataSource(this._apiClient);

  final ApiClient _apiClient;

  Future<List<AppNotificationModel>> notifications({
    String status = 'all',
    String? category,
    int limit = 50,
  }) async {
    final response = await _apiClient.get<List<AppNotificationModel>>(
      ApiEndpoints.notifications,
      queryParameters: {
        'status': status,
        'limit': limit,
        if (category != null && category.isNotEmpty) 'category': category,
      },
      decoder: (json) => decodeList(json, AppNotificationModel.fromJson),
    );
    return response.data ?? const [];
  }

  Future<NotificationStatsModel> stats() async {
    final response = await _apiClient.get<NotificationStatsModel>(
      ApiEndpoints.notificationStats,
      decoder: (json) => NotificationStatsModel.fromJson(_asMap(json)),
    );
    return response.data ?? const NotificationStatsModel();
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
    final response = await _apiClient.post<AppNotificationModel>(
      ApiEndpoints.notifications,
      data: {
        'type': type,
        'category': category,
        'title': title,
        'body': body,
        'priority': priority,
        'action_url': actionUrl,
        'scheduled_for': scheduledFor?.toIso8601String(),
        'push_ready': pushReady,
      },
      decoder: (json) => AppNotificationModel.fromJson(_asMap(json)),
    );
    return response.data!;
  }

  Future<AppNotificationModel> markRead(String uuid) async {
    final response = await _apiClient.post<AppNotificationModel>(
      ApiEndpoints.notificationRead(uuid),
      decoder: (json) => AppNotificationModel.fromJson(_asMap(json)),
    );
    return response.data!;
  }

  Future<AppNotificationModel> dismiss(String uuid) async {
    final response = await _apiClient.post<AppNotificationModel>(
      ApiEndpoints.notificationDismiss(uuid),
      decoder: (json) => AppNotificationModel.fromJson(_asMap(json)),
    );
    return response.data!;
  }

  Future<void> markAllRead() async {
    await _apiClient.post<Object?>(ApiEndpoints.notificationReadAll);
  }

  Future<List<NotificationPreferenceModel>> preferences() async {
    final response = await _apiClient.get<List<NotificationPreferenceModel>>(
      ApiEndpoints.notificationPreferences,
      decoder: (json) => decodeList(json, NotificationPreferenceModel.fromJson),
    );
    return response.data ?? const [];
  }

  Future<List<NotificationPreferenceModel>> updatePreferences(
    List<NotificationPreferenceModel> preferences,
  ) async {
    final response = await _apiClient.put<List<NotificationPreferenceModel>>(
      ApiEndpoints.notificationPreferences,
      data: {'preferences': preferences.map((item) => item.toJson()).toList()},
      decoder: (json) => decodeList(json, NotificationPreferenceModel.fromJson),
    );
    return response.data ?? const [];
  }

  Map<String, dynamic> _asMap(Object? json) {
    if (json is Map<String, dynamic>) return json;
    return const {};
  }
}
