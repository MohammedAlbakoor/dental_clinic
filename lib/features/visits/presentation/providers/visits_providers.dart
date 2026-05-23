import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/network/connectivity_service.dart';
import '../../../../core/permissions/permission_keys.dart';
import '../../../appointments/presentation/providers/appointments_providers.dart'
    as appointments;
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../branches/presentation/providers/branch_context_provider.dart';
import '../../../dental_chart/presentation/providers/dental_chart_providers.dart'
    as dental_chart;
import '../../../inventory/presentation/providers/inventory_providers.dart'
    as inventory;
import '../../../patients/presentation/providers/patients_providers.dart'
    as patients;
import '../../data/datasources/visits_local_data_source.dart';
import '../../data/datasources/visits_remote_data_source.dart';
import '../../data/models/visit_filters.dart';
import '../../data/models/visit_model.dart';
import '../../data/models/visit_stock_usage_model.dart';
import '../../data/repositories/visits_repository.dart';

final visitsRemoteDataSourceProvider = Provider<VisitsRemoteDataSource>((ref) {
  return VisitsRemoteDataSource(ref.watch(apiClientProvider));
});

final visitsLocalDataSourceProvider = Provider<VisitsLocalDataSource>((ref) {
  return VisitsLocalDataSource();
});

final visitsRepositoryProvider = Provider<VisitsRepository>((ref) {
  return VisitsRepository(
    remote: ref.watch(visitsRemoteDataSourceProvider),
    local: ref.watch(visitsLocalDataSourceProvider),
    connectivity: ref.watch(connectivityServiceProvider),
  );
});

class VisitFiltersNotifier extends Notifier<VisitFilters> {
  @override
  VisitFilters build() => VisitFilters();

  void setFilters(VisitFilters filters) {
    state = filters;
  }
}

final visitFiltersProvider =
    NotifierProvider<VisitFiltersNotifier, VisitFilters>(
      VisitFiltersNotifier.new,
    );

final visitsListProvider = FutureProvider<List<VisitModel>>((ref) async {
  final auth = ref.watch(authControllerProvider);
  if (!auth.hasPermission(PermissionKeys.visitsView)) {
    return const [];
  }
  final branchId = await ref.watch(selectedBranchIdProvider.future);
  final filters = ref
      .watch(visitFiltersProvider)
      .copyWith(branchId: branchId, clearBranch: branchId == null);

  return ref.watch(visitsRepositoryProvider).list(filters);
});

final patientVisitsProvider = FutureProvider.family<List<VisitModel>, String>((
  ref,
  patientUuid,
) async {
  final auth = ref.watch(authControllerProvider);
  if (!auth.hasPermission(PermissionKeys.visitsView)) {
    return const [];
  }

  final branchId = await ref.watch(selectedBranchIdProvider.future);
  return ref
      .watch(visitsRepositoryProvider)
      .list(
        VisitFilters(
          patientUuid: patientUuid,
          branchId: branchId,
          from: DateTime(2000),
          to: DateTime(DateTime.now().year + 2),
        ),
      );
});

final visitDetailsProvider = FutureProvider.family<VisitModel?, String>((
  ref,
  uuid,
) async {
  final auth = ref.watch(authControllerProvider);
  if (!auth.hasPermission(PermissionKeys.visitsView)) {
    return null;
  }

  return ref.watch(visitsRepositoryProvider).get(uuid);
});

final visitStockUsagesProvider =
    FutureProvider.family<List<VisitStockUsageModel>, String>((ref, visitUuid) {
      final auth = ref.watch(authControllerProvider);
      if (!auth.hasPermission(PermissionKeys.visitsView) ||
          !auth.hasPermission(PermissionKeys.inventoryView)) {
        return Future.value(const []);
      }

      return ref.watch(visitsRepositoryProvider).stockUsages(visitUuid);
    });

class VisitFormState {
  const VisitFormState({this.isSaving = false, this.errorMessage});

  final bool isSaving;
  final String? errorMessage;

