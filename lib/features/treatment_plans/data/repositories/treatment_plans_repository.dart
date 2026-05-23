import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../core/database/database.dart';
import '../../../../core/network/connectivity_service.dart';
import '../../../../core/sync/sync_conflict_store.dart';
import '../../../accounting/data/models/invoice_model.dart';
import '../datasources/treatment_plans_local_data_source.dart';
import '../datasources/treatment_plans_remote_data_source.dart';
import '../models/treatment_plan_filters.dart';
import '../models/treatment_plan_model.dart';

class TreatmentPlansRepository {
  TreatmentPlansRepository({
    required TreatmentPlansRemoteDataSource remote,
    required TreatmentPlansLocalDataSource local,
    required ConnectivityService connectivity,
    SyncConflictStore? conflictStore,
  }) : _remote = remote,
       _local = local,
       _connectivity = connectivity,
       _conflictStore = conflictStore ?? SyncConflictStore();

  final TreatmentPlansRemoteDataSource _remote;
  final TreatmentPlansLocalDataSource _local;
  final ConnectivityService _connectivity;
  final SyncConflictStore _conflictStore;
  static const _uuid = Uuid();

  Future<List<TreatmentPlanModel>> list(TreatmentPlanFilters filters) async {
    if (await _isOnline()) {
      final plans = await _remote.list(filters);
      await _local.upsertPlans(plans);
      return plans;
    }
    return _local.list(filters);
  }

  Future<TreatmentPlanModel?> get(String uuid) async {
    if (await _isOnline()) {
      final plan = await _remote.get(uuid);
      await _local.upsertPlan(plan);
      return plan;
    }
    return _local.get(uuid);
  }

  Future<TreatmentPlanModel> create(TreatmentPlanModel plan) async {
    final normalized = _withLocalUuids(plan);
    if (await _isOnline()) {
      final saved = await _remote.create(normalized);
      await _local.upsertPlan(saved);
      return saved;
    }
    return _local.createPending(normalized);
  }

  Future<TreatmentPlanModel> update(TreatmentPlanModel plan) async {
    final normalized = plan.copyWith(updatedAt: DateTime.now());
    if (await _isOnline()) {
      try {
        final saved = await _remote.update(normalized);
        await _local.upsertPlan(saved);
        return saved;
      } on ApiException catch (error) {
        final conflict = _serverConflict(error);
        if (error.statusCode == 409 && conflict != null) {
          final local = await _local.markConflict(normalized, conflict);
          await _conflictStore.recordRepositoryConflict(
            entityTable: DatabaseTables.treatmentPlans,
            entityUuid: local.uuid,
            operation: 'update',
            localPayload: local.toJson(),
            serverPayload: conflict,
            localVersion: local.syncVersion,
            note: 'Treatment plan update received a server sync conflict.',
          );
          return local;
        }
        rethrow;
      }
    }
    return _local.updatePending(normalized);
  }

  Future<void> delete(TreatmentPlanModel plan) async {
    if (await _isOnline()) {
      await _remote.delete(plan);
      await _local.delete(plan.uuid);
      return;
    }
    await _local.deletePending(plan);
  }

  Future<TreatmentPlanModel> submit(TreatmentPlanModel plan) {
    return _workflow(
      plan,
      online: () => _remote.submit(plan),
      offlineStatus: 'proposed',
      offlineApproval: 'pending',
    );
  }

  Future<TreatmentPlanModel> approve(TreatmentPlanModel plan, {String? note}) {
    return _workflow(
      plan,
      online: () => _remote.approve(plan, note: note),
      offlineStatus: 'approved',
      offlineApproval: 'approved',
    );
  }

  Future<TreatmentPlanModel> reject(TreatmentPlanModel plan, {String? note}) {
    return _workflow(
      plan,
      online: () => _remote.reject(plan, note: note),
      offlineStatus: 'draft',
      offlineApproval: 'rejected',
    );
  }

