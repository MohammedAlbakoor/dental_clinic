import '../models/patient_list_query.dart';
import '../models/patient_model.dart';
import '../models/patient_tag_model.dart';

class PatientsLocalDataSource {
  final Map<String, PatientModel> _patients = {};
  final Map<int, PatientTagModel> _tags = {};
  int _localTagId = -1;

  Future<List<PatientModel>> list(PatientListQuery query) async {
    return _filter(_patients.values.toList(), query);
  }

  Future<PatientModel?> get(String uuid) async => _patients[uuid];

  Future<void> upsertPatients(List<PatientModel> patients) async {
    for (final patient in patients) {
      _patients[patient.uuid] = patient;
    }
  }

  Future<void> upsertPatient(PatientModel patient) async {
    _patients[patient.uuid] = patient;
  }

  Future<PatientModel> createPending(PatientModel patient) async {
    final local = patient.copyWith(syncStatus: PatientSyncStatus.pendingCreate);
    _patients[local.uuid] = local;
    return local;
  }

  Future<PatientModel> updatePending(PatientModel patient) async {
    final local = patient.copyWith(syncStatus: PatientSyncStatus.pendingUpdate);
    _patients[local.uuid] = local;
    return local;
  }

  Future<void> deletePending(PatientModel patient) async {
    _patients[patient.uuid] = patient.copyWith(
      syncStatus: PatientSyncStatus.pendingDelete,
    );
  }

  Future<void> delete(String uuid) async {
    _patients.remove(uuid);
  }

  Future<bool> fileNumberExists(String fileNumber, {String? exceptUuid}) async {
    return _patients.values.any(
      (patient) =>
          patient.fileNumber == fileNumber && patient.uuid != exceptUuid,
    );
  }

  Future<void> upsertTags(List<PatientTagModel> tags) async {
    for (final tag in tags) {
      _tags[tag.id] = tag;
    }
  }

  Future<List<PatientTagModel>> tags() async => _tags.values.toList();

  Future<PatientTagModel> createLocalTag(String name, String color) async {
    final tag = PatientTagModel(
      id: _localTagId--,
      uuid: 'local-${DateTime.now().microsecondsSinceEpoch}',
      name: name,
      color: color,
    );
    _tags[tag.id] = tag;
    return tag;
  }

  List<PatientModel> _filter(
    List<PatientModel> patients,
    PatientListQuery query,
  ) {
    final search = query.search.toLowerCase();
    var result = patients.where((patient) {
      final matchesSearch =
          search.isEmpty ||
          patient.fullName.toLowerCase().contains(search) ||
          patient.phone.toLowerCase().contains(search) ||
          (patient.whatsapp ?? '').toLowerCase().contains(search) ||
          patient.fileNumber.toLowerCase().contains(search);
      final matchesStatus =
          query.status == null || patient.status == query.status;
      final matchesDebt = !query.hasDebt || patient.hasDebt;
      final matchesTags =
          query.tagIds.isEmpty ||
          patient.tags.any((tag) => query.tagIds.contains(tag.id));

      return matchesSearch && matchesStatus && matchesDebt && matchesTags;
    }).toList();

    if (query.sort == 'name') {
      result.sort((a, b) => a.fullName.compareTo(b.fullName));
    } else {
      result.sort(
        (a, b) =>
            (b.updatedAt ?? DateTime(0)).compareTo(a.updatedAt ?? DateTime(0)),
      );
    }

    return result;
  }
}
