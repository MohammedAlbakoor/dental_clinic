import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/network/connectivity_service.dart';
import '../../../../core/permissions/permission_keys.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../branches/presentation/providers/branch_context_provider.dart';
import '../../data/datasources/assets_local_data_source.dart';
import '../../data/datasources/assets_remote_data_source.dart';
import '../../data/models/asset_models.dart';
import '../../data/repositories/assets_repository.dart';

final assetsRemoteDataSourceProvider = Provider<AssetsRemoteDataSource>((ref) {
  return AssetsRemoteDataSource(ref.watch(apiClientProvider));
});

final assetsLocalDataSourceProvider = Provider<AssetsLocalDataSource>((ref) {
  return AssetsLocalDataSource();
});

final assetsRepositoryProvider = Provider<AssetsRepository>((ref) {
  return AssetsRepository(
    remote: ref.watch(assetsRemoteDataSourceProvider),
    local: ref.watch(assetsLocalDataSourceProvider),
    connectivity: ref.watch(connectivityServiceProvider),
  );
});

final assetsDashboardProvider = FutureProvider<AssetsDashboardModel>((
  ref,
) async {
  final auth = ref.watch(authControllerProvider);
  if (!auth.hasPermission(PermissionKeys.assetsView)) {
    return const AssetsDashboardModel();
  }
  final branchId = await ref.watch(selectedBranchIdProvider.future);
  return ref.watch(assetsRepositoryProvider).dashboard(branchId: branchId);
});

final assetsProvider = FutureProvider<List<AssetModel>>((ref) async {
  final auth = ref.watch(authControllerProvider);
  if (!auth.hasPermission(PermissionKeys.assetsView)) return const [];
  final branchId = await ref.watch(selectedBranchIdProvider.future);
  return ref.watch(assetsRepositoryProvider).assets(branchId: branchId);
});

final assetDetailsProvider = FutureProvider.family<AssetModel?, String>((
  ref,
  uuid,
) async {
  final auth = ref.watch(authControllerProvider);
  if (!auth.hasPermission(PermissionKeys.assetsView)) return null;
  return ref.watch(assetsRepositoryProvider).asset(uuid);
});

class AssetsActionState {
  const AssetsActionState({this.isSaving = false, this.errorMessage});

  final bool isSaving;
  final String? errorMessage;
}

class AssetsActionController extends Notifier<AssetsActionState> {
  @override
  AssetsActionState build() => const AssetsActionState();

  Future<AssetModel?> createAsset(AssetModel asset) async {
    state = const AssetsActionState(isSaving: true);
    try {
      final saved = await ref.read(assetsRepositoryProvider).createAsset(asset);
      _refresh(saved.uuid);
      state = const AssetsActionState();
      return saved;
    } catch (error) {
      state = AssetsActionState(errorMessage: error.toString());
      return null;
    }
  }

  Future<AssetModel?> updateAsset(AssetModel asset) async {
    state = const AssetsActionState(isSaving: true);
    try {
      final saved = await ref.read(assetsRepositoryProvider).updateAsset(asset);
      _refresh(saved.uuid);
      state = const AssetsActionState();
      return saved;
    } catch (error) {
      state = AssetsActionState(errorMessage: error.toString());
      return null;
    }
  }

  Future<bool> deleteAsset(AssetModel asset) async {
    state = const AssetsActionState(isSaving: true);
    try {
      await ref.read(assetsRepositoryProvider).deleteAsset(asset.uuid);
      _refresh(asset.uuid);
      state = const AssetsActionState();
      return true;
    } catch (error) {
      state = AssetsActionState(errorMessage: error.toString());
      return false;
    }
  }

  Future<AssetMaintenanceModel?> scheduleMaintenance(
    String uuid, {
    required DateTime scheduledDate,
    required double cost,
    String? notes,
  }) async {
    state = const AssetsActionState(isSaving: true);
    try {
      final saved = await ref
          .read(assetsRepositoryProvider)
          .scheduleMaintenance(
            uuid,
            scheduledDate: scheduledDate,
            cost: cost,
            notes: notes,
          );
      _refresh(uuid);
      state = const AssetsActionState();
      return saved;
    } catch (error) {
      state = AssetsActionState(errorMessage: error.toString());
      return null;
    }
  }

  void _refresh(String uuid) {
    ref.invalidate(assetsProvider);
    ref.invalidate(assetsDashboardProvider);
    ref.invalidate(assetDetailsProvider(uuid));
  }
}

final assetsActionControllerProvider =
    NotifierProvider<AssetsActionController, AssetsActionState>(
      AssetsActionController.new,
    );
