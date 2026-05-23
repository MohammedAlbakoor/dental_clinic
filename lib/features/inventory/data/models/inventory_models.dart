class InventoryDashboardModel {
  const InventoryDashboardModel({
    this.totalItems = 0,
    this.lowStockCount = 0,
    this.expiringSoonCount = 0,
    this.stockValue = 0,
    this.activeItems = 0,
  });

  final int totalItems;
  final int lowStockCount;
  final int expiringSoonCount;
  final double stockValue;
  final int activeItems;

  factory InventoryDashboardModel.fromJson(Map<String, dynamic> json) {
    return InventoryDashboardModel(
      totalItems: int.tryParse(json['total_items']?.toString() ?? '') ?? 0,
      lowStockCount:
          int.tryParse(json['low_stock_count']?.toString() ?? '') ?? 0,
      expiringSoonCount:
          int.tryParse(json['expiring_soon_count']?.toString() ?? '') ?? 0,
      stockValue: double.tryParse(json['stock_value']?.toString() ?? '') ?? 0,
      activeItems: int.tryParse(json['active_items']?.toString() ?? '') ?? 0,
    );
  }
}

class InventoryCategoryModel {
  const InventoryCategoryModel({
    required this.id,
    required this.code,
    required this.name,
  });

  final int id;
  final String code;
  final String name;

  factory InventoryCategoryModel.fromJson(Map<String, dynamic> json) {
    return InventoryCategoryModel(
      id: int.tryParse(json['id']?.toString() ?? '') ?? 0,
      code: json['code']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
    );
  }
}

class SupplierModel {
  const SupplierModel({
    required this.uuid,
    required this.name,
    this.id,
    this.contactName,
    this.phone,
    this.email,
    this.address,
    this.taxNumber,
    this.openingBalance = 0,
    this.currentBalance = 0,
    this.status = 'active',
    this.notes,
  });

  final int? id;
  final String uuid;
  final String name;
  final String? contactName;
  final String? phone;
  final String? email;
  final String? address;
  final String? taxNumber;
  final double openingBalance;
  final double currentBalance;
  final String status;
  final String? notes;

  factory SupplierModel.fromJson(Map<String, dynamic> json) {
    return SupplierModel(
      id: int.tryParse(json['id']?.toString() ?? ''),
      uuid: json['uuid']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      contactName: json['contact_name']?.toString(),
      phone: json['phone']?.toString(),
      email: json['email']?.toString(),
      address: json['address']?.toString(),
      taxNumber: json['tax_number']?.toString(),
      openingBalance:
          double.tryParse(json['opening_balance']?.toString() ?? '') ?? 0,
      currentBalance:
          double.tryParse(json['current_balance']?.toString() ?? '') ?? 0,
      status: json['status']?.toString() ?? 'active',
      notes: json['notes']?.toString(),
    );
  }

  Map<String, Object?> toPayload() => {
    'name': name,
    'contact_name': contactName,
    'phone': phone,
    'email': email,
    'address': address,
    'tax_number': taxNumber,
    'opening_balance': openingBalance,
    'status': status,
    'notes': notes,
  };
}

class InventoryItemModel {
  const InventoryItemModel({
    required this.uuid,
    required this.name,
    required this.unit,
    this.id,
    this.categoryId,
    this.categoryCode,
    this.categoryName,
    this.sku,
    this.barcode,
    this.supplierId,
    this.supplierUuid,
    this.supplierName,
    this.quantityOnHand = 0,
    this.minimumQuantity = 0,
    this.expiryDate,
    this.purchasePrice = 0,
    this.sellingPrice,
    this.storageLocation,
    this.branchId,
    this.status = 'active',
    this.isLowStock = false,
    this.isExpiringSoon = false,
    this.stockValue = 0,
    this.syncVersion = 1,
  });

