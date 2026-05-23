import 'package:dio/dio.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/api/endpoints.dart';
import '../../../../shared/models/export_file_model.dart';
import '../models/dental_chart_clinical_models.dart';
import '../models/dental_chart_item_model.dart';
import '../models/dental_chart_model.dart';
import '../models/dental_condition_model.dart';
import '../models/tooth_event_model.dart';

class DentalChartRemoteDataSource {
  const DentalChartRemoteDataSource(this._apiClient);

  final ApiClient _apiClient;

  Future<DentalChartModel> chart(
    String patientUuid, {
    required String dentitionType,
    String? status,
    String? toothNumber,
    String? surface,
    String? conditionCode,
    String? severity,
    int? doctorId,
    bool hasAttachments = false,
    bool hasLabCases = false,
    bool hasPrescriptions = false,
    bool hasNotes = false,
    bool showHistory = false,
  }) async {
    final queryParameters = <String, dynamic>{
      'dentition_type': dentitionType,
      'show_history': showHistory,
    };
    if (status != null) {
      queryParameters['status'] = status;
    }
    if (toothNumber != null && toothNumber.isNotEmpty) {
      queryParameters['tooth_number'] = toothNumber;
    }
    if (surface != null) {
      queryParameters['surface'] = surface;
    }
    if (conditionCode != null) {
      queryParameters['condition_code'] = conditionCode;
    }
    if (severity != null) {
      queryParameters['severity'] = severity;
    }
    if (doctorId != null) {
      queryParameters['doctor_id'] = doctorId;
    }
    if (hasAttachments) queryParameters['has_attachments'] = true;
    if (hasLabCases) queryParameters['has_lab_cases'] = true;
    if (hasPrescriptions) queryParameters['has_prescriptions'] = true;
    if (hasNotes) queryParameters['has_notes'] = true;

    final response = await _apiClient.get<DentalChartModel>(
      ApiEndpoints.patientDentalChart(patientUuid),
      queryParameters: queryParameters,
      decoder: (json) => DentalChartModel.fromJson(_asMap(json)),
    );

    return response.data ??
        DentalChartModel(
          patientUuid: patientUuid,
          items: const [],
          conditions: const [],
          surfaces: const [],
          statuses: const [],
          severities: const [],
        );
  }

  Future<List<DentalConditionModel>> conditions() async {
    final response = await _apiClient.get<List<DentalConditionModel>>(
      ApiEndpoints.dentalChartConditions,
      decoder: (json) {
        final data = _asMap(json);
        return _decodeList(data['conditions'], DentalConditionModel.fromJson);
      },
    );

    return response.data ?? const [];
  }

  Future<DentalChartItemModel> createItem(
    String patientUuid,
    DentalChartItemModel item,
  ) async {
    final response = await _apiClient.post<DentalChartItemModel>(
      ApiEndpoints.patientDentalChartItems(patientUuid),
      data: item.toPayload(),
      decoder: (json) => DentalChartItemModel.fromJson(_asMap(json)),
    );

    return response.data!;
  }

  Future<DentalChartItemModel> updateItem(DentalChartItemModel item) async {
    final response = await _apiClient.put<DentalChartItemModel>(
      ApiEndpoints.dentalChartItem(item.uuid),
      data: item.toPayload(includeSyncVersion: true),
      decoder: (json) => DentalChartItemModel.fromJson(_asMap(json)),
    );

    return response.data!;
  }

  Future<void> deleteItem(DentalChartItemModel item) async {
    await _apiClient.delete<void>(
      ApiEndpoints.dentalChartItem(item.uuid),
      decoder: (_) {},
    );
  }

  Future<List<ToothEventModel>> toothTimeline(
    String patientUuid,
    String toothNumber,
  ) async {
    final response = await _apiClient.get<List<ToothEventModel>>(
      ApiEndpoints.toothTimeline(patientUuid, toothNumber),
      decoder: (json) => _decodeList(json, ToothEventModel.fromJson),
    );

    return response.data ?? const [];
  }

  Future<ToothEventModel> createToothEvent({
    required String patientUuid,
    required String toothNumber,
    required String eventType,
    String? notes,
    double? amount,
  }) async {
    final response = await _apiClient.post<ToothEventModel>(
      ApiEndpoints.toothEvents(patientUuid, toothNumber),
      data: {'event_type': eventType, 'notes': notes, 'amount': amount},
      decoder: (json) => ToothEventModel.fromJson(_asMap(json)),
    );

    return response.data!;
  }

