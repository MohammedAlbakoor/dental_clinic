import 'dart:convert';

import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../../../core/database/database.dart';
import '../models/patient_list_query.dart';
import '../models/patient_model.dart';
import '../models/patient_tag_model.dart';

class PatientsLocalDataSource {
  PatientsLocalDataSource({AppDatabase? database, SyncOutboxDao? outbox})
    : _database = database ?? AppDatabase.instance,
      _outbox =
          outbox ?? SyncOutboxDao(database: database ?? AppDatabase.instance);

  final AppDatabase _database;
  final SyncOutboxDao _outbox;

  Future<List<PatientModel>> list(PatientListQuery query) async {
    final db = await _database.database;
    final rows = await db.query(
      DatabaseTables.patients,
      where: 'deleted_at IS NULL',
      orderBy: 'updated_at DESC',
    );
    return _filter(rows.map(_patientFromRow).toList(), query);
  }

  Future<PatientModel?> get(String uuid) async {
    final db = await _database.database;
    final rows = await db.query(
      DatabaseTables.patients,
      where: 'uuid = ? AND deleted_at IS NULL',
      whereArgs: [uuid],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }

    return _patientFromRow(rows.first);
  }

  Future<void> upsertPatients(List<PatientModel> patients) async {
    final rows = <Map<String, Object?>>[];
    for (final patient in patients) {
      rows.add(await _patientRow(patient));
    }

    await _database.transaction((txn) async {
      final batch = txn.batch();
      for (final row in rows) {
        await EntityRegistryDao.ensure(
          txn,
          uuid: row['uuid']?.toString() ?? '',
          entityTable: DatabaseTables.patients,
        );
        batch.insert(
          DatabaseTables.patients,
          row,
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await batch.commit(noResult: true);
    });
  }

  Future<void> upsertPatient(PatientModel patient) async {
    final row = await _patientRow(patient);
    await _database.transaction((txn) async {
      await EntityRegistryDao.ensure(
        txn,
        uuid: patient.uuid,
        entityTable: DatabaseTables.patients,
      );
      await txn.insert(
        DatabaseTables.patients,
        row,
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
  }

  Future<PatientModel> createPending(PatientModel patient) async {
    final local = patient.copyWith(syncStatus: PatientSyncStatus.pendingCreate);
    await _upsertQueued(local, 'create');
    return local;
  }

  Future<PatientModel> updatePending(PatientModel patient) async {
    final local = patient.copyWith(syncStatus: PatientSyncStatus.pendingUpdate);
    await _upsertQueued(local, 'update');
    return local;
  }

  Future<void> deletePending(PatientModel patient) async {
    final local = patient.copyWith(syncStatus: PatientSyncStatus.pendingDelete);
    await _upsertQueued(local, 'delete');
  }

  Future<void> delete(String uuid) async {
    final db = await _database.database;
    await db.delete(
      DatabaseTables.patients,
      where: 'uuid = ?',
      whereArgs: [uuid],
    );
  }

  Future<bool> fileNumberExists(String fileNumber, {String? exceptUuid}) async {
    final db = await _database.database;
    final rows = await db.query(
      DatabaseTables.patients,
      where: exceptUuid == null
          ? 'file_number = ? AND deleted_at IS NULL'
          : 'file_number = ? AND uuid != ? AND deleted_at IS NULL',
      whereArgs: exceptUuid == null ? [fileNumber] : [fileNumber, exceptUuid],
      limit: 1,
    );

    return rows.isNotEmpty;
  }

  Future<void> upsertTags(List<PatientTagModel> tags) async {
    final rows = <Map<String, Object?>>[];
    for (final tag in tags) {
      rows.add(await _tagRow(tag));
    }

    await _database.transaction((txn) async {
      final batch = txn.batch();
      for (final row in rows) {
        await EntityRegistryDao.ensure(
          txn,
          uuid: row['uuid']?.toString() ?? '',
          entityTable: DatabaseTables.patientTags,
        );
        batch.insert(
          DatabaseTables.patientTags,
          row,
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await batch.commit(noResult: true);
    });
  }

  Future<List<PatientTagModel>> tags() async {
    final db = await _database.database;
    final rows = await db.query(
      DatabaseTables.patientTags,
      where: 'deleted_at IS NULL',
      orderBy: 'name ASC',
    );
    return [
      for (final row in rows)
        PatientTagModel.fromJson(
          jsonDecode(row['payload']?.toString() ?? '{}')
              as Map<String, dynamic>,
        ),
    ];
  }

  Future<PatientTagModel> createLocalTag(String name, String color) async {
    final now = DateTime.now().microsecondsSinceEpoch;
    final tag = PatientTagModel(
      id: -now,
      uuid: 'local-$now',
      name: name,
      color: color,
    );
    await upsertTags([tag]);
    return tag;
  }

  Future<void> _upsertQueued(PatientModel patient, String operation) async {
    final row = await _patientRow(patient);
    final deviceId = row['device_id']?.toString();
    await _database.transaction((txn) async {
      await EntityRegistryDao.ensure(
        txn,
        uuid: patient.uuid,
        entityTable: DatabaseTables.patients,
      );
      await txn.insert(
        DatabaseTables.patients,
        row,
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await _outbox.enqueue(
        entityTable: DatabaseTables.patients,
        entityUuid: patient.uuid,
        operation: operation,
        payload: patient.toJson(),
        deviceId: deviceId,
        executor: txn,
      );
    });
  }

  Future<Map<String, Object?>> _patientRow(PatientModel patient) async {
    final now = DateTime.now();
    final isSynced = patient.syncStatus == PatientSyncStatus.synced;
    return {
      'uuid': patient.uuid,
      'file_number': patient.fileNumber,
      'full_name': patient.fullName,
      'phone': patient.phone,
      'whatsapp': patient.whatsapp,
      'status': patient.status,
      'branch_id': patient.branchId,
      'payload': jsonEncode(patient.toJson()),
      ...await _database.syncMetadata(
        syncStatus: patient.syncStatus.name,
        version: patient.syncVersion,
        lastSyncedAt: isSynced ? now : null,
        deletedAt: patient.syncStatus == PatientSyncStatus.pendingDelete
            ? now
            : null,
      ),
      'created_at': patient.createdAt?.toIso8601String(),
      'updated_at': (patient.updatedAt ?? now).toIso8601String(),
    };
  }

  Future<Map<String, Object?>> _tagRow(PatientTagModel tag) async {
    final now = DateTime.now();
    return {
      'uuid': tag.uuid,
      'id': tag.id,
      'name': tag.name,
      'color': tag.color,
      'payload': jsonEncode(tag.toJson()),
      ...await _database.syncMetadata(syncStatus: 'synced', lastSyncedAt: now),
      'created_at': now.toIso8601String(),
      'updated_at': now.toIso8601String(),
    };
  }

  PatientModel _patientFromRow(Map<String, Object?> row) {
    final payload =
        jsonDecode(row['payload']?.toString() ?? '{}') as Map<String, dynamic>;
    payload['sync_version'] =
        int.tryParse(row['version']?.toString() ?? '') ??
        payload['sync_version'];
    return PatientModel.fromJson(
      payload,
      syncStatus: PatientSyncStatus.values.firstWhere(
        (status) => status.name == row['sync_status']?.toString(),
        orElse: () => PatientSyncStatus.synced,
      ),
    );
  }

  List<PatientModel> _filter(
    List<PatientModel> patients,
    PatientListQuery query,
  ) {
    final search = query.search.toLowerCase();
    final phone = query.phone.toLowerCase();
    final fileNumber = query.fileNumber.toLowerCase();
    var result = patients.where((patient) {
      final matchesSearch =
          search.isEmpty ||
          patient.fullName.toLowerCase().contains(search) ||
          patient.phone.toLowerCase().contains(search) ||
          (patient.whatsapp ?? '').toLowerCase().contains(search) ||
          patient.fileNumber.toLowerCase().contains(search);
      final matchesPhone =
          phone.isEmpty ||
          patient.phone.toLowerCase().contains(phone) ||
          (patient.whatsapp ?? '').toLowerCase().contains(phone);
      final matchesFile =
          fileNumber.isEmpty ||
          patient.fileNumber.toLowerCase().contains(fileNumber);
      final matchesStatus =
          query.status == null || patient.status == query.status;
      final matchesBranch =
          query.branchId == null || patient.branchId == query.branchId;
      final matchesDebt = !query.hasDebt || patient.hasDebt;
      final matchesTags =
          query.tagIds.isEmpty ||
          patient.tags.any((tag) => query.tagIds.contains(tag.id));
      final matchesInactive =
          query.inactiveDays == null ||
          (patient.updatedAt ?? DateTime.now()).isBefore(
            DateTime.now().subtract(Duration(days: query.inactiveDays!)),
          );

      return matchesSearch &&
          matchesPhone &&
          matchesFile &&
          matchesStatus &&
          matchesBranch &&
          matchesDebt &&
          matchesTags &&
          matchesInactive;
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
