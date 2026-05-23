class DoctorModel {
  const DoctorModel({
    required this.uuid,
    required this.name,
    this.id,
    this.specialty,
    this.phone,
    this.email,
    this.color = '#0078d4',
    this.commissionType = 'percentage',
    this.commissionValue = 0,
    this.status = 'active',
  });

  final int? id;
  final String uuid;
  final String name;
  final String? specialty;
  final String? phone;
  final String? email;
  final String color;
  final String commissionType;
  final double commissionValue;
  final String status;

  factory DoctorModel.fromJson(Map<String, dynamic> json) => DoctorModel(
    id: int.tryParse(json['id']?.toString() ?? ''),
    uuid: json['uuid']?.toString() ?? '',
    name: json['name']?.toString() ?? '',
    specialty: json['specialty']?.toString(),
    phone: json['phone']?.toString(),
    email: json['email']?.toString(),
    color: json['color']?.toString() ?? '#0078d4',
    commissionType: json['commission_type']?.toString() ?? 'percentage',
    commissionValue:
        double.tryParse(json['commission_value']?.toString() ?? '') ?? 0,
    status: json['status']?.toString() ?? 'active',
  );

  Map<String, Object?> toPayload() => {
    'name': name,
    'specialty': specialty,
    'phone': phone,
    'email': email,
    'color': color,
    'commission_type': commissionType,
    'commission_value': commissionValue,
    'status': status,
  };
}

class EmployeeModel {
  const EmployeeModel({
    required this.uuid,
    required this.name,
    this.id,
    this.phone,
    this.email,
    this.jobTitle,
    this.salary = 0,
    this.hireDate,
    this.branchId,
    this.status = 'active',
  });

  final int? id;
  final String uuid;
  final String name;
  final String? phone;
  final String? email;
  final String? jobTitle;
  final double salary;
  final DateTime? hireDate;
  final int? branchId;
  final String status;

  factory EmployeeModel.fromJson(Map<String, dynamic> json) => EmployeeModel(
    id: int.tryParse(json['id']?.toString() ?? ''),
    uuid: json['uuid']?.toString() ?? '',
    name: json['name']?.toString() ?? '',
    phone: json['phone']?.toString(),
    email: json['email']?.toString(),
    jobTitle: json['job_title']?.toString(),
    salary: double.tryParse(json['salary']?.toString() ?? '') ?? 0,
    hireDate: DateTime.tryParse(json['hire_date']?.toString() ?? ''),
    branchId: int.tryParse(json['branch_id']?.toString() ?? ''),
    status: json['status']?.toString() ?? 'active',
  );

  Map<String, Object?> toPayload() => {
    'name': name,
    'phone': phone,
    'email': email,
    'job_title': jobTitle,
    'salary': salary,
    'hire_date': hireDate?.toIso8601String(),
    'branch_id': branchId,
    'status': status,
  };
}

class AttendanceModel {
  const AttendanceModel({
    required this.uuid,
    required this.employeeUuid,
    required this.attendanceDate,
    required this.status,
    this.employeeName,
    this.checkIn,
    this.checkOut,
    this.notes,
  });

  final String uuid;
  final String employeeUuid;
  final String? employeeName;
  final DateTime attendanceDate;
  final DateTime? checkIn;
  final DateTime? checkOut;
  final String status;
  final String? notes;

  factory AttendanceModel.fromJson(Map<String, dynamic> json) =>
      AttendanceModel(
        uuid: json['uuid']?.toString() ?? '',
        employeeUuid: json['employee_uuid']?.toString() ?? '',
        employeeName: json['employee_name']?.toString(),
        attendanceDate:
            DateTime.tryParse(json['attendance_date']?.toString() ?? '') ??
            DateTime.now(),
        checkIn: DateTime.tryParse(json['check_in']?.toString() ?? ''),
        checkOut: DateTime.tryParse(json['check_out']?.toString() ?? ''),
        status: json['status']?.toString() ?? 'present',
        notes: json['notes']?.toString(),
      );
}

class EmployeeLeaveModel {
  const EmployeeLeaveModel({
    required this.uuid,
    required this.employeeUuid,
    required this.startDate,
    required this.endDate,
    required this.type,
    required this.status,
    this.employeeName,
    this.notes,
  });

  final String uuid;
  final String employeeUuid;
  final String? employeeName;
  final DateTime startDate;
  final DateTime endDate;
  final String type;
  final String status;
  final String? notes;

  factory EmployeeLeaveModel.fromJson(Map<String, dynamic> json) {
    return EmployeeLeaveModel(
      uuid: json['uuid']?.toString() ?? '',
      employeeUuid: json['employee_uuid']?.toString() ?? '',
      employeeName: json['employee_name']?.toString(),
      startDate:
          DateTime.tryParse(json['start_date']?.toString() ?? '') ??
          DateTime.now(),
      endDate:
          DateTime.tryParse(json['end_date']?.toString() ?? '') ??
          DateTime.now(),
      type: json['type']?.toString() ?? 'annual',
      status: json['status']?.toString() ?? 'pending',
      notes: json['notes']?.toString(),
    );
  }

  Map<String, Object?> toPayload() => {
    'employee_uuid': employeeUuid,
    'start_date': _dateOnly(startDate),
    'end_date': _dateOnly(endDate),
    'type': type,
    'status': status,
    'notes': notes,
  };
}

class PayrollModel {
  const PayrollModel({
    required this.uuid,
    required this.year,
    required this.month,
    this.grossTotal = 0,
    this.deductionsTotal = 0,
    this.advancesTotal = 0,
    this.netTotal = 0,
    this.status = 'draft',
  });

  final String uuid;
  final int year;
  final int month;
  final double grossTotal;
  final double deductionsTotal;
  final double advancesTotal;
  final double netTotal;
  final String status;

  factory PayrollModel.fromJson(Map<String, dynamic> json) => PayrollModel(
    uuid: json['uuid']?.toString() ?? '',
    year: int.tryParse(json['year']?.toString() ?? '') ?? 0,
    month: int.tryParse(json['month']?.toString() ?? '') ?? 0,
    grossTotal: double.tryParse(json['gross_total']?.toString() ?? '') ?? 0,
    deductionsTotal:
        double.tryParse(json['deductions_total']?.toString() ?? '') ?? 0,
    advancesTotal:
        double.tryParse(json['advances_total']?.toString() ?? '') ?? 0,
    netTotal: double.tryParse(json['net_total']?.toString() ?? '') ?? 0,
    status: json['status']?.toString() ?? 'draft',
  );
}

class CommissionModel {
  const CommissionModel({
    required this.doctorName,
    required this.commissionAmount,
    this.doctorUuid,
    this.revenueAmount = 0,
    this.status = 'due',
  });

  final String? doctorUuid;
  final String doctorName;
  final double revenueAmount;
  final double commissionAmount;
  final String status;

  factory CommissionModel.fromJson(Map<String, dynamic> json) =>
      CommissionModel(
        doctorUuid: json['doctor_uuid']?.toString(),
        doctorName: json['doctor_name']?.toString() ?? '',
        revenueAmount:
            double.tryParse(json['revenue_amount']?.toString() ?? '') ?? 0,
        commissionAmount:
            double.tryParse(json['commission_amount']?.toString() ?? '') ?? 0,
        status: json['status']?.toString() ?? 'due',
      );
}

String _dateOnly(DateTime value) {
  return '${value.year.toString().padLeft(4, '0')}-'
      '${value.month.toString().padLeft(2, '0')}-'
      '${value.day.toString().padLeft(2, '0')}';
}