  final int? id;
  final String uuid;
  final String name;
  final int? categoryId;
  final String? categoryCode;
  final String? categoryName;
  final String? sku;
  final String? barcode;
  final int? supplierId;
  final String? supplierUuid;
  final String? supplierName;
  final String unit;
  final double quantityOnHand;
  final double minimumQuantity;
  final DateTime? expiryDate;
  final double purchasePrice;
  final double? sellingPrice;
  final String? storageLocation;
  final int? branchId;
  final String status;
  final bool isLowStock;
  final bool isExpiringSoon;
  final double stockValue;
  final int syncVersion;

  factory InventoryItemModel.fromJson(Map<String, dynamic> json) {
    return InventoryItemModel(
      id: int.tryParse(json['id']?.toString() ?? ''),
      uuid: json['uuid']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      categoryId: int.tryParse(json['category_id']?.toString() ?? ''),
      categoryCode: json['category_code']?.toString(),
      categoryName: json['category_name']?.toString(),
      sku: json['sku']?.toString(),
      barcode: json['barcode']?.toString(),
      supplierId: int.tryParse(json['supplier_id']?.toString() ?? ''),
      supplierUuid: json['supplier_uuid']?.toString(),
      supplierName: json['supplier_name']?.toString(),
      unit: json['unit']?.toString() ?? 'piece',
      quantityOnHand:
          double.tryParse(json['quantity_on_hand']?.toString() ?? '') ?? 0,
      minimumQuantity:
          double.tryParse(json['minimum_quantity']?.toString() ?? '') ?? 0,
      expiryDate: DateTime.tryParse(json['expiry_date']?.toString() ?? ''),
      purchasePrice:
          double.tryParse(json['purchase_price']?.toString() ?? '') ?? 0,
      sellingPrice: double.tryParse(json['selling_price']?.toString() ?? ''),
      storageLocation: json['storage_location']?.toString(),
      branchId: int.tryParse(json['branch_id']?.toString() ?? ''),
      status: json['status']?.toString() ?? 'active',
      isLowStock: json['is_low_stock'] == true,
      isExpiringSoon: json['is_expiring_soon'] == true,
      stockValue: double.tryParse(json['stock_value']?.toString() ?? '') ?? 0,
      syncVersion: int.tryParse(json['sync_version']?.toString() ?? '') ?? 1,
    );
  }

  Map<String, Object?> toPayload({bool includeSyncVersion = false}) => {
    'name': name,
    'category_id': categoryId,
    'category_code': categoryCode,
    'sku': sku,
    'barcode': barcode,
    'supplier_id': supplierId,
    'supplier_uuid': supplierUuid,
    'unit': unit,
    'quantity_on_hand': quantityOnHand,
    'minimum_quantity': minimumQuantity,
    'expiry_date': expiryDate?.toIso8601String(),
    'purchase_price': purchasePrice,
    'selling_price': sellingPrice,
    'storage_location': storageLocation,
    'branch_id': branchId,
    'status': status,
    if (includeSyncVersion) 'sync_version': syncVersion,
  };
}

class InventoryMovementModel {
  const InventoryMovementModel({
    required this.uuid,
    required this.type,
    required this.quantity,
    required this.balanceAfter,
    required this.occurredAt,
    this.notes,
  });

  final String uuid;
  final String type;
  final double quantity;
  final double balanceAfter;
  final DateTime occurredAt;
  final String? notes;

  factory InventoryMovementModel.fromJson(Map<String, dynamic> json) {
    return InventoryMovementModel(
      uuid: json['uuid']?.toString() ?? '',
      type: json['type']?.toString() ?? '',
      quantity: double.tryParse(json['quantity']?.toString() ?? '') ?? 0,
      balanceAfter:
          double.tryParse(json['balance_after']?.toString() ?? '') ?? 0,
      occurredAt:
          DateTime.tryParse(json['occurred_at']?.toString() ?? '') ??
          DateTime.now(),
      notes: json['notes']?.toString(),
    );
  }
}

class PurchaseItemModel {
  const PurchaseItemModel({
    required this.description,
    required this.quantity,
    required this.unitPrice,
    this.inventoryItemUuid,
    this.inventoryItemName,
    this.expiryDate,
    this.total,
  });

