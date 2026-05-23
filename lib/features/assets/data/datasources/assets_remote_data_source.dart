import '../../../../core/api/api_client.dart';
import '../../../../core/api/api_exception.dart';
import '../../../../core/api/endpoints.dart';
import '../models/asset_models.dart';

class AssetsRemoteDataSource {
  const AssetsRemoteDataSource(this._apiClient);

  final ApiClient _apiClient;

  Future<AssetsDashboardModel> dashboard({int? branchId}) async {
    final response = await _apiClient.get<AssetsDashboardModel>(
      ApiEndpoints.assetsDashboard,
      queryParameters: _branchQuery(branchId),
      decoder: (json) => AssetsDashboardModel.fromJson(_asMap(json)),
    );
    return response.data ?? const AssetsDashboardModel();
  }

  Future<List<AssetModel>> assets({int? branchId}) async {
    final response = await _apiClient.get<List<AssetModel>>(
      ApiEndpoints.assets,
      queryParameters: _branchQuery(branchId),
      decoder: (json) => _decodeList(json, AssetModel.fromJson),
    );
    return response.data ?? const [];
  }

  Future<AssetModel> asset(String uuid) async {
    final response = await _apiClient.get<AssetModel>(
      ApiEndpoints.asset(uuid),
      decoder: (json) => AssetModel.fromJson(_asMap(json)),
    );
    return response.data ??
        (throw const ApiException(message: 'Asset not found.'));
  }

  Future<AssetModel> createAsset(AssetModel asset) async {
    final response = await _apiClient.post<AssetModel>(
      ApiEndpoints.assets,
      data: asset.toPayload(),
      decoder: (json) => AssetModel.fromJson(_asMap(json)),
    );
    return response.data!;
  }

  Future<AssetModel> updateAsset(AssetModel asset) async {
    final response = await _apiClient.put<AssetModel>(
      ApiEndpoints.asset(asset.uuid),
      data: asset.toPayload(includeSyncVersion: true),
      decoder: (json) => AssetModel.fromJson(_asMap(json)),
    );
    return response.data!;
  }

  Future<void> deleteAsset(String uuid) async {
    await _apiClient.delete<void>(ApiEndpoints.asset(uuid), decoder: (_) {});
  }

  Future<AssetMaintenanceModel> scheduleMaintenance(
    String uuid, {
    required DateTime scheduledDate,
    required double cost,
    String? notes,
  }) async {
    final response = await _apiClient.post<AssetMaintenanceModel>(
      ApiEndpoints.assetMaintenance(uuid),
      data: {
        'scheduled_date': scheduledDate.toIso8601String(),
        'cost': cost,
        'status': 'scheduled',
        'notes': notes,
      },
      decoder: (json) => AssetMaintenanceModel.fromJson(_asMap(json)),
    );
    return response.data!;
  }

  static Map<String, dynamic> _asMap(Object? json) {
    if (json is Map<String, dynamic>) return json;
    return const {};
  }

  static Map<String, dynamic> _branchQuery(int? branchId) {
    final query = <String, dynamic>{};
    if (branchId != null) query['branch_id'] = branchId;
    return query;
  }

  static List<T> _decodeList<T>(
    Object? json,
    T Function(Map<String, dynamic> item) decoder,
  ) {
    if (json is! List) return const [];
    return [
      for (final item in json)
        if (item is Map<String, dynamic>) decoder(item),
    ];
  }
}
