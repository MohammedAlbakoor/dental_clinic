import '../../../../core/api/api_client.dart';
import '../../../../core/api/endpoints.dart';
import '../models/settings_models.dart';

class SettingsRemoteDataSource {
  const SettingsRemoteDataSource(this._apiClient);

  final ApiClient _apiClient;

  Future<SettingsBundleModel> settings({
    String? category,
    String? scopeType,
    int branchId = 1,
  }) async {
    final response = await _apiClient.get<SettingsBundleModel>(
      ApiEndpoints.settings,
      queryParameters: {
        'branch_id': branchId,
        if (category != null && category.isNotEmpty) 'category': category,
        if (scopeType != null && scopeType.isNotEmpty) 'scope_type': scopeType,
      },
      decoder: (json) => SettingsBundleModel.fromJson(_asMap(json)),
    );
    return response.data ??
        const SettingsBundleModel(
          categories: [],
          settings: [],
          effective: {},
          schema: {},
        );
  }

  Future<Map<String, SettingsCategorySchema>> schema() async {
    final response = await _apiClient.get<Map<String, SettingsCategorySchema>>(
      ApiEndpoints.settingsSchema,
      decoder: (json) {
        final map = _asMap(json);
        return {
          for (final entry in map.entries)
            entry.key: SettingsCategorySchema.fromJson(
              Map<String, dynamic>.from(entry.value as Map),
            ),
        };
      },
    );
    return response.data ?? const {};
  }

  Future<List<EnterpriseSettingModel>> updateSettings(
    List<EnterpriseSettingModel> settings,
  ) async {
    final response = await _apiClient.put<List<EnterpriseSettingModel>>(
      ApiEndpoints.settings,
      data: {'settings': settings.map((item) => item.toUpdateJson()).toList()},
      decoder: (json) => decodeList(json, EnterpriseSettingModel.fromJson),
    );
    return response.data ?? const [];
  }

  Map<String, dynamic> _asMap(Object? json) {
    if (json is Map<String, dynamic>) return json;
    if (json is Map) return Map<String, dynamic>.from(json);
    return const {};
  }
}