  final String? inventoryItemUuid;
  final String? inventoryItemName;
  final String description;
  final double quantity;
  final double unitPrice;
  final DateTime? expiryDate;
  final double? total;

  double get calculatedTotal => quantity * unitPrice;

  factory PurchaseItemModel.fromJson(Map<String, dynamic> json) {
    return PurchaseItemModel(
      inventoryItemUuid: json['inventory_item_uuid']?.toString(),
      inventoryItemName: json['inventory_item_name']?.toString(),
      description: json['description']?.toString() ?? '',
      quantity: double.tryParse(json['quantity']?.toString() ?? '') ?? 0,
      unitPrice: double.tryParse(json['unit_price']?.toString() ?? '') ?? 0,
      expiryDate: DateTime.tryParse(json['expiry_date']?.toString() ?? ''),
      total: double.tryParse(json['total']?.toString() ?? ''),
    );
  }

  Map<String, Object?> toPayload() => {
    'inventory_item_uuid': inventoryItemUuid,
    'description': description,
    'quantity': quantity,
    'unit_price': unitPrice,
    'expiry_date': expiryDate?.toIso8601String(),
  };
}

class PurchaseModel {
  const PurchaseModel({
    required this.uuid,
    required this.purchaseDate,
    this.id,
    this.supplierUuid,
    this.supplierName,
    this.branchId,
    this.purchaseNumber,
    this.supplierInvoiceNumber,
    this.dueDate,
    this.subtotal = 0,
    this.discountValue = 0,
    this.taxValue = 0,
    this.total = 0,
    this.paidAmount = 0,
    this.paymentMethod,
    this.cashboxUuid,
    this.bankAccountUuid,
    this.remainingAmount = 0,
    this.status = 'unpaid',
    this.notes,
    this.items = const [],
    this.supplierPayments = const [],
    this.syncVersion = 1,
  });

  final int? id;
  final String uuid;
  final String? supplierUuid;
  final String? supplierName;
  final int? branchId;
  final String? purchaseNumber;
  final String? supplierInvoiceNumber;
  final DateTime purchaseDate;
  final DateTime? dueDate;
  final double subtotal;
  final double discountValue;
  final double taxValue;
  final double total;
  final double paidAmount;
  final String? paymentMethod;
  final String? cashboxUuid;
  final String? bankAccountUuid;
  final double remainingAmount;
  final String status;
  final String? notes;
  final List<PurchaseItemModel> items;
  final List<SupplierPaymentModel> supplierPayments;
  final int syncVersion;

  PurchaseModel copyWith({
    int? id,
    String? uuid,
    String? supplierUuid,
    String? supplierName,
    int? branchId,
    String? purchaseNumber,
    String? supplierInvoiceNumber,
    DateTime? purchaseDate,
    DateTime? dueDate,
    double? subtotal,
    double? discountValue,
    double? taxValue,
    double? total,
    double? paidAmount,
    String? paymentMethod,
    String? cashboxUuid,
    String? bankAccountUuid,
    double? remainingAmount,
    String? status,
    String? notes,
    List<PurchaseItemModel>? items,
    List<SupplierPaymentModel>? supplierPayments,
    int? syncVersion,
  }) {
    return PurchaseModel(
      id: id ?? this.id,
      uuid: uuid ?? this.uuid,
      supplierUuid: supplierUuid ?? this.supplierUuid,
      supplierName: supplierName ?? this.supplierName,
      branchId: branchId ?? this.branchId,
      purchaseNumber: purchaseNumber ?? this.purchaseNumber,
      supplierInvoiceNumber:
          supplierInvoiceNumber ?? this.supplierInvoiceNumber,
      purchaseDate: purchaseDate ?? this.purchaseDate,
      dueDate: dueDate ?? this.dueDate,
      subtotal: subtotal ?? this.subtotal,
      discountValue: discountValue ?? this.discountValue,
      taxValue: taxValue ?? this.taxValue,
      total: total ?? this.total,
      paidAmount: paidAmount ?? this.paidAmount,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      cashboxUuid: cashboxUuid ?? this.cashboxUuid,
      bankAccountUuid: bankAccountUuid ?? this.bankAccountUuid,
      remainingAmount: remainingAmount ?? this.remainingAmount,
      status: status ?? this.status,
      notes: notes ?? this.notes,
      items: items ?? this.items,
      supplierPayments: supplierPayments ?? this.supplierPayments,
      syncVersion: syncVersion ?? this.syncVersion,
    );
  }

