class InvoiceItemModel {
  const InvoiceItemModel({
    required this.description,
    required this.quantity,
    required this.unitPrice,
    this.id,
    this.serviceId,
    this.treatmentPlanItemId,
    this.visitId,
    this.visitUuid,
    this.clinicalLabCaseId,
    this.clinicalLabCaseUuid,
    this.hasLabWork = false,
    this.toothNumber,
    this.surface,
    this.catalogUnitPrice,
    this.priceOverrideReason,
    this.discountValue = 0,
    this.taxValue = 0,
    this.total,
  });

  final int? id;
  final int? serviceId;
  final int? treatmentPlanItemId;
  final int? visitId;
  final String? visitUuid;
  final int? clinicalLabCaseId;
  final String? clinicalLabCaseUuid;
  final bool hasLabWork;
  final String? toothNumber;
  final String? surface;
  final String description;
  final double quantity;
  final double unitPrice;
  final double? catalogUnitPrice;
  final String? priceOverrideReason;
  final double discountValue;
  final double taxValue;
  final double? total;

  bool get isDentalTreatmentItem =>
      (toothNumber?.trim().isNotEmpty ?? false) ||
      (surface?.trim().isNotEmpty ?? false);

  double get calculatedTotal =>
      ((quantity * unitPrice) - discountValue + taxValue)
          .clamp(0, double.infinity)
          .toDouble();

  InvoiceItemModel copyWith({
    int? id,
    int? serviceId,
    int? treatmentPlanItemId,
    int? visitId,
    String? visitUuid,
    int? clinicalLabCaseId,
    String? clinicalLabCaseUuid,
    bool? hasLabWork,
    String? toothNumber,
    String? surface,
    String? description,
    double? quantity,
    double? unitPrice,
    double? catalogUnitPrice,
    String? priceOverrideReason,
    double? discountValue,
    double? taxValue,
    double? total,
  }) {
    return InvoiceItemModel(
      id: id ?? this.id,
      serviceId: serviceId ?? this.serviceId,
      treatmentPlanItemId: treatmentPlanItemId ?? this.treatmentPlanItemId,
      visitId: visitId ?? this.visitId,
      visitUuid: visitUuid ?? this.visitUuid,
      clinicalLabCaseId: clinicalLabCaseId ?? this.clinicalLabCaseId,
      clinicalLabCaseUuid: clinicalLabCaseUuid ?? this.clinicalLabCaseUuid,
      hasLabWork: hasLabWork ?? this.hasLabWork,
      toothNumber: toothNumber ?? this.toothNumber,
      surface: surface ?? this.surface,
      description: description ?? this.description,
      quantity: quantity ?? this.quantity,
      unitPrice: unitPrice ?? this.unitPrice,
      catalogUnitPrice: catalogUnitPrice ?? this.catalogUnitPrice,
      priceOverrideReason: priceOverrideReason ?? this.priceOverrideReason,
      discountValue: discountValue ?? this.discountValue,
      taxValue: taxValue ?? this.taxValue,
      total: total ?? this.total,
    );
  }

  factory InvoiceItemModel.fromJson(Map<String, dynamic> json) {
    return InvoiceItemModel(
      id: int.tryParse(json['id']?.toString() ?? ''),
      serviceId: int.tryParse(json['service_id']?.toString() ?? ''),
      treatmentPlanItemId: int.tryParse(
        json['treatment_plan_item_id']?.toString() ?? '',
      ),
      visitId: int.tryParse(json['visit_id']?.toString() ?? ''),
      visitUuid: json['visit_uuid']?.toString(),
      clinicalLabCaseId: int.tryParse(
        json['clinical_lab_case_id']?.toString() ?? '',
      ),
      clinicalLabCaseUuid: json['clinical_lab_case_uuid']?.toString(),
      hasLabWork:
          json['has_lab_work'] == true ||
          json['has_lab_work']?.toString() == '1' ||
          json['has_lab_work']?.toString() == 'true',
      toothNumber: json['tooth_number']?.toString(),
      surface: json['surface']?.toString(),
      description: json['description']?.toString() ?? '',
      quantity: double.tryParse(json['quantity']?.toString() ?? '') ?? 1,
      unitPrice: double.tryParse(json['unit_price']?.toString() ?? '') ?? 0,
      catalogUnitPrice: double.tryParse(
        json['catalog_unit_price']?.toString() ?? '',
      ),
      priceOverrideReason: json['price_override_reason']?.toString(),
      discountValue:
          double.tryParse(json['discount_value']?.toString() ?? '') ?? 0,
      taxValue: double.tryParse(json['tax_value']?.toString() ?? '') ?? 0,
      total: double.tryParse(json['total']?.toString() ?? ''),
    );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'service_id': serviceId,
    'treatment_plan_item_id': treatmentPlanItemId,
    'visit_id': visitId,
    'visit_uuid': visitUuid,
    'clinical_lab_case_id': clinicalLabCaseId,
    'clinical_lab_case_uuid': clinicalLabCaseUuid,
    'has_lab_work': hasLabWork,
    'tooth_number': toothNumber,
    'surface': surface,
    'description': description,
    'quantity': quantity,
    'unit_price': unitPrice,
    'catalog_unit_price': catalogUnitPrice,
    'price_override_reason': priceOverrideReason,
    'discount_value': discountValue,
    'tax_value': taxValue,
    'total': total ?? calculatedTotal,
  };

  Map<String, Object?> toPayload() => {
    'service_id': serviceId,
    'treatment_plan_item_id': treatmentPlanItemId,
    'visit_id': visitId,
    'visit_uuid': visitUuid,
    'clinical_lab_case_id': clinicalLabCaseId,
    'clinical_lab_case_uuid': clinicalLabCaseUuid,
    'tooth_number': toothNumber,
    'surface': surface,
    'description': description,
    'quantity': quantity,
    'unit_price': unitPrice,
    'price_override_reason': priceOverrideReason,
    'discount_value': discountValue,
    'tax_value': taxValue,
  };
}
