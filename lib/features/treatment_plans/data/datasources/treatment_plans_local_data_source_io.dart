import 'dart:convert';

import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../../../core/database/database.dart';
import '../models/treatment_plan_filters.dart';
import '../models/treatment_plan_model.dart';

class TreatmentPlansLocalDataSource {
  TreatmentPlansLocalDataSource({AppDatabase? database, SyncOutboxDao? outbox})
    : _database = database ?? AppDatabase.instance,
      _outbox =
          outbox ?? SyncOutboxDao(database: database ?? AppDatabase.instance);

  final AppDatabase _database;
  final SyncOutboxDao _outbox;

  Future<List<TreatmentPlanModel>> list(TreatmentPlanFilters filters) async {
    final db = await _database.database;
    final rows = await db.query(
      DatabaseTables.treatmentPlans,
      where: 'deleted_at IS NULL',
      orderBy: 'updated_at DESC',
    );
    return _filter(rows.map(_planFromRow).toList(), filters);
  }

  Future<TreatmentPlanModel?> get(String uuid) async {
    final db = await _database.database;
    final rows = await db.query(
      DatabaseTables.treatmentPlans,
      where: 'uuid = ? AND deleted_at IS NULL',
      whereArgs: [uuid],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return _planFromRow(rows.first);
  }

  Future<void> upsertPlans(List<TreatmentPlanModel> plans) async {
    await _database.deviceId();
    await _database.transaction((txn) async {
      for (final plan in plans) {
        await _upsertPlan(txn, plan);
      }
    });
  }

  Future<void> upsertPlan(TreatmentPlanModel plan) async {
    await _database.deviceId();
    await _database.transaction((txn) => _upsertPlan(txn, plan));
  }

  Future<TreatmentPlanModel> createPending(TreatmentPlanModel plan) async {
    final local = plan.copyWith(
      syncStatus: TreatmentPlanSyncStatus.pendingCreate,
      updatedAt: DateTime.now(),
    );
    await _upsertQueued(local, 'create');
    return local;
  }

  Future<TreatmentPlanModel> updatePending(TreatmentPlanModel plan) async {
    final local = plan.copyWith(
      syncStatus: TreatmentPlanSyncStatus.pendingUpdate,
      updatedAt: DateTime.now(),
    );
    await _upsertQueued(local, 'update');
    return local;
  }

  Future<TreatmentPlanModel> workflowPending(
    TreatmentPlanModel plan,
    String status,
    String approvalStatus,
  ) async {
    final local = plan.copyWith(
      status: status,
      approvalStatus: approvalStatus,
      syncStatus: TreatmentPlanSyncStatus.pendingUpdate,
      updatedAt: DateTime.now(),
    );
    await _upsertQueued(local, 'update');
    return local;
  }

  Future<TreatmentPlanModel> markConflict(
    TreatmentPlanModel plan,
    Map<String, dynamic> serverItem,
  ) async {
    final local = plan.copyWith(
      syncStatus: TreatmentPlanSyncStatus.conflict,
      serverConflict: serverItem,
      updatedAt: DateTime.now(),
    );
    await upsertPlan(local);
    return local;
  }

  Future<void> deletePending(TreatmentPlanModel plan) async {
    final local = plan.copyWith(
      syncStatus: TreatmentPlanSyncStatus.pendingDelete,
      updatedAt: DateTime.now(),
    );
    await _upsertQueued(local, 'delete');
  }

  Future<void> delete(String uuid) async {
    final db = await _database.database;
    await db.delete(
      DatabaseTables.treatmentPlans,
      where: 'uuid = ?',
      whereArgs: [uuid],
    );
  }

  Future<void> _upsertQueued(TreatmentPlanModel plan, String operation) async {
    await _database.deviceId();
    await _database.transaction((txn) async {
      await _upsertPlan(txn, plan);
      await _outbox.enqueue(
        entityTable: DatabaseTables.treatmentPlans,
        entityUuid: plan.uuid,
        operation: operation,
        payload: plan.toJson(),
        executor: txn,
      );
    });
  }

  Future<void> _upsertPlan(DatabaseExecutor db, TreatmentPlanModel plan) async {
    await _ensureEntities(db, plan);
    final now = DateTime.now();
    final isSynced = plan.syncStatus == TreatmentPlanSyncStatus.synced;
    await db.insert(DatabaseTables.treatmentPlans, {
      'uuid': plan.uuid,
      'patient_uuid': plan.patientUuid,
      'doctor_id': plan.doctorId,
      'branch_id': plan.branchId,
      'plan_number': plan.planNumber,
      'title': plan.title,
      'status': plan.status,
      'approval_status': plan.approvalStatus,
      'estimated_total': plan.estimatedTotal,
      'progress_percent': plan.progressPercent,
      'payload': jsonEncode(plan.toJson()),
      'conflict_payload': plan.serverConflict == null
          ? null
          : jsonEncode(plan.serverConflict),
      ...await _database.syncMetadata(
        syncStatus: plan.syncStatus.name,
        version: plan.syncVersion,
        lastSyncedAt: isSynced ? now : null,
        deletedAt: plan.syncStatus == TreatmentPlanSyncStatus.pendingDelete
            ? now
            : null,
      ),
      'created_at': plan.createdAt?.toIso8601String(),
      'updated_at': (plan.updatedAt ?? now).toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);

    for (final stage in plan.stages) {
      await EntityRegistryDao.ensure(
        db,
        uuid: stage.uuid,
        entityTable: DatabaseTables.treatmentPlanStages,
      );
      await db.insert(
        DatabaseTables.treatmentPlanStages,
        {
          'uuid': stage.uuid,
          'treatment_plan_uuid': plan.uuid,
          'name': stage.name,
          'sequence': stage.sequence,
          'status': stage.status,
          'payload': jsonEncode(stage.toJson()),
          ...await _database.syncMetadata(
            syncStatus: plan.syncStatus.name,
            version: stage.syncVersion,
            lastSyncedAt: isSynced ? now : null,
          ),
          'created_at': plan.createdAt?.toIso8601String(),
          'updated_at': (plan.updatedAt ?? now).toIso8601String(),
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }

    for (final item in plan.items) {
      await EntityRegistryDao.ensure(
        db,
        uuid: item.uuid,
        entityTable: DatabaseTables.treatmentPlanItems,
      );
      if (item.visitUuid != null && item.visitUuid!.isNotEmpty) {
        await EntityRegistryDao.ensure(
          db,
          uuid: item.visitUuid!,
          entityTable: DatabaseTables.visits,
        );
      }
      await db.insert(
        DatabaseTables.treatmentPlanItems,
        {
          'uuid': item.uuid,
          'treatment_plan_uuid': plan.uuid,
          'stage_uuid': item.stageUuid,
          'patient_uuid': plan.patientUuid,
          'tooth_number': item.toothNumber,
          'visit_uuid': item.visitUuid,
          'status': item.status,
          'estimated_total': item.estimatedTotal,
          'payload': jsonEncode(item.toJson()),
          ...await _database.syncMetadata(
            syncStatus: plan.syncStatus.name,
            version: item.syncVersion,
            lastSyncedAt: isSynced ? now : null,
          ),
          'created_at': plan.createdAt?.toIso8601String(),
          'updated_at': (plan.updatedAt ?? now).toIso8601String(),
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
  }

  Future<void> _ensureEntities(
    DatabaseExecutor db,
    TreatmentPlanModel plan,
  ) async {
    await EntityRegistryDao.ensure(
      db,
      uuid: plan.uuid,
      entityTable: DatabaseTables.treatmentPlans,
    );
    await EntityRegistryDao.ensure(
      db,
      uuid: plan.patientUuid,
      entityTable: DatabaseTables.patients,
    );
  }

  TreatmentPlanModel _planFromRow(Map<String, Object?> row) {
    final payload =
        jsonDecode(row['payload']?.toString() ?? '{}') as Map<String, dynamic>;
    payload['sync_version'] =
        int.tryParse(row['version']?.toString() ?? '') ??
        payload['sync_version'];
    final conflictText = row['conflict_payload']?.toString();
    return TreatmentPlanModel.fromJson(
      payload,
      syncStatus: TreatmentPlanSyncStatus.values.firstWhere(
        (status) => status.name == row['sync_status']?.toString(),
        orElse: () => TreatmentPlanSyncStatus.synced,
      ),
      serverConflict: conflictText == null || conflictText.isEmpty
          ? null
          : jsonDecode(conflictText) as Map<String, dynamic>,
    );
  }

  List<TreatmentPlanModel> _filter(
    List<TreatmentPlanModel> plans,
    TreatmentPlanFilters filters,
  ) {
    final rows = plans.where((plan) {
      return (filters.patientUuid == null ||
              plan.patientUuid == filters.patientUuid) &&
          (filters.doctorId == null || plan.doctorId == filters.doctorId) &&
          (filters.status == null || plan.status == filters.status) &&
          (filters.approvalStatus == null ||
              plan.approvalStatus == filters.approvalStatus);
    }).toList();
    rows.sort(
      (a, b) =>
          (b.updatedAt ?? DateTime(0)).compareTo(a.updatedAt ?? DateTime(0)),
    );
    return rows;
  }
}
