import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/network/connectivity_service.dart';
import '../../../../shared/models/export_file_model.dart';
import '../datasources/patients_local_data_source.dart';
import '../datasources/patients_remote_data_source.dart';
import '../models/patient_list_query.dart';
import '../models/patient_medical_history_model.dart';
import '../models/patient_model.dart';
import '../models/patient_summary_model.dart';
import '../models/patient_tag_model.dart';
import '../models/patient_timeline_item_model.dart';

class PatientsRepository {
  PatientsRepository({
    required PatientsRemoteDataSource remote,
    required PatientsLocalDataSource local,
    required ConnectivityService connectivity,
  }) : _remote = remote,
       _local = local,
       _connectivity = connectivity;

  final PatientsRemoteDataSource _remote;
  final PatientsLocalDataSource _local;
  final ConnectivityService _connectivity;
  static const _uuid = Uuid();

  Future<List<PatientModel>> list(PatientListQuery query) async {
    if (await _isOnline()) {
      final patients = await _remote.list(query);
      await _local.upsertPatients(patients);
      return patients;
    }

    return _local.list(query);
  }

  Future<PatientModel?> get(String uuid) async {
    if (await _isOnline()) {
      final patient = await _remote.get(uuid);
      await _local.upsertPatient(patient);
      return patient;
    }

    return _local.get(uuid);
  }

  Future<PatientModel> create(Map<String, Object?> payload) async {
    final localPayload = Map<String, Object?>.from(payload);
    localPayload['file_number'] = await _fileNumber(
      localPayload['file_number']?.toString(),
    );

    if (await _isOnline()) {
      final patient = await _remote.create(localPayload);
      await _local.upsertPatient(patient);
      return patient;
    }

    final patient = _patientFromPayload(
      localPayload,
      uuid: _uuid.v4(),
      syncStatus: PatientSyncStatus.pendingCreate,
    );

    return _local.createPending(patient);
  }

  Future<PatientModel> update(String uuid, Map<String, Object?> payload) async {
    if (await _isOnline()) {
      final patient = await _remote.update(uuid, payload);
      await _local.upsertPatient(patient);
      return patient;
    }

    final current = await _local.get(uuid);
    final merged = _patientFromPayload(
      {...?current?.toJson(), ...payload},
      uuid: uuid,
      syncStatus: PatientSyncStatus.pendingUpdate,
    );

    return _local.updatePending(merged);
  }

  Future<PatientModel> updateMedicalHistory(
    String uuid,
    PatientMedicalHistoryModel medicalHistory,
  ) async {
    if (await _isOnline()) {
      final patient = await _remote.updateMedicalHistory(uuid, medicalHistory);
      await _local.upsertPatient(patient);
      return patient;
    }

    final current = await _local.get(uuid);
    final merged = (current ?? _patientFromPayload(const {}, uuid: uuid))
        .copyWith(
          medicalHistory: medicalHistory,
          syncStatus: PatientSyncStatus.pendingUpdate,
          updatedAt: DateTime.now(),
        );

    return _local.updatePending(merged);
  }

  Future<void> delete(PatientModel patient) async {
    if (await _isOnline()) {
      await _remote.delete(patient.uuid);
      await _local.delete(patient.uuid);
      return;
    }

    await _local.deletePending(patient);
  }

  Future<List<PatientTimelineItemModel>> timeline(String uuid) async {
    if (await _isOnline()) {
      return _remote.timeline(uuid);
    }

    final patient = await _local.get(uuid);
    if (patient == null) {
      return const [];
    }

    return [
      PatientTimelineItemModel(
        id: 0,
        event: patient.syncStatus.name,
        title: 'Pending local change',
        occurredAt: patient.updatedAt,
      ),
    ];
  }

  Future<PatientSummaryModel> summary(String uuid) async {
    if (await _isOnline()) {
      final summary = await _remote.summary(uuid);
      await _local.upsertPatient(summary.patient);
      return summary;
    }

    final patient = await _local.get(uuid);
    if (patient == null) {
      throw StateError('Patient is not cached locally.');
    }
    return PatientSummaryModel(patient: patient);
  }

  Future<ExportFileModel> summaryPdf(String uuid) {
    return _remote.summaryPdf(uuid);
  }

  Future<List<PatientTagModel>> tags() async {
    if (await _isOnline()) {
      final tags = await _remote.tags();
      await _local.upsertTags(tags);
      return tags;
    }

    return _local.tags();
  }

  Future<PatientTagModel> createTag({
    required String name,
    required String color,
  }) async {
    if (await _isOnline()) {
      final tag = await _remote.createTag(name: name, color: color);
      await _local.upsertTags([tag]);
      return tag;
    }

    return _local.createLocalTag(name, color);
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

  Future<String> _fileNumber(String? requested) async {
    final clean = requested?.trim();
    if (clean != null && clean.isNotEmpty) {
      if (await _local.fileNumberExists(clean)) {
        return 'LOCAL-${DateTime.now().millisecondsSinceEpoch}';
      }
      return clean;
    }

    return 'LOCAL-${DateTime.now().millisecondsSinceEpoch}';
  }

  PatientModel _patientFromPayload(
    Map<String, Object?> payload, {
    required String uuid,
    PatientSyncStatus syncStatus = PatientSyncStatus.synced,
  }) {
    final now = DateTime.now();
    return PatientModel.fromJson({
      'uuid': uuid,
      'file_number':
          payload['file_number']?.toString() ??
          'LOCAL-${now.millisecondsSinceEpoch}',
      'full_name': payload['full_name']?.toString() ?? '',
      'phone': payload['phone']?.toString() ?? '',
      'whatsapp': payload['whatsapp']?.toString(),
      'email': payload['email']?.toString(),
      'gender': payload['gender']?.toString(),
      'birth_date': payload['birth_date']?.toString(),
      'branch_id': payload['branch_id'],
      'status': payload['status']?.toString() ?? 'active',
      'notes': payload['notes']?.toString(),
      'medical_history': payload['medical_history'],
      'tags': payload['tags'] ?? const [],
      'created_at': payload['created_at']?.toString() ?? now.toIso8601String(),
      'updated_at': now.toIso8601String(),
    }, syncStatus: syncStatus);
  }
}
