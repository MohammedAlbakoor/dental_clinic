import '../models/treatment_plan_filters.dart';
import '../models/treatment_plan_model.dart';

class TreatmentPlansLocalDataSource {
  final Map<String, TreatmentPlanModel> _plans = {};

  Future<List<TreatmentPlanModel>> list(TreatmentPlanFilters filters) async {
    return _filter(_plans.values.toList(), filters);
  }

  Future<TreatmentPlanModel?> get(String uuid) async => _plans[uuid];

  Future<void> upsertPlans(List<TreatmentPlanModel> plans) async {
    for (final plan in plans) {
      _plans[plan.uuid] = plan;
    }
  }

  Future<void> upsertPlan(TreatmentPlanModel plan) async {
    _plans[plan.uuid] = plan;
  }

  Future<TreatmentPlanModel> createPending(TreatmentPlanModel plan) async {
    final local = plan.copyWith(
      syncStatus: TreatmentPlanSyncStatus.pendingCreate,
      updatedAt: DateTime.now(),
    );
    _plans[local.uuid] = local;
    return local;
  }

  Future<TreatmentPlanModel> updatePending(TreatmentPlanModel plan) async {
    final local = plan.copyWith(
      syncStatus: TreatmentPlanSyncStatus.pendingUpdate,
      updatedAt: DateTime.now(),
    );
    _plans[local.uuid] = local;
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
    _plans[local.uuid] = local;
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
    _plans[local.uuid] = local;
    return local;
  }

  Future<void> deletePending(TreatmentPlanModel plan) async {
    _plans[plan.uuid] = plan.copyWith(
      syncStatus: TreatmentPlanSyncStatus.pendingDelete,
      updatedAt: DateTime.now(),
    );
  }

  Future<void> delete(String uuid) async {
    _plans.remove(uuid);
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
