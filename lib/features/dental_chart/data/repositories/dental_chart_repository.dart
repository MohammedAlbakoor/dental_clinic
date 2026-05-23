import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../core/database/database.dart';
import '../../../../core/network/connectivity_service.dart';
import '../../../../core/sync/sync_conflict_store.dart';
import '../../../../shared/models/export_file_model.dart';
import '../datasources/dental_chart_local_data_source.dart';
import '../datasources/dental_chart_remote_data_source.dart';
import '../models/dental_chart_clinical_models.dart';
import '../models/dental_chart_item_model.dart';
import '../models/dental_chart_model.dart';
import '../models/dental_condition_model.dart';
import '../models/tooth_event_model.dart';

class DentalChartRepository {
  DentalChartRepository({
    required DentalChartRemoteDataSource remote,
    required DentalChartLocalDataSource local,
    required ConnectivityService connectivity,
    SyncConflictStore? conflictStore,
  }) : _remote = remote,
       _local = local,
       _connectivity = connectivity,
       _conflictStore = conflictStore ?? SyncConflictStore();

  final DentalChartRemoteDataSource _remote;
  final DentalChartLocalDataSource _local;
  final ConnectivityService _connectivity;
  final SyncConflictStore _conflictStore;
  static const _uuid = Uuid();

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
    required bool showHistory,
  }) async {
    if (await _isOnline()) {
      final chart = await _remote.chart(
        patientUuid,
        dentitionType: dentitionType,
        status: status,
        toothNumber: toothNumber,
        surface: surface,
        conditionCode: conditionCode,
        severity: severity,
        doctorId: doctorId,
        hasAttachments: hasAttachments,
        hasLabCases: hasLabCases,
        hasPrescriptions: hasPrescriptions,
        hasNotes: hasNotes,
        showHistory: showHistory,
      );
      await _local.upsertItems(chart.items);
      await _local.upsertConditions(chart.conditions);
      return chart;
    }

    final items = await _local.items(
      patientUuid,
      dentitionType: dentitionType,
      status: status,
      toothNumber: toothNumber,
      surface: surface,
      conditionCode: conditionCode,
      severity: severity,
      doctorId: doctorId,
      hasAttachments: hasAttachments,
      hasLabCases: hasLabCases,
      hasPrescriptions: hasPrescriptions,
      hasNotes: hasNotes,
      showHistory: showHistory,
    );
    final conditions = await _local.conditions();

    return DentalChartModel(
      patientUuid: patientUuid,
      items: items,
      conditions: conditions.isEmpty ? defaultConditions : conditions,
      surfaces: defaultSurfaces,
      statuses: defaultStatuses,
      severities: defaultSeverities,
      statusColors: defaultStatusColors,
    );
  }

  Future<List<DentalConditionModel>> conditions() async {
    if (await _isOnline()) {
      final conditions = await _remote.conditions();
      await _local.upsertConditions(conditions);
      return conditions;
    }

    final local = await _local.conditions();
    return local.isEmpty ? defaultConditions : local;
  }

  Future<DentalChartItemModel> createItem(
    String patientUuid,
    DentalChartItemModel item,
  ) async {
    if (await _isOnline()) {
      final saved = await _remote.createItem(patientUuid, item);
      await _local.upsertItems([saved]);
      return saved;
    }

    return _local.createPending(
      item.copyWith(
        uuid: item.uuid.isEmpty ? _uuid.v4() : item.uuid,
        patientUuid: patientUuid,
      ),
    );
  }

  Future<DentalChartItemModel> updateItem(DentalChartItemModel item) async {
    if (await _isOnline()) {
      try {
        final saved = await _remote.updateItem(item);
        await _local.upsertItems([saved]);
        return saved;
      } on ApiException catch (error) {
        if (error.statusCode == 409 && error.errors is Map<String, dynamic>) {
          final errors = error.errors! as Map<String, dynamic>;
          final serverItem = errors['server_item'] is Map<String, dynamic>
              ? errors['server_item'] as Map<String, dynamic>
              : const <String, dynamic>{};
          final local = await _local.markConflict(item, serverItem);
          await _conflictStore.recordRepositoryConflict(
            entityTable: DatabaseTables.dentalChartItems,
            entityUuid: local.uuid,
            operation: 'update',
            localPayload: local.toJson(),
            serverPayload: serverItem,
            localVersion: local.syncVersion,
            note: 'Dental chart item update received a server sync conflict.',
          );
          return local;
        }
        rethrow;
      }
    }

    return _local.updatePending(item);
  }

  Future<void> deleteItem(DentalChartItemModel item) async {
    if (await _isOnline()) {
      await _remote.deleteItem(item);
      await _local.delete(item.uuid);
      return;
    }

    await _local.deletePending(item);
  }

  Future<List<ToothEventModel>> toothTimeline(
    String patientUuid,
    String toothNumber,
  ) async {
    if (await _isOnline()) {
      return _remote.toothTimeline(patientUuid, toothNumber);
    }

    return _local.toothTimeline(patientUuid, toothNumber);
  }

  Future<ToothEventModel> createToothEvent({
    required String patientUuid,
    required String toothNumber,
    required String eventType,
    String? notes,
    double? amount,
  }) async {
    if (await _isOnline()) {
      return _remote.createToothEvent(
        patientUuid: patientUuid,
        toothNumber: toothNumber,
        eventType: eventType,
        notes: notes,
        amount: amount,
      );
    }

    return _local.createLocalEvent(
      patientUuid: patientUuid,
      toothNumber: toothNumber,
      eventType: eventType,
      notes: notes,
    );
  }

  Future<ToothClinicalContextModel> toothContext(
    String patientUuid,
    String toothNumber,
  ) async {
    if (await _isOnline()) {
      final context = await _remote.toothContext(patientUuid, toothNumber);
      await _local.upsertClinicalContext(patientUuid, context);
      return context;
    }

    return _local.clinicalContext(patientUuid, toothNumber);
  }

  Future<ClinicalAttachmentModel> createAttachment({
    required ClinicalAttachmentModel attachment,
    required String filePath,
  }) async {
    if (await _isOnline()) {
      final saved = await _remote.createAttachment(
        patientUuid: attachment.patientUuid,
        attachment: attachment,
        filePath: filePath,
      );
      await _local.upsertClinicalContext(
        saved.patientUuid,
        ToothClinicalContextModel(attachments: [saved]),
      );
      return saved;
    }

    return _local.createPendingAttachment(
      ClinicalAttachmentModel(
        uuid: attachment.uuid.isEmpty ? _uuid.v4() : attachment.uuid,
        patientUuid: attachment.patientUuid,
        type: attachment.type,
        title: attachment.title,
        toothNumber: attachment.toothNumber,
        dentitionType: attachment.dentitionType,
        surface: attachment.surface,
        visitId: attachment.visitId,
        visitUuid: attachment.visitUuid,
        dentalChartItemUuid: attachment.dentalChartItemUuid,
        treatmentPlanUuid: attachment.treatmentPlanUuid,
        treatmentPlanItemUuid: attachment.treatmentPlanItemUuid,
        category: attachment.category,
        notes: attachment.notes,
        originalFilename: attachment.originalFilename,
        mimeType: attachment.mimeType,
        fileSize: attachment.fileSize,
        localFilePath: filePath,
        takenAt: attachment.takenAt,
      ),
    );
  }

  Future<List<ClinicalAttachmentModel>> attachments(
    String patientUuid, {
    String? toothNumber,
    String? type,
    int? visitId,
    String? visitUuid,
  }) async {
    final effectiveTooth = toothNumber != null && toothNumber.trim().isNotEmpty
        ? toothNumber.trim()
        : null;
    if (await _isOnline()) {
      final rows = await _remote.attachments(
        patientUuid,
        toothNumber: effectiveTooth,
        type: type,
        visitId: visitId,
        visitUuid: visitUuid,
      );
      return rows
          .where(
            (item) =>
                (visitId == null || item.visitId == visitId) &&
                (visitUuid == null ||
                    visitUuid.isEmpty ||
                    item.visitUuid == visitUuid),
          )
          .toList();
    }

    return _local.attachments(
      patientUuid,
      toothNumber: effectiveTooth,
      type: type,
      visitId: visitId,
      visitUuid: visitUuid,
    );
  }

  Future<ExportFileModel> downloadAttachment(String uuid) {
    return _remote.downloadAttachment(uuid);
  }

  Future<void> deleteAttachment(ClinicalAttachmentModel attachment) async {
    if (await _isOnline()) {
      await _remote.deleteAttachment(attachment.uuid);
      await _local.deleteAttachment(attachment, enqueue: false);
      return;
    }
    await _local.deleteAttachment(attachment);
  }

  Future<ClinicalLabCaseModel> createLabCase(
    ClinicalLabCaseModel labCase,
  ) async {
    if (await _isOnline()) {
      final saved = await _remote.createLabCase(labCase.patientUuid, labCase);
      await _local.upsertClinicalContext(
        saved.patientUuid,
        ToothClinicalContextModel(labCases: [saved]),
      );
      return saved;
    }

    return _local.createPendingLabCase(labCase);
  }

  Future<ClinicalLabCaseModel> updateLabCase(
    ClinicalLabCaseModel labCase,
  ) async {
    if (!await _isOnline()) {
      throw StateError('Lab case update requires a connection.');
    }

    final saved = await _remote.updateLabCase(labCase);
    await _local.upsertClinicalContext(
      saved.patientUuid,
      ToothClinicalContextModel(labCases: [saved]),
    );
    return saved;
  }

  Future<void> deleteLabCase(ClinicalLabCaseModel labCase) async {
    if (!await _isOnline()) {
      throw StateError('Lab case delete requires a connection.');
    }

    await _remote.deleteLabCase(labCase.uuid);
    await _local.deleteLabCase(labCase);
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
    final effectiveTooth = toothNumber != null && toothNumber.trim().isNotEmpty
        ? toothNumber.trim()
        : null;
    if (await _isOnline()) {
      return _remote
          .labCases(
            patientUuid,
            toothNumber: effectiveTooth,
            status: status,
            labName: labName,
            doctorId: doctorId,
            fromDate: fromDate,
            toDate: toDate,
            visitId: visitId,
            visitUuid: visitUuid,
          )
          .then(
            (rows) => rows
                .where(
                  (item) =>
                      (visitId == null || item.visitId == visitId) &&
                      (visitUuid == null ||
                          visitUuid.isEmpty ||
                          item.visitUuid == visitUuid),
                )
                .toList(),
          );
    }

    if (patientUuid == null || patientUuid.isEmpty) {
      return const [];
    }

    return _local.labCases(
      patientUuid,
      toothNumber: effectiveTooth,
      status: status,
      visitId: visitId,
      visitUuid: visitUuid,
    );
  }

  Future<ClinicalPrescriptionModel> createPrescription(
    ClinicalPrescriptionModel prescription,
  ) async {
    if (await _isOnline()) {
      final saved = await _remote.createPrescription(
        prescription.patientUuid,
        prescription,
      );
      await _local.upsertClinicalContext(
        saved.patientUuid,
        ToothClinicalContextModel(prescriptions: [saved]),
      );
      return saved;
    }

    return _local.createPendingPrescription(prescription);
  }

  Future<ClinicalPrescriptionModel> updatePrescription(
    ClinicalPrescriptionModel prescription,
  ) async {
    if (!await _isOnline()) {
      throw StateError('Prescription update requires a connection.');
    }

    final saved = await _remote.updatePrescription(prescription);
    await _local.upsertClinicalContext(
      saved.patientUuid,
      ToothClinicalContextModel(prescriptions: [saved]),
    );
    return saved;
  }

  Future<void> deletePrescription(
    ClinicalPrescriptionModel prescription,
  ) async {
    if (!await _isOnline()) {
      throw StateError('Prescription delete requires a connection.');
    }

    await _remote.deletePrescription(prescription.uuid);
    await _local.deletePrescription(prescription);
  }

  Future<List<ClinicalPrescriptionModel>> prescriptions(
    String patientUuid, {
    String? toothNumber,
    String? status,
    int? visitId,
    String? visitUuid,
  }) async {
    final effectiveTooth = toothNumber != null && toothNumber.trim().isNotEmpty
        ? toothNumber.trim()
        : null;
    if (await _isOnline()) {
      final rows = await _remote.prescriptions(
        patientUuid,
        toothNumber: effectiveTooth,
        status: status,
        visitId: visitId,
        visitUuid: visitUuid,
      );
      return rows
          .where(
            (item) =>
                (visitId == null || item.visitId == visitId) &&
                (visitUuid == null ||
                    visitUuid.isEmpty ||
                    item.visitUuid == visitUuid),
          )
          .toList();
    }

    return _local.prescriptions(
      patientUuid,
      toothNumber: effectiveTooth,
      status: status,
      visitId: visitId,
      visitUuid: visitUuid,
    );
  }

  Future<ClinicalNoteModel> createClinicalNote(ClinicalNoteModel note) async {
    if (await _isOnline()) {
      final saved = await _remote.createClinicalNote(note.patientUuid, note);
      await _local.upsertClinicalContext(
        saved.patientUuid,
        ToothClinicalContextModel(notes: [saved]),
      );
      return saved;
    }

    return _local.createPendingClinicalNote(note);
  }

  Future<List<ClinicalNoteModel>> clinicalNotes(
    String patientUuid, {
    String? toothNumber,
    String? noteType,
    int? visitId,
    String? visitUuid,
  }) async {
    final effectiveTooth = toothNumber != null && toothNumber.trim().isNotEmpty
        ? toothNumber.trim()
        : null;
    if (await _isOnline()) {
      final rows = await _remote.clinicalNotes(
        patientUuid,
        toothNumber: effectiveTooth,
        noteType: noteType,
        visitId: visitId,
        visitUuid: visitUuid,
      );
      return rows
          .where(
            (item) =>
                (visitId == null || item.visitId == visitId) &&
                (visitUuid == null ||
                    visitUuid.isEmpty ||
                    item.visitUuid == visitUuid),
          )
          .toList();
    }

    return _local.clinicalNotes(
      patientUuid,
      toothNumber: effectiveTooth,
      noteType: noteType,
      visitId: visitId,
      visitUuid: visitUuid,
    );
  }

  Future<List<ConsentTemplateModel>> consentTemplates({
    bool includeInactive = false,
  }) async {
    if (await _isOnline()) {
      final rows = await _remote.consentTemplates(
        includeInactive: includeInactive,
      );
      await _local.upsertConsentTemplates(rows);
      return includeInactive
          ? rows
          : rows.where((item) => item.isActive).toList();
    }

    return _local.consentTemplates(includeInactive: includeInactive);
  }

  Future<ConsentTemplateModel> createConsentTemplate(
    ConsentTemplateModel template,
  ) async {
    final local = template.copyWith(
      uuid: template.uuid.isEmpty ? _uuid.v4() : template.uuid,
    );
    if (await _isOnline()) {
      final saved = await _remote.createConsentTemplate(local);
      await _local.upsertConsentTemplates([saved]);
      return saved;
    }

    return _local.createPendingConsentTemplate(local);
  }

  Future<ConsentTemplateModel> updateConsentTemplate(
    ConsentTemplateModel template,
  ) async {
    if (await _isOnline()) {
      final saved = await _remote.updateConsentTemplate(template);
      await _local.upsertConsentTemplates([saved]);
      return saved;
    }

    return _local.updatePendingConsentTemplate(template);
  }

  Future<List<PatientConsentModel>> patientConsents(String patientUuid) async {
    if (await _isOnline()) {
      final rows = await _remote.patientConsents(patientUuid);
      await _local.upsertPatientConsents(rows);
      return rows;
    }

    return _local.patientConsents(patientUuid);
  }

  Future<PatientConsentModel> createPatientConsent({
    required String patientUuid,
    required String templateUuid,
    String? notes,
  }) async {
    if (await _isOnline()) {
      final saved = await _remote.createPatientConsent(
        patientUuid: patientUuid,
        templateUuid: templateUuid,
        notes: notes,
      );
      await _local.upsertPatientConsents([saved]);
      return saved;
    }

    final templates = await _local.consentTemplates(includeInactive: true);
    final template = templates.firstWhere(
      (item) => item.uuid == templateUuid,
      orElse: () => throw const ApiException(
        message: 'Consent template is not available in local cache.',
      ),
    );
    return _local.createPendingPatientConsent(
      patientUuid: patientUuid,
      template: template,
      notes: notes,
    );
  }

  Future<PatientConsentModel> recordConsentSignature(
    PatientConsentModel consent, {
    required String signerName,
    required Map<String, Object?> signaturePayload,
    String? notes,
  }) async {
    if (await _isOnline()) {
      final saved = await _remote.recordConsentSignature(
        consent.uuid,
        signerName: signerName,
        signaturePayload: signaturePayload,
        notes: notes,
      );
      await _local.upsertPatientConsents([saved]);
      return saved;
    }

    return _local.updatePendingPatientConsent(
      consent.copyWith(
        status: 'signed',
        signedAt: DateTime.now(),
        signatureMethod: 'drawn',
        signerName: signerName,
        signaturePayload: signaturePayload,
        notes: notes ?? consent.notes,
        pdfReady: true,
      ),
    );
  }

  Future<PatientConsentModel> revokePatientConsent(
    PatientConsentModel consent, {
    String? notes,
  }) async {
    if (await _isOnline()) {
      final saved = await _remote.revokePatientConsent(
        consent.uuid,
        notes: notes,
      );
      await _local.upsertPatientConsents([saved]);
      return saved;
    }

    return _local.updatePendingPatientConsent(
      consent.copyWith(
        status: 'revoked',
        revokedAt: DateTime.now(),
        notes: notes ?? consent.notes,
      ),
    );
  }

  Future<ExportFileModel> patientConsentPdf(PatientConsentModel consent) {
    return _remote.patientConsentPdf(consent.uuid);
  }

  Future<DentalChartExportModel> exportChart(
    String patientUuid, {
    String format = 'json',
    String? toothNumber,
  }) {
    return _remote.exportChart(
      patientUuid,
      format: format,
      toothNumber: toothNumber,
    );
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
}

