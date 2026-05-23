import 'dart:convert';

import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../../../core/database/database.dart';
import '../models/inventory_models.dart';

class InventoryLocalDataSource {
  InventoryLocalDataSource({OfflineEntityCache? cache})
    : _cache = cache ?? OfflineEntityCache();

  final OfflineEntityCache _cache;

  Future<void> upsertCategories(List<InventoryCategoryModel> categories) async {
    final db = await AppDatabase.instance.database;
    final batch = db.batch();
    final now = DateTime.now().toIso8601String();
    for (final category in categories) {
      batch.insert(
        DatabaseTables.inventoryCategories,
        {
          'id': category.id,
          'code': category.code,
          'name': category.name,
          'payload': jsonEncode({
            'id': category.id,
            'code': category.code,
            'name': category.name,
          }),
          'updated_at': now,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  Future<List<InventoryCategoryModel>> categories() async {
    final db = await AppDatabase.instance.database;
    final rows = await db.query(
      DatabaseTables.inventoryCategories,
      orderBy: 'name ASC',
    );
    return [
      for (final row in rows)
        InventoryCategoryModel.fromJson(
          jsonDecode(row['payload']?.toString() ?? '{}')
              as Map<String, dynamic>,
        ),
    ];
  }

  Future<void> upsertItems(List<InventoryItemModel> items) {
    return _cache.upsertSynced(
      DatabaseTables.inventoryItems,
      items.map((item) => item.toJsonPayload()),
      rowForPayload: _inventoryItemRow,
    );
  }

  Future<List<InventoryItemModel>> items({
    bool lowStock = false,
    bool expiring = false,
    int? branchId,
    String? search,
  }) async {
    final payloads = await _cache.payloads(
      DatabaseTables.inventoryItems,
      where: [
        if (branchId != null) 'branch_id = $branchId',
        if (lowStock) 'is_low_stock = 1',
        if (expiring) 'is_expiring_soon = 1',
      ].join(' AND '),
      orderBy: 'name ASC',
    );
    final query = search?.trim().toLowerCase();
    final rows = payloads.map(InventoryItemModel.fromJson).where((item) {
      if (query == null || query.isEmpty) return true;
      return item.name.toLowerCase().contains(query) ||
          (item.sku?.toLowerCase().contains(query) ?? false) ||
          (item.barcode?.toLowerCase().contains(query) ?? false);
    }).toList();
    rows.sort((a, b) => a.name.compareTo(b.name));
    return rows;
  }

  Future<InventoryItemModel?> item(String uuid) async {
    final payload = await _cache.payload(DatabaseTables.inventoryItems, uuid);
    return payload == null ? null : InventoryItemModel.fromJson(payload);
  }

  Future<InventoryItemModel> savePendingItem(
    InventoryItemModel item, {
    required String operation,
  }) async {
    final payload = item.toJsonPayload();
    await _cache.upsertQueued(
      DatabaseTables.inventoryItems,
      item.uuid,
      operation: operation,
      payload: payload,
      row: _inventoryItemRow(payload),
      version: item.syncVersion,
    );
    return item;
  }

  Future<void> deletePendingItem(InventoryItemModel item) {
    return _cache.upsertQueued(
      DatabaseTables.inventoryItems,
      item.uuid,
      operation: 'delete',
      payload: item.toJsonPayload(),
      row: _inventoryItemRow(item.toJsonPayload()),
      version: item.syncVersion,
    );
  }

  Future<void> deleteSyncedItem(String uuid) {
    return _cache.deleteSynced(DatabaseTables.inventoryItems, uuid);
  }

  Future<void> upsertSuppliers(List<SupplierModel> suppliers) {
    return _cache.upsertSynced(
      DatabaseTables.suppliers,
      suppliers.map((supplier) => supplier.toJsonPayload()),
      rowForPayload: _supplierRow,
    );
  }

  Future<List<SupplierModel>> suppliers({String? search}) async {
    final payloads = await _cache.payloads(
      DatabaseTables.suppliers,
      orderBy: 'name ASC',
    );
    final query = search?.trim().toLowerCase();
    return payloads.map(SupplierModel.fromJson).where((supplier) {
      if (query == null || query.isEmpty) return true;
      return supplier.name.toLowerCase().contains(query) ||
          (supplier.phone?.toLowerCase().contains(query) ?? false);
    }).toList();
  }

  Future<SupplierModel?> supplier(String uuid) async {
    final payload = await _cache.payload(DatabaseTables.suppliers, uuid);
    return payload == null ? null : SupplierModel.fromJson(payload);
  }

  Future<SupplierModel> savePendingSupplier(
    SupplierModel supplier, {
    required String operation,
  }) async {
    final payload = supplier.toJsonPayload();
    await _cache.upsertQueued(
      DatabaseTables.suppliers,
      supplier.uuid,
      operation: operation,
      payload: payload,
      row: _supplierRow(payload),
    );
    return supplier;
  }

  Future<void> upsertPurchases(List<PurchaseModel> purchases) {
    return _cache.upsertSynced(
      DatabaseTables.purchases,
      purchases.map((purchase) => purchase.toJsonPayload()),
      rowForPayload: _purchaseRow,
    );
  }

  Future<List<PurchaseModel>> purchases({
    int? branchId,
    String? search,
    String? status,
  }) async {
    final payloads = await _cache.payloads(
      DatabaseTables.purchases,
      where: branchId == null ? null : 'branch_id = $branchId',
      orderBy: 'purchase_date DESC',
    );
    final query = search?.trim().toLowerCase();
    return payloads.map(PurchaseModel.fromJson).where((purchase) {
      final matchesStatus =
          status == null || status.isEmpty || purchase.status == status;
      final matchesSearch =
          query == null ||
          query.isEmpty ||
          (purchase.purchaseNumber ?? '').toLowerCase().contains(query) ||
          (purchase.supplierInvoiceNumber ?? '').toLowerCase().contains(
            query,
          ) ||
          (purchase.supplierName ?? '').toLowerCase().contains(query) ||
          (purchase.supplierUuid ?? '').toLowerCase().contains(query);
      return matchesStatus && matchesSearch;
    }).toList();
  }

  Future<PurchaseModel?> purchase(String uuid) async {
    final payload = await _cache.payload(DatabaseTables.purchases, uuid);
    return payload == null ? null : PurchaseModel.fromJson(payload);
  }

  Future<PurchaseModel> savePendingPurchase(
    PurchaseModel purchase, {
    String operation = 'create',
  }) async {
    final payload = purchase.toJsonPayload();
    await _cache.upsertQueued(
      DatabaseTables.purchases,
      purchase.uuid,
      operation: operation,
      payload: payload,
      row: _purchaseRow(payload),
    );
    return purchase;
  }

  Future<List<PurchaseModel>> supplierPurchases(String supplierUuid) async {
    final payloads = await _cache.payloads(
      DatabaseTables.purchases,
      where: 'supplier_uuid = ?',
      whereArgs: [supplierUuid],
      orderBy: 'purchase_date ASC',
    );
    return payloads.map(PurchaseModel.fromJson).toList();
  }

  Future<void> upsertSupplierPayments(List<SupplierPaymentModel> payments) {
    return _cache.upsertSynced(
      DatabaseTables.supplierPayments,
      payments.map((payment) => payment.toJsonPayload()),
      rowForPayload: _supplierPaymentRow,
    );
  }

  Future<List<SupplierPaymentModel>> supplierPayments({
    String? supplierUuid,
    String? purchaseUuid,
  }) async {
    final where = [
      if (supplierUuid != null) 'supplier_uuid = ?',
      if (purchaseUuid != null) 'purchase_uuid = ?',
    ];
    final whereArgs = [?supplierUuid, ?purchaseUuid];
    final payloads = await _cache.payloads(
      DatabaseTables.supplierPayments,
      where: where.isEmpty ? null : where.join(' AND '),
      whereArgs: whereArgs,
      orderBy: 'payment_date DESC',
    );
    return payloads.map(SupplierPaymentModel.fromJson).toList();
  }

  Future<SupplierPaymentModel> savePendingSupplierPayment(
    SupplierPaymentModel payment, {
    String operation = 'create',
  }) async {
    final payload = payment.toJsonPayload();
    await _cache.upsertQueued(
      DatabaseTables.supplierPayments,
      payment.uuid,
      operation: operation,
      payload: payload,
      row: _supplierPaymentRow(payload),
      version: payment.syncVersion,
    );
    return payment;
  }

  Future<void> deleteSyncedSupplierPayment(String uuid) {
    return _cache.deleteSynced(DatabaseTables.supplierPayments, uuid);
  }

  Map<String, Object?> _inventoryItemRow(Map<String, dynamic> payload) => {
    'id': _int(payload['id']),
    'name': payload['name']?.toString() ?? '',
    'category_id': _int(payload['category_id']),
    'supplier_uuid': payload['supplier_uuid']?.toString(),
    'sku': payload['sku']?.toString(),
    'barcode': payload['barcode']?.toString(),
    'unit': payload['unit']?.toString() ?? 'piece',
    'quantity_on_hand': _double(payload['quantity_on_hand']),
    'minimum_quantity': _double(payload['minimum_quantity']),
    'expiry_date': payload['expiry_date']?.toString(),
    'branch_id': _int(payload['branch_id']),
    'status': payload['status']?.toString() ?? 'active',
    'is_low_stock': _bool(payload['is_low_stock']) ? 1 : 0,
    'is_expiring_soon': _bool(payload['is_expiring_soon']) ? 1 : 0,
  };

  Map<String, Object?> _supplierRow(Map<String, dynamic> payload) => {
    'id': _int(payload['id']),
    'name': payload['name']?.toString() ?? '',
    'phone': payload['phone']?.toString(),
    'email': payload['email']?.toString(),
    'status': payload['status']?.toString() ?? 'active',
    'current_balance': _double(payload['current_balance']),
  };

  Map<String, Object?> _purchaseRow(Map<String, dynamic> payload) => {
    'supplier_uuid': payload['supplier_uuid']?.toString(),
    'branch_id': _int(payload['branch_id']),
    'purchase_number': payload['purchase_number']?.toString(),
    'purchase_date':
        payload['purchase_date']?.toString() ??
        DateTime.now().toIso8601String(),
    'total': _double(payload['total']),
    'paid_amount': _double(payload['paid_amount']),
    'remaining_amount': _double(payload['remaining_amount']),
    'status': payload['status']?.toString() ?? 'unpaid',
  };

  Map<String, Object?> _supplierPaymentRow(Map<String, dynamic> payload) => {
    'id': _int(payload['id']),
    'supplier_uuid': payload['supplier_uuid']?.toString(),
    'purchase_uuid': payload['purchase_uuid']?.toString(),
    'branch_id': _int(payload['branch_id']),
    'cashbox_uuid': payload['cashbox_uuid']?.toString(),
    'bank_account_uuid': payload['bank_account_uuid']?.toString(),
    'payment_date':
        payload['payment_date']?.toString() ?? DateTime.now().toIso8601String(),
    'payment_method': payload['payment_method']?.toString() ?? 'cash',
    'reference_number': payload['reference_number']?.toString(),
    'amount': _double(payload['amount']),
  };

  int? _int(Object? value) =>
      value is int ? value : int.tryParse(value?.toString() ?? '');

  double _double(Object? value) => value is num
      ? value.toDouble()
      : double.tryParse(value?.toString() ?? '') ?? 0;

  bool _bool(Object? value) =>
      value == true || value?.toString().toLowerCase() == 'true';
}

extension InventoryLocalPayloads on InventoryItemModel {
  Map<String, dynamic> toJsonPayload() => {
    'uuid': uuid,
    'id': id,
    ...toPayload(includeSyncVersion: true),
    'category_name': categoryName,
    'supplier_name': supplierName,
    'quantity_on_hand': quantityOnHand,
    'is_low_stock': quantityOnHand <= minimumQuantity,
    'is_expiring_soon': isExpiringSoon,
    'stock_value': quantityOnHand * purchasePrice,
    'sync_version': syncVersion,
  };
}

extension SupplierLocalPayloads on SupplierModel {
  Map<String, dynamic> toJsonPayload() => {
    'uuid': uuid,
    'id': id,
    ...toPayload(),
    'current_balance': currentBalance,
  };
}

extension PurchaseLocalPayloads on PurchaseModel {
  Map<String, dynamic> toJsonPayload() => {
    'uuid': uuid,
    'id': id,
    ...toPayload(),
    'supplier_name': supplierName,
    'purchase_number': purchaseNumber,
    'subtotal': subtotal,
    'total': total,
    'remaining_amount': remainingAmount,
    'status': status,
    'supplier_payments': supplierPayments
        .map((payment) => payment.toJsonPayload())
        .toList(),
    'sync_version': syncVersion,
  };
}

extension SupplierPaymentLocalPayloads on SupplierPaymentModel {
  Map<String, dynamic> toJsonPayload() => {
    'uuid': uuid,
    'id': id,
    ...toPayload(includeSyncVersion: true),
    'supplier_name': supplierName,
    'purchase_number': purchaseNumber,
    'sync_version': syncVersion,
  };
}