  Future<ToothClinicalContextModel> toothContext(
    String patientUuid,
    String toothNumber,
  ) async {
    final response = await _apiClient.get<ToothClinicalContextModel>(
      ApiEndpoints.toothContext(patientUuid, toothNumber),
      decoder: (json) => ToothClinicalContextModel.fromJson(_asMap(json)),
    );

    return response.data ?? const ToothClinicalContextModel();
  }

  Future<ClinicalAttachmentModel> createAttachment({
    required String patientUuid,
    required ClinicalAttachmentModel attachment,
    required String filePath,
  }) async {
    final form = FormData.fromMap({
      ...attachment.toPayload(),
      'file': await MultipartFile.fromFile(
        filePath,
        filename: attachment.originalFilename,
      ),
    });
    final response = await _apiClient.post<ClinicalAttachmentModel>(
      ApiEndpoints.clinicalAttachments(patientUuid),
      data: form,
      decoder: (json) => ClinicalAttachmentModel.fromJson(_asMap(json)),
    );

    return response.data!;
  }

  Future<List<ClinicalAttachmentModel>> attachments(
    String patientUuid, {
    String? toothNumber,
    String? type,
    int? visitId,
    String? visitUuid,
  }) async {
    final queryParameters = <String, Object?>{};
    if (toothNumber != null && toothNumber.isNotEmpty) {
      queryParameters['tooth_number'] = toothNumber;
    }
    if (type != null && type.isNotEmpty) {
      queryParameters['type'] = type;
    }
    if (visitId != null) {
      queryParameters['visit_id'] = visitId;
    }
    if (visitUuid != null && visitUuid.isNotEmpty) {
      queryParameters['visit_uuid'] = visitUuid;
    }
    final response = await _apiClient.get<List<ClinicalAttachmentModel>>(
      ApiEndpoints.clinicalAttachments(patientUuid),
      queryParameters: queryParameters,
      decoder: (json) => _decodeList(json, ClinicalAttachmentModel.fromJson),
    );

    return response.data ?? const [];
  }

  Future<ExportFileModel> downloadAttachment(String uuid) {
    return _apiClient.download(ApiEndpoints.clinicalAttachmentDownload(uuid));
  }

  Future<void> deleteAttachment(String uuid) async {
    await _apiClient.delete<void>(
      ApiEndpoints.clinicalAttachment(uuid),
      decoder: (_) {},
    );
  }

  Future<ClinicalLabCaseModel> createLabCase(
    String patientUuid,
    ClinicalLabCaseModel labCase,
  ) async {
    final response = await _apiClient.post<ClinicalLabCaseModel>(
      ApiEndpoints.clinicalLabCases(patientUuid),
      data: labCase.toPayload(),
      decoder: (json) => ClinicalLabCaseModel.fromJson(_asMap(json)),
    );

    return response.data!;
  }

  Future<ClinicalLabCaseModel> updateLabCase(
    ClinicalLabCaseModel labCase,
  ) async {
    final response = await _apiClient.put<ClinicalLabCaseModel>(
      ApiEndpoints.clinicalLabCase(labCase.uuid),
      data: labCase.toPayload(),
      decoder: (json) => ClinicalLabCaseModel.fromJson(_asMap(json)),
    );

    return response.data!;
  }

  Future<void> deleteLabCase(String uuid) async {
    await _apiClient.delete<void>(
      ApiEndpoints.clinicalLabCase(uuid),
      decoder: (_) {},
    );
  }

