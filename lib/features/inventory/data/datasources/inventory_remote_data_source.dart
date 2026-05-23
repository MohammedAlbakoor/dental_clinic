import '../../../../core/api/api_client.dart';
import '../../../../core/api/api_exception.dart';
import '../../../../core/api/endpoints.dart';
import '../models/inventory_models.dart';

class InventoryRemoteDataSource {
  const InventoryRemoteDataSource(this._apiClient);

  final ApiClient _apiClient;

  Future<InventoryDashboardModel> dashboard({int? branchId}) async {
    final response = await _apiClient.get<InventoryDashboardModel>(
      ApiEndpoints.inventoryDashboard,
      queryParameters: _branchQuery(branchId),
      decoder: (json) => InventoryDashboardModel.fromJson(_asMap(json)),
    );
    return response.data ?? const InventoryDashboardModel();
  }

  Future<List<InventoryCategoryModel>> categories() async {
    final response = await _apiClient.get<List<InventoryCategoryModel>>(
      ApiEndpoints.inventoryCategories,
      decoder: (json) => _decodeList(json, InventoryCategoryModel.fromJson),
    );
    return response.data ?? const [];
  }

  Future<List<InventoryItemModel>> items({
    bool lowStock = false,
    bool expiring = false,
    int? branchId,
    String? search,
  }) async {
    final query = <String, dynamic>{
      if (lowStock) 'low_stock': true,
      if (expiring) 'expiring': true,
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
    };
    if (branchId != null) query['branch_id'] = branchId;
    final response = await _apiClient.get<List<InventoryItemModel>>(
      ApiEndpoints.inventoryItems,
      queryParameters: query,
      decoder: (json) => _decodeList(json, InventoryItemModel.fromJson),
    );
    return response.data ?? const [];
  }

  Future<InventoryItemModel> item(String uuid) async {
    final response = await _apiClient.get<InventoryItemModel>(
      ApiEndpoints.inventoryItem(uuid),
      decoder: (json) => InventoryItemModel.fromJson(_asMap(json)),
    );
    return response.data ??
        (throw const ApiException(message: 'Inventory item not found.'));
  }

  Future<InventoryItemModel> createItem(InventoryItemModel item) async {
    final response = await _apiClient.post<InventoryItemModel>(
      ApiEndpoints.inventoryItems,
      data: item.toPayload(),
      decoder: (json) => InventoryItemModel.fromJson(_asMap(json)),
    );
    return response.data!;
  }

  Future<InventoryItemModel> updateItem(InventoryItemModel item) async {
    final response = await _apiClient.put<InventoryItemModel>(
      ApiEndpoints.inventoryItem(item.uuid),
      data: item.toPayload(includeSyncVersion: true),
      decoder: (json) => InventoryItemModel.fromJson(_asMap(json)),
    );
    return response.data!;
  }

  Future<void> deleteItem(String uuid) async {
    await _apiClient.delete<void>(
      ApiEndpoints.inventoryItem(uuid),
      decoder: (_) {},
    );
  }

  Future<InventoryItemModel> adjustStock(
    String uuid, {
    required double quantityChange,
    required String reason,
    String? notes,
  }) async {
    final response = await _apiClient.post<InventoryItemModel>(
      ApiEndpoints.inventoryItemAdjustments(uuid),
      data: {
        'quantity_change': quantityChange,
        'reason': reason,
        'notes': notes,
      },
      decoder: (json) => InventoryItemModel.fromJson(_asMap(json)),
    );
    return response.data!;
  }

  Future<InventoryItemModel> transferStock(
    String uuid, {
    required int fromBranchId,
    required int toBranchId,
    required double quantity,
    String? notes,
  }) async {
    final response = await _apiClient.post<InventoryItemModel>(
      ApiEndpoints.inventoryItemTransfers(uuid),
      data: {
        'from_branch_id': fromBranchId,
        'to_branch_id': toBranchId,
        'quantity': quantity,
        'notes': notes,
      },
      decoder: (json) => InventoryItemModel.fromJson(_asMap(json)),
    );
    return response.data!;
  }

  Future<List<InventoryMovementModel>> movements(
    String uuid, {
    int? perPage,
  }) async {
    final query = <String, dynamic>{};
    if (perPage != null) {
      query['per_page'] = perPage;
    }
    final response = await _apiClient.get<List<InventoryMovementModel>>(
      ApiEndpoints.inventoryItemMovements(uuid),
      queryParameters: query,
      decoder: (json) => _decodeList(json, InventoryMovementModel.fromJson),
    );
    return response.data ?? const [];
  }

  Future<List<SupplierModel>> suppliers({String? search}) async {
    final response = await _apiClient.get<List<SupplierModel>>(
      ApiEndpoints.suppliers,
      queryParameters: {
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      },
      decoder: (json) => _decodeList(json, SupplierModel.fromJson),
    );
    return response.data ?? const [];
  }

