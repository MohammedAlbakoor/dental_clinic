class VisitToothModel {
  const VisitToothModel({
    required this.toothNumber,
    this.id,
    this.visitId,
    this.treatmentPlanItemId,
    this.treatmentPlanItemUuid,
    this.dentalChartItemId,
    this.dentalChartItemUuid,
    this.dentalChartConditionCode,
    this.dentalChartConditionLabel,
    this.clinicalLabCaseId,
    this.clinicalLabCaseUuid,
    this.surface,
    this.surfaceCount,
    this.conditionBefore,
    this.conditionAfter,
    this.severity,
    this.materialType,
    this.isEmergencyOverride = false,
    this.emergencyOverrideReason,
    this.treatmentCode,
    this.treatmentLabel,
    this.serviceId,
    this.serviceUuid,
    this.serviceName,
    this.serviceRequiresLabWork = false,
    this.proposedUnitPrice,
    this.notes,
    this.createdAt,
    this.updatedAt,
  });

  final int? id;
  final int? visitId;
  final int? treatmentPlanItemId;
  final String? treatmentPlanItemUuid;
  final int? dentalChartItemId;
  final String? dentalChartItemUuid;
  final String? dentalChartConditionCode;
  final String? dentalChartConditionLabel;
  final int? clinicalLabCaseId;
  final String? clinicalLabCaseUuid;
  final String toothNumber;
  final String? surface;
  final int? surfaceCount;
  final String? conditionBefore;
  final String? conditionAfter;
  final String? severity;
  final String? materialType;
  final bool isEmergencyOverride;
  final String? emergencyOverrideReason;
  final String? treatmentCode;
  final String? treatmentLabel;
  final int? serviceId;
  final String? serviceUuid;
  final String? serviceName;
  final bool serviceRequiresLabWork;
  final double? proposedUnitPrice;
  final String? notes;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  VisitToothModel copyWith({
    int? id,
    int? visitId,
    int? treatmentPlanItemId,
    String? treatmentPlanItemUuid,
    int? dentalChartItemId,
    String? dentalChartItemUuid,
    String? dentalChartConditionCode,
    String? dentalChartConditionLabel,
    int? clinicalLabCaseId,
    String? clinicalLabCaseUuid,
    String? toothNumber,
    String? surface,
    int? surfaceCount,
    String? conditionBefore,
    String? conditionAfter,
    String? severity,
    String? materialType,
    bool? isEmergencyOverride,
    String? emergencyOverrideReason,
    String? treatmentCode,
    String? treatmentLabel,
    int? serviceId,
    String? serviceUuid,
    String? serviceName,
    bool? serviceRequiresLabWork,
    double? proposedUnitPrice,
    bool clearService = false,
    String? notes,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return VisitToothModel(
      id: id ?? this.id,
      visitId: visitId ?? this.visitId,
      treatmentPlanItemId: treatmentPlanItemId ?? this.treatmentPlanItemId,
      treatmentPlanItemUuid:
          treatmentPlanItemUuid ?? this.treatmentPlanItemUuid,
      dentalChartItemId: dentalChartItemId ?? this.dentalChartItemId,
      dentalChartItemUuid: dentalChartItemUuid ?? this.dentalChartItemUuid,
      dentalChartConditionCode:
          dentalChartConditionCode ?? this.dentalChartConditionCode,
      dentalChartConditionLabel:
          dentalChartConditionLabel ?? this.dentalChartConditionLabel,
      clinicalLabCaseId: clearService
          ? null
          : clinicalLabCaseId ?? this.clinicalLabCaseId,
      clinicalLabCaseUuid: clearService
          ? null
          : clinicalLabCaseUuid ?? this.clinicalLabCaseUuid,
      toothNumber: toothNumber ?? this.toothNumber,
      surface: surface ?? this.surface,
      surfaceCount: surfaceCount ?? this.surfaceCount,
      conditionBefore: conditionBefore ?? this.conditionBefore,
      conditionAfter: conditionAfter ?? this.conditionAfter,
      severity: severity ?? this.severity,
      materialType: materialType ?? this.materialType,
      isEmergencyOverride: clearService
          ? false
          : isEmergencyOverride ?? this.isEmergencyOverride,
      emergencyOverrideReason: clearService
          ? null
          : emergencyOverrideReason ?? this.emergencyOverrideReason,
      treatmentCode: clearService ? null : treatmentCode ?? this.treatmentCode,
      treatmentLabel: clearService
          ? null
          : treatmentLabel ?? this.treatmentLabel,
      serviceId: clearService ? null : serviceId ?? this.serviceId,
      serviceUuid: clearService ? null : serviceUuid ?? this.serviceUuid,
      serviceName: clearService ? null : serviceName ?? this.serviceName,
      serviceRequiresLabWork: clearService
          ? false
          : serviceRequiresLabWork ?? this.serviceRequiresLabWork,
      proposedUnitPrice: clearService
          ? null
          : proposedUnitPrice ?? this.proposedUnitPrice,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  factory VisitToothModel.fromJson(Map<String, dynamic> json) {
    return VisitToothModel(
      id: int.tryParse(json['id']?.toString() ?? ''),
      visitId: int.tryParse(json['visit_id']?.toString() ?? ''),
      treatmentPlanItemId: int.tryParse(
        json['treatment_plan_item_id']?.toString() ?? '',
      ),
      treatmentPlanItemUuid: json['treatment_plan_item_uuid']?.toString(),
      dentalChartItemId: int.tryParse(
        json['dental_chart_item_id']?.toString() ?? '',
      ),
      dentalChartItemUuid: json['dental_chart_item_uuid']?.toString(),
      dentalChartConditionCode: json['dental_chart_condition_code']?.toString(),
      dentalChartConditionLabel: json['dental_chart_condition_label']
          ?.toString(),
      clinicalLabCaseId: int.tryParse(
        json['clinical_lab_case_id']?.toString() ?? '',
      ),
      clinicalLabCaseUuid: json['clinical_lab_case_uuid']?.toString(),
      toothNumber: json['tooth_number']?.toString() ?? '',
      surface: json['surface']?.toString(),
      surfaceCount: int.tryParse(json['surface_count']?.toString() ?? ''),
      conditionBefore: json['condition_before']?.toString(),
      conditionAfter: json['condition_after']?.toString(),
      severity: json['severity']?.toString(),
      materialType: json['material_type']?.toString(),
      isEmergencyOverride:
          json['is_emergency_override'] == true ||
          json['is_emergency_override']?.toString() == '1' ||
          json['is_emergency_override']?.toString() == 'true',
      emergencyOverrideReason: json['emergency_override_reason']?.toString(),
      treatmentCode: json['treatment_code']?.toString(),
      treatmentLabel: json['treatment_label']?.toString(),
      serviceId: int.tryParse(json['service_id']?.toString() ?? ''),
      serviceUuid: json['service_uuid']?.toString(),
      serviceName: json['service_name']?.toString(),
      serviceRequiresLabWork:
          json['service_requires_lab_work'] == true ||
          json['service_requires_lab_work']?.toString() == '1' ||
          json['service_requires_lab_work']?.toString() == 'true',
      proposedUnitPrice: double.tryParse(
        json['proposed_unit_price']?.toString() ?? '',
      ),
      notes: json['notes']?.toString(),
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
      updatedAt: DateTime.tryParse(json['updated_at']?.toString() ?? ''),
    );
  }

  Map<String, Object?> toJson() {
    return {
      'id': id,
      'visit_id': visitId,
      'treatment_plan_item_id': treatmentPlanItemId,
      'treatment_plan_item_uuid': treatmentPlanItemUuid,
      'dental_chart_item_id': dentalChartItemId,
      'dental_chart_item_uuid': dentalChartItemUuid,
      'dental_chart_condition_code': dentalChartConditionCode,
      'dental_chart_condition_label': dentalChartConditionLabel,
      'clinical_lab_case_id': clinicalLabCaseId,
      'clinical_lab_case_uuid': clinicalLabCaseUuid,
      'tooth_number': toothNumber,
      'surface': surface,
      'surface_count': surfaceCount,
      'condition_before': conditionBefore,
      'condition_after': conditionAfter,
      'severity': severity,
      'material_type': materialType,
      'is_emergency_override': isEmergencyOverride,
      'emergency_override_reason': emergencyOverrideReason,
      'treatment_code': treatmentCode,
      'treatment_label': treatmentLabel,
      'service_id': serviceId,
      'service_uuid': serviceUuid,
      'service_name': serviceName,
      'service_requires_lab_work': serviceRequiresLabWork,
      'proposed_unit_price': proposedUnitPrice,
      'notes': notes,
      'created_at': createdAt?.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
    };
  }

  Map<String, Object?> toPayload() {
    return {
      'tooth_number': toothNumber,
      'treatment_plan_item_id': treatmentPlanItemId,
      'dental_chart_item_id': dentalChartItemId,
      'clinical_lab_case_id': clinicalLabCaseId,
      'clinical_lab_case_uuid': clinicalLabCaseUuid,
      'surface': surface,
      'surface_count': surfaceCount,
      'condition_before': conditionBefore,
      'condition_after': conditionAfter,
      'severity': severity,
      'material_type': materialType,
      'is_emergency_override': isEmergencyOverride,
      'emergency_override_reason': emergencyOverrideReason,
      'treatment_code': treatmentCode,
      'service_id': serviceId,
      'proposed_unit_price': proposedUnitPrice,
      'notes': notes,
    };
  }
}