  factory PurchaseModel.fromJson(Map<String, dynamic> json) {
    final items = json['items'];
    final supplierPayments = json['supplier_payments'];
    return PurchaseModel(
      id: int.tryParse(json['id']?.toString() ?? ''),
      uuid: json['uuid']?.toString() ?? '',
      supplierUuid: json['supplier_uuid']?.toString(),
      supplierName: json['supplier_name']?.toString(),
      branchId: int.tryParse(json['branch_id']?.toString() ?? ''),
      purchaseNumber: json['purchase_number']?.toString(),
      supplierInvoiceNumber: json['supplier_invoice_number']?.toString(),
      purchaseDate:
          DateTime.tryParse(json['purchase_date']?.toString() ?? '') ??
          DateTime.now(),
      dueDate: DateTime.tryParse(json['due_date']?.toString() ?? ''),
      subtotal: double.tryParse(json['subtotal']?.toString() ?? '') ?? 0,
      discountValue:
          double.tryParse(json['discount_value']?.toString() ?? '') ?? 0,
      taxValue: double.tryParse(json['tax_value']?.toString() ?? '') ?? 0,
      total: double.tryParse(json['total']?.toString() ?? '') ?? 0,
      paidAmount: double.tryParse(json['paid_amount']?.toString() ?? '') ?? 0,
      paymentMethod: json['payment_method']?.toString(),
      cashboxUuid: json['cashbox_uuid']?.toString(),
      bankAccountUuid: json['bank_account_uuid']?.toString(),
      remainingAmount:
          double.tryParse(json['remaining_amount']?.toString() ?? '') ?? 0,
      status: json['status']?.toString() ?? 'unpaid',
      notes: json['notes']?.toString(),
      items: items is List
          ? [
              for (final item in items)
                if (item is Map<String, dynamic>)
                  PurchaseItemModel.fromJson(item),
            ]
          : const [],
      supplierPayments: supplierPayments is List
          ? [
              for (final payment in supplierPayments)
                if (payment is Map<String, dynamic>)
                  SupplierPaymentModel.fromJson(payment),
            ]
          : const [],
      syncVersion: int.tryParse(json['sync_version']?.toString() ?? '') ?? 1,
    );
  }

  Map<String, Object?> toPayload({bool includeSyncVersion = false}) => {
    'supplier_uuid': supplierUuid,
    'branch_id': branchId,
    'supplier_invoice_number': supplierInvoiceNumber,
    'purchase_date': purchaseDate.toIso8601String(),
    'due_date': dueDate?.toIso8601String(),
    'discount_value': discountValue,
    'tax_value': taxValue,
    'paid_amount': paidAmount,
    'payment_method': paymentMethod,
    'cashbox_uuid': cashboxUuid,
    'bank_account_uuid': bankAccountUuid,
    'notes': notes,
    'items': items.map((item) => item.toPayload()).toList(),
    if (includeSyncVersion) 'sync_version': syncVersion,
  };
}

class SupplierPaymentModel {
  const SupplierPaymentModel({
    required this.uuid,
    required this.paymentDate,
    required this.paymentMethod,
    required this.amount,
    this.id,
    this.supplierUuid,
    this.supplierName,
    this.purchaseUuid,
    this.purchaseNumber,
    this.branchId,
    this.cashboxUuid,
    this.bankAccountUuid,
    this.referenceNumber,
    this.notes,
    this.syncVersion = 1,
  });

  final int? id;
  final String uuid;
  final String? supplierUuid;
  final String? supplierName;
  final String? purchaseUuid;
  final String? purchaseNumber;
  final int? branchId;
  final String? cashboxUuid;
  final String? bankAccountUuid;
  final DateTime paymentDate;
  final String paymentMethod;
  final String? referenceNumber;
  final double amount;
  final String? notes;
  final int syncVersion;

