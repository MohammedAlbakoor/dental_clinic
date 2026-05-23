import 'package:dental_clinic/core/api/api_client.dart';
import 'package:dental_clinic/core/api/api_response.dart';
import 'package:dental_clinic/features/patient_portal/data/repositories/patient_portal_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('decodes portal appointment action flags', () async {
    final repository = PatientPortalRepository(
      _FakePortalApiClient({
        '/api/portal/token': {
          'portal': {
            'status': 'active',
            'visibility': {'appointments': true},
          },
          'patient': {
            'uuid': 'patient-uuid',
            'file_number': 'P-001',
            'full_name': 'Portal Patient',
          },
          'appointments': [
            {
              'uuid': 'appointment-uuid',
              'title': 'Consultation',
              'appointment_type': 'consultation',
              'start_at': '2026-05-20T09:00:00Z',
              'status': 'new',
              'confirmation_status': 'pending',
              'can_confirm': true,
              'can_cancel': true,
            },
          ],
        },
      }),
    );

    final portal = await repository.portal('token');

    expect(portal.appointments, hasLength(1));
    expect(portal.appointments.single.uuid, 'appointment-uuid');
    expect(portal.appointments.single.canConfirm, isTrue);
    expect(portal.appointments.single.canCancel, isTrue);
  });

  test('uses portal action endpoints for request confirm and cancel', () async {
    final apiClient = _FakePortalApiClient({
      '/api/portal/token/appointments/request': {
        'appointment': {
          'uuid': 'requested-uuid',
          'title': 'Patient portal appointment request',
          'status': 'new',
          'confirmation_status': 'pending',
          'can_confirm': true,
          'can_cancel': true,
        },
      },
      '/api/portal/token/appointments/requested-uuid/confirm': {
        'appointment': {
          'uuid': 'requested-uuid',
          'title': 'Patient portal appointment request',
          'status': 'confirmed',
          'confirmation_status': 'confirmed',
          'can_confirm': false,
          'can_cancel': true,
        },
      },
      '/api/portal/token/appointments/requested-uuid/cancel': {
        'appointment': {
          'uuid': 'requested-uuid',
          'title': 'Patient portal appointment request',
          'status': 'cancelled',
          'confirmation_status': 'declined',
          'can_confirm': false,
          'can_cancel': false,
        },
      },
    });
    final repository = PatientPortalRepository(apiClient);

    final requested = await repository.requestAppointment(
      'token',
      branchId: 1,
      doctorId: 2,
      startAt: DateTime.utc(2026, 5, 20, 9),
      endAt: DateTime.utc(2026, 5, 20, 9, 30),
    );
    final confirmed = await repository.confirmAppointment(
      'token',
      requested.uuid!,
    );
    final cancelled = await repository.cancelAppointment(
      'token',
      requested.uuid!,
    );

    expect(requested.uuid, 'requested-uuid');
    expect(confirmed.status, 'confirmed');
    expect(cancelled.status, 'cancelled');
    expect(apiClient.requests, [
      '/api/portal/token/appointments/request',
      '/api/portal/token/appointments/requested-uuid/confirm',
      '/api/portal/token/appointments/requested-uuid/cancel',
    ]);
  });
}

class _FakePortalApiClient extends ApiClient {
  _FakePortalApiClient(this.responses) : super(Dio());

  final Map<String, Map<String, dynamic>> responses;
  final List<String> requests = [];

  @override
  Future<ApiResponse<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    T Function(Object? json)? decoder,
  }) async {
    return _response(path, decoder);
  }

  @override
  Future<ApiResponse<T>> post<T>(
    String path, {
    Object? data,
    T Function(Object? json)? decoder,
  }) async {
    return _response(path, decoder);
  }

  ApiResponse<T> _response<T>(
    String path,
    T Function(Object? json)? decoder,
  ) {
    requests.add(path);
    final raw = responses[path] ?? <String, dynamic>{};
    return ApiResponse<T>(
      success: true,
      message: 'OK',
      data: decoder == null ? raw as T : decoder(raw),
    );
  }
}
