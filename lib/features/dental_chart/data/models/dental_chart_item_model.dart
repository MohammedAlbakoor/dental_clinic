import 'dental_chart_clinical_models.dart';

enum DentalChartSyncStatus {
  synced,
  pendingCreate,
  pendingUpdate,
  pendingDelete,
  conflict,
  failed,
}

class DentalChartItemModel {
  const DentalChartItemModel({
    required this.uuid,
    required this.patientUuid,
    required this.toothNumber,
    required this.dentitionType,
    required this.conditionCode,
    required this.conditionLabel,
    required this.status,
    required this.severity,
    required this.color,
    this.id,
    this.patientId,
    this.surface,
    this.conditionGroup,
    this.notes,
    this.visitId,
    this.treatmentPlanItemId,
    this.doctorId,
    this.doctorName,
    this.syncVersion = 1,
    this.createdAt,
    this.updatedAt,
    this.syncStatus = DentalChartSyncStatus.synced,
    this.serverConflict,
    this.surfaces = const [],
    this.linkedCounts = const DentalChartLinkedCounts(),
  });

  final int? id;
  final String uuid;
  final String patientUuid;
  final int? patientId;
  final String toothNumber;
  final String dentitionType;
  final String? surface;
  final String conditionCode;
  final String conditionLabel;
  final String? conditionGroup;
  final String status;
  final String severity;
  final String color;
  final String? notes;
  final int? visitId;
  final int? treatmentPlanItemId;
  final int? doctorId;
  final String? doctorName;
  final int syncVersion;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DentalChartSyncStatus syncStatus;
  final Map<String, dynamic>? serverConflict;
  final List<DentalChartSurfaceModel> surfaces;
  final DentalChartLinkedCounts linkedCounts;

  bool get hasPendingSync => syncStatus != DentalChartSyncStatus.synced;
  bool get hasConflict => syncStatus == DentalChartSyncStatus.conflict;

  DentalChartItemModel copyWith({
    int? id,
    String? uuid,
    String? patientUuid,
    int? patientId,
    String? toothNumber,
    String? dentitionType,
    String? surface,
    String? conditionCode,
    String? conditionLabel,
    String? conditionGroup,
    String? status,
    String? severity,
    String? color,
    String? notes,
    int? visitId,
    int? treatmentPlanItemId,
    int? doctorId,
    String? doctorName,
    int? syncVersion,
    DateTime? createdAt,
    DateTime? updatedAt,
    DentalChartSyncStatus? syncStatus,
    Map<String, dynamic>? serverConflict,
    List<DentalChartSurfaceModel>? surfaces,
    DentalChartLinkedCounts? linkedCounts,
  }) {
    return DentalChartItemModel(
      id: id ?? this.id,
      uuid: uuid ?? this.uuid,
      patientUuid: patientUuid ?? this.patientUuid,
      patientId: patientId ?? this.patientId,
      toothNumber: toothNumber ?? this.toothNumber,
      dentitionType: dentitionType ?? this.dentitionType,
      surface: surface ?? this.surface,
      conditionCode: conditionCode ?? this.conditionCode,
      conditionLabel: conditionLabel ?? this.conditionLabel,
      conditionGroup: conditionGroup ?? this.conditionGroup,
      status: status ?? this.status,
      severity: severity ?? this.severity,
      color: color ?? this.color,
      notes: notes ?? this.notes,
      visitId: visitId ?? this.visitId,
      treatmentPlanItemId: treatmentPlanItemId ?? this.treatmentPlanItemId,
      doctorId: doctorId ?? this.doctorId,
      doctorName: doctorName ?? this.doctorName,
      syncVersion: syncVersion ?? this.syncVersion,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      syncStatus: syncStatus ?? this.syncStatus,
      serverConflict: serverConflict ?? this.serverConflict,
      surfaces: surfaces ?? this.surfaces,
      linkedCounts: linkedCounts ?? this.linkedCounts,
    );
  }

  factory DentalChartItemModel.fromJson(
    Map<String, dynamic> json, {
    DentalChartSyncStatus syncStatus = DentalChartSyncStatus.synced,
    Map<String, dynamic>? serverConflict,
  }) {
    return DentalChartItemModel(
      id: int.tryParse(json['id']?.toString() ?? ''),
      uuid: json['uuid']?.toString() ?? '',
      patientUuid: json['patient_uuid']?.toString() ?? '',
      patientId: int.tryParse(json['patient_id']?.toString() ?? ''),
      toothNumber: json['tooth_number']?.toString() ?? '',
      dentitionType: json['dentition_type']?.toString() ?? 'permanent',
      surface: json['surface']?.toString(),
      conditionCode: json['condition_code']?.toString() ?? 'healthy',
      conditionLabel:
          json['condition_label']?.toString() ??
          json['condition_code']?.toString() ??
          '',
      conditionGroup: json['condition_group']?.toString(),
      status: json['status']?.toString() ?? 'current',
      severity: json['severity']?.toString() ?? 'medium',
      color: json['color']?.toString() ?? '#22c55e',
      notes: json['notes']?.toString(),
      visitId: int.tryParse(json['visit_id']?.toString() ?? ''),
      treatmentPlanItemId: int.tryParse(
        json['treatment_plan_item_id']?.toString() ?? '',
      ),
      doctorId: int.tryParse(json['doctor_id']?.toString() ?? ''),
      doctorName: json['doctor_name']?.toString(),
      syncVersion: int.tryParse(json['sync_version']?.toString() ?? '') ?? 1,
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
      updatedAt: DateTime.tryParse(json['updated_at']?.toString() ?? ''),
      syncStatus: syncStatus,
      serverConflict: serverConflict,
      surfaces: decodeList(json['surfaces'], DentalChartSurfaceModel.fromJson),
      linkedCounts: DentalChartLinkedCounts.fromJson(
        json['linked_counts'] is Map<String, dynamic>
            ? json['linked_counts'] as Map<String, dynamic>
            : null,
      ),
    );
  }

  Map<String, Object?> toJson() {
    return {
      'id': id,
      'uuid': uuid,
      'patient_uuid': patientUuid,
      'patient_id': patientId,
      'tooth_number': toothNumber,
      'dentition_type': dentitionType,
      'surface': surface,
      'condition_code': conditionCode,
      'condition_label': conditionLabel,
      'condition_group': conditionGroup,
      'status': status,
      'severity': severity,
      'color': color,
      'notes': notes,
      'visit_id': visitId,
      'treatment_plan_item_id': treatmentPlanItemId,
      'doctor_id': doctorId,
      'doctor_name': doctorName,
      'surfaces': surfaces.map((surface) => surface.toJson()).toList(),
      'sync_version': syncVersion,
      'created_at': createdAt?.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
    };
  }

  Map<String, Object?> toPayload({bool includeSyncVersion = false}) {
    return {
      'tooth_number': toothNumber,
      'dentition_type': dentitionType,
      'surface': surface,
      'condition_code': conditionCode,
      'status': status,
      'severity': severity,
      'color': color,
      'notes': notes,
      'visit_id': visitId,
      'treatment_plan_item_id': treatmentPlanItemId,
      'doctor_id': doctorId,
      'surfaces': surfaces.isEmpty
          ? surface == null
                ? null
                : [
                    {
                      'surface': surface,
                      'condition_code': conditionCode,
                      'status': status,
                      'severity': severity,
                      'notes': notes,
                    },
                  ]
          : surfaces.map((surface) => surface.toJson()).toList(),
      if (includeSyncVersion) 'sync_version': syncVersion,
    };
  }
}
