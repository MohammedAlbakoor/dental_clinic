import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/api/endpoints.dart';
import '../../data/models/global_search_result.dart';

const globalSearchMinimumLength = 2;
const _moduleResultLimit = 4;

final globalSearchProvider =
    FutureProvider.family<List<GlobalSearchResult>, String>((ref, rawQuery) {
      final query = rawQuery.trim();
      if (query.length < globalSearchMinimumLength) {
        return Future.value(const []);
      }

      return ref.watch(globalSearchRepositoryProvider).search(query);
    });

final globalSearchRepositoryProvider = Provider<GlobalSearchRepository>((ref) {
  return GlobalSearchRepository(ref.watch(apiClientProvider));
});

class GlobalSearchRepository {
  const GlobalSearchRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<List<GlobalSearchResult>> search(String query) async {
    final response = await _apiClient.get<List<GlobalSearchResult>>(
      ApiEndpoints.globalSearch,
      queryParameters: {'q': query, 'limit': _moduleResultLimit},
      decoder: (json) => _decodeList(json, GlobalSearchResult.fromJson),
    );

    return response.data ?? const [];
  }

  List<T> _decodeList<T>(
    Object? json,
    T Function(Map<String, dynamic>) decoder,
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
