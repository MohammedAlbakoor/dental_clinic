import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/network/connectivity_service.dart';
import '../../../../core/permissions/permission_keys.dart';
import '../../../../shared/models/export_file_model.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../data/datasources/dental_chart_local_data_source.dart';
import '../../data/datasources/dental_chart_remote_data_source.dart';
import '../../data/models/dental_chart_clinical_models.dart';
import '../../data/models/dental_chart_item_model.dart';
import '../../data/models/dental_chart_model.dart';
import '../../data/models/dental_condition_model.dart';
import '../../data/models/tooth_event_model.dart';
import '../../data/repositories/dental_chart_repository.dart';

class DentalChartQuery {
  const DentalChartQuery({
    this.dentitionType = 'permanent',
    this.status,
    this.toothNumber,
    this.surface,
    this.conditionCode,
    this.severity,
    this.doctorId,
    this.hasAttachments = false,
    this.hasLabCases = false,
    this.hasPrescriptions = false,
    this.hasNotes = false,
    this.showHistory = false,
  });

  final String dentitionType;
  final String? status;
  final String? toothNumber;
  final String? surface;
  final String? conditionCode;
  final String? severity;
  final int? doctorId;
  final bool hasAttachments;
  final bool hasLabCases;
  final bool hasPrescriptions;
  final bool hasNotes;
  final bool showHistory;

  DentalChartQuery copyWith({
    String? dentitionType,
    String? status,
    String? toothNumber,
    String? surface,
    String? conditionCode,
    String? severity,
    int? doctorId,
    bool? hasAttachments,
    bool? hasLabCases,
    bool? hasPrescriptions,
    bool? hasNotes,
    bool? showHistory,
    bool clearStatus = false,
    bool clearToothNumber = false,
    bool clearSurface = false,
    bool clearConditionCode = false,
    bool clearSeverity = false,
    bool clearDoctorId = false,
  }) {
    return DentalChartQuery(
      dentitionType: dentitionType ?? this.dentitionType,
      status: clearStatus ? null : status ?? this.status,
      toothNumber: clearToothNumber ? null : toothNumber ?? this.toothNumber,
      surface: clearSurface ? null : surface ?? this.surface,
      conditionCode: clearConditionCode
          ? null
          : conditionCode ?? this.conditionCode,
      severity: clearSeverity ? null : severity ?? this.severity,
      doctorId: clearDoctorId ? null : doctorId ?? this.doctorId,
      hasAttachments: hasAttachments ?? this.hasAttachments,
      hasLabCases: hasLabCases ?? this.hasLabCases,
      hasPrescriptions: hasPrescriptions ?? this.hasPrescriptions,
      hasNotes: hasNotes ?? this.hasNotes,
      showHistory: showHistory ?? this.showHistory,
    );
  }
}

class DentalChartQueryNotifier extends Notifier<DentalChartQuery> {
  @override
  DentalChartQuery build() => const DentalChartQuery();

  void setQuery(DentalChartQuery query) {
    state = query;
  }
}

final dentalChartQueryProvider =
    NotifierProvider<DentalChartQueryNotifier, DentalChartQuery>(
      DentalChartQueryNotifier.new,
    );

class SelectedTeethNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() => const {};

  void toggle(String toothNumber, {bool multiSelect = true}) {
    final next = multiSelect ? {...state} : <String>{};
    if (!next.add(toothNumber)) {
      next.remove(toothNumber);
    }
    state = next;
  }

  void select(String toothNumber) {
    state = {toothNumber};
  }

  void clear() {
    state = const {};
  }
}

final selectedTeethProvider =
    NotifierProvider<SelectedTeethNotifier, Set<String>>(
      SelectedTeethNotifier.new,
    );

class SelectedSurfaceNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String surface) {
    state = surface;
  }

  void clear() {
    state = null;
  }
}

final selectedSurfaceProvider =
    NotifierProvider<SelectedSurfaceNotifier, String?>(
      SelectedSurfaceNotifier.new,
    );

final dentalChartRemoteDataSourceProvider =
    Provider<DentalChartRemoteDataSource>((ref) {
      return DentalChartRemoteDataSource(ref.watch(apiClientProvider));
    });

final dentalChartLocalDataSourceProvider = Provider<DentalChartLocalDataSource>(
  (ref) {
    return DentalChartLocalDataSource();
  },
);

