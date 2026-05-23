import 'dart:convert';

import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../../../core/database/database.dart';
import '../models/appointment_filters.dart';
import '../models/appointment_model.dart';

class AppointmentsLocalDataSource {
  AppointmentsLocalDataSource({AppDatabase? database, SyncOutboxDao? outbox})
    : _database = database ?? AppDatabase.instance,
      _outbox =
          outbox ?? SyncOutboxDao(database: database ?? AppDatabase.instance);

  final AppDatabase _database;
  final SyncOutboxDao _outbox;

  Future<List<AppointmentModel>> list(AppointmentFilters filters) async {
    final db = await _database.database;
    final rows = await db.query(
      DatabaseTables.appointments,
      where: 'deleted_at IS NULL',
      orderBy: 'start_at ASC',
    );
    return _filter(
      rows.map(_appointmentFromRow).toList(),
      filters,
      waitingList: false,
    );
  }

  Future<List<AppointmentModel>> waitingList(AppointmentFilters filters) async {
    final db = await _database.database;
    final rows = await db.query(
      DatabaseTables.appointments,
      where: 'deleted_at IS NULL',
      orderBy: 'start_at ASC',
    );
    return _filter(
      rows.map(_appointmentFromRow).toList(),
      filters,
      waitingList: true,
    );
  }

  Future<AppointmentModel?> get(String uuid) async {
    final db = await _database.database;
    final rows = await db.query(
      DatabaseTables.appointments,
      where: 'uuid = ? AND deleted_at IS NULL',
      whereArgs: [uuid],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }

    return _appointmentFromRow(rows.first);
  }

