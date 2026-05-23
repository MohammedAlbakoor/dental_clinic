import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../core/database/database.dart';
import '../../../../core/network/connectivity_service.dart';
import '../../../../core/sync/sync_conflict_store.dart';
import '../datasources/visits_local_data_source.dart';
import '../datasources/visits_remote_data_source.dart';
import '../models/visit_filters.dart';
import '../models/visit_model.dart';
import '../models/visit_stock_usage_model.dart';

class VisitsRepository {
  VisitsRepository({
    required VisitsRemoteDataSource remote,
    required VisitsLocalDataSource local,
    required ConnectivityService connectivity,
    SyncConflictStore? conflictStore,
  }) : _remote = remote,
       _local = local,
       _connectivity = connectivity,
       _conflictStore = conflictStore ?? SyncConflictStore();

  final VisitsRemoteDataSource _remote;
  final VisitsLocalDataSource _local;
  final ConnectivityService _connectivity;
  final SyncConflictStore _conflictStore;
  static const _uuid = Uuid();

  Future<List<VisitModel>> list(VisitFilters filters) async {
    if (await _isOnline()) {
      final visits = await _remote.list(filters);
      await _local.upsertVisits(visits);
      return visits;
    }

    return _local.list(filters);
  }

  Future<VisitModel?> get(String uuid) async {
    if (await _isOnline()) {
      final visit = await _remote.get(uuid);
      await _local.upsertVisit(visit);
      return visit;
    }

    return _local.get(uuid);
  }

  Future<List<VisitStockUsageModel>> stockUsages(String visitUuid) async {
    if (await _isOnline()) {
      return _remote.stockUsages(visitUuid);
    }

    return const [];
  }

  Future<VisitStockUsageModel> createStockUsage(
    String visitUuid,
    VisitStockUsagePayload payload,
  ) async {
    if (await _isOnline()) {
      return _remote.createStockUsage(visitUuid, payload);
    }

    throw StateError('Stock usage requires an online connection.');
  }

  Future<VisitModel> create(VisitModel visit) async {
    final normalized = visit.copyWith(
      uuid: visit.uuid.isEmpty ? _uuid.v4() : visit.uuid,
      updatedAt: DateTime.now(),
    );

    if (await _isOnline()) {
      final saved = await _remote.create(normalized);
      await _local.upsertVisit(saved);
      return saved;
    }

    return _local.createPending(normalized);
  }

  Future<VisitModel> update(VisitModel visit) async {
    final normalized = visit.copyWith(updatedAt: DateTime.now());

    if (await _isOnline()) {
      try {
        final saved = await _remote.update(normalized);
        await _local.upsertVisit(saved);
        return saved;
      } on ApiException catch (error) {
        final conflict = _serverConflict(error);
        if (error.statusCode == 409 && conflict != null) {
          final local = await _local.markConflict(normalized, conflict);
          await _recordConflict(local, conflict, operation: 'update');
          return local;
        }
        rethrow;
      }
    }

    return _local.updatePending(normalized);
  }

  Future<void> delete(VisitModel visit) async {
    if (await _isOnline()) {
      await _remote.delete(visit);
      await _local.delete(visit.uuid);
      return;
    }

    await _local.deletePending(visit);
  }

  Future<VisitModel> complete(VisitModel visit) async {
    if (await _isOnline()) {
      try {
        final saved = await _remote.complete(visit);
        await _local.upsertVisit(saved);
        return saved;
      } on ApiException catch (error) {
        final conflict = _serverConflict(error);
        if (error.statusCode == 409 && conflict != null) {
          final local = await _local.markConflict(visit, conflict);
          await _recordConflict(local, conflict, operation: 'complete');
          return local;
        }
        rethrow;
      }
    }

    return _local.completePending(visit);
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

  Future<void> _recordConflict(
    VisitModel local,
    Map<String, dynamic> server, {
    required String operation,
  }) {
    return _conflictStore.recordRepositoryConflict(
      entityTable: DatabaseTables.visits,
      entityUuid: local.uuid,
      operation: operation,
      localPayload: local.toJson(),
      serverPayload: server,
      localVersion: local.syncVersion,
      note: 'Visit update received a server sync conflict.',
    );
  }
}