final dentalChartRepositoryProvider = Provider<DentalChartRepository>((ref) {
  return DentalChartRepository(
    remote: ref.watch(dentalChartRemoteDataSourceProvider),
    local: ref.watch(dentalChartLocalDataSourceProvider),
    connectivity: ref.watch(connectivityServiceProvider),
  );
});

final dentalChartProvider = FutureProvider.family<DentalChartModel, String>((
  ref,
  patientUuid,
) async {
  final auth = ref.watch(authControllerProvider);
  if (!auth.hasPermission(PermissionKeys.dentalChartView)) {
    return DentalChartModel(
      patientUuid: patientUuid,
      items: const [],
      conditions: const [],
      surfaces: const [],
      statuses: const [],
      severities: const [],
    );
  }

  final query = ref.watch(dentalChartQueryProvider);
  return ref
      .watch(dentalChartRepositoryProvider)
      .chart(
        patientUuid,
        dentitionType: query.dentitionType,
        status: query.status,
        toothNumber: query.toothNumber,
        surface: query.surface,
        conditionCode: query.conditionCode,
        severity: query.severity,
        doctorId: query.doctorId,
        hasAttachments: query.hasAttachments,
        hasLabCases: query.hasLabCases,
        hasPrescriptions: query.hasPrescriptions,
        hasNotes: query.hasNotes,
        showHistory: query.showHistory,
      );
});

final dentalConditionsProvider = FutureProvider<List<DentalConditionModel>>((
  ref,
) async {
  final auth = ref.watch(authControllerProvider);
  if (!auth.hasPermission(PermissionKeys.dentalChartView)) {
    return const [];
  }

  return ref.watch(dentalChartRepositoryProvider).conditions();
});

final toothTimelineProvider =
    FutureProvider.family<List<ToothEventModel>, ToothTimelineArgs>((
      ref,
      args,
    ) async {
      final auth = ref.watch(authControllerProvider);
      if (!auth.hasPermission(PermissionKeys.dentalChartHistoryView)) {
        return const [];
      }

      return ref
          .watch(dentalChartRepositoryProvider)
          .toothTimeline(args.patientUuid, args.toothNumber);
    });

final toothClinicalContextProvider =
    FutureProvider.family<ToothClinicalContextModel, ToothTimelineArgs>((
      ref,
      args,
    ) async {
      final auth = ref.watch(authControllerProvider);
      if (!auth.hasPermission(PermissionKeys.dentalChartView)) {
        return const ToothClinicalContextModel();
      }

      return ref
          .watch(dentalChartRepositoryProvider)
          .toothContext(args.patientUuid, args.toothNumber);
    });

class ClinicalAttachmentsQuery {
  const ClinicalAttachmentsQuery({
    required this.patientUuid,
    this.toothNumber = '',
    this.type,
    this.visitId,
    this.visitUuid,
  });

  final String patientUuid;
  final String toothNumber;
  final String? type;
  final int? visitId;
  final String? visitUuid;

  @override
  bool operator ==(Object other) {
    return other is ClinicalAttachmentsQuery &&
        other.patientUuid == patientUuid &&
        other.toothNumber == toothNumber &&
        other.type == type &&
        other.visitId == visitId &&
        other.visitUuid == visitUuid;
  }

  @override
  int get hashCode =>
      Object.hash(patientUuid, toothNumber, type, visitId, visitUuid);
}

final clinicalAttachmentsProvider =
    FutureProvider.family<
      List<ClinicalAttachmentModel>,
      ClinicalAttachmentsQuery
    >((ref, query) async {
      final auth = ref.watch(authControllerProvider);
      if (!auth.hasPermission(PermissionKeys.dentalChartView)) {
        return const [];
      }

      return ref
          .watch(dentalChartRepositoryProvider)
          .attachments(
            query.patientUuid,
            toothNumber: query.toothNumber,
            type: query.type,
            visitId: query.visitId,
            visitUuid: query.visitUuid,
          );
    });

class ClinicalLabCasesQuery {
  const ClinicalLabCasesQuery({
    this.patientUuid,
    this.toothNumber = '',
    this.status,
    this.labName = '',
    this.doctorId,
    this.fromDate,
    this.toDate,
    this.visitId,
    this.visitUuid,
  });

  final String? patientUuid;
  final String toothNumber;
  final String? status;
  final String labName;
  final int? doctorId;
  final DateTime? fromDate;
  final DateTime? toDate;
  final int? visitId;
  final String? visitUuid;

