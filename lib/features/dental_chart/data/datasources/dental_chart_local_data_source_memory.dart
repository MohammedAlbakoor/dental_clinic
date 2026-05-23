import 'package:uuid/uuid.dart';

import '../models/dental_chart_clinical_models.dart';
import '../models/dental_chart_item_model.dart';
import '../models/dental_condition_model.dart';
import '../models/tooth_event_model.dart';

class DentalChartLocalDataSource {
  static const _uuid = Uuid();
  final Map<String, DentalChartItemModel> _items = {};
  final Map<String, List<ToothEventModel>> _events = {};
  final Map<String, ToothClinicalContextModel> _contexts = {};
  final Map<String, ConsentTemplateModel> _consentTemplates = {};
  final Map<String, PatientConsentModel> _patientConsents = {};
  List<DentalConditionModel> _conditions = const [];

  Future<List<DentalChartItemModel>> items(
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
    final rows = _items.values.where((item) {
      return item.patientUuid == patientUuid &&
          (dentitionType == 'mixed' || item.dentitionType == dentitionType) &&
          (status == null || item.status == status) &&
          (toothNumber == null || item.toothNumber == toothNumber) &&
          (surface == null ||
              item.surface == surface ||
              item.surfaces.any((item) => item.surface == surface)) &&
          (conditionCode == null || item.conditionCode == conditionCode) &&
          (severity == null || item.severity == severity) &&
          (doctorId == null || item.doctorId == doctorId) &&
          (!hasAttachments || item.linkedCounts.attachments > 0) &&
          (!hasLabCases || item.linkedCounts.labCases > 0) &&
          (!hasPrescriptions || item.linkedCounts.prescriptions > 0) &&
          (!hasNotes || item.linkedCounts.notes > 0) &&
          (showHistory || item.status != 'historical');
    }).toList();
    rows.sort((a, b) => a.toothNumber.compareTo(b.toothNumber));
    return rows;
  }

  Future<void> upsertItems(List<DentalChartItemModel> items) async {
    for (final item in items) {
      _items[item.uuid] = item;
    }
  }

  Future<DentalChartItemModel> createPending(DentalChartItemModel item) async {
    final local = item.copyWith(
      uuid: item.uuid.isEmpty ? _uuid.v4() : item.uuid,
      syncStatus: DentalChartSyncStatus.pendingCreate,
      updatedAt: DateTime.now(),
    );
    _items[local.uuid] = local;
    return local;
  }

  Future<DentalChartItemModel> updatePending(DentalChartItemModel item) async {
    final local = item.copyWith(
      syncStatus: DentalChartSyncStatus.pendingUpdate,
      updatedAt: DateTime.now(),
    );
    _items[local.uuid] = local;
    return local;
  }

  Future<DentalChartItemModel> markConflict(
    DentalChartItemModel item,
    Map<String, dynamic> serverItem,
  ) async {
    final local = item.copyWith(
      syncStatus: DentalChartSyncStatus.conflict,
      serverConflict: serverItem,
      updatedAt: DateTime.now(),
    );
    _items[local.uuid] = local;
    return local;
  }

  Future<void> deletePending(DentalChartItemModel item) async {
    _items[item.uuid] = item.copyWith(
      syncStatus: DentalChartSyncStatus.pendingDelete,
      updatedAt: DateTime.now(),
    );
  }

  Future<void> delete(String uuid) async {
    _items.remove(uuid);
  }

  Future<void> upsertConditions(List<DentalConditionModel> conditions) async {
    _conditions = conditions;
  }

  Future<List<DentalConditionModel>> conditions() async => _conditions;

  Future<List<ToothEventModel>> toothTimeline(
    String patientUuid,
    String toothNumber,
  ) async {
    return _events['$patientUuid:$toothNumber'] ?? const [];
  }

  Future<ToothEventModel> createLocalEvent({
    required String patientUuid,
    required String toothNumber,
    required String eventType,
    String? notes,
  }) async {
    final event = ToothEventModel(
      uuid: _uuid.v4(),
      toothNumber: toothNumber,
      eventType: eventType,
      notes: notes,
      createdAt: DateTime.now(),
    );
    final key = '$patientUuid:$toothNumber';
    _events[key] = [event, ...?_events[key]];
    return event;
  }

  Future<void> upsertClinicalContext(
    String patientUuid,
    ToothClinicalContextModel context,
  ) async {
    for (final attachment in context.attachments) {
      final key = '$patientUuid:${attachment.toothNumber}';
      _contexts[key] = context;
    }
    for (final labCase in context.labCases) {
      final key = '$patientUuid:${labCase.toothNumber}';
      _contexts[key] = context;
    }
    for (final prescription in context.prescriptions) {
      final key = '$patientUuid:${prescription.toothNumber}';
      _contexts[key] = context;
    }
    for (final note in context.notes) {
      final key = '$patientUuid:${note.toothNumber}';
      _contexts[key] = context;
    }
  }

