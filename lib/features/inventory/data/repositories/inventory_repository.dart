import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/network/connectivity_service.dart';
import '../datasources/inventory_local_data_source.dart';
import '../datasources/inventory_remote_data_source.dart';
import '../models/inventory_models.dart';

class InventoryRepository {
  const InventoryRepository({
    required InventoryRemoteDataSource remote,
    required InventoryLocalDataSource local,
    required ConnectivityService connectivity,
  }) : _remote = remote,
       _local = local,
       _connectivity = connectivity;

  final InventoryRemoteDataSource _remote;
  final InventoryLocalDataSource _local;
  final ConnectivityService _connectivity;
  static const _uuid = Uuid();

  Future<InventoryDashboardModel> dashboard({int? branchId}) async {
    if (await _isOnline()) {
      try {
        final dashboard = await _remote.dashboard(branchId: branchId);
        final items = await _remote.items(branchId: branchId);
        await _local.upsertItems(items);
        return dashboard;
      } catch (_) {
        return _localDashboard(branchId: branchId);
      }
    }
    return _localDashboard(branchId: branchId);
  }

  Future<List<InventoryCategoryModel>> categories() async {
    if (await _isOnline()) {
      try {
        final categories = await _remote.categories();
        await _local.upsertCategories(categories);
        return categories;
      } catch (_) {
        return _local.categories();
      }
    }
    return _local.categories();
  }

  Future<List<InventoryItemModel>> items({
    bool lowStock = false,
    bool expiring = false,
    int? branchId,
    String? search,
  }) async {
    if (await _isOnline()) {
      try {
        final items = await _remote.items(
          lowStock: lowStock,
          expiring: expiring,
          branchId: branchId,
          search: search,
        );
        await _local.upsertItems(items);
        return items;
      } catch (_) {
        return _local.items(
          lowStock: lowStock,
          expiring: expiring,
          branchId: branchId,
          search: search,
        );
      }
    }
    return _local.items(
      lowStock: lowStock,
      expiring: expiring,
      branchId: branchId,
      search: search,
    );
  }

  Future<InventoryItemModel> item(String uuid) async {
    if (await _isOnline()) {
      try {
        final item = await _remote.item(uuid);
        await _local.upsertItems([item]);
        return item;
      } catch (_) {
        final local = await _local.item(uuid);
        if (local != null) return local;
        rethrow;
      }
    }
    final local = await _local.item(uuid);
    if (local != null) return local;
    throw StateError('Inventory item is not cached locally.');
  }

  Future<InventoryItemModel> createItem(InventoryItemModel item) async {
    final normalized = _itemWithUuid(item);
    if (await _isOnline()) {
      try {
        final saved = await _remote.createItem(normalized);
        await _local.upsertItems([saved]);
        return saved;
      } catch (_) {
        return _local.savePendingItem(normalized, operation: 'create');
      }
    }
    return _local.savePendingItem(normalized, operation: 'create');
  }

  Future<InventoryItemModel> updateItem(InventoryItemModel item) async {
    if (await _isOnline()) {
      try {
        final saved = await _remote.updateItem(item);
        await _local.upsertItems([saved]);
        return saved;
      } catch (_) {
        return _local.savePendingItem(item, operation: 'update');
      }
    }
    return _local.savePendingItem(item, operation: 'update');
  }

  Future<void> deleteItem(String uuid) async {
    final cached = await _local.item(uuid);
    if (await _isOnline()) {
      try {
        await _remote.deleteItem(uuid);
        await _local.deleteSyncedItem(uuid);
        return;
      } catch (_) {
        if (cached != null) await _local.deletePendingItem(cached);
        return;
      }
    }
    if (cached != null) await _local.deletePendingItem(cached);
  }

  Future<InventoryItemModel> adjustStock(
    String uuid, {
    required double quantityChange,
    required String reason,
    String? notes,
  }) async {
    final current = await item(uuid);
    final local = InventoryItemModel.fromJson({
      ...current.toPayload(includeSyncVersion: true),
      'uuid': current.uuid,
      'id': current.id,
      'name': current.name,
      'quantity_on_hand': current.quantityOnHand + quantityChange,
      'sync_version': current.syncVersion,
    });
    if (await _isOnline()) {
      try {
        final saved = await _remote.adjustStock(
          uuid,
          quantityChange: quantityChange,
          reason: reason,
          notes: notes,
        );
        await _local.upsertItems([saved]);
        return saved;
      } catch (_) {
        return _local.savePendingItem(local, operation: 'update');
      }
    }
    return _local.savePendingItem(local, operation: 'update');
  }

