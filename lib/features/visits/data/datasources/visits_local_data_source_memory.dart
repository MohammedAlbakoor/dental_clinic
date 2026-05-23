import '../models/visit_filters.dart';
import '../models/visit_model.dart';

class VisitsLocalDataSource {
  final Map<String, VisitModel> _visits = {};

  Future<List<VisitModel>> list(VisitFilters filters) async {
    return _filter(_visits.values.toList(), filters);
  }

  Future<VisitModel?> get(String uuid) async => _visits[uuid];

  Future<void> upsertVisits(List<VisitModel> visits) async {
    for (final visit in visits) {
      _visits[visit.uuid] = visit;
    }
  }

  Future<void> upsertVisit(VisitModel visit) async {
    _visits[visit.uuid] = visit;
  }

  Future<VisitModel> createPending(VisitModel visit) async {
    final local = visit.copyWith(
      syncStatus: VisitSyncStatus.pendingCreate,
      updatedAt: DateTime.now(),
    );
    _visits[local.uuid] = local;
    return local;
  }

  Future<VisitModel> updatePending(VisitModel visit) async {
    final local = visit.copyWith(
      syncStatus: VisitSyncStatus.pendingUpdate,
      updatedAt: DateTime.now(),
    );
    _visits[local.uuid] = local;
    return local;
  }

  Future<VisitModel> completePending(VisitModel visit) async {
    final local = visit.copyWith(
      status: 'completed',
      syncStatus: VisitSyncStatus.pendingUpdate,
      updatedAt: DateTime.now(),
    );
    _visits[local.uuid] = local;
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
    _visits[local.uuid] = local;
    return local;
  }

  Future<void> deletePending(VisitModel visit) async {
    _visits[visit.uuid] = visit.copyWith(
      syncStatus: VisitSyncStatus.pendingDelete,
      updatedAt: DateTime.now(),
    );
  }

  Future<void> delete(String uuid) async {
    _visits.remove(uuid);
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
