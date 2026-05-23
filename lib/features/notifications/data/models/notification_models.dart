class AppNotificationModel {
  const AppNotificationModel({
    required this.uuid,
    required this.type,
    required this.category,
    required this.priority,
    required this.status,
    required this.channel,
    required this.title,
    this.body,
    this.actorName,
    this.data = const {},
    this.actionUrl,
    this.sourceType,
    this.sourceId,
    this.scheduledFor,
    this.deliveredAt,
    this.readAt,
    this.dismissedAt,
    this.expiresAt,
    this.pushReady = false,
    this.pushPayload = const {},
    this.createdAt,
    this.updatedAt,
    this.syncStatus = 'synced',
    this.syncVersion = 1,
    this.lastSyncedAt,
    this.deletedAt,
    this.deviceId,
  });

  final String uuid;
  final String type;
  final String category;
  final String priority;
  final String status;
  final String channel;
  final String title;
  final String? body;
  final String? actorName;
  final Map<String, dynamic> data;
  final String? actionUrl;
  final String? sourceType;
  final String? sourceId;
  final DateTime? scheduledFor;
  final DateTime? deliveredAt;
  final DateTime? readAt;
  final DateTime? dismissedAt;
  final DateTime? expiresAt;
  final bool pushReady;
  final Map<String, dynamic> pushPayload;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final String syncStatus;
  final int syncVersion;
  final DateTime? lastSyncedAt;
  final DateTime? deletedAt;
  final String? deviceId;

  bool get isUnread => readAt == null && status == 'delivered';
  bool get isScheduled => status == 'scheduled';

  factory AppNotificationModel.fromJson(Map<String, dynamic> json) {
    return AppNotificationModel(
      uuid: json['uuid']?.toString() ?? '',
      type: json['type']?.toString() ?? 'system.info',
      category: json['category']?.toString() ?? 'system',
      priority: json['priority']?.toString() ?? 'normal',
      status: json['status']?.toString() ?? 'delivered',
      channel: json['channel']?.toString() ?? 'in_app',
      title: json['title']?.toString() ?? '',
      body: json['body']?.toString(),
      actorName: json['actor_name']?.toString(),
      data: _map(json['data']),
      actionUrl: json['action_url']?.toString(),
      sourceType: json['source_type']?.toString(),
      sourceId: json['source_id']?.toString(),
      scheduledFor: DateTime.tryParse(json['scheduled_for']?.toString() ?? ''),
      deliveredAt: DateTime.tryParse(json['delivered_at']?.toString() ?? ''),
      readAt: DateTime.tryParse(json['read_at']?.toString() ?? ''),
      dismissedAt: DateTime.tryParse(json['dismissed_at']?.toString() ?? ''),
      expiresAt: DateTime.tryParse(json['expires_at']?.toString() ?? ''),
      pushReady: json['push_ready'] == true,
      pushPayload: _map(json['push_payload']),
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
      updatedAt: DateTime.tryParse(json['updated_at']?.toString() ?? ''),
      syncStatus: json['sync_status']?.toString() ?? 'synced',
      syncVersion: int.tryParse(json['sync_version']?.toString() ?? '') ?? 1,
      lastSyncedAt: DateTime.tryParse(json['last_synced_at']?.toString() ?? ''),
      deletedAt: DateTime.tryParse(json['deleted_at']?.toString() ?? ''),
      deviceId: json['device_id']?.toString(),
    );
  }

  AppNotificationModel copyWith({
    String? status,
    DateTime? readAt,
    DateTime? dismissedAt,
    String? syncStatus,
    int? syncVersion,
    DateTime? lastSyncedAt,
    DateTime? updatedAt,
    DateTime? deletedAt,
    String? deviceId,
  }) {
    return AppNotificationModel(
      uuid: uuid,
      type: type,
      category: category,
      priority: priority,
      status: status ?? this.status,
      channel: channel,
      title: title,
      body: body,
      actorName: actorName,
      data: data,
      actionUrl: actionUrl,
      sourceType: sourceType,
      sourceId: sourceId,
      scheduledFor: scheduledFor,
      deliveredAt: deliveredAt,
      readAt: readAt ?? this.readAt,
      dismissedAt: dismissedAt ?? this.dismissedAt,
      expiresAt: expiresAt,
      pushReady: pushReady,
      pushPayload: pushPayload,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      syncStatus: syncStatus ?? this.syncStatus,
      syncVersion: syncVersion ?? this.syncVersion,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      deviceId: deviceId ?? this.deviceId,
    );
  }

  Map<String, Object?> toJson() => {
    'uuid': uuid,
    'type': type,
    'category': category,
    'priority': priority,
    'status': status,
    'channel': channel,
    'title': title,
    'body': body,
    'actor_name': actorName,
    'data': data,
    'action_url': actionUrl,
    'source_type': sourceType,
    'source_id': sourceId,
    'scheduled_for': scheduledFor?.toIso8601String(),
    'delivered_at': deliveredAt?.toIso8601String(),
    'read_at': readAt?.toIso8601String(),
    'dismissed_at': dismissedAt?.toIso8601String(),
    'expires_at': expiresAt?.toIso8601String(),
    'push_ready': pushReady,
    'push_payload': pushPayload,
    'created_at': createdAt?.toIso8601String(),
    'updated_at': updatedAt?.toIso8601String(),
    'sync_status': syncStatus,
    'sync_version': syncVersion,
    'last_synced_at': lastSyncedAt?.toIso8601String(),
    'deleted_at': deletedAt?.toIso8601String(),
    'device_id': deviceId,
  };
}

