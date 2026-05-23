import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/network/connectivity_service.dart';
import '../../../../core/permissions/permission_keys.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../branches/presentation/providers/branch_context_provider.dart';
import '../../data/datasources/hr_local_data_source.dart';
import '../../data/datasources/hr_remote_data_source.dart';
import '../../data/models/hr_models.dart';
import '../../data/repositories/hr_repository.dart';

final hrRemoteDataSourceProvider = Provider<HrRemoteDataSource>((ref) {
  return HrRemoteDataSource(ref.watch(apiClientProvider));
});

final hrLocalDataSourceProvider = Provider<HrLocalDataSource>((ref) {
  return HrLocalDataSource();
});

final hrRepositoryProvider = Provider<HrRepository>((ref) {
  return HrRepository(
    remote: ref.watch(hrRemoteDataSourceProvider),
    local: ref.watch(hrLocalDataSourceProvider),
    connectivity: ref.watch(connectivityServiceProvider),
  );
});

final doctorsProvider = FutureProvider<List<DoctorModel>>((ref) async {
  if (!ref
      .watch(authControllerProvider)
      .hasPermission(PermissionKeys.doctorsView)) {
    return const [];
  }
  return ref.watch(hrRepositoryProvider).doctors();
});

final doctorDetailsProvider = FutureProvider.family<DoctorModel?, String>((
  ref,
  uuid,
) async {
  if (!ref
      .watch(authControllerProvider)
      .hasPermission(PermissionKeys.doctorsView)) {
    return null;
  }
  return ref.watch(hrRepositoryProvider).doctor(uuid);
});

final employeesProvider = FutureProvider<List<EmployeeModel>>((ref) async {
  if (!ref
      .watch(authControllerProvider)
      .hasPermission(PermissionKeys.employeesView)) {
    return const [];
  }
  final branchId = await ref.watch(selectedBranchIdProvider.future);
  return ref.watch(hrRepositoryProvider).employees(branchId: branchId);
});

final employeeDetailsProvider = FutureProvider.family<EmployeeModel?, String>((
  ref,
  uuid,
) async {
  if (!ref
      .watch(authControllerProvider)
      .hasPermission(PermissionKeys.employeesView)) {
    return null;
  }
  return ref.watch(hrRepositoryProvider).employee(uuid);
});

final attendanceProvider = FutureProvider<List<AttendanceModel>>((ref) async {
  if (!ref
      .watch(authControllerProvider)
      .hasPermission(PermissionKeys.employeesView)) {
    return const [];
  }
  return ref.watch(hrRepositoryProvider).attendance();
});

final employeeLeavesProvider = FutureProvider<List<EmployeeLeaveModel>>((
  ref,
) async {
  if (!ref
      .watch(authControllerProvider)
      .hasPermission(PermissionKeys.employeeLeavesView)) {
    return const [];
  }
  return ref.watch(hrRepositoryProvider).employeeLeaves();
});

final payrollsProvider = FutureProvider<List<PayrollModel>>((ref) async {
  if (!ref
      .watch(authControllerProvider)
      .hasPermission(PermissionKeys.payrollView)) {
    return const [];
  }
  return ref.watch(hrRepositoryProvider).payrolls();
});

final commissionsProvider = FutureProvider<List<CommissionModel>>((ref) async {
  if (!ref
      .watch(authControllerProvider)
      .hasPermission(PermissionKeys.commissionsView)) {
    return const [];
  }
  return ref.watch(hrRepositoryProvider).commissions();
});

class HrActionState {
  const HrActionState({this.isSaving = false, this.errorMessage});
  final bool isSaving;
  final String? errorMessage;
}

class HrActionController extends Notifier<HrActionState> {
  @override
  HrActionState build() => const HrActionState();

  Future<DoctorModel?> createDoctor(DoctorModel doctor) async {
    state = const HrActionState(isSaving: true);
    try {
      final saved = await ref.read(hrRepositoryProvider).createDoctor(doctor);
      ref.invalidate(doctorsProvider);
      state = const HrActionState();
      return saved;
    } catch (error) {
      state = HrActionState(errorMessage: error.toString());
      return null;
    }
  }