  factory SupplierPaymentModel.fromJson(Map<String, dynamic> json) {
    return SupplierPaymentModel(
      id: int.tryParse(json['id']?.toString() ?? ''),
      uuid: json['uuid']?.toString() ?? '',
      supplierUuid: json['supplier_uuid']?.toString(),
      supplierName: json['supplier_name']?.toString(),
      purchaseUuid: json['purchase_uuid']?.toString(),
      purchaseNumber: json['purchase_number']?.toString(),
      branchId: int.tryParse(json['branch_id']?.toString() ?? ''),
      cashboxUuid: json['cashbox_uuid']?.toString(),
      bankAccountUuid: json['bank_account_uuid']?.toString(),
      paymentDate:
          DateTime.tryParse(json['payment_date']?.toString() ?? '') ??
          DateTime.now(),
      paymentMethod: json['payment_method']?.toString() ?? 'cash',
      referenceNumber: json['reference_number']?.toString(),
      amount: double.tryParse(json['amount']?.toString() ?? '') ?? 0,
      notes: json['notes']?.toString(),
      syncVersion: int.tryParse(json['sync_version']?.toString() ?? '') ?? 1,
    );
  }

  Map<String, Object?> toPayload({bool includeSyncVersion = false}) => {
    'supplier_uuid': supplierUuid,
    'purchase_uuid': purchaseUuid,
    'branch_id': branchId,
    'cashbox_uuid': cashboxUuid,
    'bank_account_uuid': bankAccountUuid,
    'payment_date': paymentDate.toIso8601String(),
    'payment_method': paymentMethod,
    'reference_number': referenceNumber,
    'amount': amount,
    'notes': notes,
    if (includeSyncVersion) 'sync_version': syncVersion,
  };
}

class SupplierStatementModel {
  const SupplierStatementModel({
    required this.supplierUuid,
    required this.supplierName,
    this.openingBalance = 0,
    this.currentBalance = 0,
    this.entries = const [],
  });

  final String supplierUuid;
  final String supplierName;
  final double openingBalance;
  final double currentBalance;
  final List<SupplierStatementEntryModel> entries;

  factory SupplierStatementModel.fromJson(Map<String, dynamic> json) {
    final entries = json['entries'];
    return SupplierStatementModel(
      supplierUuid: json['supplier_uuid']?.toString() ?? '',
      supplierName: json['supplier_name']?.toString() ?? '',
      openingBalance:
          double.tryParse(json['opening_balance']?.toString() ?? '') ?? 0,
      currentBalance:
          double.tryParse(json['current_balance']?.toString() ?? '') ?? 0,
      entries: entries is List
          ? [
              for (final entry in entries)
                if (entry is Map<String, dynamic>)
                  SupplierStatementEntryModel.fromJson(entry),
            ]
          : const [],
    );
  }
}

class SupplierStatementEntryModel {
  const SupplierStatementEntryModel({
    required this.type,
    required this.uuid,
    required this.date,
    this.reference,
    this.debit = 0,
    this.credit = 0,
    this.balanceEffect = 0,
    this.status,
  });

  final String type;
  final String uuid;
  final DateTime date;
  final String? reference;
  final double debit;
  final double credit;
  final double balanceEffect;
  final String? status;

  factory SupplierStatementEntryModel.fromJson(Map<String, dynamic> json) {
    return SupplierStatementEntryModel(
      type: json['type']?.toString() ?? '',
      uuid: json['uuid']?.toString() ?? '',
      date: DateTime.tryParse(json['date']?.toString() ?? '') ?? DateTime.now(),
      reference: json['reference']?.toString(),
      debit: double.tryParse(json['debit']?.toString() ?? '') ?? 0,
      credit: double.tryParse(json['credit']?.toString() ?? '') ?? 0,
      balanceEffect:
          double.tryParse(json['balance_effect']?.toString() ?? '') ?? 0,
      status: json['status']?.toString(),
    );
  }
}
