import '../../../../core/api/api_client.dart';
import '../../../../core/api/api_exception.dart';
import '../../../../core/api/endpoints.dart';
import '../models/hr_models.dart';

class HrRemoteDataSource {
  const HrRemoteDataSource(this._apiClient);

  final ApiClient _apiClient;

  Future<List<DoctorModel>> doctors({String? search}) async {
    final response = await _apiClient.get<List<DoctorModel>>(
      ApiEndpoints.doctors,
      queryParameters: {
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      },
      decoder: (json) => _decodeList(json, DoctorModel.fromJson),
    );
    return response.data ?? const [];
  }

  Future<DoctorModel> doctor(String uuid) async {
    final response = await _apiClient.get<DoctorModel>(
      ApiEndpoints.doctor(uuid),
      decoder: (json) => DoctorModel.fromJson(_asMap(json)),
    );
    return response.data ??
        (throw const ApiException(message: 'Doctor not found.'));
  }

  Future<DoctorModel> createDoctor(DoctorModel doctor) async {
    final response = await _apiClient.post<DoctorModel>(
      ApiEndpoints.doctors,
      data: doctor.toPayload(),
      decoder: (json) => DoctorModel.fromJson(_asMap(json)),
    );
    return response.data!;
  }

  Future<DoctorModel> updateDoctor(DoctorModel doctor) async {
    final response = await _apiClient.put<DoctorModel>(
      ApiEndpoints.doctor(doctor.uuid),
      data: doctor.toPayload(),
      decoder: (json) => DoctorModel.fromJson(_asMap(json)),
    );
    return response.data!;
  }

  Future<List<EmployeeModel>> employees({int? branchId}) async {
    final response = await _apiClient.get<List<EmployeeModel>>(
      ApiEndpoints.employees,
      queryParameters: _branchQuery(branchId),
      decoder: (json) => _decodeList(json, EmployeeModel.fromJson),
    );
    return response.data ?? const [];
  }

  Future<EmployeeModel> employee(String uuid) async {
    final response = await _apiClient.get<EmployeeModel>(
      ApiEndpoints.employee(uuid),
      decoder: (json) => EmployeeModel.fromJson(_asMap(json)),
    );
    return response.data ??
        (throw const ApiException(message: 'Employee not found.'));
  }

  Future<EmployeeModel> createEmployee(EmployeeModel employee) async {
    final response = await _apiClient.post<EmployeeModel>(
      ApiEndpoints.employees,
      data: employee.toPayload(),
      decoder: (json) => EmployeeModel.fromJson(_asMap(json)),
    );
    return response.data!;
  }

  Future<List<AttendanceModel>> attendance() async {
    final response = await _apiClient.get<List<AttendanceModel>>(
      ApiEndpoints.attendance,
      decoder: (json) => _decodeList(json, AttendanceModel.fromJson),
    );
    return response.data ?? const [];
  }

  Future<AttendanceModel> createAttendance({
    required String employeeUuid,
    required DateTime attendanceDate,
    required String status,
  }) async {
    final response = await _apiClient.post<AttendanceModel>(
      ApiEndpoints.attendance,
      data: {
        'employee_uuid': employeeUuid,
        'attendance_date': attendanceDate.toIso8601String(),
        'status': status,
      },
      decoder: (json) => AttendanceModel.fromJson(_asMap(json)),
    );
    return response.data!;
  }

  Future<List<EmployeeLeaveModel>> employeeLeaves() async {
    final response = await _apiClient.get<List<EmployeeLeaveModel>>(
      ApiEndpoints.employeeLeaves,
      decoder: (json) => _decodeList(json, EmployeeLeaveModel.fromJson),
    );
    return response.data ?? const [];
  }

  Future<EmployeeLeaveModel> createEmployeeLeave(
    EmployeeLeaveModel leave,
  ) async {
    final response = await _apiClient.post<EmployeeLeaveModel>(
      ApiEndpoints.employeeLeaves,
      data: leave.toPayload(),
      decoder: (json) => EmployeeLeaveModel.fromJson(_asMap(json)),
    );
    return response.data!;
  }

  Future<EmployeeLeaveModel> approveEmployeeLeave(String uuid) async {
    final response = await _apiClient.post<EmployeeLeaveModel>(
      ApiEndpoints.employeeLeaveApprove(uuid),
      decoder: (json) => EmployeeLeaveModel.fromJson(_asMap(json)),
    );
    return response.data!;
  }

  Future<EmployeeLeaveModel> rejectEmployeeLeave(String uuid) async {
    final response = await _apiClient.post<EmployeeLeaveModel>(
      ApiEndpoints.employeeLeaveReject(uuid),
      decoder: (json) => EmployeeLeaveModel.fromJson(_asMap(json)),
    );
    return response.data!;
  }

  Future<List<PayrollModel>> payrolls() async {
    final response = await _apiClient.get<List<PayrollModel>>(
      ApiEndpoints.payrolls,
      decoder: (json) => _decodeList(json, PayrollModel.fromJson),
    );
    return response.data ?? const [];
  }

  Future<PayrollModel> createPayroll({
    required int year,
    required int month,
  }) async {
    final response = await _apiClient.post<PayrollModel>(
      ApiEndpoints.payrolls,
      data: {'year': year, 'month': month},
      decoder: (json) => PayrollModel.fromJson(_asMap(json)),
    );
    return response.data!;
  }

  Future<List<CommissionModel>> commissions() async {
    final response = await _apiClient.get<List<CommissionModel>>(
      ApiEndpoints.commissions,
      decoder: (json) => _decodeList(json, CommissionModel.fromJson),
    );
    return response.data ?? const [];
  }

  static Map<String, dynamic> _asMap(Object? json) =>
      json is Map<String, dynamic> ? json : const {};

  static Map<String, dynamic> _branchQuery(int? branchId) {
    final query = <String, dynamic>{};
    if (branchId != null) query['branch_id'] = branchId;
    return query;
  }

  static List<T> _decodeList<T>(
    Object? json,
    T Function(Map<String, dynamic> item) decoder,
  ) {
    if (json is! List) return const [];
    return [
      for (final item in json)
        if (item is Map<String, dynamic>) decoder(item),
    ];
  }
}
