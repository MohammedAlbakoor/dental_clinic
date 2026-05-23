import 'dart:convert';

class EnterpriseSettingModel {
  const EnterpriseSettingModel({
    required this.uuid,
    required this.category,
    required this.key,
    required this.scopeType,
    required this.scopeKey,
    required this.value,
    required this.valueType,
    required this.label,
    this.clinicId,
    this.branchId,
    this.userUuid,
    this.description,
    this.isSensitive = false,
    this.isOverridable = true,
    this.syncStatus = 'synced',
    this.syncVersion = 1,
    this.lastSyncedAt,
    this.deviceId,
    this.createdAt,
    this.updatedAt,
    this.deletedAt,
  });

  final String uuid;
  final String category;
  final String key;
  final String scopeType;
  final String scopeKey;
  final int? clinicId;
  final int? branchId;
  final String? userUuid;
  final Object? value;
  final String valueType;
  final String label;
  final String? description;
  final bool isSensitive;
  final bool isOverridable;
  final String syncStatus;
  final int syncVersion;
  final DateTime? lastSyncedAt;
  final String? deviceId;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? deletedAt;

  factory EnterpriseSettingModel.fromJson(Map<String, dynamic> json) {
    return EnterpriseSettingModel(
      uuid: json['uuid']?.toString() ?? '',
      category: json['category']?.toString() ?? '',
      key: json['key']?.toString() ?? '',
      scopeType: json['scope_type']?.toString() ?? 'clinic',
      scopeKey: json['scope_key']?.toString() ?? '',
      clinicId: _intOrNull(json['clinic_id']),
      branchId: _intOrNull(json['branch_id']),
      userUuid: json['user_uuid']?.toString(),
      value: json['value'],
      valueType: json['value_type']?.toString() ?? 'json',
      label: json['label']?.toString() ?? '',
      description: json['description']?.toString(),
      isSensitive: json['is_sensitive'] == true,
      isOverridable: json['is_overridable'] != false,
      syncStatus: json['sync_status']?.toString() ?? 'synced',
      syncVersion: _intOrNull(json['sync_version']) ?? 1,
      lastSyncedAt: _dateOrNull(json['last_synced_at']),
      deviceId: json['device_id']?.toString(),
      createdAt: _dateOrNull(json['created_at']),
      updatedAt: _dateOrNull(json['updated_at']),
      deletedAt: _dateOrNull(json['deleted_at']),
    );
  }

  factory EnterpriseSettingModel.fromCacheRow(Map<String, Object?> row) {
    final payload =
        jsonDecode(row['payload']?.toString() ?? '{}') as Map<String, dynamic>;
    return EnterpriseSettingModel.fromJson(payload).copyWith(
      syncStatus: row['sync_status']?.toString(),
      syncVersion: _intOrNull(row['version']),
      deviceId: row['device_id']?.toString(),
      lastSyncedAt: _dateOrNull(row['last_synced_at']),
      deletedAt: _dateOrNull(row['deleted_at']),
    );
  }

  EnterpriseSettingModel copyWith({
    Object? value = _sentinel,
    String? syncStatus,
    int? syncVersion,
    DateTime? lastSyncedAt,
    String? deviceId,
    DateTime? updatedAt,
    DateTime? deletedAt,
  }) {
    return EnterpriseSettingModel(
      uuid: uuid,
      category: category,
      key: key,
      scopeType: scopeType,
      scopeKey: scopeKey,
      clinicId: clinicId,
      branchId: branchId,
      userUuid: userUuid,
      value: identical(value, _sentinel) ? this.value : value,
      valueType: valueType,
      label: label,
      description: description,
      isSensitive: isSensitive,
      isOverridable: isOverridable,
      syncStatus: syncStatus ?? this.syncStatus,
      syncVersion: syncVersion ?? this.syncVersion,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      deviceId: deviceId ?? this.deviceId,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'uuid': uuid,
      'category': category,
      'key': key,
      'scope_type': scopeType,
      'scope_key': scopeKey,
      'clinic_id': clinicId,
      'branch_id': branchId,
      'user_uuid': userUuid,
      'value': value,
      'value_type': valueType,
      'label': label,
      'description': description,
      'is_sensitive': isSensitive,
      'is_overridable': isOverridable,
      'sync_status': syncStatus,
      'sync_version': syncVersion,
      'last_synced_at': lastSyncedAt?.toIso8601String(),
      'device_id': deviceId,
      'created_at': createdAt?.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
      'deleted_at': deletedAt?.toIso8601String(),
    };
  }

  Map<String, Object?> toUpdateJson() {
    return {
      'category': category,
      'key': key,
      'scope_type': scopeType,
      'branch_id': branchId,
      'user_uuid': userUuid,
      'value': value,
    };
  }

