import 'visit_tooth_model.dart';

enum VisitSyncStatus {
  synced,
  pendingCreate,
  pendingUpdate,
  pendingDelete,
  conflict,
  failed,
}

class VisitModel {
  const VisitModel({
    required this.uuid,
    required this.patientUuid,
    required this.doctorId,
    required this.visitDate,
    required this.status,
    this.id,
    this.patientId,
    this.patientName,
    this.patientStatus,
    this.doctorUuid,
    this.doctorName,
    this.appointmentId,
    this.appointmentUuid,
    this.branchId,
    this.branchName,
    this.chiefComplaint,
    this.diagnosis,
    this.treatmentDone,
    this.clinicalNotes,
    this.nextVisitRecommendation,
    this.teeth = const [],
    this.patientStatusOverride = false,
    this.patientStatusOverrideReason,
    this.syncVersion = 1,
    this.createdAt,
    this.updatedAt,
    this.syncStatus = VisitSyncStatus.synced,
    this.serverConflict,
  });

  final int? id;
  final String uuid;
  final int? patientId;
  final String patientUuid;
  final String? patientName;
  final String? patientStatus;
  final int doctorId;
  final String? doctorUuid;
  final String? doctorName;
  final int? appointmentId;
  final String? appointmentUuid;
  final int? branchId;
  final String? branchName;
  final DateTime visitDate;
  final String? chiefComplaint;
  final String? diagnosis;
  final String? treatmentDone;
  final String? clinicalNotes;
  final String? nextVisitRecommendation;
  final String status;
  final List<VisitToothModel> teeth;
  final bool patientStatusOverride;
  final String? patientStatusOverrideReason;
  final int syncVersion;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final VisitSyncStatus syncStatus;
  final Map<String, dynamic>? serverConflict;

  bool get hasPendingSync => syncStatus != VisitSyncStatus.synced;
  bool get hasConflict => syncStatus == VisitSyncStatus.conflict;

  VisitModel copyWith({
    int? id,
    String? uuid,
    int? patientId,
    String? patientUuid,
    String? patientName,
    String? patientStatus,
    int? doctorId,
    String? doctorUuid,
    String? doctorName,
    int? appointmentId,
    String? appointmentUuid,
    int? branchId,
    String? branchName,
    DateTime? visitDate,
    String? chiefComplaint,
    String? diagnosis,
    String? treatmentDone,
    String? clinicalNotes,
    String? nextVisitRecommendation,
    String? status,
    List<VisitToothModel>? teeth,
    bool? patientStatusOverride,
    String? patientStatusOverrideReason,
    int? syncVersion,
    DateTime? createdAt,
    DateTime? updatedAt,
    VisitSyncStatus? syncStatus,
    Map<String, dynamic>? serverConflict,
  }) {
    return VisitModel(
      id: id ?? this.id,
      uuid: uuid ?? this.uuid,
      patientId: patientId ?? this.patientId,
      patientUuid: patientUuid ?? this.patientUuid,
      patientName: patientName ?? this.patientName,
      patientStatus: patientStatus ?? this.patientStatus,
      doctorId: doctorId ?? this.doctorId,
      doctorUuid: doctorUuid ?? this.doctorUuid,
      doctorName: doctorName ?? this.doctorName,
      appointmentId: appointmentId ?? this.appointmentId,
      appointmentUuid: appointmentUuid ?? this.appointmentUuid,
      branchId: branchId ?? this.branchId,
      branchName: branchName ?? this.branchName,
      visitDate: visitDate ?? this.visitDate,
      chiefComplaint: chiefComplaint ?? this.chiefComplaint,
      diagnosis: diagnosis ?? this.diagnosis,
      treatmentDone: treatmentDone ?? this.treatmentDone,
      clinicalNotes: clinicalNotes ?? this.clinicalNotes,
      nextVisitRecommendation:
          nextVisitRecommendation ?? this.nextVisitRecommendation,
      status: status ?? this.status,
      teeth: teeth ?? this.teeth,
      patientStatusOverride:
          patientStatusOverride ?? this.patientStatusOverride,
      patientStatusOverrideReason:
          patientStatusOverrideReason ?? this.patientStatusOverrideReason,
      syncVersion: syncVersion ?? this.syncVersion,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      syncStatus: syncStatus ?? this.syncStatus,
      serverConflict: serverConflict ?? this.serverConflict,
    );
  }

