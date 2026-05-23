import '../../../../core/api/api_client.dart';
import '../../../../core/api/endpoints.dart';
import '../models/patient_portal_model.dart';

class PatientPortalRepository {
  const PatientPortalRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<PatientPortalModel> portal(String token) async {
    final response = await _apiClient.get<PatientPortalModel>(
      _portal(token),
      decoder: (json) => PatientPortalModel.fromJson(_asMap(json)),
    );

    return response.data!;
  }

  Future<PortalSummaryItemModel> requestAppointment(
    String token, {
    required int branchId,
    required int doctorId,
    int? chairId,
    required DateTime startAt,
    required DateTime endAt,
    String appointmentType = 'consultation',
    String? notes,
  }) async {
    final response = await _apiClient.post<PortalSummaryItemModel>(
      '${_portal(token)}/appointments/request',
      data: {
        'branch_id': branchId,
        'doctor_id': doctorId,
        'chair_id': chairId,
        'appointment_type': appointmentType,
        'start_at': startAt.toIso8601String(),
        'end_at': endAt.toIso8601String(),
        'notes': notes,
      },
      decoder: (json) => _appointmentFromAction(json),
    );

    return response.data!;
  }

  Future<PortalSummaryItemModel> confirmAppointment(
    String token,
    String appointmentUuid,
  ) async {
    final response = await _apiClient.post<PortalSummaryItemModel>(
      '${_portal(token)}/appointments/$appointmentUuid/confirm',
      decoder: (json) => _appointmentFromAction(json),
    );

    return response.data!;
  }

  Future<PortalSummaryItemModel> cancelAppointment(
    String token,
    String appointmentUuid, {
    String? notes,
  }) async {
    final response = await _apiClient.post<PortalSummaryItemModel>(
      '${_portal(token)}/appointments/$appointmentUuid/cancel',
      data: {'notes': notes},
      decoder: (json) => _appointmentFromAction(json),
    );

    return response.data!;
  }

  Map<String, dynamic> _asMap(Object? json) {
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  PortalSummaryItemModel _appointmentFromAction(Object? json) {
    final map = _asMap(json);
    final appointment = map['appointment'];
    return PortalSummaryItemModel.fromAppointmentJson(_asMap(appointment));
  }

  String _portal(String token) => ApiEndpoints.patientPortal(token);
}
