import '../../../../core/api/api_client.dart';
import '../../../../core/api/endpoints.dart';
import '../models/branch_model.dart';

class BranchesRemoteDataSource {
  const BranchesRemoteDataSource(this._apiClient);

  final ApiClient _apiClient;

  Future<List<BranchModel>> branches({String? search}) async {
    final response = await _apiClient.get<List<BranchModel>>(
      ApiEndpoints.branches,
      queryParameters: {
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      },
      decoder: (json) {
        if (json is! List) return const [];
        return [
          for (final item in json)
            if (item is Map<String, dynamic>) BranchModel.fromJson(item),
        ];
      },
    );
    return response.data ?? const [];
  }

  Future<BranchModel> createBranch(BranchModel branch) async {
    final response = await _apiClient.post<BranchModel>(
      ApiEndpoints.branches,
      data: branch.toCreatePayload(),
      decoder: (json) {
        if (json is Map<String, dynamic>) return BranchModel.fromJson(json);
        return const BranchModel(
          id: 0,
          uuid: '',
          name: '',
          code: '',
          status: 'inactive',
        );
      },
    );
    return response.data!;
  }
}