  Future<SupplierModel> supplier(String uuid) async {
    final response = await _apiClient.get<SupplierModel>(
      ApiEndpoints.supplier(uuid),
      decoder: (json) => SupplierModel.fromJson(_asMap(json)),
    );
    return response.data ??
        (throw const ApiException(message: 'Supplier not found.'));
  }

  Future<SupplierModel> createSupplier(SupplierModel supplier) async {
    final response = await _apiClient.post<SupplierModel>(
      ApiEndpoints.suppliers,
      data: supplier.toPayload(),
      decoder: (json) => SupplierModel.fromJson(_asMap(json)),
    );
    return response.data!;
  }

  Future<SupplierModel> updateSupplier(SupplierModel supplier) async {
    final response = await _apiClient.put<SupplierModel>(
      ApiEndpoints.supplier(supplier.uuid),
      data: supplier.toPayload(),
      decoder: (json) => SupplierModel.fromJson(_asMap(json)),
    );
    return response.data!;
  }

  Future<SupplierStatementModel> supplierStatement(String supplierUuid) async {
    final response = await _apiClient.get<SupplierStatementModel>(
      ApiEndpoints.supplierStatement(supplierUuid),
      decoder: (json) => SupplierStatementModel.fromJson(_asMap(json)),
    );
    return response.data ??
        (throw const ApiException(message: 'Supplier statement not found.'));
  }

  Future<List<SupplierPaymentModel>> supplierPayments({
    String? supplierUuid,
    String? purchaseUuid,
  }) async {
    final response = await _apiClient.get<List<SupplierPaymentModel>>(
      ApiEndpoints.supplierPayments,
      queryParameters: {
        if (supplierUuid != null && supplierUuid.isNotEmpty)
          'supplier_uuid': supplierUuid,
        if (purchaseUuid != null && purchaseUuid.isNotEmpty)
          'purchase_uuid': purchaseUuid,
      },
      decoder: (json) => _decodeList(json, SupplierPaymentModel.fromJson),
    );
    return response.data ?? const [];
  }

  Future<SupplierPaymentModel> createSupplierPayment(
    SupplierPaymentModel payment,
  ) async {
    final response = await _apiClient.post<SupplierPaymentModel>(
      ApiEndpoints.supplierPayments,
      data: payment.toPayload(),
      decoder: (json) => SupplierPaymentModel.fromJson(_asMap(json)),
    );
    return response.data!;
  }

  Future<SupplierPaymentModel> updateSupplierPayment(
    SupplierPaymentModel payment,
  ) async {
    final response = await _apiClient.put<SupplierPaymentModel>(
      ApiEndpoints.supplierPayment(payment.uuid),
      data: payment.toPayload(includeSyncVersion: true),
      decoder: (json) => SupplierPaymentModel.fromJson(_asMap(json)),
    );
    return response.data!;
  }

  Future<void> deleteSupplierPayment(String uuid, {String? reason}) async {
    await _apiClient.delete<void>(
      ApiEndpoints.supplierPayment(uuid),
      data: {
        if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
      },
      decoder: (_) {},
    );
  }

  Future<List<PurchaseModel>> purchases({
    int? branchId,
    String? search,
    String? status,
    int? perPage,
  }) async {
    final query = <String, dynamic>{
      ..._branchQuery(branchId),
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      if (status != null && status.trim().isNotEmpty) 'status': status.trim(),
    };
    if (perPage != null) {
      query['per_page'] = perPage;
    }
    final response = await _apiClient.get<List<PurchaseModel>>(
      ApiEndpoints.purchases,
      queryParameters: query,
      decoder: (json) => _decodeList(json, PurchaseModel.fromJson),
    );
    return response.data ?? const [];
  }

  Future<PurchaseModel> purchase(String uuid) async {
    final response = await _apiClient.get<PurchaseModel>(
      ApiEndpoints.purchase(uuid),
      decoder: (json) => PurchaseModel.fromJson(_asMap(json)),
    );
    return response.data ??
        (throw const ApiException(message: 'Purchase not found.'));
  }

  Future<PurchaseModel> createPurchase(PurchaseModel purchase) async {
    final response = await _apiClient.post<PurchaseModel>(
      ApiEndpoints.purchases,
      data: purchase.toPayload(),
      decoder: (json) => PurchaseModel.fromJson(_asMap(json)),
    );
    return response.data!;
  }

  Future<PurchaseModel> updatePurchase(PurchaseModel purchase) async {
    final response = await _apiClient.put<PurchaseModel>(
      ApiEndpoints.purchase(purchase.uuid),
      data: purchase.toPayload(includeSyncVersion: true),
      decoder: (json) => PurchaseModel.fromJson(_asMap(json)),
    );
    return response.data!;
  }

  Future<void> deletePurchase(String uuid, {String? reason}) async {
    await _apiClient.delete<void>(
      ApiEndpoints.purchase(uuid),
      data: {
        if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
      },
      decoder: (_) {},
    );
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