  @override
  bool operator ==(Object other) {
    return other is ClinicalLabCasesQuery &&
        other.patientUuid == patientUuid &&
        other.toothNumber == toothNumber &&
        other.status == status &&
        other.labName == labName &&
        other.doctorId == doctorId &&
        other.fromDate == fromDate &&
        other.toDate == toDate &&
        other.visitId == visitId &&
        other.visitUuid == visitUuid;
  }

  @override
  int get hashCode => Object.hash(
    patientUuid,
    toothNumber,
    status,
    labName,
    doctorId,
    fromDate,
    toDate,
    visitId,
    visitUuid,
  );
}

final clinicalLabCasesProvider =
    FutureProvider.family<List<ClinicalLabCaseModel>, ClinicalLabCasesQuery>((
      ref,
      query,
    ) async {
      final auth = ref.watch(authControllerProvider);
      if (!auth.hasPermission(PermissionKeys.dentalChartView)) {
        return const [];
      }

      return ref
          .watch(dentalChartRepositoryProvider)
          .labCases(
            query.patientUuid,
            toothNumber: query.toothNumber,
            status: query.status,
            labName: query.labName.trim().isEmpty ? null : query.labName.trim(),
            doctorId: query.doctorId,
            fromDate: query.fromDate,
            toDate: query.toDate,
            visitId: query.visitId,
            visitUuid: query.visitUuid,
          );
    });

class ClinicalPrescriptionsQuery {
  const ClinicalPrescriptionsQuery({
    required this.patientUuid,
    this.toothNumber = '',
    this.status,
    this.visitId,
    this.visitUuid,
  });

  final String patientUuid;
  final String toothNumber;
  final String? status;
  final int? visitId;
  final String? visitUuid;

  @override
  bool operator ==(Object other) {
    return other is ClinicalPrescriptionsQuery &&
        other.patientUuid == patientUuid &&
        other.toothNumber == toothNumber &&
        other.status == status &&
        other.visitId == visitId &&
        other.visitUuid == visitUuid;
  }

  @override
  int get hashCode =>
      Object.hash(patientUuid, toothNumber, status, visitId, visitUuid);
}

final clinicalPrescriptionsProvider =
    FutureProvider.family<
      List<ClinicalPrescriptionModel>,
      ClinicalPrescriptionsQuery
    >((ref, query) async {
      final auth = ref.watch(authControllerProvider);
      if (!auth.hasPermission(PermissionKeys.dentalChartView)) {
        return const [];
      }

      return ref
          .watch(dentalChartRepositoryProvider)
          .prescriptions(
            query.patientUuid,
            toothNumber: query.toothNumber,
            status: query.status,
            visitId: query.visitId,
            visitUuid: query.visitUuid,
          );
    });

class ClinicalNotesQuery {
  const ClinicalNotesQuery({
    required this.patientUuid,
    this.toothNumber = '',
    this.noteType,
    this.visitId,
    this.visitUuid,
  });

  final String patientUuid;
  final String toothNumber;
  final String? noteType;
  final int? visitId;
  final String? visitUuid;

  @override
  bool operator ==(Object other) {
    return other is ClinicalNotesQuery &&
        other.patientUuid == patientUuid &&
        other.toothNumber == toothNumber &&
        other.noteType == noteType &&
        other.visitId == visitId &&
        other.visitUuid == visitUuid;
  }

  @override
  int get hashCode =>
      Object.hash(patientUuid, toothNumber, noteType, visitId, visitUuid);
}

final clinicalNotesProvider =
    FutureProvider.family<List<ClinicalNoteModel>, ClinicalNotesQuery>((
      ref,
      query,
    ) async {
      final auth = ref.watch(authControllerProvider);
      if (!auth.hasPermission(PermissionKeys.dentalChartView)) {
        return const [];
      }

      return ref
          .watch(dentalChartRepositoryProvider)
          .clinicalNotes(
            query.patientUuid,
            toothNumber: query.toothNumber,
            noteType: query.noteType,
            visitId: query.visitId,
            visitUuid: query.visitUuid,
          );
    });

final consentTemplatesProvider = FutureProvider<List<ConsentTemplateModel>>((
  ref,
) async {
  final auth = ref.watch(authControllerProvider);
  if (!auth.hasPermission(PermissionKeys.clinicalConsentFormsView)) {
    return const [];
  }

  return ref.watch(dentalChartRepositoryProvider).consentTemplates();
});