  Map<String, Object?> toSyncPayload() {
    return {
      'uuid': uuid,
      'category': category,
      'key': key,
      'scope_type': scopeType,
      'scope_key': scopeKey,
      'clinic_id': clinicId,
      'branch_id': branchId,
      'user_uuid': userUuid,
      'value': value,
      'value_type': valueType,
      'label': label,
      'description': description,
      'is_sensitive': isSensitive,
      'is_overridable': isOverridable,
      'sync_status': syncStatus,
      'sync_version': syncVersion,
      'last_synced_at': lastSyncedAt?.toIso8601String(),
      'device_id': deviceId,
    };
  }
}

class SettingsCategorySchema {
  const SettingsCategorySchema({
    required this.category,
    required this.canView,
    required this.canManage,
    required this.settings,
  });

  final String category;
  final bool canView;
  final bool canManage;
  final List<SettingDefinitionModel> settings;

  factory SettingsCategorySchema.fromJson(Map<String, dynamic> json) {
    return SettingsCategorySchema(
      category: json['category']?.toString() ?? '',
      canView: json['can_view'] == true,
      canManage: json['can_manage'] == true,
      settings: decodeList(json['settings'], SettingDefinitionModel.fromJson),
    );
  }
}

class SettingDefinitionModel {
  const SettingDefinitionModel({
    required this.key,
    required this.label,
    required this.valueType,
    required this.scopeType,
    this.description,
    this.defaultValue,
    this.options = const [],
    this.min,
    this.max,
    this.pattern,
    this.isSensitive = false,
    this.isOverridable = true,
  });

  final String key;
  final String label;
  final String? description;
  final String valueType;
  final String scopeType;
  final Object? defaultValue;
  final List<Object?> options;
  final num? min;
  final num? max;
  final String? pattern;
  final bool isSensitive;
  final bool isOverridable;

  factory SettingDefinitionModel.fromJson(Map<String, dynamic> json) {
    return SettingDefinitionModel(
      key: json['key']?.toString() ?? '',
      label: json['label']?.toString() ?? '',
      description: json['description']?.toString(),
      valueType: json['value_type']?.toString() ?? 'json',
      scopeType: json['scope_type']?.toString() ?? 'clinic',
      defaultValue: json['default'],
      options: (json['options'] as List? ?? const []).toList(),
      min: _numOrNull(json['min']),
      max: _numOrNull(json['max']),
      pattern: json['pattern']?.toString(),
      isSensitive: json['is_sensitive'] == true,
      isOverridable: json['is_overridable'] != false,
    );
  }
}

class SettingsBundleModel {
  const SettingsBundleModel({
    required this.categories,
    required this.settings,
    required this.effective,
    required this.schema,
    this.fromCache = false,
  });

  final List<String> categories;
  final List<EnterpriseSettingModel> settings;
  final Map<String, Map<String, Object?>> effective;
  final Map<String, SettingsCategorySchema> schema;
  final bool fromCache;

  factory SettingsBundleModel.fromJson(Map<String, dynamic> json) {
    return SettingsBundleModel(
      categories: [
        for (final category in (json['categories'] as List? ?? const []))
          category.toString(),
      ],
      settings: decodeList(json['settings'], EnterpriseSettingModel.fromJson),
      effective: _decodeEffective(json['effective']),
      schema: _decodeSchema(json['schema']),
    );
  }

  factory SettingsBundleModel.fromSettings(
    List<EnterpriseSettingModel> settings, {
    bool fromCache = true,
  }) {
    final effective = <String, Map<String, Object?>>{};
    for (final setting in settings) {
      effective.putIfAbsent(setting.category, () => {})[setting.key] =
          setting.value;
    }
    return SettingsBundleModel(
      categories: effective.keys.toList()..sort(),
      settings: settings,
      effective: effective,
      schema: const {},
      fromCache: fromCache,
    );
  }

  SettingsBundleModel copyWith({bool? fromCache}) {
    return SettingsBundleModel(
      categories: categories,
      settings: settings,
      effective: effective,
      schema: schema,
      fromCache: fromCache ?? this.fromCache,
    );
  }
}

const Object _sentinel = Object();

int? _intOrNull(Object? value) {
  if (value is int) return value;
  return int.tryParse(value?.toString() ?? '');
}

num? _numOrNull(Object? value) {
  if (value is num) return value;
  return num.tryParse(value?.toString() ?? '');
}

DateTime? _dateOrNull(Object? value) {
  return DateTime.tryParse(value?.toString() ?? '');
}

Map<String, Map<String, Object?>> _decodeEffective(Object? value) {
  if (value is! Map) return const {};
  return {
    for (final entry in value.entries)
      entry.key.toString(): {
        if (entry.value is Map)
          for (final setting in (entry.value as Map).entries)
            setting.key.toString(): setting.value,
      },
  };
}

Map<String, SettingsCategorySchema> _decodeSchema(Object? value) {
  if (value is! Map) return const {};
  return {
    for (final entry in value.entries)
      entry.key.toString(): SettingsCategorySchema.fromJson(
        Map<String, dynamic>.from(entry.value as Map),
      ),
  };
}

List<T> decodeList<T>(Object? json, T Function(Map<String, dynamic>) decoder) {
  if (json is! List) return const [];
  return json
      .whereType<Map>()
      .map((item) => decoder(Map<String, dynamic>.from(item)))
      .toList();
}
