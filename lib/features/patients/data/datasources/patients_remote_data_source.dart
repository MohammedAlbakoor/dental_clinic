import '../../../../core/api/api_client.dart';
import '../../../../core/api/api_exception.dart';
import '../../../../core/api/endpoints.dart';
import '../../../../shared/models/export_file_model.dart';
import '../models/patient_list_query.dart';
import '../models/patient_medical_history_model.dart';
import '../models/patient_model.dart';
import '../models/patient_summary_model.dart';
import '../models/patient_tag_model.dart';
import '../models/patient_timeline_item_model.dart';

class PatientsRemoteDataSource {
  const PatientsRemoteDataSource(this._apiClient);

  final ApiClient _apiClient;

  Future<List<PatientModel>> list(PatientListQuery query) async {
    final response = await _apiClient.get<List<PatientModel>>(
      ApiEndpoints.patients,
      queryParameters: query.toQueryParameters(),
      decoder: (json) => _decodeList(json, PatientModel.fromJson),
    );

    return response.data ?? const [];
  }

  Future<PatientModel> get(String uuid) async {
    final response = await _apiClient.get<PatientModel>(
      ApiEndpoints.patient(uuid),
      decoder: (json) => PatientModel.fromJson(_asMap(json)),
    );

    return response.data ??
        (throw const ApiException(message: 'Patient not found.'));
  }

  Future<PatientModel> create(Map<String, Object?> payload) async {
    final response = await _apiClient.post<PatientModel>(
      ApiEndpoints.patients,
      data: payload,
      decoder: (json) => PatientModel.fromJson(_asMap(json)),
    );

    return response.data!;
  }

  Future<PatientModel> update(String uuid, Map<String, Object?> payload) async {
    final response = await _apiClient.put<PatientModel>(
      ApiEndpoints.patient(uuid),
      data: payload,
      decoder: (json) => PatientModel.fromJson(_asMap(json)),
    );

    return response.data!;
  }

  Future<void> delete(String uuid) async {
    await _apiClient.delete<void>(ApiEndpoints.patient(uuid), decoder: (_) {});
  }

  Future<PatientModel> updateMedicalHistory(
    String uuid,
    PatientMedicalHistoryModel medicalHistory,
  ) async {
    final response = await _apiClient.put<PatientModel>(
      ApiEndpoints.patientMedicalHistory(uuid),
      data: medicalHistory.toJson(),
      decoder: (json) => PatientModel.fromJson(_asMap(json)),
    );

    return response.data!;
  }

  Future<List<PatientTimelineItemModel>> timeline(String uuid) async {
    final response = await _apiClient.get<List<PatientTimelineItemModel>>(
      ApiEndpoints.patientTimeline(uuid),
      decoder: (json) => _decodeList(json, PatientTimelineItemModel.fromJson),
    );

    return response.data ?? const [];
  }

  Future<PatientSummaryModel> summary(String uuid) async {
    final response = await _apiClient.get<PatientSummaryModel>(
      ApiEndpoints.patientSummary(uuid),
      decoder: (json) => PatientSummaryModel.fromJson(_asMap(json)),
    );

    return response.data ??
        (throw const ApiException(message: 'Patient summary not found.'));
  }

  Future<ExportFileModel> summaryPdf(String uuid) async {
    final response = await _apiClient.get<ExportFileModel>(
      ApiEndpoints.patientSummaryPdf(uuid),
      decoder: (json) => ExportFileModel.fromJson(_asMap(json)),
    );

    return response.data ??
        (throw const ApiException(message: 'Patient summary PDF not found.'));
  }

  Future<List<PatientTagModel>> tags() async {
    final response = await _apiClient.get<List<PatientTagModel>>(
      ApiEndpoints.patientTags,
      decoder: (json) => _decodeList(json, PatientTagModel.fromJson),
    );

    return response.data ?? const [];
  }

  Future<PatientTagModel> createTag({
    required String name,
    required String color,
  }) async {
    final response = await _apiClient.post<PatientTagModel>(
      ApiEndpoints.patientTags,
      data: {'name': name, 'color': color},
      decoder: (json) => PatientTagModel.fromJson(_asMap(json)),
    );

    return response.data!;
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