  Future<void> upsertAppointments(List<AppointmentModel> appointments) async {
    final rows = <Map<String, Object?>>[];
    for (final appointment in appointments) {
      rows.add(await _appointmentRow(appointment));
    }

    await _database.transaction((txn) async {
      final batch = txn.batch();
      for (var index = 0; index < rows.length; index += 1) {
        final appointment = appointments[index];
        final row = rows[index];
        await _ensureEntities(txn, appointment);
        batch.insert(
          DatabaseTables.appointments,
          row,
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await batch.commit(noResult: true);
    });
  }

  Future<void> upsertAppointment(AppointmentModel appointment) async {
    final row = await _appointmentRow(appointment);
    await _database.transaction((txn) async {
      await _ensureEntities(txn, appointment);
      await txn.insert(
        DatabaseTables.appointments,
        row,
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
  }

  Future<AppointmentModel> createPending(AppointmentModel appointment) async {
    final local = appointment.copyWith(
      syncStatus: AppointmentSyncStatus.pendingCreate,
      updatedAt: DateTime.now(),
    );
    await _upsertQueued(local, 'create');
    return local;
  }

  Future<AppointmentModel> updatePending(AppointmentModel appointment) async {
    final local = appointment.copyWith(
      syncStatus: AppointmentSyncStatus.pendingUpdate,
      updatedAt: DateTime.now(),
    );
    await _upsertQueued(local, 'update');
    return local;
  }

  Future<AppointmentModel> markConflict(
    AppointmentModel appointment,
    Map<String, dynamic> serverItem,
  ) async {
    final local = appointment.copyWith(
      syncStatus: AppointmentSyncStatus.conflict,
      serverConflict: serverItem,
      updatedAt: DateTime.now(),
    );
    await upsertAppointment(local);
    return local;
  }

  Future<void> deletePending(AppointmentModel appointment) async {
    final local = appointment.copyWith(
      syncStatus: AppointmentSyncStatus.pendingDelete,
      updatedAt: DateTime.now(),
    );
    await _upsertQueued(local, 'delete');
  }

  Future<void> delete(String uuid) async {
    final db = await _database.database;
    await db.delete(
      DatabaseTables.appointments,
      where: 'uuid = ?',
      whereArgs: [uuid],
    );
  }

  Future<bool> hasConflict(
    AppointmentModel appointment, {
    String? exceptUuid,
  }) async {
    final db = await _database.database;
    final rows = await db.query(
      DatabaseTables.appointments,
      where: 'deleted_at IS NULL',
    );
    return rows
        .map(_appointmentFromRow)
        .any(
          (item) =>
              item.uuid != exceptUuid &&
              !item.isWaitingList &&
              !appointment.isWaitingList &&
              _blockingStatuses.contains(item.status) &&
              item.startAt.isBefore(appointment.endAt) &&
              item.endAt.isAfter(appointment.startAt) &&
              (item.doctorId == appointment.doctorId ||
                  (appointment.chairId != null &&
                      item.chairId == appointment.chairId)),
        );
  }

  Future<void> _upsertQueued(
    AppointmentModel appointment,
    String operation,
  ) async {
    final row = await _appointmentRow(appointment);
    final deviceId = row['device_id']?.toString();
    await _database.transaction((txn) async {
      await _ensureEntities(txn, appointment);
      await txn.insert(
        DatabaseTables.appointments,
        row,
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await _outbox.enqueue(
        entityTable: DatabaseTables.appointments,
        entityUuid: appointment.uuid,
        operation: operation,
        payload: appointment.toJson(),
        deviceId: deviceId,
        executor: txn,
      );
    });
  }

  Future<Map<String, Object?>> _appointmentRow(
    AppointmentModel appointment,
  ) async {
    final now = DateTime.now();
    final isSynced = appointment.syncStatus == AppointmentSyncStatus.synced;
    return {
      'uuid': appointment.uuid,
      'patient_uuid': appointment.patientUuid,
      'doctor_id': appointment.doctorId,
      'chair_id': appointment.chairId,
      'branch_id': appointment.branchId,
      'start_at': appointment.startAt.toIso8601String(),
      'end_at': appointment.endAt.toIso8601String(),
      'status': appointment.status,
      'is_waiting_list': appointment.isWaitingList ? 1 : 0,
      'payload': jsonEncode(appointment.toJson()),
      'conflict_payload': appointment.serverConflict == null
          ? null
          : jsonEncode(appointment.serverConflict),
      ...await _database.syncMetadata(
        syncStatus: appointment.syncStatus.name,
        version: appointment.syncVersion,
        lastSyncedAt: isSynced ? now : null,
        deletedAt: appointment.syncStatus == AppointmentSyncStatus.pendingDelete
            ? now
            : null,
      ),
      'created_at': appointment.createdAt?.toIso8601String(),
      'updated_at': (appointment.updatedAt ?? now).toIso8601String(),
    };
  }

  Future<void> _ensureEntities(
    DatabaseExecutor db,
    AppointmentModel appointment,
  ) async {
    await EntityRegistryDao.ensure(
      db,
      uuid: appointment.uuid,
      entityTable: DatabaseTables.appointments,
    );
    final patientUuid = appointment.patientUuid;
    if (patientUuid != null && patientUuid.isNotEmpty) {
      await EntityRegistryDao.ensure(
        db,
        uuid: patientUuid,
        entityTable: DatabaseTables.patients,
      );
    }
  }

  AppointmentModel _appointmentFromRow(Map<String, Object?> row) {
    final payload =
        jsonDecode(row['payload']?.toString() ?? '{}') as Map<String, dynamic>;
    payload['sync_version'] =
        int.tryParse(row['version']?.toString() ?? '') ??
        payload['sync_version'];
    final conflictText = row['conflict_payload']?.toString();
    return AppointmentModel.fromJson(
      payload,
      syncStatus: AppointmentSyncStatus.values.firstWhere(
        (status) => status.name == row['sync_status']?.toString(),
        orElse: () => AppointmentSyncStatus.synced,
      ),
      serverConflict: conflictText == null || conflictText.isEmpty
          ? null
          : jsonDecode(conflictText) as Map<String, dynamic>,
    );
  }

  List<AppointmentModel> _filter(
    List<AppointmentModel> appointments,
    AppointmentFilters filters, {
    required bool waitingList,
  }) {
    final rows = appointments.where((appointment) {
      final matchesWaiting = appointment.isWaitingList == waitingList;
      final matchesDoctor =
          filters.doctorId == null || appointment.doctorId == filters.doctorId;
      final matchesChair =
          filters.chairId == null || appointment.chairId == filters.chairId;
      final matchesBranch =
          filters.branchId == null || appointment.branchId == filters.branchId;
      final matchesPatient =
          filters.patientUuid == null ||
          appointment.patientUuid == filters.patientUuid;
      final matchesStatus =
          filters.status == null || appointment.status == filters.status;
      final matchesRange =
          !filters.includeDateRange ||
          (appointment.endAt.isAfter(filters.rangeStart) &&
              appointment.startAt.isBefore(filters.rangeEnd));

      return matchesRange &&
          matchesWaiting &&
          matchesDoctor &&
          matchesChair &&
          matchesBranch &&
          matchesPatient &&
          matchesStatus;
    }).toList();

    rows.sort((a, b) => a.startAt.compareTo(b.startAt));
    return rows;
  }
}

const _blockingStatuses = {
  'new',
  'confirmed',
  'arrived',
  'postponed',
  'in_treatment',
};
