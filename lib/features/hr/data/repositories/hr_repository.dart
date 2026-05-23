import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/network/connectivity_service.dart';
import '../datasources/hr_local_data_source.dart';
import '../datasources/hr_remote_data_source.dart';
import '../models/hr_models.dart';

class HrRepository {
  const HrRepository({
    required HrRemoteDataSource remote,
    required HrLocalDataSource local,
    required ConnectivityService connectivity,
  }) : _remote = remote,
       _local = local,
       _connectivity = connectivity;

  final HrRemoteDataSource _remote;
  final HrLocalDataSource _local;
  final ConnectivityService _connectivity;
  static const _uuid = Uuid();

  Future<List<DoctorModel>> doctors({String? search}) async {
    if (await _isOnline()) {
      try {
        final rows = await _remote.doctors(search: search);
        await _local.upsertDoctors(rows);
        return rows;
      } catch (_) {
        return _local.doctors(search: search);
      }
    }
    return _local.doctors(search: search);
  }

  Future<DoctorModel> doctor(String uuid) async {
    if (await _isOnline()) {
      try {
        final row = await _remote.doctor(uuid);
        await _local.upsertDoctors([row]);
        return row;
      } catch (_) {
        final local = await _local.doctor(uuid);
        if (local != null) return local;
        rethrow;
      }
    }
    final local = await _local.doctor(uuid);
    if (local != null) return local;
    throw StateError('Doctor is not cached locally.');
  }

  Future<DoctorModel> createDoctor(DoctorModel doctor) async {
    final normalized = doctor.uuid.isEmpty
        ? DoctorModel(
            uuid: _uuid.v4(),
            name: doctor.name,
            specialty: doctor.specialty,
            phone: doctor.phone,
            email: doctor.email,
            color: doctor.color,
            commissionType: doctor.commissionType,
            commissionValue: doctor.commissionValue,
            status: doctor.status,
          )
        : doctor;
    if (await _isOnline()) {
      try {
        final saved = await _remote.createDoctor(normalized);
        await _local.upsertDoctors([saved]);
        return saved;
      } catch (_) {
        return _local.savePendingDoctor(normalized);
      }
    }
    return _local.savePendingDoctor(normalized);
  }

  Future<DoctorModel> updateDoctor(DoctorModel doctor) async {
    if (await _isOnline()) {
      try {
        final saved = await _remote.updateDoctor(doctor);
        await _local.upsertDoctors([saved]);
        return saved;
      } catch (_) {
        return _local.savePendingDoctor(doctor, operation: 'update');
      }
    }
    return _local.savePendingDoctor(doctor, operation: 'update');
  }

  Future<List<EmployeeModel>> employees({int? branchId}) async {
    if (await _isOnline()) {
      try {
        final rows = await _remote.employees(branchId: branchId);
        await _local.upsertEmployees(rows);
        return rows;
      } catch (_) {
        return _local.employees(branchId: branchId);
      }
    }
    return _local.employees(branchId: branchId);
  }

  Future<EmployeeModel> employee(String uuid) async {
    if (await _isOnline()) {
      try {
        final row = await _remote.employee(uuid);
        await _local.upsertEmployees([row]);
        return row;
      } catch (_) {
        final local = await _local.employee(uuid);
        if (local != null) return local;
        rethrow;
      }
    }
    final local = await _local.employee(uuid);
    if (local != null) return local;
    throw StateError('Employee is not cached locally.');
  }

  Future<EmployeeModel> createEmployee(EmployeeModel employee) async {
    final normalized = employee.uuid.isEmpty
        ? EmployeeModel(
            uuid: _uuid.v4(),
            name: employee.name,
            phone: employee.phone,
            email: employee.email,
            jobTitle: employee.jobTitle,
            salary: employee.salary,
            hireDate: employee.hireDate,
            branchId: employee.branchId,
            status: employee.status,
          )
        : employee;
    if (await _isOnline()) {
      try {
        final saved = await _remote.createEmployee(normalized);
        await _local.upsertEmployees([saved]);
        return saved;
      } catch (_) {
        return _local.savePendingEmployee(normalized);
      }
    }
    return _local.savePendingEmployee(normalized);
  }

  Future<List<AttendanceModel>> attendance() async {
    if (await _isOnline()) {
      try {
        final rows = await _remote.attendance();
        await _local.upsertAttendance(rows);
        return rows;
      } catch (_) {
        return _local.attendance();
      }
    }
    return _local.attendance();
  }