  Future<TreatmentPlanModel> patientAccept(TreatmentPlanModel plan) {
    return _workflow(
      plan,
      online: () => _remote.patientAccept(plan),
      offlineStatus: 'in_progress',
      offlineApproval: 'patient_approved',
    );
  }

  Future<TreatmentPlanModel> completeItem({
    required TreatmentPlanModel plan,
    required TreatmentPlanItemModel item,
    String? visitUuid,
  }) async {
    if (await _isOnline()) {
      final saved = await _remote.completeItem(
        plan: plan,
        item: item,
        visitUuid: visitUuid,
      );
      await _local.upsertPlan(saved);
      return saved;
    }

    final updatedItems = [
      for (final candidate in plan.items)
        if (candidate.uuid == item.uuid)
          candidate.copyWith(
            status: 'completed',
            visitUuid: visitUuid,
            completedAt: DateTime.now(),
          )
        else
          candidate,
    ];
    final completed = updatedItems
        .where((item) => item.status == 'completed')
        .length;
    final progress = updatedItems.isEmpty
        ? 0
        : ((completed / updatedItems.length) * 100).round();
    return _local.updatePending(
      plan.copyWith(
        items: updatedItems,
        progressPercent: progress,
        status: progress == 100 ? 'completed' : 'in_progress',
      ),
    );
  }

  Future<InvoiceModel> createInvoice(TreatmentPlanModel plan) {
    return _remote.createInvoice(plan);
  }

  Future<TreatmentPlanPdfModel> pdf(TreatmentPlanModel plan) {
    return _remote.pdf(plan);
  }

  Future<TreatmentPlanModel> _workflow(
    TreatmentPlanModel plan, {
    required Future<TreatmentPlanModel> Function() online,
    required String offlineStatus,
    required String offlineApproval,
  }) async {
    if (await _isOnline()) {
      final saved = await online();
      await _local.upsertPlan(saved);
      return saved;
    }
    return _local.workflowPending(plan, offlineStatus, offlineApproval);
  }

  TreatmentPlanModel _withLocalUuids(TreatmentPlanModel plan) {
    final planUuid = plan.uuid.isEmpty ? _uuid.v4() : plan.uuid;
    final stages = plan.stages.isEmpty
        ? [
            TreatmentPlanStageModel(
              uuid: _uuid.v4(),
              treatmentPlanUuid: planUuid,
              name: 'Treatment',
              sequence: 1,
              status: 'planned',
            ),
          ]
        : [
            for (final stage in plan.stages)
              stage.copyWith(
                uuid: stage.uuid.isEmpty ? _uuid.v4() : stage.uuid,
                treatmentPlanUuid: planUuid,
              ),
          ];

    final firstStageUuid = stages.first.uuid;
    final items = [
      for (final item in plan.items)
        item.copyWith(
          uuid: item.uuid.isEmpty ? _uuid.v4() : item.uuid,
          treatmentPlanUuid: planUuid,
          patientUuid: plan.patientUuid,
          stageUuid: item.stageUuid?.isNotEmpty == true
              ? item.stageUuid
              : firstStageUuid,
          estimatedTotal:
              (item.quantity * item.unitPrice) -
              item.discountValue +
              item.taxValue,
        ),
    ];
    final completed = items.where((item) => item.status == 'completed').length;
    final progress = items.isEmpty
        ? 0
        : ((completed / items.length) * 100).round();

    return plan.copyWith(
      uuid: planUuid,
      stages: stages,
      items: items,
      estimatedTotal: items.fold<double>(
        0,
        (sum, item) => sum + item.estimatedTotal,
      ),
      progressPercent: progress,
      updatedAt: DateTime.now(),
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

  Map<String, dynamic>? _serverConflict(ApiException error) {
    final errors = error.errors;
    if (errors is Map<String, dynamic>) {
      final item = errors['server_item'];
      if (item is Map<String, dynamic>) {
        return item;
      }
    }
    return null;
  }
}