  Future<InventoryItemModel> transferStock(
    String uuid, {
    required int fromBranchId,
    required int toBranchId,
    required double quantity,
    String? notes,
  }) async {
    if (!await _isOnline()) {
      throw StateError('Branch transfer requires a backend connection.');
    }

    final saved = await _remote.transferStock(
      uuid,
      fromBranchId: fromBranchId,
      toBranchId: toBranchId,
      quantity: quantity,
      notes: notes,
    );
    await _local.upsertItems([saved]);
    try {
      final destinationItems = await _remote.items(branchId: toBranchId);
      await _local.upsertItems(destinationItems);
    } catch (_) {}
    return saved;
  }

  Future<List<InventoryMovementModel>> movements(
    String uuid, {
    int? perPage,
  }) async {
    if (await _isOnline()) {
      try {
        return _remote.movements(uuid, perPage: perPage);
      } catch (_) {
        return const [];
      }
    }
    return const [];
  }

  Future<List<SupplierModel>> suppliers({String? search}) async {
    if (await _isOnline()) {
      try {
        final suppliers = await _remote.suppliers(search: search);
        await _local.upsertSuppliers(suppliers);
        return suppliers;
      } catch (_) {
        return _local.suppliers(search: search);
      }
    }
    return _local.suppliers(search: search);
  }

  Future<SupplierModel> supplier(String uuid) async {
    if (await _isOnline()) {
      try {
        final supplier = await _remote.supplier(uuid);
        await _local.upsertSuppliers([supplier]);
        return supplier;
      } catch (_) {
        final local = await _local.supplier(uuid);
        if (local != null) return local;
        rethrow;
      }
    }
    final local = await _local.supplier(uuid);
    if (local != null) return local;
    throw StateError('Supplier is not cached locally.');
  }

  Future<SupplierModel> createSupplier(SupplierModel supplier) async {
    final normalized = supplier.uuid.isEmpty
        ? SupplierModel(
            uuid: _uuid.v4(),
            name: supplier.name,
            contactName: supplier.contactName,
            phone: supplier.phone,
            email: supplier.email,
            address: supplier.address,
            taxNumber: supplier.taxNumber,
            openingBalance: supplier.openingBalance,
            currentBalance: supplier.currentBalance == 0
                ? supplier.openingBalance
                : supplier.currentBalance,
            status: supplier.status,
            notes: supplier.notes,
          )
        : supplier;
    if (await _isOnline()) {
      try {
        final saved = await _remote.createSupplier(normalized);
        await _local.upsertSuppliers([saved]);
        return saved;
      } catch (_) {
        return _local.savePendingSupplier(normalized, operation: 'create');
      }
    }
    return _local.savePendingSupplier(normalized, operation: 'create');
  }

  Future<SupplierModel> updateSupplier(SupplierModel supplier) async {
    if (await _isOnline()) {
      final saved = await _remote.updateSupplier(supplier);
      await _local.upsertSuppliers([saved]);
      return saved;
    }
    return _local.savePendingSupplier(supplier, operation: 'update');
  }

  Future<SupplierModel> disableSupplier(SupplierModel supplier) {
    return updateSupplier(
      SupplierModel(
        id: supplier.id,
        uuid: supplier.uuid,
        name: supplier.name,
        contactName: supplier.contactName,
        phone: supplier.phone,
        email: supplier.email,
        address: supplier.address,
        taxNumber: supplier.taxNumber,
        openingBalance: supplier.openingBalance,
        currentBalance: supplier.currentBalance,
        status: 'inactive',
        notes: supplier.notes,
      ),
    );
  }

  Future<SupplierStatementModel> supplierStatement(String supplierUuid) async {
    if (!await _isOnline()) {
      throw StateError('Supplier statement requires a backend connection.');
    }
    return _remote.supplierStatement(supplierUuid);
  }

