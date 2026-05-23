class FinanceFilters {
  FinanceFilters({
    this.patientUuid,
    this.visitUuid,
    this.doctorId,
    this.branchId,
    this.status,
    this.paymentMethod,
    this.category,
    this.includeDateRange = true,
    DateTime? from,
    DateTime? to,
  }) : from = from ?? DateTime(DateTime.now().year, DateTime.now().month, 1),
       to = to ?? DateTime(DateTime.now().year, DateTime.now().month + 1, 1);

  final String? patientUuid;
  final String? visitUuid;
  final int? doctorId;
  final int? branchId;
  final String? status;
  final String? paymentMethod;
  final String? category;
  final bool includeDateRange;
  final DateTime from;
  final DateTime to;

  FinanceFilters copyWith({
    String? patientUuid,
    String? visitUuid,
    int? doctorId,
    int? branchId,
    String? status,
    String? paymentMethod,
    String? category,
    bool? includeDateRange,
    DateTime? from,
    DateTime? to,
    bool clearPatient = false,
    bool clearVisit = false,
    bool clearDoctor = false,
    bool clearBranch = false,
    bool clearStatus = false,
    bool clearPaymentMethod = false,
    bool clearCategory = false,
  }) {
    return FinanceFilters(
      patientUuid: clearPatient ? null : patientUuid ?? this.patientUuid,
      visitUuid: clearVisit ? null : visitUuid ?? this.visitUuid,
      doctorId: clearDoctor ? null : doctorId ?? this.doctorId,
      branchId: clearBranch ? null : branchId ?? this.branchId,
      status: clearStatus ? null : status ?? this.status,
      paymentMethod: clearPaymentMethod
          ? null
          : paymentMethod ?? this.paymentMethod,
      category: clearCategory ? null : category ?? this.category,
      includeDateRange: includeDateRange ?? this.includeDateRange,
      from: from ?? this.from,
      to: to ?? this.to,
    );
  }

  Map<String, Object?> toQueryParameters() {
    return {
      if (patientUuid != null) 'patient_uuid': patientUuid,
      if (visitUuid != null) 'visit_uuid': visitUuid,
      if (doctorId != null) 'doctor_id': doctorId,
      if (branchId != null) 'branch_id': branchId,
      if (status != null) 'status': status,
      if (paymentMethod != null) 'payment_method': paymentMethod,
      if (category != null) 'category': category,
      if (includeDateRange) 'from': from.toIso8601String(),
      if (includeDateRange) 'to': to.toIso8601String(),
    };
  }
}
