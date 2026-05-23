class VisitStockUsageModel {
  const VisitStockUsageModel({
    required this.uuid,
    required this.visitUuid,
    required this.inventoryItemUuid,
    required this.quantity,
    required this.unitCost,
    required this.totalCost,
    required this.usageDate,
    this.id,
    this.patientUuid,
    this.patientName,
    this.treatmentPlanItemUuid,
    this.inventoryItemName,
    this.inventoryItemUnit,
    this.inventoryMovementUuid,
    this.doctorId,
    this.branchId,
    this.notes,
    this.createdAt,
  });

  final int? id;
  final String uuid;
  final String? patientUuid;
  final String? patientName;
  final String visitUuid;
  final String? treatmentPlanItemUuid;
  final String inventoryItemUuid;
  final String? inventoryItemName;
  final String? inventoryItemUnit;
  final String? inventoryMovementUuid;
  final int? doctorId;
  final int? branchId;
  final double quantity;
  final double unitCost;
  final double totalCost;
  final DateTime usageDate;
  final String? notes;
  final DateTime? createdAt;

  factory VisitStockUsageModel.fromJson(Map<String, dynamic> json) {
    return VisitStockUsageModel(
      id: int.tryParse(json['id']?.toString() ?? ''),
      uuid: json['uuid']?.toString() ?? '',
      patientUuid: json['patient_uuid']?.toString(),
      patientName: json['patient_name']?.toString(),
      visitUuid: json['visit_uuid']?.toString() ?? '',
      treatmentPlanItemUuid: json['treatment_plan_item_uuid']?.toString(),
      inventoryItemUuid: json['inventory_item_uuid']?.toString() ?? '',
      inventoryItemName: json['inventory_item_name']?.toString(),
      inventoryItemUnit: json['inventory_item_unit']?.toString(),
      inventoryMovementUuid: json['inventory_movement_uuid']?.toString(),
      doctorId: int.tryParse(json['doctor_id']?.toString() ?? ''),
      branchId: int.tryParse(json['branch_id']?.toString() ?? ''),
      quantity: _double(json['quantity']),
      unitCost: _double(json['unit_cost']),
      totalCost: _double(json['total_cost']),
      usageDate:
          DateTime.tryParse(json['usage_date']?.toString() ?? '') ??
          DateTime.now(),
      notes: json['notes']?.toString(),
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
    );
  }
}

class VisitStockUsagePayload {
  const VisitStockUsagePayload({
    required this.inventoryItemUuid,
    required this.quantity,
    this.treatmentPlanItemUuid,
    this.usageDate,
    this.notes,
  });

  final String inventoryItemUuid;
  final String? treatmentPlanItemUuid;
  final double quantity;
  final DateTime? usageDate;
  final String? notes;

  Map<String, Object?> toJson() => {
    'inventory_item_uuid': inventoryItemUuid,
    'treatment_plan_item_uuid': treatmentPlanItemUuid,
    'quantity': quantity,
    'usage_date': usageDate?.toIso8601String(),
    'notes': notes,
  };
}

double _double(Object? value) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? 0;
}