class NotificationPreferenceModel {
  const NotificationPreferenceModel({
    required this.category,
    required this.inAppEnabled,
    required this.pushEnabled,
    required this.emailEnabled,
    required this.reminderMinutes,
    this.quietHoursStart,
    this.quietHoursEnd,
    this.metadata = const {},
  });

  final String category;
  final bool inAppEnabled;
  final bool pushEnabled;
  final bool emailEnabled;
  final int reminderMinutes;
  final String? quietHoursStart;
  final String? quietHoursEnd;
  final Map<String, dynamic> metadata;

  NotificationPreferenceModel copyWith({
    bool? inAppEnabled,
    bool? pushEnabled,
    bool? emailEnabled,
    int? reminderMinutes,
    String? quietHoursStart,
    String? quietHoursEnd,
    Map<String, dynamic>? metadata,
  }) {
    return NotificationPreferenceModel(
      category: category,
      inAppEnabled: inAppEnabled ?? this.inAppEnabled,
      pushEnabled: pushEnabled ?? this.pushEnabled,
      emailEnabled: emailEnabled ?? this.emailEnabled,
      reminderMinutes: reminderMinutes ?? this.reminderMinutes,
      quietHoursStart: quietHoursStart ?? this.quietHoursStart,
      quietHoursEnd: quietHoursEnd ?? this.quietHoursEnd,
      metadata: metadata ?? this.metadata,
    );
  }

  factory NotificationPreferenceModel.fromJson(Map<String, dynamic> json) {
    return NotificationPreferenceModel(
      category: json['category']?.toString() ?? 'system',
      inAppEnabled: json['in_app_enabled'] == true,
      pushEnabled: json['push_enabled'] == true,
      emailEnabled: json['email_enabled'] == true,
      reminderMinutes:
          int.tryParse(json['reminder_minutes']?.toString() ?? '') ?? 60,
      quietHoursStart: json['quiet_hours_start']?.toString(),
      quietHoursEnd: json['quiet_hours_end']?.toString(),
      metadata: _map(json['metadata']),
    );
  }

  Map<String, Object?> toJson() => {
    'category': category,
    'in_app_enabled': inAppEnabled,
    'push_enabled': pushEnabled,
    'email_enabled': emailEnabled,
    'reminder_minutes': reminderMinutes,
    'quiet_hours_start': quietHoursStart,
    'quiet_hours_end': quietHoursEnd,
    'metadata': metadata,
  };
}

class NotificationStatsModel {
  const NotificationStatsModel({
    this.unread = 0,
    this.scheduled = 0,
    this.pushReady = 0,
    this.byCategory = const {},
  });

  final int unread;
  final int scheduled;
  final int pushReady;
  final Map<String, int> byCategory;

  factory NotificationStatsModel.fromJson(Map<String, dynamic> json) {
    return NotificationStatsModel(
      unread: int.tryParse(json['unread']?.toString() ?? '') ?? 0,
      scheduled: int.tryParse(json['scheduled']?.toString() ?? '') ?? 0,
      pushReady: int.tryParse(json['push_ready']?.toString() ?? '') ?? 0,
      byCategory: {
        for (final entry in _map(json['by_category']).entries)
          entry.key: int.tryParse(entry.value?.toString() ?? '') ?? 0,
      },
    );
  }
}

Map<String, dynamic> _map(Object? value) {
  if (value is Map<String, dynamic>) {
    return value;
  }
  if (value is Map) {
    return {for (final entry in value.entries) '${entry.key}': entry.value};
  }
  return const {};
}

List<T> decodeList<T>(
  Object? value,
  T Function(Map<String, dynamic> json) decoder,
) {
  if (value is! List) {
    return const [];
  }

  return [
    for (final item in value)
      if (item is Map<String, dynamic>) decoder(item),
  ];
}
