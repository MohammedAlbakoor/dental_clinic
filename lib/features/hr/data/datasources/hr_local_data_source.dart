import '../../../../core/database/database.dart';
import '../models/hr_models.dart';

class HrLocalDataSource {
  HrLocalDataSource({OfflineEntityCache? cache})
    : _cache = cache ?? OfflineEntityCache();

  final OfflineEntityCache _cache;

  Future<void> upsertDoctors(List<DoctorModel> doctors) {
    return _cache.upsertSynced(
      DatabaseTables.doctors,
      doctors.map((doctor) => doctor.toJsonPayload()),
      rowForPayload: _doctorRow,
    );
  }

  Future<List<DoctorModel>> doctors({String? search}) async {
    final payloads = await _cache.payloads(
      DatabaseTables.doctors,
      orderBy: 'name ASC',
    );
    final query = search?.trim().toLowerCase();
    return payloads.map(DoctorModel.fromJson).where((doctor) {
      if (query == null || query.isEmpty) return true;
      return doctor.name.toLowerCase().contains(query);
    }).toList();
  }

  Future<DoctorModel?> doctor(String uuid) async {
    final payload = await _cache.payload(DatabaseTables.doctors, uuid);
    return payload == null ? null : DoctorModel.fromJson(payload);
  }

  Future<DoctorModel> savePendingDoctor(
    DoctorModel doctor, {
    String operation = 'create',
  }) async {
    final payload = doctor.toJsonPayload();
    await _cache.upsertQueued(
      DatabaseTables.doctors,
      doctor.uuid,
      operation: operation,
      payload: payload,
      row: _doctorRow(payload),
    );
    return doctor;
  }

  Future<void> upsertEmployees(List<EmployeeModel> employees) {
    return _cache.upsertSynced(
      DatabaseTables.employees,
      employees.map((employee) => employee.toJsonPayload()),
      rowForPayload: _employeeRow,
    );
  }

  Future<List<EmployeeModel>> employees({int? branchId}) async {
    final payloads = await _cache.payloads(
      DatabaseTables.employees,
      where: branchId == null ? null : 'branch_id = $branchId',
      orderBy: 'name ASC',
    );
    return payloads.map(EmployeeModel.fromJson).toList();
  }

  Future<EmployeeModel?> employee(String uuid) async {
    final payload = await _cache.payload(DatabaseTables.employees, uuid);
    return payload == null ? null : EmployeeModel.fromJson(payload);
  }

  Future<EmployeeModel> savePendingEmployee(
    EmployeeModel employee, {
    String operation = 'create',
  }) async {
    final payload = employee.toJsonPayload();
    await _cache.upsertQueued(
      DatabaseTables.employees,
      employee.uuid,
      operation: operation,
      payload: payload,
      row: _employeeRow(payload),
    );
    return employee;
  }

  Future<void> upsertAttendance(List<AttendanceModel> rows) {
    return _cache.upsertSynced(
      DatabaseTables.employeeAttendance,
      rows.map((row) => row.toJsonPayload()),
      rowForPayload: _attendanceRow,
    );
  }

  Future<List<AttendanceModel>> attendance() async {
    final payloads = await _cache.payloads(
      DatabaseTables.employeeAttendance,
      orderBy: 'attendance_date DESC',
    );
    return payloads.map(AttendanceModel.fromJson).toList();
  }

  Future<AttendanceModel> savePendingAttendance(
    AttendanceModel attendance,
  ) async {
    final payload = attendance.toJsonPayload();
    await _cache.upsertQueued(
      DatabaseTables.employeeAttendance,
      attendance.uuid,
      operation: 'create',
      payload: payload,
      row: _attendanceRow(payload),
    );
    return attendance;
  }

  Future<void> upsertEmployeeLeaves(List<EmployeeLeaveModel> leaves) {
    return _cache.upsertSynced(
      DatabaseTables.employeeLeaves,
      leaves.map((leave) => leave.toJsonPayload()),
      rowForPayload: _leaveRow,
    );
  }

  Future<List<EmployeeLeaveModel>> employeeLeaves() async {
    final payloads = await _cache.payloads(
      DatabaseTables.employeeLeaves,
      orderBy: 'start_date DESC',
    );
    return payloads.map(EmployeeLeaveModel.fromJson).toList();
  }

  Future<EmployeeLeaveModel> savePendingEmployeeLeave(
    EmployeeLeaveModel leave,
  ) async {
    final payload = leave.toJsonPayload();
    await _cache.upsertQueued(
      DatabaseTables.employeeLeaves,
      leave.uuid,
      operation: 'create',
      payload: payload,
      row: _leaveRow(payload),
    );
    return leave;
  }

  Future<void> upsertPayrolls(List<PayrollModel> payrolls) {
    return _cache.upsertSynced(
      DatabaseTables.payrolls,
      payrolls.map((payroll) => payroll.toJsonPayload()),
      rowForPayload: _payrollRow,
    );
  }

  Future<List<PayrollModel>> payrolls() async {
    final payloads = await _cache.payloads(
      DatabaseTables.payrolls,
      orderBy: 'year DESC, month DESC',
    );
    return payloads.map(PayrollModel.fromJson).toList();
  }

  Future<PayrollModel> savePendingPayroll(PayrollModel payroll) async {
    final payload = payroll.toJsonPayload();
    await _cache.upsertQueued(
      DatabaseTables.payrolls,
      payroll.uuid,
      operation: 'create',
      payload: payload,
      row: _payrollRow(payload),
    );
    return payroll;
  }

