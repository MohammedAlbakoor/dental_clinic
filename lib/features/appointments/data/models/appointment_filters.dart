enum CalendarViewMode { day, week, month }

enum CalendarGroupMode { none, doctor, chair }

class AppointmentFilters {
  AppointmentFilters({
    this.viewMode = CalendarViewMode.week,
    this.groupMode = CalendarGroupMode.none,
    DateTime? anchorDate,
    this.branchId,
    this.doctorId,
    this.doctorUuid,
    this.chairId,
    this.patientUuid,
    this.status,
    this.showWaitingList = true,
    this.includeDateRange = true,
  }) : anchorDate = anchorDate ?? _today();

  final CalendarViewMode viewMode;
  final CalendarGroupMode groupMode;
  final DateTime anchorDate;
  final int? branchId;
  final int? doctorId;
  final String? doctorUuid;
  final int? chairId;
  final String? patientUuid;
  final String? status;
  final bool showWaitingList;
  final bool includeDateRange;

  DateTime get rangeStart {
    final date = DateTime(anchorDate.year, anchorDate.month, anchorDate.day);
    return switch (viewMode) {
      CalendarViewMode.day => date,
      CalendarViewMode.week => date.subtract(Duration(days: date.weekday - 1)),
      CalendarViewMode.month => DateTime(date.year, date.month),
    };
  }

  DateTime get rangeEnd {
    return switch (viewMode) {
      CalendarViewMode.day => rangeStart.add(const Duration(days: 1)),
      CalendarViewMode.week => rangeStart.add(const Duration(days: 7)),
      CalendarViewMode.month => DateTime(anchorDate.year, anchorDate.month + 1),
    };
  }

  AppointmentFilters copyWith({
    CalendarViewMode? viewMode,
    CalendarGroupMode? groupMode,
    DateTime? anchorDate,
    int? branchId,
    int? doctorId,
    String? doctorUuid,
    int? chairId,
    String? patientUuid,
    String? status,
    bool? showWaitingList,
    bool? includeDateRange,
    bool clearBranch = false,
    bool clearDoctor = false,
    bool clearChair = false,
    bool clearPatient = false,
    bool clearStatus = false,
  }) {
    return AppointmentFilters(
      viewMode: viewMode ?? this.viewMode,
      groupMode: groupMode ?? this.groupMode,
      anchorDate: anchorDate ?? this.anchorDate,
      branchId: clearBranch ? null : branchId ?? this.branchId,
      doctorId: clearDoctor ? null : doctorId ?? this.doctorId,
      doctorUuid: clearDoctor ? null : doctorUuid ?? this.doctorUuid,
      chairId: clearChair ? null : chairId ?? this.chairId,
      patientUuid: clearPatient ? null : patientUuid ?? this.patientUuid,
      status: clearStatus ? null : status ?? this.status,
      showWaitingList: showWaitingList ?? this.showWaitingList,
      includeDateRange: includeDateRange ?? this.includeDateRange,
    );
  }

  Map<String, Object?> toQueryParameters({bool waitingList = false}) {
    return {
      if (includeDateRange) 'from': rangeStart.toIso8601String(),
      if (includeDateRange) 'to': rangeEnd.toIso8601String(),
      if (doctorId != null) 'doctor_id': doctorId,
      if (doctorUuid != null && doctorUuid!.isNotEmpty)
        'doctor_uuid': doctorUuid,
      if (chairId != null) 'chair_id': chairId,
      if (branchId != null) 'branch_id': branchId,
      if (patientUuid != null && patientUuid!.isNotEmpty)
        'patient_uuid': patientUuid,
      if (status != null) 'status': status,
      if (waitingList) 'waiting_list': true,
    };
  }
}

DateTime _today() {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day);
}