const defaultSurfaces = [
  'occlusal',
  'mesial',
  'distal',
  'buccal',
  'lingual',
  'cervical',
  'root',
];

const defaultStatuses = [
  'current',
  'planned',
  'in_progress',
  'completed',
  'cancelled',
  'historical',
];

const defaultSeverities = ['low', 'medium', 'high', 'urgent'];

const defaultStatusColors = {
  'urgent_problem': '#dc2626',
  'treatment_needed': '#f97316',
  'completed_treatment': '#16a34a',
  'follow_up': '#2563eb',
  'missing_or_extracted': '#6b7280',
  'cosmetic': '#9333ea',
  'temporary': '#eab308',
  'healthy': '#22c55e',
};

const defaultConditions = [
  DentalConditionModel(
    code: 'healthy',
    label: 'Healthy',
    group: 'healthy',
    color: '#22c55e',
  ),
  DentalConditionModel(
    code: 'caries',
    label: 'Caries',
    group: 'treatment_needed',
    color: '#f97316',
  ),
  DentalConditionModel(
    code: 'deep_caries',
    label: 'Deep caries',
    group: 'urgent_problem',
    color: '#dc2626',
  ),
  DentalConditionModel(
    code: 'temporary_filling',
    label: 'Temporary filling',
    group: 'temporary',
    color: '#eab308',
  ),
  DentalConditionModel(
    code: 'filling',
    label: 'Filling',
    group: 'completed_treatment',
    color: '#16a34a',
  ),
  DentalConditionModel(
    code: 'root_canal',
    label: 'Root canal',
    group: 'completed_treatment',
    color: '#16a34a',
  ),
  DentalConditionModel(
    code: 'pulpitis',
    label: 'Pulpitis',
    group: 'urgent_problem',
    color: '#dc2626',
  ),
  DentalConditionModel(
    code: 'crown',
    label: 'Crown',
    group: 'completed_treatment',
    color: '#16a34a',
  ),
  DentalConditionModel(
    code: 'veneer',
    label: 'Veneer',
    group: 'cosmetic',
    color: '#9333ea',
  ),
  DentalConditionModel(
    code: 'bridge',
    label: 'Bridge',
    group: 'completed_treatment',
    color: '#16a34a',
  ),
  DentalConditionModel(
    code: 'implant',
    label: 'Implant',
    group: 'completed_treatment',
    color: '#16a34a',
  ),
  DentalConditionModel(
    code: 'extraction',
    label: 'Extraction',
    group: 'missing_or_extracted',
    color: '#6b7280',
  ),
  DentalConditionModel(
    code: 'missing',
    label: 'Missing',
    group: 'missing_or_extracted',
    color: '#6b7280',
  ),
  DentalConditionModel(
    code: 'fracture',
    label: 'Fracture',
    group: 'urgent_problem',
    color: '#dc2626',
  ),
  DentalConditionModel(
    code: 'sensitivity',
    label: 'Sensitivity',
    group: 'follow_up',
    color: '#2563eb',
  ),
  DentalConditionModel(
    code: 'gingivitis',
    label: 'Gingivitis',
    group: 'treatment_needed',
    color: '#f97316',
  ),
  DentalConditionModel(
    code: 'periodontal_pocket',
    label: 'Periodontal pocket',
    group: 'urgent_problem',
    color: '#dc2626',
  ),
  DentalConditionModel(
    code: 'abscess',
    label: 'Abscess',
    group: 'urgent_problem',
    color: '#dc2626',
  ),
  DentalConditionModel(
    code: 'orthodontic',
    label: 'Orthodontic',
    group: 'follow_up',
    color: '#2563eb',
  ),
  DentalConditionModel(
    code: 'tartar_cleaning',
    label: 'Tartar cleaning',
    group: 'treatment_needed',
    color: '#f97316',
  ),
  DentalConditionModel(
    code: 'whitening',
    label: 'Whitening',
    group: 'cosmetic',
    color: '#9333ea',
  ),
  DentalConditionModel(
    code: 'retreatment_needed',
    label: 'Retreatment needed',
    group: 'urgent_problem',
    color: '#dc2626',
  ),
  DentalConditionModel(
    code: 'follow_up',
    label: 'Follow up',
    group: 'follow_up',
    color: '#2563eb',
  ),
];