  Future<DoctorModel?> updateDoctor(DoctorModel doctor) async {
    state = const HrActionState(isSaving: true);
    try {
      final saved = await ref.read(hrRepositoryProvider).updateDoctor(doctor);
      ref.invalidate(doctorsProvider);
      ref.invalidate(doctorDetailsProvider(saved.uuid));
      state = const HrActionState();
      return saved;
    } catch (error) {
      state = HrActionState(errorMessage: error.toString());
      return null;
    }
  }

  Future<EmployeeModel?> createEmployee(EmployeeModel employee) async {
    state = const HrActionState(isSaving: true);
    try {
      final branchId = await ref.read(selectedBranchIdProvider.future);
      final saved = await ref
          .read(hrRepositoryProvider)
          .createEmployee(_employeeForBranch(employee, branchId));
      ref.invalidate(employeesProvider);
      state = const HrActionState();
      return saved;
    } catch (error) {
      state = HrActionState(errorMessage: error.toString());
      return null;
    }
  }

  Future<AttendanceModel?> createAttendance(String employeeUuid) async {
    state = const HrActionState(isSaving: true);
    try {
      final saved = await ref
          .read(hrRepositoryProvider)
          .createAttendance(
            employeeUuid: employeeUuid,
            attendanceDate: DateTime.now(),
            status: 'present',
          );
      ref.invalidate(attendanceProvider);
      state = const HrActionState();
      return saved;
    } catch (error) {
      state = HrActionState(errorMessage: error.toString());
      return null;
    }
  }

  Future<EmployeeLeaveModel?> createEmployeeLeave({
    required String employeeUuid,
    required DateTime startDate,
    required DateTime endDate,
    required String type,
    String? notes,
  }) async {
    state = const HrActionState(isSaving: true);
    try {
      final saved = await ref
          .read(hrRepositoryProvider)
          .createEmployeeLeave(
            employeeUuid: employeeUuid,
            startDate: startDate,
            endDate: endDate,
            type: type,
            notes: notes,
          );
      ref.invalidate(employeeLeavesProvider);
      state = const HrActionState();
      return saved;
    } catch (error) {
      state = HrActionState(errorMessage: error.toString());
      return null;
    }
  }

  Future<EmployeeLeaveModel?> approveEmployeeLeave(String uuid) async {
    state = const HrActionState(isSaving: true);
    try {
      final saved = await ref
          .read(hrRepositoryProvider)
          .approveEmployeeLeave(uuid);
      ref.invalidate(employeeLeavesProvider);
      state = const HrActionState();
      return saved;
    } catch (error) {
      state = HrActionState(errorMessage: error.toString());
      return null;
    }
  }

  Future<EmployeeLeaveModel?> rejectEmployeeLeave(String uuid) async {
    state = const HrActionState(isSaving: true);
    try {
      final saved = await ref
          .read(hrRepositoryProvider)
          .rejectEmployeeLeave(uuid);
      ref.invalidate(employeeLeavesProvider);
      state = const HrActionState();
      return saved;
    } catch (error) {
      state = HrActionState(errorMessage: error.toString());
      return null;
    }
  }

  Future<PayrollModel?> createPayroll() async {
    state = const HrActionState(isSaving: true);
    try {
      final now = DateTime.now();
      final saved = await ref
          .read(hrRepositoryProvider)
          .createPayroll(year: now.year, month: now.month);
      ref.invalidate(payrollsProvider);
      state = const HrActionState();
      return saved;
    } catch (error) {
      state = HrActionState(errorMessage: error.toString());
      return null;
    }
  }

  EmployeeModel _employeeForBranch(EmployeeModel employee, int? branchId) {
    if (employee.branchId != null || branchId == null) return employee;
    return EmployeeModel(
      id: employee.id,
      uuid: employee.uuid,
      name: employee.name,
      phone: employee.phone,
      email: employee.email,
      jobTitle: employee.jobTitle,
      salary: employee.salary,
      hireDate: employee.hireDate,
      branchId: branchId,
      status: employee.status,
    );
  }
}

final hrActionControllerProvider =
    NotifierProvider<HrActionController, HrActionState>(HrActionController.new);
