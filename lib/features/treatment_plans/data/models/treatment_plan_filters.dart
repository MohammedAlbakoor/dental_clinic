class TreatmentPlanFilters {
  const TreatmentPlanFilters({
    this.patientUuid,
    this.doctorId,
    this.branchId,
    this.status,
    this.approvalStatus,
  });

  final String? patientUuid;
  final int? doctorId;
  final int? branchId;
  final String? status;
  final String? approvalStatus;

  TreatmentPlanFilters copyWith({
    String? patientUuid,
    int? doctorId,
    int? branchId,
    String? status,
    String? approvalStatus,
  }) {
    return TreatmentPlanFilters(
      patientUuid: patientUuid ?? this.patientUuid,
      doctorId: doctorId ?? this.doctorId,
      branchId: branchId ?? this.branchId,
      status: status ?? this.status,
      approvalStatus: approvalStatus ?? this.approvalStatus,
    );
  }

  Map<String, dynamic> toQueryParameters() {
    return {
      if (patientUuid != null && patientUuid!.isNotEmpty)
        'patient_uuid': patientUuid,
      if (doctorId != null) 'doctor_id': doctorId,
      if (branchId != null) 'branch_id': branchId,
      if (status != null && status!.isNotEmpty) 'status': status,
      if (approvalStatus != null && approvalStatus!.isNotEmpty)
        'approval_status': approvalStatus,
    };
  }
}
