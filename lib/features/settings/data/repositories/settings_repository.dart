import '../../../../core/api/api_exception.dart';
import '../datasources/settings_local_cache.dart';
import '../datasources/settings_remote_data_source.dart';
import '../models/settings_models.dart';

class SettingsRepository {
  const SettingsRepository({
    required SettingsRemoteDataSource remote,
    required SettingsLocalCache local,
  }) : _remote = remote,
       _local = local;

  final SettingsRemoteDataSource _remote;
  final SettingsLocalCache _local;

  Future<SettingsBundleModel> settings({
    String? category,
    String? scopeType,
    int branchId = 1,
  }) async {
    try {
      final bundle = await _remote.settings(
        category: category,
        scopeType: scopeType,
        branchId: branchId,
      );
      await _local.upsertMany(bundle.settings);
      return bundle;
    } on ApiException catch (error) {
      if (error.statusCode != null) rethrow;
      return _local.bundle(category: category);
    } catch (_) {
      return _local.bundle(category: category);
    }
  }

  Future<List<EnterpriseSettingModel>> updateSettings(
    List<EnterpriseSettingModel> settings,
  ) async {
    try {
      final updated = await _remote.updateSettings(settings);
      await _local.upsertMany(updated);
      return updated;
    } on ApiException catch (error) {
      if (error.statusCode != null) rethrow;
      throw const ApiException(
        message: 'Settings changes require a backend connection.',
      );
    } catch (_) {
      throw const ApiException(
        message: 'Settings changes require a backend connection.',
      );
    }
  }
}
