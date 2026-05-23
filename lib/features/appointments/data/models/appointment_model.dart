enum AppointmentSyncStatus {
  synced,
  pendingCreate,
  pendingUpdate,
  pendingDelete,
  conflict,
  failed,
}

class AppointmentModel {
  const AppointmentModel({
    required this.uuid,
    required this.doctorId,
    required this.title,
    required this.startAt,
    required this.endAt,
    required this.status,
    required this.confirmationStatus,
    required this.appointmentType,
    this.id,
    this.clinicId,
    this.branchId,
    this.patientId,
    this.patientUuid,
    this.patientName,
    this.patientPhone,
    this.patientStatus,
    this.doctorUuid,
    this.doctorName,
    this.chairId,
    this.chairName,
    this.visitId,
    this.branchName,
    this.color,
    this.notes,
    this.internalNotes,
    this.reminderAt,
    this.isWaitingList = false,
    this.isEmergency = false,
    this.repeatRule,
    this.patientStatusOverride = false,
    this.patientStatusOverrideReason,
    this.syncVersion = 1,
    this.createdAt,
    this.updatedAt,
    this.syncStatus = AppointmentSyncStatus.synced,
    this.serverConflict,
  });

  final int? id;
  final String uuid;
  final int? clinicId;
  final int? branchId;
  final int? patientId;
  final String? patientUuid;
  final String? patientName;
  final String? patientPhone;
  final String? patientStatus;
  final int doctorId;
  final String? doctorUuid;
  final String? doctorName;
  final int? chairId;
  final String? chairName;
  final int? visitId;
  final String? branchName;
  final String title;
  final String appointmentType;
  final DateTime startAt;
  final DateTime endAt;
  final String status;
  final String confirmationStatus;
  final String? color;
  final String? notes;
  final String? internalNotes;
  final DateTime? reminderAt;
  final bool isWaitingList;
  final bool isEmergency;
  final String? repeatRule;
  final bool patientStatusOverride;
  final String? patientStatusOverrideReason;
  final int syncVersion;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final AppointmentSyncStatus syncStatus;
  final Map<String, dynamic>? serverConflict;

  Duration get duration => endAt.difference(startAt);
  bool get hasPendingSync => syncStatus != AppointmentSyncStatus.synced;
  bool get hasConflict => syncStatus == AppointmentSyncStatus.conflict;

