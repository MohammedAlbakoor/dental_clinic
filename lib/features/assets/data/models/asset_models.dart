class AssetsDashboardModel {
  const AssetsDashboardModel({
    this.totalAssets = 0,
    this.activeAssets = 0,
    this.maintenanceAssets = 0,
    this.brokenAssets = 0,
    this.totalValue = 0,
    this.maintenanceDue = 0,
  });

  final int totalAssets;
  final int activeAssets;
  final int maintenanceAssets;
  final int brokenAssets;
  final double totalValue;
  final int maintenanceDue;

  factory AssetsDashboardModel.fromJson(Map<String, dynamic> json) {
    return AssetsDashboardModel(
      totalAssets: int.tryParse(json['total_assets']?.toString() ?? '') ?? 0,
      activeAssets: int.tryParse(json['active_assets']?.toString() ?? '') ?? 0,
      maintenanceAssets:
          int.tryParse(json['maintenance_assets']?.toString() ?? '') ?? 0,
      brokenAssets: int.tryParse(json['broken_assets']?.toString() ?? '') ?? 0,
      totalValue: double.tryParse(json['total_value']?.toString() ?? '') ?? 0,
      maintenanceDue:
          int.tryParse(json['maintenance_due']?.toString() ?? '') ?? 0,
    );
  }
}

class AssetMaintenanceModel {
  const AssetMaintenanceModel({
    required this.uuid,
    required this.scheduledDate,
    this.completedDate,
    this.cost = 0,
    this.status = 'scheduled',
    this.notes,
  });

  final String uuid;
  final DateTime scheduledDate;
  final DateTime? completedDate;
  final double cost;
  final String status;
  final String? notes;

  factory AssetMaintenanceModel.fromJson(Map<String, dynamic> json) {
    return AssetMaintenanceModel(
      uuid: json['uuid']?.toString() ?? '',
      scheduledDate:
          DateTime.tryParse(json['scheduled_date']?.toString() ?? '') ??
          DateTime.now(),
      completedDate: DateTime.tryParse(
        json['completed_date']?.toString() ?? '',
      ),
      cost: double.tryParse(json['cost']?.toString() ?? '') ?? 0,
      status: json['status']?.toString() ?? 'scheduled',
      notes: json['notes']?.toString(),
    );
  }
}

class AssetModel {
  const AssetModel({
    required this.uuid,
    required this.name,
    this.id,
    this.branchId,
    this.categoryCode,
    this.categoryName,
    this.serialNumber,
    this.purchaseDate,
    this.purchasePrice = 0,
    this.supplierUuid,
    this.supplierName,
    this.warrantyUntil,
    this.location,
    this.status = 'active',
    this.notes,
    this.annualDepreciation = 0,
    this.bookValue = 0,
    this.maintenance = const [],
    this.syncVersion = 1,
  });

  final int? id;
  final String uuid;
  final int? branchId;
  final String? categoryCode;
  final String? categoryName;
  final String name;
  final String? serialNumber;
  final DateTime? purchaseDate;
  final double purchasePrice;
  final String? supplierUuid;
  final String? supplierName;
  final DateTime? warrantyUntil;
  final String? location;
  final String status;
  final String? notes;
  final double annualDepreciation;
  final double bookValue;
  final List<AssetMaintenanceModel> maintenance;
  final int syncVersion;

  factory AssetModel.fromJson(Map<String, dynamic> json) {
    final maintenance = json['maintenance'];
    return AssetModel(
      id: int.tryParse(json['id']?.toString() ?? ''),
      uuid: json['uuid']?.toString() ?? '',
      branchId: int.tryParse(json['branch_id']?.toString() ?? ''),
      categoryCode: json['category_code']?.toString(),
      categoryName: json['category_name']?.toString(),
      name: json['name']?.toString() ?? '',
      serialNumber: json['serial_number']?.toString(),
      purchaseDate: DateTime.tryParse(json['purchase_date']?.toString() ?? ''),
      purchasePrice:
          double.tryParse(json['purchase_price']?.toString() ?? '') ?? 0,
      supplierUuid: json['supplier_uuid']?.toString(),
      supplierName: json['supplier_name']?.toString(),
      warrantyUntil: DateTime.tryParse(
        json['warranty_until']?.toString() ?? '',
      ),
      location: json['location']?.toString(),
      status: json['status']?.toString() ?? 'active',
      notes: json['notes']?.toString(),
      annualDepreciation:
          double.tryParse(json['annual_depreciation']?.toString() ?? '') ?? 0,
      bookValue: double.tryParse(json['book_value']?.toString() ?? '') ?? 0,
      maintenance: maintenance is List
          ? [
              for (final row in maintenance)
                if (row is Map<String, dynamic>)
                  AssetMaintenanceModel.fromJson(row),
            ]
          : const [],
      syncVersion: int.tryParse(json['sync_version']?.toString() ?? '') ?? 1,
    );
  }

  Map<String, Object?> toPayload({bool includeSyncVersion = false}) => {
    'branch_id': branchId,
    'category_code': categoryCode,
    'name': name,
    'serial_number': serialNumber,
    'purchase_date': purchaseDate?.toIso8601String(),
    'purchase_price': purchasePrice,
    'supplier_uuid': supplierUuid,
    'warranty_until': warrantyUntil?.toIso8601String(),
    'location': location,
    'status': status,
    'notes': notes,
    if (includeSyncVersion) 'sync_version': syncVersion,
  };
}