final allConsentTemplatesProvider = FutureProvider<List<ConsentTemplateModel>>((
  ref,
) async {
  final auth = ref.watch(authControllerProvider);
  if (!auth.hasPermission(PermissionKeys.clinicalConsentFormsView)) {
    return const [];
  }

  return ref
      .watch(dentalChartRepositoryProvider)
      .consentTemplates(includeInactive: true);
});

final patientConsentsProvider =
    FutureProvider.family<List<PatientConsentModel>, String>((
      ref,
      patientUuid,
    ) {
      final auth = ref.watch(authControllerProvider);
      if (!auth.hasPermission(PermissionKeys.clinicalConsentFormsView)) {
        return Future.value(const []);
      }

      return ref
          .watch(dentalChartRepositoryProvider)
          .patientConsents(patientUuid);
    });

class ToothTimelineArgs {
  const ToothTimelineArgs({
    required this.patientUuid,
    required this.toothNumber,
  });

  final String patientUuid;
  final String toothNumber;

  @override
  bool operator ==(Object other) {
    return other is ToothTimelineArgs &&
        other.patientUuid == patientUuid &&
        other.toothNumber == toothNumber;
  }

  @override
  int get hashCode => Object.hash(patientUuid, toothNumber);
}

class DentalChartFormState {
  const DentalChartFormState({this.isSaving = false, this.errorMessage});

  final bool isSaving;
  final String? errorMessage;

  DentalChartFormState copyWith({
    bool? isSaving,
    String? errorMessage,
    bool clearError = false,
  }) {
    return DentalChartFormState(
      isSaving: isSaving ?? this.isSaving,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }
}

class DentalChartFormController extends Notifier<DentalChartFormState> {
  @override
  DentalChartFormState build() => const DentalChartFormState();

  Future<DentalChartItemModel?> addItem({
    required String patientUuid,
    required String toothNumber,
    required String dentitionType,
    required DentalConditionModel condition,
    required String status,
    required String severity,
    String? surface,
    String? notes,
  }) async {
    state = state.copyWith(isSaving: true, clearError: true);

    try {
      final effectiveDentition = dentitionType == 'mixed'
          ? _dentitionForTooth(toothNumber)
          : dentitionType;
      final item = DentalChartItemModel(
        uuid: '',
        patientUuid: patientUuid,
        toothNumber: toothNumber,
        dentitionType: effectiveDentition,
        surface: surface,
        conditionCode: condition.code,
        conditionLabel: condition.label,
        conditionGroup: condition.group,
        status: status,
        severity: severity,
        color: condition.color,
        notes: notes,
        surfaces: surface == null
            ? const []
            : [
                DentalChartSurfaceModel(
                  uuid: '',
                  surface: surface,
                  conditionCode: condition.code,
                  conditionLabel: condition.label,
                  status: status,
                  severity: severity,
                  notes: notes,
                ),
              ],
      );
      final saved = await ref
          .read(dentalChartRepositoryProvider)
          .createItem(patientUuid, item);
      _refresh(patientUuid, toothNumber);
      state = const DentalChartFormState();
      return saved;
    } catch (error) {
      state = DentalChartFormState(errorMessage: error.toString());
      return null;
    }
  }

  Future<DentalChartItemModel?> updateItem(DentalChartItemModel item) async {
    state = state.copyWith(isSaving: true, clearError: true);

    try {
      final saved = await ref
          .read(dentalChartRepositoryProvider)
          .updateItem(item);
      _refresh(saved.patientUuid, saved.toothNumber);
      state = const DentalChartFormState();
      return saved;
    } catch (error) {
      state = DentalChartFormState(errorMessage: error.toString());
      return null;
    }
  }

  Future<void> deleteItem(DentalChartItemModel item) async {
    state = state.copyWith(isSaving: true, clearError: true);

    try {
      await ref.read(dentalChartRepositoryProvider).deleteItem(item);
      _refresh(item.patientUuid, item.toothNumber);
      state = const DentalChartFormState();
    } catch (error) {
      state = DentalChartFormState(errorMessage: error.toString());
    }
  }

  Future<void> createEvent({
    required String patientUuid,
    required String toothNumber,
    required String eventType,
    String? notes,
  }) async {
    state = state.copyWith(isSaving: true, clearError: true);

    try {
      await ref
          .read(dentalChartRepositoryProvider)
          .createToothEvent(
            patientUuid: patientUuid,
            toothNumber: toothNumber,
            eventType: eventType,
            notes: notes,
          );
      _refresh(patientUuid, toothNumber);
      state = const DentalChartFormState();
    } catch (error) {
      state = DentalChartFormState(errorMessage: error.toString());
    }
  }