  AppointmentModel copyWith({
    int? id,
    String? uuid,
    int? clinicId,
    int? branchId,
    int? patientId,
    String? patientUuid,
    String? patientName,
    String? patientPhone,
    String? patientStatus,
    int? doctorId,
    String? doctorUuid,
    String? doctorName,
    int? chairId,
    String? chairName,
    int? visitId,
    String? branchName,
    String? title,
    String? appointmentType,
    DateTime? startAt,
    DateTime? endAt,
    String? status,
    String? confirmationStatus,
    String? color,
    String? notes,
    String? internalNotes,
    DateTime? reminderAt,
    bool? isWaitingList,
    bool? isEmergency,
    String? repeatRule,
    bool? patientStatusOverride,
    String? patientStatusOverrideReason,
    int? syncVersion,
    DateTime? createdAt,
    DateTime? updatedAt,
    AppointmentSyncStatus? syncStatus,
    Map<String, dynamic>? serverConflict,
  }) {
    return AppointmentModel(
      id: id ?? this.id,
      uuid: uuid ?? this.uuid,
      clinicId: clinicId ?? this.clinicId,
      branchId: branchId ?? this.branchId,
      patientId: patientId ?? this.patientId,
      patientUuid: patientUuid ?? this.patientUuid,
      patientName: patientName ?? this.patientName,
      patientPhone: patientPhone ?? this.patientPhone,
      patientStatus: patientStatus ?? this.patientStatus,
      doctorId: doctorId ?? this.doctorId,
      doctorUuid: doctorUuid ?? this.doctorUuid,
      doctorName: doctorName ?? this.doctorName,
      chairId: chairId ?? this.chairId,
      chairName: chairName ?? this.chairName,
      visitId: visitId ?? this.visitId,
      branchName: branchName ?? this.branchName,
      title: title ?? this.title,
      appointmentType: appointmentType ?? this.appointmentType,
      startAt: startAt ?? this.startAt,
      endAt: endAt ?? this.endAt,
      status: status ?? this.status,
      confirmationStatus: confirmationStatus ?? this.confirmationStatus,
      color: color ?? this.color,
      notes: notes ?? this.notes,
      internalNotes: internalNotes ?? this.internalNotes,
      reminderAt: reminderAt ?? this.reminderAt,
      isWaitingList: isWaitingList ?? this.isWaitingList,
      isEmergency: isEmergency ?? this.isEmergency,
      repeatRule: repeatRule ?? this.repeatRule,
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

  factory AppointmentModel.fromJson(
    Map<String, dynamic> json, {
    AppointmentSyncStatus syncStatus = AppointmentSyncStatus.synced,
    Map<String, dynamic>? serverConflict,
  }) {
    final now = DateTime.now();
    return AppointmentModel(
      id: int.tryParse(json['id']?.toString() ?? ''),
      uuid: json['uuid']?.toString() ?? '',
      clinicId: int.tryParse(json['clinic_id']?.toString() ?? ''),
      branchId: int.tryParse(json['branch_id']?.toString() ?? ''),
      patientId: int.tryParse(json['patient_id']?.toString() ?? ''),
      patientUuid: json['patient_uuid']?.toString(),
      patientName: json['patient_name']?.toString(),
      patientPhone: json['patient_phone']?.toString(),
      patientStatus: json['patient_status']?.toString(),
      doctorId: int.tryParse(json['doctor_id']?.toString() ?? '') ?? 0,
      doctorUuid: json['doctor_uuid']?.toString(),
      doctorName: json['doctor_name']?.toString(),
      chairId: int.tryParse(json['chair_id']?.toString() ?? ''),
      chairName: json['chair_name']?.toString(),
      visitId: int.tryParse(json['visit_id']?.toString() ?? ''),
      branchName: json['branch_name']?.toString(),
      title: json['title']?.toString() ?? '',
      appointmentType: json['appointment_type']?.toString() ?? 'consultation',
      startAt: DateTime.tryParse(json['start_at']?.toString() ?? '') ?? now,
      endAt:
          DateTime.tryParse(json['end_at']?.toString() ?? '') ??
          now.add(const Duration(minutes: 30)),
      status: json['status']?.toString() ?? 'new',
      confirmationStatus: json['confirmation_status']?.toString() ?? 'pending',
      color: json['color']?.toString(),
      notes: json['notes']?.toString(),
      internalNotes: json['internal_notes']?.toString(),
      reminderAt: DateTime.tryParse(json['reminder_at']?.toString() ?? ''),
      isWaitingList: _bool(json['is_waiting_list']),
      isEmergency: _bool(json['is_emergency']),
      repeatRule: json['repeat_rule']?.toString(),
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
      'clinic_id': clinicId,
      'branch_id': branchId,
      'patient_id': patientId,
      'patient_uuid': patientUuid,
      'patient_name': patientName,
      'patient_phone': patientPhone,
      'patient_status': patientStatus,
      'doctor_id': doctorId,
      'doctor_uuid': doctorUuid,
      'doctor_name': doctorName,
      'chair_id': chairId,
      'chair_name': chairName,
      'visit_id': visitId,
      'branch_name': branchName,
      'title': title,
      'appointment_type': appointmentType,
      'start_at': startAt.toIso8601String(),
      'end_at': endAt.toIso8601String(),
      'status': status,
      'confirmation_status': confirmationStatus,
      'color': color,
      'notes': notes,
      'internal_notes': internalNotes,
      'reminder_at': reminderAt?.toIso8601String(),
      'is_waiting_list': isWaitingList,
      'is_emergency': isEmergency,
      'repeat_rule': repeatRule,
      'patient_status_override': patientStatusOverride,
      'patient_status_override_reason': patientStatusOverrideReason,
      'sync_version': syncVersion,
      'created_at': createdAt?.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
    };
  }

  Map<String, Object?> toPayload({bool includeSyncVersion = false}) {
    return {
      'clinic_id': clinicId,
      'branch_id': branchId,
      'patient_id': patientId,
      'patient_uuid': patientUuid,
      'doctor_id': doctorId > 0 ? doctorId : null,
      'doctor_uuid': doctorUuid,
      'chair_id': chairId,
      'visit_id': visitId,
      'title': title,
      'appointment_type': appointmentType,
      'start_at': startAt.toIso8601String(),
      'end_at': endAt.toIso8601String(),
      'status': status,
      'confirmation_status': confirmationStatus,
      'color': color,
      'notes': notes,
      'internal_notes': internalNotes,
      'reminder_at': reminderAt?.toIso8601String(),
      'is_waiting_list': isWaitingList,
      'is_emergency': isEmergency,
      'repeat_rule': repeatRule,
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
