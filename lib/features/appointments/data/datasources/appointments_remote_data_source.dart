import '../../../../core/api/api_client.dart';
import '../../../../core/api/api_exception.dart';
import '../../../../core/api/endpoints.dart';
import '../models/appointment_financial_summary_model.dart';
import '../models/appointment_filters.dart';
import '../models/appointment_model.dart';
import '../models/calendar_availability_model.dart';

class AppointmentsRemoteDataSource {
  const AppointmentsRemoteDataSource(this._apiClient);

  final ApiClient _apiClient;

  Future<List<AppointmentModel>> list(AppointmentFilters filters) async {
    final response = await _apiClient.get<List<AppointmentModel>>(
      ApiEndpoints.appointments,
      queryParameters: filters.toQueryParameters(),
      decoder: (json) => _decodeList(json, AppointmentModel.fromJson),
    );

    return response.data ?? const [];
  }

  Future<List<AppointmentModel>> waitingList(AppointmentFilters filters) async {
    final response = await _apiClient.get<List<AppointmentModel>>(
      ApiEndpoints.appointments,
      queryParameters: filters.toQueryParameters(waitingList: true),
      decoder: (json) => _decodeList(json, AppointmentModel.fromJson),
    );

    return response.data ?? const [];
  }

  Future<AppointmentModel> get(String uuid) async {
    final response = await _apiClient.get<AppointmentModel>(
      ApiEndpoints.appointment(uuid),
      decoder: (json) => AppointmentModel.fromJson(_asMap(json)),
    );

    return response.data ??
        (throw const ApiException(message: 'Appointment not found.'));
  }

  Future<AppointmentFinancialSummaryModel> financialSummary(String uuid) async {
    final response = await _apiClient.get<AppointmentFinancialSummaryModel>(
      ApiEndpoints.appointmentFinancialSummary(uuid),
      decoder: (json) =>
          AppointmentFinancialSummaryModel.fromJson(_asMap(json)),
    );

    return response.data ??
        (throw const ApiException(
          message: 'Appointment financial summary not found.',
        ));
  }

  Future<AppointmentModel> create(AppointmentModel appointment) async {
    final response = await _apiClient.post<AppointmentModel>(
      ApiEndpoints.appointments,
      data: appointment.toPayload(),
      decoder: (json) => AppointmentModel.fromJson(_asMap(json)),
    );

    return response.data!;
  }

  Future<AppointmentModel> update(AppointmentModel appointment) async {
    final response = await _apiClient.put<AppointmentModel>(
      ApiEndpoints.appointment(appointment.uuid),
      data: appointment.toPayload(includeSyncVersion: true),
      decoder: (json) => AppointmentModel.fromJson(_asMap(json)),
    );

    return response.data!;
  }

  Future<void> delete(AppointmentModel appointment) async {
    await _apiClient.delete<void>(
      ApiEndpoints.appointment(appointment.uuid),
      decoder: (_) {},
    );
  }

  Future<AppointmentModel> confirm(AppointmentModel appointment) async {
    final response = await _apiClient.post<AppointmentModel>(
      ApiEndpoints.appointmentConfirm(appointment.uuid),
      decoder: (json) => AppointmentModel.fromJson(_asMap(json)),
    );

    return response.data!;
  }

  Future<AppointmentModel> cancel(
    AppointmentModel appointment, {
    String? notes,
  }) async {
    final response = await _apiClient.post<AppointmentModel>(
      ApiEndpoints.appointmentCancel(appointment.uuid),
      data: {'notes': notes},
      decoder: (json) => AppointmentModel.fromJson(_asMap(json)),
    );

    return response.data!;
  }

  Future<AppointmentModel> reschedule(
    AppointmentModel appointment, {
    required DateTime startAt,
    required DateTime endAt,
    int? doctorId,
    String? doctorUuid,
    int? chairId,
    int? branchId,
    String? notes,
  }) async {
    final response = await _apiClient.post<AppointmentModel>(
      ApiEndpoints.appointmentReschedule(appointment.uuid),
      data: {
        'start_at': startAt.toIso8601String(),
        'end_at': endAt.toIso8601String(),
        'doctor_id': doctorId,
        'doctor_uuid': doctorUuid,
        'chair_id': chairId,
        'branch_id': branchId,
        'notes': notes,
        'sync_version': appointment.syncVersion,
      },
      decoder: (json) => AppointmentModel.fromJson(_asMap(json)),
    );

    return response.data!;
  }

  Future<CalendarAvailabilityModel> availability(
    AppointmentFilters filters,
  ) async {
    final response = await _apiClient.get<CalendarAvailabilityModel>(
      ApiEndpoints.calendarAvailability,
      queryParameters: filters.toQueryParameters(),
      decoder: (json) => CalendarAvailabilityModel.fromJson(_asMap(json)),
    );

    return response.data ?? CalendarAvailabilityModel.empty();
  }

  static Map<String, dynamic> _asMap(Object? json) {
    if (json is Map<String, dynamic>) {
      return json;
    }

    return const {};
  }

  static List<T> _decodeList<T>(
    Object? json,
    T Function(Map<String, dynamic> item) decoder,
  ) {
    if (json is! List) {
      return const [];
    }

    return [
      for (final item in json)
        if (item is Map<String, dynamic>) decoder(item),
    ];
  }
}