  Future<AttendanceModel> createAttendance({
    required String employeeUuid,
    required DateTime attendanceDate,
    required String status,
  }) async {
    final cachedEmployee = await _local.employee(employeeUuid);
    if (await _isOnline()) {
      try {
        final saved = await _remote.createAttendance(
          employeeUuid: employeeUuid,
          attendanceDate: attendanceDate,
          status: status,
        );
        await _local.upsertAttendance([saved]);
        return saved;
      } catch (_) {
        return _local.savePendingAttendance(
          AttendanceModel(
            uuid: _uuid.v4(),
            employeeUuid: employeeUuid,
            employeeName: cachedEmployee?.name,
            attendanceDate: attendanceDate,
            status: status,
          ),
        );
      }
    }
    return _local.savePendingAttendance(
      AttendanceModel(
        uuid: _uuid.v4(),
        employeeUuid: employeeUuid,
        employeeName: cachedEmployee?.name,
        attendanceDate: attendanceDate,
        status: status,
      ),
    );
  }

  Future<List<EmployeeLeaveModel>> employeeLeaves() async {
    if (await _isOnline()) {
      try {
        final rows = await _remote.employeeLeaves();
        await _local.upsertEmployeeLeaves(rows);
        return rows;
      } catch (_) {
        return _local.employeeLeaves();
      }
    }
    return _local.employeeLeaves();
  }

  Future<EmployeeLeaveModel> createEmployeeLeave({
    required String employeeUuid,
    required DateTime startDate,
    required DateTime endDate,
    required String type,
    String? notes,
  }) async {
    final leave = EmployeeLeaveModel(
      uuid: _uuid.v4(),
      employeeUuid: employeeUuid,
      startDate: startDate,
      endDate: endDate,
      type: type,
      status: 'pending',
      notes: notes,
    );
    if (await _isOnline()) {
      try {
        final saved = await _remote.createEmployeeLeave(leave);
        await _local.upsertEmployeeLeaves([saved]);
        return saved;
      } catch (_) {
        return _local.savePendingEmployeeLeave(leave);
      }
    }
    return _local.savePendingEmployeeLeave(leave);
  }

  Future<EmployeeLeaveModel> approveEmployeeLeave(String uuid) async {
    final saved = await _remote.approveEmployeeLeave(uuid);
    await _local.upsertEmployeeLeaves([saved]);
    return saved;
  }

  Future<EmployeeLeaveModel> rejectEmployeeLeave(String uuid) async {
    final saved = await _remote.rejectEmployeeLeave(uuid);
    await _local.upsertEmployeeLeaves([saved]);
    return saved;
  }

  Future<List<PayrollModel>> payrolls() async {
    if (await _isOnline()) {
      try {
        final rows = await _remote.payrolls();
        await _local.upsertPayrolls(rows);
        return rows;
      } catch (_) {
        return _local.payrolls();
      }
    }
    return _local.payrolls();
  }

  Future<PayrollModel> createPayroll({
    required int year,
    required int month,
  }) async {
    if (await _isOnline()) {
      try {
        final saved = await _remote.createPayroll(year: year, month: month);
        await _local.upsertPayrolls([saved]);
        return saved;
      } catch (_) {
        return _local.savePendingPayroll(await _localPayroll(year, month));
      }
    }
    return _local.savePendingPayroll(await _localPayroll(year, month));
  }

  Future<List<CommissionModel>> commissions() async {
    if (await _isOnline()) {
      try {
        final rows = await _remote.commissions();
        await _local.upsertCommissions(rows);
        return rows;
      } catch (_) {
        return _local.commissions();
      }
    }
    return _local.commissions();
  }

  Future<bool> _isOnline() async {
    try {
      final current = await _connectivity.current();
      return current.isOnline &&
          !current.results.contains(ConnectivityResult.none);
    } catch (_) {
      return false;
    }
  }

  Future<PayrollModel> _localPayroll(int year, int month) async {
    final employees = await _local.employees();
    final gross = employees
        .where((employee) => employee.status == 'active')
        .fold<double>(0, (sum, employee) => sum + employee.salary);
    return PayrollModel(
      uuid: _uuid.v4(),
      year: year,
      month: month,
      grossTotal: gross,
      netTotal: gross,
      status: 'draft',
    );
  }
}