  Future<List<ClinicalLabCaseModel>> labCases(
    String? patientUuid, {
    String? toothNumber,
    String? status,
    String? labName,
    int? doctorId,
    DateTime? fromDate,
    DateTime? toDate,
    int? visitId,
    String? visitUuid,
  }) async {
    final queryParameters = <String, Object?>{};
    if (patientUuid != null && patientUuid.isNotEmpty) {
      queryParameters['patient_uuid'] = patientUuid;
    }
    if (toothNumber != null && toothNumber.isNotEmpty) {
      queryParameters['tooth_number'] = toothNumber;
    }
    if (status != null && status.isNotEmpty) {
      queryParameters['status'] = status;
    }
    if (labName != null && labName.isNotEmpty) {
      queryParameters['lab_name'] = labName;
    }
    if (doctorId != null) {
      queryParameters['doctor_id'] = doctorId;
    }
    if (fromDate != null) {
      queryParameters['from_date'] = fromDate.toIso8601String();
    }
    if (toDate != null) {
      queryParameters['to_date'] = toDate.toIso8601String();
    }
    if (visitId != null) {
      queryParameters['visit_id'] = visitId;
    }
    if (visitUuid != null && visitUuid.isNotEmpty) {
      queryParameters['visit_uuid'] = visitUuid;
    }
    final response = await _apiClient.get<List<ClinicalLabCaseModel>>(
      patientUuid == null || patientUuid.isEmpty
          ? ApiEndpoints.allClinicalLabCases()
          : ApiEndpoints.clinicalLabCases(patientUuid),
      queryParameters: queryParameters,
      decoder: (json) => _decodeList(json, ClinicalLabCaseModel.fromJson),
    );

    return response.data ?? const [];
  }

  Future<ClinicalPrescriptionModel> createPrescription(
    String patientUuid,
    ClinicalPrescriptionModel prescription,
  ) async {
    final response = await _apiClient.post<ClinicalPrescriptionModel>(
      ApiEndpoints.clinicalPrescriptions(patientUuid),
      data: prescription.toPayload(),
      decoder: (json) => ClinicalPrescriptionModel.fromJson(_asMap(json)),
    );

    return response.data!;
  }

  Future<ClinicalPrescriptionModel> updatePrescription(
    ClinicalPrescriptionModel prescription,
  ) async {
    final response = await _apiClient.put<ClinicalPrescriptionModel>(
      ApiEndpoints.clinicalPrescription(prescription.uuid),
      data: prescription.toPayload(),
      decoder: (json) => ClinicalPrescriptionModel.fromJson(_asMap(json)),
    );

    return response.data!;
  }

  Future<void> deletePrescription(String uuid) async {
    await _apiClient.delete<void>(
      ApiEndpoints.clinicalPrescription(uuid),
      decoder: (_) {},
    );
  }

  Future<List<ClinicalPrescriptionModel>> prescriptions(
    String patientUuid, {
    String? toothNumber,
    String? status,
    int? visitId,
    String? visitUuid,
  }) async {
    final queryParameters = <String, Object?>{};
    if (toothNumber != null && toothNumber.isNotEmpty) {
      queryParameters['tooth_number'] = toothNumber;
    }
    if (status != null && status.isNotEmpty) {
      queryParameters['status'] = status;
    }
    if (visitId != null) {
      queryParameters['visit_id'] = visitId;
    }
    if (visitUuid != null && visitUuid.isNotEmpty) {
      queryParameters['visit_uuid'] = visitUuid;
    }
    final response = await _apiClient.get<List<ClinicalPrescriptionModel>>(
      ApiEndpoints.clinicalPrescriptions(patientUuid),
      queryParameters: queryParameters,
      decoder: (json) => _decodeList(json, ClinicalPrescriptionModel.fromJson),
    );

    return response.data ?? const [];
  }

  Future<ClinicalNoteModel> createClinicalNote(
    String patientUuid,
    ClinicalNoteModel note,
  ) async {
    final response = await _apiClient.post<ClinicalNoteModel>(
      ApiEndpoints.clinicalNotes(patientUuid),
      data: note.toPayload(),
      decoder: (json) => ClinicalNoteModel.fromJson(_asMap(json)),
    );

    return response.data!;
  }

  Future<List<ClinicalNoteModel>> clinicalNotes(
    String patientUuid, {
    String? toothNumber,
    String? noteType,
    int? visitId,
    String? visitUuid,
  }) async {
    final queryParameters = <String, Object?>{};
    if (toothNumber != null && toothNumber.isNotEmpty) {
      queryParameters['tooth_number'] = toothNumber;
    }
    if (noteType != null && noteType.isNotEmpty) {
      queryParameters['note_type'] = noteType;
    }
    if (visitId != null) {
      queryParameters['visit_id'] = visitId;
    }
    if (visitUuid != null && visitUuid.isNotEmpty) {
      queryParameters['visit_uuid'] = visitUuid;
    }

    final response = await _apiClient.get<List<ClinicalNoteModel>>(
      ApiEndpoints.clinicalNotes(patientUuid),
      queryParameters: queryParameters,
      decoder: (json) => _decodeList(json, ClinicalNoteModel.fromJson),
    );

    return response.data ?? const [];
  }

