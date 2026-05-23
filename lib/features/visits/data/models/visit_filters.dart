class VisitFilters {
  VisitFilters({
    this.patientUuid,
    this.doctorId,
    this.doctorUuid,
    this.branchId,
    this.status,
    DateTime? from,
    DateTime? to,
  }) : from = from ?? DateTime(DateTime.now().year, DateTime.now().month, 1),
       to = to ?? DateTime(DateTime.now().year, DateTime.now().month + 1, 1);

  final String? patientUuid;
  final int? doctorId;
  final String? doctorUuid;
  final int? branchId;
  final String? status;
  final DateTime from;
  final DateTime to;

  VisitFilters copyWith({
    String? patientUuid,
    int? doctorId,
    String? doctorUuid,
    int? branchId,
    String? status,
    DateTime? from,
    DateTime? to,
    bool clearPatient = false,
    bool clearDoctor = false,
    bool clearBranch = false,
    bool clearStatus = false,
  }) {
    return VisitFilters(
      patientUuid: clearPatient ? null : patientUuid ?? this.patientUuid,
      doctorId: clearDoctor ? null : doctorId ?? this.doctorId,
      doctorUuid: clearDoctor ? null : doctorUuid ?? this.doctorUuid,
      branchId: clearBranch ? null : branchId ?? this.branchId,
      status: clearStatus ? null : status ?? this.status,
      from: from ?? this.from,
      to: to ?? this.to,
    );
  }

  Map<String, Object?> toQueryParameters() {
    return {
      if (patientUuid != null) 'patient_uuid': patientUuid,
      if (doctorId != null) 'doctor_id': doctorId,
      if (doctorUuid != null && doctorUuid!.isNotEmpty)
        'doctor_uuid': doctorUuid,
      if (branchId != null) 'branch_id': branchId,
      if (status != null) 'status': status,
      'from': from.toIso8601String(),
      'to': to.toIso8601String(),
    };
  }
}