  VisitFormState copyWith({
    bool? isSaving,
    String? errorMessage,
    bool clearError = false,
  }) {
    return VisitFormState(
      isSaving: isSaving ?? this.isSaving,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }
}

class VisitFormController extends Notifier<VisitFormState> {
  @override
  VisitFormState build() => const VisitFormState();

  Future<VisitModel?> create(VisitModel visit) async {
    state = state.copyWith(isSaving: true, clearError: true);
    try {
      final saved = await ref.read(visitsRepositoryProvider).create(visit);
      _refresh(saved);
      state = const VisitFormState();
      return saved;
    } catch (error) {
      state = VisitFormState(errorMessage: error.toString());
      return null;
    }
  }

  Future<VisitModel?> update(VisitModel visit) async {
    state = state.copyWith(isSaving: true, clearError: true);
    try {
      final saved = await ref.read(visitsRepositoryProvider).update(visit);
      _refresh(saved);
      state = const VisitFormState();
      return saved;
    } catch (error) {
      state = VisitFormState(errorMessage: error.toString());
      return null;
    }
  }

  Future<bool> delete(VisitModel visit) async {
    state = state.copyWith(isSaving: true, clearError: true);
    try {
      await ref.read(visitsRepositoryProvider).delete(visit);
      _refresh(visit);
      state = const VisitFormState();
      return true;
    } catch (error) {
      state = VisitFormState(errorMessage: error.toString());
      return false;
    }
  }

  Future<VisitModel?> complete(VisitModel visit) async {
    state = state.copyWith(isSaving: true, clearError: true);
    try {
      final saved = await ref.read(visitsRepositoryProvider).complete(visit);
      _refresh(saved);
      state = const VisitFormState();
      return saved;
    } catch (error) {
      state = VisitFormState(errorMessage: error.toString());
      return null;
    }
  }

  void _refresh(VisitModel visit) {
    ref.invalidate(visitsListProvider);
    ref.invalidate(visitDetailsProvider(visit.uuid));
    ref.invalidate(patientVisitsProvider(visit.patientUuid));
    ref.invalidate(patients.patientDetailsProvider(visit.patientUuid));
    ref.invalidate(patients.patientTimelineProvider(visit.patientUuid));
    ref.invalidate(appointments.appointmentsCalendarProvider);
    if (visit.teeth.isNotEmpty) {
      ref.invalidate(dental_chart.dentalChartProvider(visit.patientUuid));
      for (final tooth in visit.teeth) {
        ref.invalidate(
          dental_chart.toothTimelineProvider(
            dental_chart.ToothTimelineArgs(
              patientUuid: visit.patientUuid,
              toothNumber: tooth.toothNumber,
            ),
          ),
        );
      }
    }
  }
}

final visitFormControllerProvider =
    NotifierProvider<VisitFormController, VisitFormState>(
      VisitFormController.new,
    );

class VisitStockUsageFormController extends Notifier<VisitFormState> {
  @override
  VisitFormState build() => const VisitFormState();

  Future<VisitStockUsageModel?> create(
    String visitUuid,
    VisitStockUsagePayload payload,
  ) async {
    state = state.copyWith(isSaving: true, clearError: true);
    try {
      final saved = await ref
          .read(visitsRepositoryProvider)
          .createStockUsage(visitUuid, payload);
      ref.invalidate(visitStockUsagesProvider(visitUuid));
      ref.invalidate(inventory.inventoryItemsProvider);
      ref.invalidate(inventory.inventoryDashboardProvider);
      if (saved.inventoryItemUuid.isNotEmpty) {
        ref.invalidate(
          inventory.inventoryItemDetailsProvider(saved.inventoryItemUuid),
        );
        ref.invalidate(
          inventory.inventoryMovementsProvider(saved.inventoryItemUuid),
        );
      }
      state = const VisitFormState();
      return saved;
    } catch (error) {
      state = VisitFormState(errorMessage: error.toString());
      return null;
    }
  }
}

final visitStockUsageFormControllerProvider =
    NotifierProvider<VisitStockUsageFormController, VisitFormState>(
      VisitStockUsageFormController.new,
    );
