import 'dart:convert';

import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../../../core/database/database.dart';
import '../models/visit_filters.dart';
import '../models/visit_model.dart';

class VisitsLocalDataSource {
  VisitsLocalDataSource({AppDatabase? database, SyncOutboxDao? outbox})
    : _database = database ?? AppDatabase.instance,
      _outbox =
          outbox ?? SyncOutboxDao(database: database ?? AppDatabase.instance);

  final AppDatabase _database;
  final SyncOutboxDao _outbox;

  Future<List<VisitModel>> list(VisitFilters filters) async {
    final db = await _database.database;
    final rows = await db.query(
      DatabaseTables.visits,
      where: 'deleted_at IS NULL',
      orderBy: 'visit_date DESC',
    );
    return _filter(rows.map(_visitFromRow).toList(), filters);
  }

  Future<VisitModel?> get(String uuid) async {
    final db = await _database.database;
    final rows = await db.query(
      DatabaseTables.visits,
      where: 'uuid = ? AND deleted_at IS NULL',
      whereArgs: [uuid],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }

    return _visitFromRow(rows.first);
  }

  Future<void> upsertVisits(List<VisitModel> visits) async {
    final rows = <Map<String, Object?>>[];
    for (final visit in visits) {
      rows.add(await _visitRow(visit));
    }

    await _database.transaction((txn) async {
      final batch = txn.batch();
      for (var index = 0; index < rows.length; index += 1) {
        final visit = visits[index];
        final row = rows[index];
        await _ensureEntities(txn, visit);
        batch.insert(
          DatabaseTables.visits,
          row,
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await batch.commit(noResult: true);
    });
  }

  Future<void> upsertVisit(VisitModel visit) async {
    final row = await _visitRow(visit);
    await _database.transaction((txn) async {
      await _ensureEntities(txn, visit);
      await txn.insert(
        DatabaseTables.visits,
        row,
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
  }

  Future<VisitModel> createPending(VisitModel visit) async {
    final local = visit.copyWith(
      syncStatus: VisitSyncStatus.pendingCreate,
      updatedAt: DateTime.now(),
    );
    await _upsertQueued(local, 'create');
    return local;
  }

  Future<VisitModel> updatePending(VisitModel visit) async {
    final local = visit.copyWith(
      syncStatus: VisitSyncStatus.pendingUpdate,
      updatedAt: DateTime.now(),
    );
    await _upsertQueued(local, 'update');
    return local;
  }

  Future<VisitModel> completePending(VisitModel visit) async {
    final local = visit.copyWith(
      status: 'completed',
      syncStatus: VisitSyncStatus.pendingUpdate,
      updatedAt: DateTime.now(),
    );
    await _upsertQueued(local, 'complete');
    return local;
  }

  Future<VisitModel> markConflict(
    VisitModel visit,
    Map<String, dynamic> serverItem,
  ) async {
    final local = visit.copyWith(
      syncStatus: VisitSyncStatus.conflict,
      serverConflict: serverItem,
      updatedAt: DateTime.now(),
    );
    await upsertVisit(local);
    return local;
  }

  Future<void> deletePending(VisitModel visit) async {
    final local = visit.copyWith(
      syncStatus: VisitSyncStatus.pendingDelete,
      updatedAt: DateTime.now(),
    );
    await _upsertQueued(local, 'delete');
  }

  Future<void> delete(String uuid) async {
    final db = await _database.database;
    await db.delete(
      DatabaseTables.visits,
      where: 'uuid = ?',
      whereArgs: [uuid],
    );
  }

  Future<void> _upsertQueued(VisitModel visit, String operation) async {
    final row = await _visitRow(visit);
    final deviceId = row['device_id']?.toString();
    await _database.transaction((txn) async {
      await _ensureEntities(txn, visit);
      await txn.insert(
        DatabaseTables.visits,
        row,
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await _outbox.enqueue(
        entityTable: DatabaseTables.visits,
        entityUuid: visit.uuid,
        operation: operation,
        payload: visit.toJson(),
        deviceId: deviceId,
        executor: txn,
      );
    });
  }

  Future<Map<String, Object?>> _visitRow(VisitModel visit) async {
    final now = DateTime.now();
    final isSynced = visit.syncStatus == VisitSyncStatus.synced;
    return {
      'uuid': visit.uuid,
      'patient_uuid': visit.patientUuid,
      'appointment_uuid': visit.appointmentUuid,
      'doctor_id': visit.doctorId,
      'visit_date': visit.visitDate.toIso8601String(),
      'status': visit.status,
      'payload': jsonEncode(visit.toJson()),
      'conflict_payload': visit.serverConflict == null
          ? null
          : jsonEncode(visit.serverConflict),
      ...await _database.syncMetadata(
        syncStatus: visit.syncStatus.name,
        version: visit.syncVersion,
        lastSyncedAt: isSynced ? now : null,
        deletedAt: visit.syncStatus == VisitSyncStatus.pendingDelete
            ? now
            : null,
      ),
      'created_at': visit.createdAt?.toIso8601String(),
      'updated_at': (visit.updatedAt ?? now).toIso8601String(),
    };
  }

  Future<void> _ensureEntities(DatabaseExecutor db, VisitModel visit) async {
    await EntityRegistryDao.ensure(
      db,
      uuid: visit.uuid,
      entityTable: DatabaseTables.visits,
    );
    await EntityRegistryDao.ensure(
      db,
      uuid: visit.patientUuid,
      entityTable: DatabaseTables.patients,
    );
    final appointmentUuid = visit.appointmentUuid;
    if (appointmentUuid != null && appointmentUuid.isNotEmpty) {
      await EntityRegistryDao.ensure(
        db,
        uuid: appointmentUuid,
        entityTable: DatabaseTables.appointments,
      );
    }
  }

  VisitModel _visitFromRow(Map<String, Object?> row) {
    final payload =
        jsonDecode(row['payload']?.toString() ?? '{}') as Map<String, dynamic>;
    payload['sync_version'] =
        int.tryParse(row['version']?.toString() ?? '') ??
        payload['sync_version'];
    final conflictText = row['conflict_payload']?.toString();
    return VisitModel.fromJson(
      payload,
      syncStatus: VisitSyncStatus.values.firstWhere(
        (status) => status.name == row['sync_status']?.toString(),
        orElse: () => VisitSyncStatus.synced,
      ),
      serverConflict: conflictText == null || conflictText.isEmpty
          ? null
          : jsonDecode(conflictText) as Map<String, dynamic>,
    );
  }

  List<VisitModel> _filter(List<VisitModel> visits, VisitFilters filters) {
    final rows = visits.where((visit) {
      final matchesPatient =
          filters.patientUuid == null ||
          visit.patientUuid == filters.patientUuid;
      final matchesDoctor =
          filters.doctorId == null || visit.doctorId == filters.doctorId;
      final matchesStatus =
          filters.status == null || visit.status == filters.status;
      final inRange =
          !visit.visitDate.isBefore(filters.from) &&
          visit.visitDate.isBefore(filters.to);

      return matchesPatient && matchesDoctor && matchesStatus && inRange;
    }).toList();

    rows.sort((a, b) => b.visitDate.compareTo(a.visitDate));
    return rows;
  }
}