  Future<ToothClinicalContextModel> clinicalContext(
    String patientUuid,
    String toothNumber,
  ) async {
    return _contexts['$patientUuid:$toothNumber'] ??
        const ToothClinicalContextModel();
  }

  Future<ClinicalAttachmentModel> createPendingAttachment(
    ClinicalAttachmentModel attachment,
  ) async {
    final local = ClinicalAttachmentModel(
      uuid: attachment.uuid.isEmpty ? _uuid.v4() : attachment.uuid,
      patientUuid: attachment.patientUuid,
      type: attachment.type,
      title: attachment.title,
      toothNumber: attachment.toothNumber,
      dentitionType: attachment.dentitionType,
      surface: attachment.surface,
      visitId: attachment.visitId,
      visitUuid: attachment.visitUuid,
      category: attachment.category,
      notes: attachment.notes,
      originalFilename: attachment.originalFilename,
      mimeType: attachment.mimeType,
      fileSize: attachment.fileSize,
      localFilePath: attachment.localFilePath,
      takenAt: attachment.takenAt,
      createdAt: DateTime.now(),
    );
    await upsertClinicalContext(
      local.patientUuid,
      ToothClinicalContextModel(attachments: [local]),
    );
    return local;
  }

  Future<ClinicalLabCaseModel> createPendingLabCase(
    ClinicalLabCaseModel labCase,
  ) async {
    await upsertClinicalContext(
      labCase.patientUuid,
      ToothClinicalContextModel(labCases: [labCase]),
    );
    return labCase;
  }

  Future<ClinicalPrescriptionModel> createPendingPrescription(
    ClinicalPrescriptionModel prescription,
  ) async {
    await upsertClinicalContext(
      prescription.patientUuid,
      ToothClinicalContextModel(prescriptions: [prescription]),
    );
    return prescription;
  }

  Future<ClinicalNoteModel> createPendingClinicalNote(
    ClinicalNoteModel note,
  ) async {
    await upsertClinicalContext(
      note.patientUuid,
      ToothClinicalContextModel(notes: [note]),
    );
    return note;
  }

  Future<List<ClinicalNoteModel>> clinicalNotes(
    String patientUuid, {
    String? toothNumber,
    String? noteType,
    int? visitId,
    String? visitUuid,
  }) async {
    return _contexts.values
        .expand((context) => context.notes)
        .where(
          (item) =>
              item.patientUuid == patientUuid &&
              (toothNumber == null || item.toothNumber == toothNumber) &&
              (noteType == null ||
                  noteType.isEmpty ||
                  item.noteType == noteType) &&
              (visitId == null || item.visitId == visitId) &&
              (visitUuid == null ||
                  visitUuid.isEmpty ||
                  item.visitUuid == visitUuid),
        )
        .toList();
  }

  Future<List<ClinicalAttachmentModel>> attachments(
    String patientUuid, {
    String? toothNumber,
    String? type,
    int? visitId,
    String? visitUuid,
  }) async {
    return _contexts.values
        .expand((context) => context.attachments)
        .where(
          (item) =>
              item.patientUuid == patientUuid &&
              (toothNumber == null || item.toothNumber == toothNumber) &&
              (type == null || type.isEmpty || item.type == type) &&
              (visitId == null || item.visitId == visitId) &&
              (visitUuid == null ||
                  visitUuid.isEmpty ||
                  item.visitUuid == visitUuid),
        )
        .toList();
  }

  Future<void> deleteAttachment(
    ClinicalAttachmentModel attachment, {
    bool enqueue = true,
  }) async {
    for (final entry in _contexts.entries.toList()) {
      final context = entry.value;
      _contexts[entry.key] = ToothClinicalContextModel(
        attachments: context.attachments
            .where((item) => item.uuid != attachment.uuid)
            .toList(),
        labCases: context.labCases,
        prescriptions: context.prescriptions,
        notes: context.notes,
        visits: context.visits,
        appointments: context.appointments,
        treatmentPlanItems: context.treatmentPlanItems,
        history: context.history,
        financialSummary: context.financialSummary,
      );
    }
  }