  Future<ClinicalAttachmentModel?> createAttachment({
    required ClinicalAttachmentModel attachment,
    required String filePath,
  }) async {
    state = state.copyWith(isSaving: true, clearError: true);

    try {
      final saved = await ref
          .read(dentalChartRepositoryProvider)
          .createAttachment(attachment: attachment, filePath: filePath);
      _refresh(saved.patientUuid, saved.toothNumber ?? '');
      state = const DentalChartFormState();
      return saved;
    } catch (error) {
      state = DentalChartFormState(errorMessage: error.toString());
      return null;
    }
  }

  Future<bool> deleteAttachment(ClinicalAttachmentModel attachment) async {
    state = state.copyWith(isSaving: true, clearError: true);

    try {
      await ref
          .read(dentalChartRepositoryProvider)
          .deleteAttachment(attachment);
      _refresh(attachment.patientUuid, attachment.toothNumber ?? '');
      state = const DentalChartFormState();
      return true;
    } catch (error) {
      state = DentalChartFormState(errorMessage: error.toString());
      return false;
    }
  }

  Future<ClinicalLabCaseModel?> createLabCase(
    ClinicalLabCaseModel labCase,
  ) async {
    state = state.copyWith(isSaving: true, clearError: true);

    try {
      final saved = await ref
          .read(dentalChartRepositoryProvider)
          .createLabCase(labCase);
      _refresh(saved.patientUuid, saved.toothNumber ?? '');
      state = const DentalChartFormState();
      return saved;
    } catch (error) {
      state = DentalChartFormState(errorMessage: error.toString());
      return null;
    }
  }

  Future<ClinicalLabCaseModel?> updateLabCase(
    ClinicalLabCaseModel labCase,
  ) async {
    state = state.copyWith(isSaving: true, clearError: true);

    try {
      final saved = await ref
          .read(dentalChartRepositoryProvider)
          .updateLabCase(labCase);
      _refresh(saved.patientUuid, saved.toothNumber ?? '');
      state = const DentalChartFormState();
      return saved;
    } catch (error) {
      state = DentalChartFormState(errorMessage: error.toString());
      return null;
    }
  }

  Future<bool> deleteLabCase(ClinicalLabCaseModel labCase) async {
    state = state.copyWith(isSaving: true, clearError: true);

    try {
      await ref.read(dentalChartRepositoryProvider).deleteLabCase(labCase);
      _refresh(labCase.patientUuid, labCase.toothNumber ?? '');
      state = const DentalChartFormState();
      return true;
    } catch (error) {
      state = DentalChartFormState(errorMessage: error.toString());
      return false;
    }
  }

  Future<ClinicalPrescriptionModel?> createPrescription(
    ClinicalPrescriptionModel prescription,
  ) async {
    state = state.copyWith(isSaving: true, clearError: true);

    try {
      final saved = await ref
          .read(dentalChartRepositoryProvider)
          .createPrescription(prescription);
      _refresh(saved.patientUuid, saved.toothNumber ?? '');
      state = const DentalChartFormState();
      return saved;
    } catch (error) {
      state = DentalChartFormState(errorMessage: error.toString());
      return null;
    }
  }

  Future<ClinicalPrescriptionModel?> updatePrescription(
    ClinicalPrescriptionModel prescription,
  ) async {
    state = state.copyWith(isSaving: true, clearError: true);

    try {
      final saved = await ref
          .read(dentalChartRepositoryProvider)
          .updatePrescription(prescription);
      _refresh(saved.patientUuid, saved.toothNumber ?? '');
      state = const DentalChartFormState();
      return saved;
    } catch (error) {
      state = DentalChartFormState(errorMessage: error.toString());
      return null;
    }
  }

  Future<bool> deletePrescription(
    ClinicalPrescriptionModel prescription,
  ) async {
    state = state.copyWith(isSaving: true, clearError: true);

    try {
      await ref
          .read(dentalChartRepositoryProvider)
          .deletePrescription(prescription);
      _refresh(prescription.patientUuid, prescription.toothNumber ?? '');
      state = const DentalChartFormState();
      return true;
    } catch (error) {
      state = DentalChartFormState(errorMessage: error.toString());
      return false;
    }
  }

