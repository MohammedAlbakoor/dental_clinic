import '../../../../core/database/database.dart';
import '../models/asset_models.dart';

class AssetsLocalDataSource {
  AssetsLocalDataSource({OfflineEntityCache? cache})
    : _cache = cache ?? OfflineEntityCache();

  final OfflineEntityCache _cache;

  Future<void> upsertAssets(List<AssetModel> assets) {
    return _cache.upsertSynced(
      DatabaseTables.assets,
      assets.map((asset) => asset.toJsonPayload()),
      rowForPayload: _assetRow,
    );
  }

  Future<List<AssetModel>> assets({int? branchId}) async {
    final payloads = await _cache.payloads(
      DatabaseTables.assets,
      where: branchId == null ? null : 'branch_id = $branchId',
      orderBy: 'name ASC',
    );
    return payloads.map(AssetModel.fromJson).toList();
  }

  Future<AssetModel?> asset(String uuid) async {
    final payload = await _cache.payload(DatabaseTables.assets, uuid);
    return payload == null ? null : AssetModel.fromJson(payload);
  }

  Future<AssetModel> savePendingAsset(
    AssetModel asset, {
    required String operation,
  }) async {
    final payload = asset.toJsonPayload();
    await _cache.upsertQueued(
      DatabaseTables.assets,
      asset.uuid,
      operation: operation,
      payload: payload,
      row: _assetRow(payload),
      version: asset.syncVersion,
    );
    return asset;
  }

  Future<void> deletePendingAsset(AssetModel asset) {
    return _cache.upsertQueued(
      DatabaseTables.assets,
      asset.uuid,
      operation: 'delete',
      payload: asset.toJsonPayload(),
      row: _assetRow(asset.toJsonPayload()),
      version: asset.syncVersion,
    );
  }

  Future<void> deleteSyncedAsset(String uuid) {
    return _cache.deleteSynced(DatabaseTables.assets, uuid);
  }

  Map<String, Object?> _assetRow(Map<String, dynamic> payload) => {
    'id': _int(payload['id']),
    'branch_id': _int(payload['branch_id']),
    'category_code': payload['category_code']?.toString(),
    'name': payload['name']?.toString() ?? '',
    'serial_number': payload['serial_number']?.toString(),
    'supplier_uuid': payload['supplier_uuid']?.toString(),
    'location': payload['location']?.toString(),
    'status': payload['status']?.toString() ?? 'active',
    'purchase_date': payload['purchase_date']?.toString(),
    'purchase_price': _double(payload['purchase_price']),
  };

  int? _int(Object? value) =>
      value is int ? value : int.tryParse(value?.toString() ?? '');

  double _double(Object? value) => value is num
      ? value.toDouble()
      : double.tryParse(value?.toString() ?? '') ?? 0;
}

extension AssetLocalPayloads on AssetModel {
  Map<String, dynamic> toJsonPayload() => {
    'uuid': uuid,
    'id': id,
    ...toPayload(includeSyncVersion: true),
    'category_name': categoryName,
    'supplier_name': supplierName,
    'annual_depreciation': annualDepreciation,
    'book_value': bookValue,
    'maintenance': maintenance
        .map(
          (item) => {
            'uuid': item.uuid,
            'scheduled_date': item.scheduledDate.toIso8601String(),
            'completed_date': item.completedDate?.toIso8601String(),
            'cost': item.cost,
            'status': item.status,
            'notes': item.notes,
          },
        )
        .toList(),
    'sync_version': syncVersion,
  };
}