  Future<List<ClinicalLabCaseModel>> labCases(
    String patientUuid, {
    String? toothNumber,
    String? status,
    int? visitId,
    String? visitUuid,
  }) async {
    return _contexts.values
        .expand((context) => context.labCases)
        .where(
          (item) =>
              item.patientUuid == patientUuid &&
              (toothNumber == null || item.toothNumber == toothNumber) &&
              (status == null || status.isEmpty || item.status == status) &&
              (visitId == null || item.visitId == visitId) &&
              (visitUuid == null ||
                  visitUuid.isEmpty ||
                  item.visitUuid == visitUuid),
        )
        .toList();
  }

  Future<void> deleteLabCase(ClinicalLabCaseModel labCase) async {
    for (final entry in _contexts.entries.toList()) {
      final context = entry.value;
      _contexts[entry.key] = ToothClinicalContextModel(
        attachments: context.attachments,
        labCases: context.labCases
            .where((item) => item.uuid != labCase.uuid)
            .toList(),
        prescriptions: context.prescriptions,
        notes: context.notes,
        visits: context.visits,
        appointments: context.appointments,
        treatmentPlanItems: context.treatmentPlanItems,
        history: context.history,
        financialSummary: context.financialSummary,
      );
    }
  }

  Future<List<ClinicalPrescriptionModel>> prescriptions(
    String patientUuid, {
    String? toothNumber,
    String? status,
    int? visitId,
    String? visitUuid,
  }) async {
    return _contexts.values
        .expand((context) => context.prescriptions)
        .where(
          (item) =>
              item.patientUuid == patientUuid &&
              (toothNumber == null || item.toothNumber == toothNumber) &&
              (status == null || status.isEmpty || item.status == status) &&
              (visitId == null || item.visitId == visitId) &&
              (visitUuid == null ||
                  visitUuid.isEmpty ||
                  item.visitUuid == visitUuid),
        )
        .toList();
  }

  Future<void> deletePrescription(
    ClinicalPrescriptionModel prescription,
  ) async {
    for (final entry in _contexts.entries.toList()) {
      final context = entry.value;
      _contexts[entry.key] = ToothClinicalContextModel(
        attachments: context.attachments,
        labCases: context.labCases,
        prescriptions: context.prescriptions
            .where((item) => item.uuid != prescription.uuid)
            .toList(),
        notes: context.notes,
        visits: context.visits,
        appointments: context.appointments,
        treatmentPlanItems: context.treatmentPlanItems,
        history: context.history,
        financialSummary: context.financialSummary,
      );
    }
  }

  Future<List<ConsentTemplateModel>> consentTemplates({
    bool includeInactive = false,
  }) async {
    final rows = _consentTemplates.values
        .where((item) => includeInactive || item.isActive)
        .toList();
    rows.sort((a, b) => a.title.compareTo(b.title));
    return rows;
  }

  Future<void> upsertConsentTemplates(
    List<ConsentTemplateModel> templates,
  ) async {
    for (final template in templates) {
      _consentTemplates[template.uuid] = template;
    }
  }

  Future<ConsentTemplateModel> createPendingConsentTemplate(
    ConsentTemplateModel template,
  ) async {
    final local = template.copyWith(
      uuid: template.uuid.isEmpty ? _uuid.v4() : template.uuid,
      createdAt: template.createdAt ?? DateTime.now(),
      updatedAt: DateTime.now(),
    );
    _consentTemplates[local.uuid] = local;
    return local;
  }

  Future<ConsentTemplateModel> updatePendingConsentTemplate(
    ConsentTemplateModel template,
  ) async {
    final local = template.copyWith(updatedAt: DateTime.now());
    _consentTemplates[local.uuid] = local;
    return local;
  }

  Future<List<PatientConsentModel>> patientConsents(String patientUuid) async {
    return _patientConsents.values
        .where((item) => item.patientUuid == patientUuid)
        .toList();
  }

  Future<void> upsertPatientConsents(List<PatientConsentModel> consents) async {
    for (final consent in consents) {
      _patientConsents[consent.uuid] = consent;
    }
  }

  Future<PatientConsentModel> createPendingPatientConsent({
    required String patientUuid,
    required ConsentTemplateModel template,
    String? notes,
  }) async {
    final now = DateTime.now();
    final consent = PatientConsentModel(
      uuid: _uuid.v4(),
      patientUuid: patientUuid,
      consentTemplateUuid: template.uuid,
      templateCode: template.code,
      templateVersion: template.version,
      title: template.title,
      body: template.body,
      status: 'draft',
      notes: notes,
      createdAt: now,
      updatedAt: now,
    );
    _patientConsents[consent.uuid] = consent;
    return consent;
  }

  Future<PatientConsentModel> updatePendingPatientConsent(
    PatientConsentModel consent, {
    String operation = 'update',
  }) async {
    final local = consent.copyWith(updatedAt: DateTime.now());
    _patientConsents[local.uuid] = local;
    return local;
  }
}