  Future<void> upsertCommissions(List<CommissionModel> commissions) {
    return _cache.upsertSynced(
      DatabaseTables.doctorCommissions,
      commissions.map((commission) => commission.toJsonPayload()),
      rowForPayload: _commissionRow,
    );
  }

  Future<List<CommissionModel>> commissions() async {
    final payloads = await _cache.payloads(
      DatabaseTables.doctorCommissions,
      orderBy: 'updated_at DESC',
    );
    return payloads.map(CommissionModel.fromJson).toList();
  }

  Map<String, Object?> _doctorRow(Map<String, dynamic> payload) => {
    'id': _int(payload['id']),
    'name': payload['name']?.toString() ?? '',
    'specialty': payload['specialty']?.toString(),
    'phone': payload['phone']?.toString(),
    'email': payload['email']?.toString(),
    'status': payload['status']?.toString() ?? 'active',
  };

  Map<String, Object?> _employeeRow(Map<String, dynamic> payload) => {
    'id': _int(payload['id']),
    'name': payload['name']?.toString() ?? '',
    'phone': payload['phone']?.toString(),
    'email': payload['email']?.toString(),
    'job_title': payload['job_title']?.toString(),
    'branch_id': _int(payload['branch_id']),
    'status': payload['status']?.toString() ?? 'active',
  };

  Map<String, Object?> _attendanceRow(Map<String, dynamic> payload) => {
    'employee_uuid': payload['employee_uuid']?.toString() ?? '',
    'employee_name': payload['employee_name']?.toString(),
    'attendance_date':
        payload['attendance_date']?.toString() ??
        DateTime.now().toIso8601String(),
    'check_in': payload['check_in']?.toString(),
    'check_out': payload['check_out']?.toString(),
    'status': payload['status']?.toString() ?? 'present',
  };

  Map<String, Object?> _leaveRow(Map<String, dynamic> payload) => {
    'employee_uuid': payload['employee_uuid']?.toString() ?? '',
    'employee_name': payload['employee_name']?.toString(),
    'start_date':
        payload['start_date']?.toString() ?? DateTime.now().toIso8601String(),
    'end_date':
        payload['end_date']?.toString() ?? DateTime.now().toIso8601String(),
    'type': payload['type']?.toString() ?? 'annual',
    'status': payload['status']?.toString() ?? 'pending',
    'notes': payload['notes']?.toString(),
  };

  Map<String, Object?> _payrollRow(Map<String, dynamic> payload) => {
    'year': _int(payload['year']) ?? 0,
    'month': _int(payload['month']) ?? 0,
    'gross_total': _double(payload['gross_total']),
    'deductions_total': _double(payload['deductions_total']),
    'advances_total': _double(payload['advances_total']),
    'net_total': _double(payload['net_total']),
    'status': payload['status']?.toString() ?? 'draft',
  };

  Map<String, Object?> _commissionRow(Map<String, dynamic> payload) => {
    'doctor_uuid': payload['doctor_uuid']?.toString(),
    'doctor_name': payload['doctor_name']?.toString() ?? '',
    'revenue_amount': _double(payload['revenue_amount']),
    'commission_amount': _double(payload['commission_amount']),
    'status': payload['status']?.toString() ?? 'due',
  };

  int? _int(Object? value) =>
      value is int ? value : int.tryParse(value?.toString() ?? '');

  double _double(Object? value) => value is num
      ? value.toDouble()
      : double.tryParse(value?.toString() ?? '') ?? 0;
}

extension DoctorLocalPayloads on DoctorModel {
  Map<String, dynamic> toJsonPayload() => {
    'uuid': uuid,
    'id': id,
    ...toPayload(),
  };
}

extension EmployeeLocalPayloads on EmployeeModel {
  Map<String, dynamic> toJsonPayload() => {
    'uuid': uuid,
    'id': id,
    ...toPayload(),
  };
}

extension AttendanceLocalPayloads on AttendanceModel {
  Map<String, dynamic> toJsonPayload() => {
    'uuid': uuid,
    'employee_uuid': employeeUuid,
    'employee_name': employeeName,
    'attendance_date': attendanceDate.toIso8601String(),
    'check_in': checkIn?.toIso8601String(),
    'check_out': checkOut?.toIso8601String(),
    'status': status,
    'notes': notes,
  };
}

extension EmployeeLeaveLocalPayloads on EmployeeLeaveModel {
  Map<String, dynamic> toJsonPayload() => {
    'uuid': uuid,
    'employee_uuid': employeeUuid,
    'employee_name': employeeName,
    ...toPayload(),
  };
}

extension PayrollLocalPayloads on PayrollModel {
  Map<String, dynamic> toJsonPayload() => {
    'uuid': uuid,
    'year': year,
    'month': month,
    'gross_total': grossTotal,
    'deductions_total': deductionsTotal,
    'advances_total': advancesTotal,
    'net_total': netTotal,
    'status': status,
  };
}

extension CommissionLocalPayloads on CommissionModel {
  Map<String, dynamic> toJsonPayload() => {
    'uuid': doctorUuid ?? doctorName,
    'doctor_uuid': doctorUuid,
    'doctor_name': doctorName,
    'revenue_amount': revenueAmount,
    'commission_amount': commissionAmount,
    'status': status,
  };
}