  factory VisitModel.fromJson(
    Map<String, dynamic> json, {
    VisitSyncStatus syncStatus = VisitSyncStatus.synced,
    Map<String, dynamic>? serverConflict,
  }) {
    return VisitModel(
      id: int.tryParse(json['id']?.toString() ?? ''),
      uuid: json['uuid']?.toString() ?? '',
      patientId: int.tryParse(json['patient_id']?.toString() ?? ''),
      patientUuid: json['patient_uuid']?.toString() ?? '',
      patientName: json['patient_name']?.toString(),
      patientStatus: json['patient_status']?.toString(),
      doctorId: int.tryParse(json['doctor_id']?.toString() ?? '') ?? 0,
      doctorUuid: json['doctor_uuid']?.toString(),
      doctorName: json['doctor_name']?.toString(),
      appointmentId: int.tryParse(json['appointment_id']?.toString() ?? ''),
      appointmentUuid: json['appointment_uuid']?.toString(),
      branchId: int.tryParse(json['branch_id']?.toString() ?? ''),
      branchName: json['branch_name']?.toString(),
      visitDate:
          DateTime.tryParse(json['visit_date']?.toString() ?? '') ??
          DateTime.now(),
      chiefComplaint: json['chief_complaint']?.toString(),
      diagnosis: json['diagnosis']?.toString(),
      treatmentDone: json['treatment_done']?.toString(),
      clinicalNotes: json['clinical_notes']?.toString(),
      nextVisitRecommendation: json['next_visit_recommendation']?.toString(),
      status: json['status']?.toString() ?? 'draft',
      teeth: [
        for (final item in json['teeth'] is List ? json['teeth'] as List : [])
          if (item is Map<String, dynamic>) VisitToothModel.fromJson(item),
      ],
      patientStatusOverride: _bool(json['patient_status_override']),
      patientStatusOverrideReason:
          json['patient_status_override_reason']?.toString(),
      syncVersion: int.tryParse(json['sync_version']?.toString() ?? '') ?? 1,
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
      updatedAt: DateTime.tryParse(json['updated_at']?.toString() ?? ''),
      syncStatus: syncStatus,
      serverConflict: serverConflict,
    );
  }

  Map<String, Object?> toJson() {
    return {
      'id': id,
      'uuid': uuid,
      'patient_id': patientId,
      'patient_uuid': patientUuid,
      'patient_name': patientName,
      'patient_status': patientStatus,
      'doctor_id': doctorId,
      'doctor_uuid': doctorUuid,
      'doctor_name': doctorName,
      'appointment_id': appointmentId,
      'appointment_uuid': appointmentUuid,
      'branch_id': branchId,
      'branch_name': branchName,
      'visit_date': visitDate.toIso8601String(),
      'chief_complaint': chiefComplaint,
      'diagnosis': diagnosis,
      'treatment_done': treatmentDone,
      'clinical_notes': clinicalNotes,
      'next_visit_recommendation': nextVisitRecommendation,
      'status': status,
      'teeth': teeth.map((tooth) => tooth.toJson()).toList(),
      'patient_status_override': patientStatusOverride,
      'patient_status_override_reason': patientStatusOverrideReason,
      'sync_version': syncVersion,
      'created_at': createdAt?.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
    };
  }

  Map<String, Object?> toPayload({bool includeSyncVersion = false}) {
    return {
      'patient_id': patientId,
      'patient_uuid': patientUuid,
      'doctor_id': doctorId > 0 ? doctorId : null,
      'doctor_uuid': doctorUuid,
      'appointment_id': appointmentId,
      'appointment_uuid': appointmentUuid,
      'branch_id': branchId,
      'visit_date': visitDate.toIso8601String(),
      'chief_complaint': chiefComplaint,
      'diagnosis': diagnosis,
      'treatment_done': treatmentDone,
      'clinical_notes': clinicalNotes,
      'next_visit_recommendation': nextVisitRecommendation,
      'status': status,
      'teeth': teeth.map((tooth) => tooth.toPayload()).toList(),
      'patient_status_override': patientStatusOverride,
      'patient_status_override_reason': patientStatusOverrideReason,
      if (includeSyncVersion) 'sync_version': syncVersion,
    };
  }

  static bool _bool(Object? value) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    return value?.toString() == 'true' || value?.toString() == '1';
  }
}
