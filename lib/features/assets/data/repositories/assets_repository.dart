import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/network/connectivity_service.dart';
import '../datasources/assets_local_data_source.dart';
import '../datasources/assets_remote_data_source.dart';
import '../models/asset_models.dart';

class AssetsRepository {
  const AssetsRepository({
    required AssetsRemoteDataSource remote,
    required AssetsLocalDataSource local,
    required ConnectivityService connectivity,
  }) : _remote = remote,
       _local = local,
       _connectivity = connectivity;

  final AssetsRemoteDataSource _remote;
  final AssetsLocalDataSource _local;
  final ConnectivityService _connectivity;
  static const _uuid = Uuid();

  Future<AssetsDashboardModel> dashboard({int? branchId}) async {
    if (await _isOnline()) {
      try {
        final dashboard = await _remote.dashboard(branchId: branchId);
        final assets = await _remote.assets(branchId: branchId);
        await _local.upsertAssets(assets);
        return dashboard;
      } catch (_) {
        return _localDashboard(branchId: branchId);
      }
    }
    return _localDashboard(branchId: branchId);
  }

  Future<List<AssetModel>> assets({int? branchId}) async {
    if (await _isOnline()) {
      try {
        final assets = await _remote.assets(branchId: branchId);
        await _local.upsertAssets(assets);
        return assets;
      } catch (_) {
        return _local.assets(branchId: branchId);
      }
    }
    return _local.assets(branchId: branchId);
  }

  Future<AssetModel> asset(String uuid) async {
    if (await _isOnline()) {
      try {
        final asset = await _remote.asset(uuid);
        await _local.upsertAssets([asset]);
        return asset;
      } catch (_) {
        final local = await _local.asset(uuid);
        if (local != null) return local;
        rethrow;
      }
    }
    final local = await _local.asset(uuid);
    if (local != null) return local;
    throw StateError('Asset is not cached locally.');
  }

  Future<AssetModel> createAsset(AssetModel asset) async {
    final normalized = asset.uuid.isEmpty ? _copyWithUuid(asset) : asset;
    if (await _isOnline()) {
      try {
        final saved = await _remote.createAsset(normalized);
        await _local.upsertAssets([saved]);
        return saved;
      } catch (_) {
        return _local.savePendingAsset(normalized, operation: 'create');
      }
    }
    return _local.savePendingAsset(normalized, operation: 'create');
  }

  Future<AssetModel> updateAsset(AssetModel asset) async {
    if (await _isOnline()) {
      try {
        final saved = await _remote.updateAsset(asset);
        await _local.upsertAssets([saved]);
        return saved;
      } catch (_) {
        return _local.savePendingAsset(asset, operation: 'update');
      }
    }
    return _local.savePendingAsset(asset, operation: 'update');
  }

  Future<void> deleteAsset(String uuid) async {
    final cached = await _local.asset(uuid);
    if (await _isOnline()) {
      try {
        await _remote.deleteAsset(uuid);
        await _local.deleteSyncedAsset(uuid);
        return;
      } catch (_) {
        if (cached != null) await _local.deletePendingAsset(cached);
        return;
      }
    }
    if (cached != null) await _local.deletePendingAsset(cached);
  }

  Future<AssetMaintenanceModel> scheduleMaintenance(
    String uuid, {
    required DateTime scheduledDate,
    required double cost,
    String? notes,
  }) {
    return _remote.scheduleMaintenance(
      uuid,
      scheduledDate: scheduledDate,
      cost: cost,
      notes: notes,
    );
  }

  Future<AssetsDashboardModel> _localDashboard({int? branchId}) async {
    final assets = await _local.assets(branchId: branchId);
    return AssetsDashboardModel(
      totalAssets: assets.length,
      activeAssets: assets.where((asset) => asset.status == 'active').length,
      maintenanceAssets: assets
          .where((asset) => asset.status == 'maintenance')
          .length,
      brokenAssets: assets.where((asset) => asset.status == 'broken').length,
      maintenanceDue: assets
          .where(
            (asset) => asset.maintenance.any(
              (item) =>
                  item.status == 'scheduled' &&
                  item.scheduledDate.isBefore(DateTime.now()),
            ),
          )
          .length,
      totalValue: assets.fold<double>(0, (sum, asset) => sum + asset.bookValue),
    );
  }

  Future<bool> _isOnline() async {
    try {
      final current = await _connectivity.current();
      return current.isOnline &&
          !current.results.contains(ConnectivityResult.none);
    } catch (_) {
      return false;
    }
  }

  AssetModel _copyWithUuid(AssetModel asset) {
    return AssetModel(
      uuid: _uuid.v4(),
      name: asset.name,
      branchId: asset.branchId,
      categoryCode: asset.categoryCode,
      categoryName: asset.categoryName,
      serialNumber: asset.serialNumber,
      purchaseDate: asset.purchaseDate,
      purchasePrice: asset.purchasePrice,
      supplierUuid: asset.supplierUuid,
      supplierName: asset.supplierName,
      warrantyUntil: asset.warrantyUntil,
      location: asset.location,
      status: asset.status,
      notes: asset.notes,
      annualDepreciation: asset.annualDepreciation,
      bookValue: asset.bookValue,
      maintenance: asset.maintenance,
      syncVersion: asset.syncVersion,
    );
  }
}