  Future<List<SupplierPaymentModel>> supplierPayments({
    String? supplierUuid,
    String? purchaseUuid,
  }) async {
    if (await _isOnline()) {
      try {
        final payments = await _remote.supplierPayments(
          supplierUuid: supplierUuid,
          purchaseUuid: purchaseUuid,
        );
        await _local.upsertSupplierPayments(payments);
        return payments;
      } catch (_) {
        return _local.supplierPayments(
          supplierUuid: supplierUuid,
          purchaseUuid: purchaseUuid,
        );
      }
    }
    return _local.supplierPayments(
      supplierUuid: supplierUuid,
      purchaseUuid: purchaseUuid,
    );
  }

  Future<SupplierPaymentModel> createSupplierPayment(
    SupplierPaymentModel payment,
  ) async {
    final normalized = payment.uuid.isEmpty
        ? SupplierPaymentModel(
            id: payment.id,
            uuid: _uuid.v4(),
            supplierUuid: payment.supplierUuid,
            supplierName: payment.supplierName,
            purchaseUuid: payment.purchaseUuid,
            purchaseNumber: payment.purchaseNumber,
            branchId: payment.branchId,
            cashboxUuid: payment.cashboxUuid,
            bankAccountUuid: payment.bankAccountUuid,
            paymentDate: payment.paymentDate,
            paymentMethod: payment.paymentMethod,
            referenceNumber: payment.referenceNumber,
            amount: payment.amount,
            notes: payment.notes,
            syncVersion: payment.syncVersion,
          )
        : payment;
    if (!await _isOnline()) {
      return _local.savePendingSupplierPayment(normalized);
    }
    final saved = await _remote.createSupplierPayment(normalized);
    await _local.upsertSupplierPayments([saved]);
    await _refreshSupplierPaymentRelatedCaches(saved);
    return saved;
  }

  Future<SupplierPaymentModel> updateSupplierPayment(
    SupplierPaymentModel payment,
  ) async {
    if (!await _isOnline()) {
      throw StateError(
        'Supplier payment updates require a backend connection.',
      );
    }
    final saved = await _remote.updateSupplierPayment(payment);
    await _local.upsertSupplierPayments([saved]);
    await _refreshSupplierPaymentRelatedCaches(saved);
    return saved;
  }

  Future<void> deleteSupplierPayment(
    SupplierPaymentModel payment, {
    String? reason,
  }) async {
    if (!await _isOnline()) {
      throw StateError(
        'Supplier payment voiding requires a backend connection.',
      );
    }
    await _remote.deleteSupplierPayment(payment.uuid, reason: reason);
    await _local.deleteSyncedSupplierPayment(payment.uuid);
    await _refreshSupplierPaymentRelatedCaches(payment);
  }

  Future<List<PurchaseModel>> purchases({
    int? branchId,
    String? search,
    String? status,
    int? perPage,
  }) async {
    if (await _isOnline()) {
      try {
        final purchases = await _remote.purchases(
          branchId: branchId,
          search: search,
          status: status,
          perPage: perPage,
        );
        await _local.upsertPurchases(purchases);
        return purchases;
      } catch (_) {
        return _local.purchases(
          branchId: branchId,
          search: search,
          status: status,
        );
      }
    }
    return _local.purchases(branchId: branchId, search: search, status: status);
  }

  Future<PurchaseModel> purchase(String uuid) async {
    if (await _isOnline()) {
      try {
        final purchase = await _remote.purchase(uuid);
        await _local.upsertPurchases([purchase]);
        return purchase;
      } catch (_) {
        final local = await _local.purchase(uuid);
        if (local != null) return local;
        rethrow;
      }
    }
    final local = await _local.purchase(uuid);
    if (local != null) return local;
    throw StateError('Purchase is not cached locally.');
  }

  Future<PurchaseModel> createPurchase(PurchaseModel purchase) async {
    final normalized = _purchaseWithTotals(
      purchase.uuid.isEmpty ? purchase.copyWith(uuid: _uuid.v4()) : purchase,
    );
    if (await _isOnline()) {
      try {
        final saved = await _remote.createPurchase(normalized);
        await _local.upsertPurchases([saved]);
        return saved;
      } catch (_) {
        return _local.savePendingPurchase(normalized);
      }
    }
    return _local.savePendingPurchase(normalized);
  }

