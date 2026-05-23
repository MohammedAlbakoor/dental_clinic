import '../../../../core/api/api_client.dart';
import '../../../../core/api/api_exception.dart';
import '../../../../core/api/endpoints.dart';
import '../models/visit_filters.dart';
import '../models/visit_model.dart';
import '../models/visit_stock_usage_model.dart';

class VisitsRemoteDataSource {
  const VisitsRemoteDataSource(this._apiClient);

  final ApiClient _apiClient;

  Future<List<VisitModel>> list(VisitFilters filters) async {
    final response = await _apiClient.get<List<VisitModel>>(
      ApiEndpoints.visits,
      queryParameters: filters.toQueryParameters(),
      decoder: (json) => _decodeList(json, VisitModel.fromJson),
    );

    return response.data ?? const [];
  }

  Future<VisitModel> get(String uuid) async {
    final response = await _apiClient.get<VisitModel>(
      ApiEndpoints.visit(uuid),
      decoder: (json) => VisitModel.fromJson(_asMap(json)),
    );

    return response.data ??
        (throw const ApiException(message: 'Visit not found.'));
  }

  Future<VisitModel> create(VisitModel visit) async {
    final response = await _apiClient.post<VisitModel>(
      ApiEndpoints.visits,
      data: visit.toPayload(),
      decoder: (json) => VisitModel.fromJson(_asMap(json)),
    );

    return response.data!;
  }

  Future<VisitModel> update(VisitModel visit) async {
    final response = await _apiClient.put<VisitModel>(
      ApiEndpoints.visit(visit.uuid),
      data: visit.toPayload(includeSyncVersion: true),
      decoder: (json) => VisitModel.fromJson(_asMap(json)),
    );

    return response.data!;
  }

  Future<void> delete(VisitModel visit) async {
    await _apiClient.delete<void>(
      ApiEndpoints.visit(visit.uuid),
      decoder: (_) {},
    );
  }

  Future<VisitModel> complete(VisitModel visit) async {
    final response = await _apiClient.post<VisitModel>(
      ApiEndpoints.visitComplete(visit.uuid),
      data: {'sync_version': visit.syncVersion},
      decoder: (json) => VisitModel.fromJson(_asMap(json)),
    );

    return response.data!;
  }

  Future<List<VisitStockUsageModel>> stockUsages(String visitUuid) async {
    final response = await _apiClient.get<List<VisitStockUsageModel>>(
      ApiEndpoints.visitStockUsages(visitUuid),
      decoder: (json) => _decodeList(json, VisitStockUsageModel.fromJson),
    );

    return response.data ?? const [];
  }

  Future<VisitStockUsageModel> createStockUsage(
    String visitUuid,
    VisitStockUsagePayload payload,
  ) async {
    final response = await _apiClient.post<VisitStockUsageModel>(
      ApiEndpoints.visitStockUsages(visitUuid),
      data: payload.toJson(),
      decoder: (json) => VisitStockUsageModel.fromJson(_asMap(json)),
    );

    return response.data!;
  }

  static Map<String, dynamic> _asMap(Object? json) {
    if (json is Map<String, dynamic>) {
      return json;
    }

    return const {};
  }

  static List<T> _decodeList<T>(
    Object? json,
    T Function(Map<String, dynamic> item) decoder,
  ) {
    if (json is! List) {
      return const [];
    }

    return [
      for (final item in json)
        if (item is Map<String, dynamic>) decoder(item),
    ];
  }
}