  Future<List<ConsentTemplateModel>> consentTemplates({
    bool includeInactive = false,
  }) async {
    final response = await _apiClient.get<List<ConsentTemplateModel>>(
      ApiEndpoints.consentTemplates,
      queryParameters: includeInactive
          ? const {'include_inactive': true}
          : null,
      decoder: (json) => _decodeList(json, ConsentTemplateModel.fromJson),
    );

    return response.data ?? const [];
  }

  Future<ConsentTemplateModel> createConsentTemplate(
    ConsentTemplateModel template,
  ) async {
    final response = await _apiClient.post<ConsentTemplateModel>(
      ApiEndpoints.consentTemplates,
      data: template.toPayload(),
      decoder: (json) => ConsentTemplateModel.fromJson(_asMap(json)),
    );

    return response.data!;
  }

  Future<ConsentTemplateModel> updateConsentTemplate(
    ConsentTemplateModel template,
  ) async {
    final response = await _apiClient.put<ConsentTemplateModel>(
      ApiEndpoints.consentTemplate(template.uuid),
      data: template.toPayload(),
      decoder: (json) => ConsentTemplateModel.fromJson(_asMap(json)),
    );

    return response.data!;
  }

  Future<List<PatientConsentModel>> patientConsents(String patientUuid) async {
    final response = await _apiClient.get<List<PatientConsentModel>>(
      ApiEndpoints.patientConsents(patientUuid),
      decoder: (json) => _decodeList(json, PatientConsentModel.fromJson),
    );

    return response.data ?? const [];
  }

  Future<PatientConsentModel> createPatientConsent({
    required String patientUuid,
    required String templateUuid,
    String? notes,
  }) async {
    final response = await _apiClient.post<PatientConsentModel>(
      ApiEndpoints.patientConsents(patientUuid),
      data: {'template_uuid': templateUuid, 'notes': notes},
      decoder: (json) => PatientConsentModel.fromJson(_asMap(json)),
    );

    return response.data!;
  }

  Future<PatientConsentModel> recordConsentSignature(
    String consentUuid, {
    required String signerName,
    required Map<String, Object?> signaturePayload,
    String? notes,
  }) async {
    final response = await _apiClient.post<PatientConsentModel>(
      ApiEndpoints.patientConsentRecordSignature(consentUuid),
      data: {
        'signer_name': signerName,
        'signature_payload': signaturePayload,
        'notes': notes,
      },
      decoder: (json) => PatientConsentModel.fromJson(_asMap(json)),
    );

    return response.data!;
  }

  Future<PatientConsentModel> revokePatientConsent(
    String consentUuid, {
    String? notes,
  }) async {
    final response = await _apiClient.post<PatientConsentModel>(
      ApiEndpoints.patientConsentRevoke(consentUuid),
      data: {'notes': notes},
      decoder: (json) => PatientConsentModel.fromJson(_asMap(json)),
    );

    return response.data!;
  }

  Future<ExportFileModel> patientConsentPdf(String consentUuid) async {
    final response = await _apiClient.get<ExportFileModel>(
      ApiEndpoints.patientConsentPdf(consentUuid),
      decoder: (json) => ExportFileModel.fromJson(_asMap(json)),
    );

    return response.data!;
  }

  Future<DentalChartExportModel> exportChart(
    String patientUuid, {
    String format = 'json',
    String? toothNumber,
  }) async {
    final response = await _apiClient.get<DentalChartExportModel>(
      ApiEndpoints.patientDentalChartExport(patientUuid),
      queryParameters: {
        'format': format,
        if (toothNumber != null && toothNumber.isNotEmpty)
          'tooth_number': toothNumber,
      },
      decoder: (json) => DentalChartExportModel.fromJson(_asMap(json)),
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
    Object? value,
    T Function(Map<String, dynamic> json) decoder,
  ) {
    if (value is! List) {
      return const [];
    }

    return [
      for (final item in value)
        if (item is Map<String, dynamic>) decoder(item),
    ];
  }
}