  Future<PurchaseModel> updatePurchase(PurchaseModel purchase) async {
    if (!await _isOnline()) {
      throw StateError('Purchase updates require a backend connection.');
    }
    final saved = await _remote.updatePurchase(_purchaseWithTotals(purchase));
    await _local.upsertPurchases([saved]);
    if (saved.supplierUuid != null) {
      try {
        final supplier = await _remote.supplier(saved.supplierUuid!);
        await _local.upsertSuppliers([supplier]);
      } catch (_) {}
    }
    return saved;
  }

  Future<void> deletePurchase(PurchaseModel purchase, {String? reason}) async {
    if (!await _isOnline()) {
      throw StateError('Purchase cancellation requires a backend connection.');
    }
    await _remote.deletePurchase(purchase.uuid, reason: reason);
    try {
      final refreshed = await _remote.purchase(purchase.uuid);
      await _local.upsertPurchases([refreshed]);
    } catch (_) {}
    if (purchase.supplierUuid != null) {
      try {
        final supplier = await _remote.supplier(purchase.supplierUuid!);
        await _local.upsertSuppliers([supplier]);
      } catch (_) {}
    }
  }

  Future<List<PurchaseModel>> supplierPurchases(String supplierUuid) async {
    final purchases = await this.purchases();
    final rows =
        purchases
            .where((purchase) => purchase.supplierUuid == supplierUuid)
            .toList()
          ..sort((a, b) => b.purchaseDate.compareTo(a.purchaseDate));
    return rows;
  }

  Future<InventoryDashboardModel> _localDashboard({int? branchId}) async {
    final items = await _local.items(branchId: branchId);
    final active = items.where((item) => item.status == 'active').toList();
    return InventoryDashboardModel(
      totalItems: items.length,
      activeItems: active.length,
      lowStockCount: items
          .where((item) => item.quantityOnHand <= item.minimumQuantity)
          .length,
      expiringSoonCount: items.where((item) => item.isExpiringSoon).length,
      stockValue: items.fold<double>(
        0,
        (sum, item) => sum + item.quantityOnHand * item.purchasePrice,
      ),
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

  Future<void> _refreshSupplierPaymentRelatedCaches(
    SupplierPaymentModel payment,
  ) async {
    if (payment.supplierUuid != null) {
      try {
        final supplier = await _remote.supplier(payment.supplierUuid!);
        await _local.upsertSuppliers([supplier]);
      } catch (_) {}
    }
    if (payment.purchaseUuid != null) {
      try {
        final purchase = await _remote.purchase(payment.purchaseUuid!);
        await _local.upsertPurchases([purchase]);
      } catch (_) {}
    }
  }

  InventoryItemModel _itemWithUuid(InventoryItemModel item) {
    if (item.uuid.isNotEmpty) return item;
    return InventoryItemModel(
      uuid: _uuid.v4(),
      name: item.name,
      unit: item.unit,
      categoryId: item.categoryId,
      categoryCode: item.categoryCode,
      categoryName: item.categoryName,
      sku: item.sku,
      barcode: item.barcode,
      supplierId: item.supplierId,
      supplierUuid: item.supplierUuid,
      supplierName: item.supplierName,
      quantityOnHand: item.quantityOnHand,
      minimumQuantity: item.minimumQuantity,
      expiryDate: item.expiryDate,
      purchasePrice: item.purchasePrice,
      sellingPrice: item.sellingPrice,
      storageLocation: item.storageLocation,
      branchId: item.branchId,
      status: item.status,
      isLowStock: item.isLowStock,
      isExpiringSoon: item.isExpiringSoon,
      stockValue: item.stockValue,
      syncVersion: item.syncVersion,
    );
  }

  PurchaseModel _purchaseWithTotals(PurchaseModel purchase) {
    final subtotal = purchase.items.fold<double>(
      0,
      (sum, item) => sum + item.calculatedTotal,
    );
    final total = (subtotal - purchase.discountValue + purchase.taxValue).clamp(
      0,
      double.infinity,
    );
    final paid = purchase.paidAmount.clamp(0, total);
    final remaining = total - paid;
    final status = total <= 0 || remaining <= 0
        ? 'paid'
        : paid > 0
        ? 'partially_paid'
        : 'unpaid';
    return purchase.copyWith(
      subtotal: subtotal,
      total: total.toDouble(),
      paidAmount: paid.toDouble(),
      remainingAmount: remaining.toDouble(),
      status: status,
    );
  }
}