  Future<ClinicalNoteModel?> createClinicalNote(ClinicalNoteModel note) async {
    state = state.copyWith(isSaving: true, clearError: true);

    try {
      final saved = await ref
          .read(dentalChartRepositoryProvider)
          .createClinicalNote(note);
      _refresh(saved.patientUuid, saved.toothNumber ?? '');
      state = const DentalChartFormState();
      return saved;
    } catch (error) {
      state = DentalChartFormState(errorMessage: error.toString());
      return null;
    }
  }

  Future<PatientConsentModel?> createPatientConsent({
    required String patientUuid,
    required String templateUuid,
    String? notes,
  }) async {
    state = state.copyWith(isSaving: true, clearError: true);

    try {
      final saved = await ref
          .read(dentalChartRepositoryProvider)
          .createPatientConsent(
            patientUuid: patientUuid,
            templateUuid: templateUuid,
            notes: notes,
          );
      ref.invalidate(patientConsentsProvider(patientUuid));
      state = const DentalChartFormState();
      return saved;
    } catch (error) {
      state = DentalChartFormState(errorMessage: error.toString());
      return null;
    }
  }

  Future<ConsentTemplateModel?> saveConsentTemplate(
    ConsentTemplateModel template, {
    required bool isNew,
  }) async {
    state = state.copyWith(isSaving: true, clearError: true);

    try {
      final repository = ref.read(dentalChartRepositoryProvider);
      final saved = isNew
          ? await repository.createConsentTemplate(template)
          : await repository.updateConsentTemplate(template);
      ref.invalidate(consentTemplatesProvider);
      ref.invalidate(allConsentTemplatesProvider);
      state = const DentalChartFormState();
      return saved;
    } catch (error) {
      state = DentalChartFormState(errorMessage: error.toString());
      return null;
    }
  }

  Future<PatientConsentModel?> recordConsentSignature(
    PatientConsentModel consent, {
    required String signerName,
    required Map<String, Object?> signaturePayload,
    String? notes,
  }) async {
    state = state.copyWith(isSaving: true, clearError: true);

    try {
      final saved = await ref
          .read(dentalChartRepositoryProvider)
          .recordConsentSignature(
            consent,
            signerName: signerName,
            signaturePayload: signaturePayload,
            notes: notes,
          );
      ref.invalidate(patientConsentsProvider(saved.patientUuid));
      state = const DentalChartFormState();
      return saved;
    } catch (error) {
      state = DentalChartFormState(errorMessage: error.toString());
      return null;
    }
  }

  Future<PatientConsentModel?> revokePatientConsent(
    PatientConsentModel consent, {
    String? notes,
  }) async {
    state = state.copyWith(isSaving: true, clearError: true);

    try {
      final saved = await ref
          .read(dentalChartRepositoryProvider)
          .revokePatientConsent(consent, notes: notes);
      ref.invalidate(patientConsentsProvider(saved.patientUuid));
      state = const DentalChartFormState();
      return saved;
    } catch (error) {
      state = DentalChartFormState(errorMessage: error.toString());
      return null;
    }
  }

  Future<ExportFileModel?> patientConsentPdf(
    PatientConsentModel consent,
  ) async {
    state = state.copyWith(isSaving: true, clearError: true);

    try {
      final file = await ref
          .read(dentalChartRepositoryProvider)
          .patientConsentPdf(consent);
      state = const DentalChartFormState();
      return file;
    } catch (error) {
      state = DentalChartFormState(errorMessage: error.toString());
      return null;
    }
  }

  void _refresh(String patientUuid, String toothNumber) {
    ref.invalidate(dentalChartProvider(patientUuid));
    if (toothNumber.isNotEmpty) {
      final args = ToothTimelineArgs(
        patientUuid: patientUuid,
        toothNumber: toothNumber,
      );
      ref.invalidate(toothTimelineProvider(args));
      ref.invalidate(toothClinicalContextProvider(args));
    }
  }
}

final dentalChartFormControllerProvider =
    NotifierProvider<DentalChartFormController, DentalChartFormState>(
      DentalChartFormController.new,
    );

String _dentitionForTooth(String toothNumber) {
  if (toothNumber.isEmpty) {
    return 'permanent';
  }
  final quadrant = int.tryParse(toothNumber.substring(0, 1));
  return quadrant != null && quadrant >= 5 ? 'deciduous' : 'permanent';
}
