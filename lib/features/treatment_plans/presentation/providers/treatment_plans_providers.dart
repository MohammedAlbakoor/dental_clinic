import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/network/connectivity_service.dart';
import '../../../../core/permissions/permission_keys.dart';
import '../../../accounting/presentation/providers/accounting_providers.dart'
    as accounting;
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../branches/presentation/providers/branch_context_provider.dart';
import '../../../patients/presentation/providers/patients_providers.dart'
    as patients;
import '../../data/datasources/treatment_plans_local_data_source.dart';
import '../../data/datasources/treatment_plans_remote_data_source.dart';
import '../../data/models/treatment_plan_filters.dart';
import '../../data/models/treatment_plan_model.dart';
import '../../data/repositories/treatment_plans_repository.dart';

final treatmentPlansRemoteDataSourceProvider =
    Provider<TreatmentPlansRemoteDataSource>((ref) {
      return TreatmentPlansRemoteDataSource(ref.watch(apiClientProvider));
    });

final treatmentPlansLocalDataSourceProvider =
    Provider<TreatmentPlansLocalDataSource>((ref) {
      return TreatmentPlansLocalDataSource();
    });

final treatmentPlansRepositoryProvider = Provider<TreatmentPlansRepository>((
  ref,
) {
  return TreatmentPlansRepository(
    remote: ref.watch(treatmentPlansRemoteDataSourceProvider),
    local: ref.watch(treatmentPlansLocalDataSourceProvider),
    connectivity: ref.watch(connectivityServiceProvider),
  );
});

class TreatmentPlanFiltersNotifier extends Notifier<TreatmentPlanFilters> {
  @override
  TreatmentPlanFilters build() => const TreatmentPlanFilters();

  void setFilters(TreatmentPlanFilters filters) {
    state = filters;
  }
}

final treatmentPlanFiltersProvider =
    NotifierProvider<TreatmentPlanFiltersNotifier, TreatmentPlanFilters>(
      TreatmentPlanFiltersNotifier.new,
    );

final treatmentPlansProvider = FutureProvider<List<TreatmentPlanModel>>((
  ref,
) async {
  final auth = ref.watch(authControllerProvider);
  if (!auth.hasPermission(PermissionKeys.treatmentPlansView)) {
    return const [];
  }
  final branchId = await ref.watch(selectedBranchIdProvider.future);
  final filters = ref
      .watch(treatmentPlanFiltersProvider)
      .copyWith(branchId: branchId);

  return ref.watch(treatmentPlansRepositoryProvider).list(filters);
});

final patientTreatmentPlansProvider =
    FutureProvider.family<List<TreatmentPlanModel>, String>((
      ref,
      patientUuid,
    ) async {
      final auth = ref.watch(authControllerProvider);
      if (!auth.hasPermission(PermissionKeys.treatmentPlansView)) {
        return const [];
      }

      final branchId = await ref.watch(selectedBranchIdProvider.future);
      return ref
          .watch(treatmentPlansRepositoryProvider)
          .list(
            TreatmentPlanFilters(patientUuid: patientUuid, branchId: branchId),
          );
    });

final treatmentPlanDetailsProvider =
    FutureProvider.family<TreatmentPlanModel?, String>((ref, uuid) {
      final auth = ref.watch(authControllerProvider);
      if (!auth.hasPermission(PermissionKeys.treatmentPlansView)) {
        return null;
      }

      return ref.watch(treatmentPlansRepositoryProvider).get(uuid);
    });

class TreatmentPlanFormState {
  const TreatmentPlanFormState({this.isSaving = false, this.errorMessage});

  final bool isSaving;
  final String? errorMessage;

  TreatmentPlanFormState copyWith({
    bool? isSaving,
    String? errorMessage,
    bool clearError = false,
  }) {
    return TreatmentPlanFormState(
      isSaving: isSaving ?? this.isSaving,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }
}

class TreatmentPlanController extends Notifier<TreatmentPlanFormState> {
  @override
  TreatmentPlanFormState build() => const TreatmentPlanFormState();

  Future<TreatmentPlanModel?> create(TreatmentPlanModel plan) async {
    return _save(() => ref.read(treatmentPlansRepositoryProvider).create(plan));
  }

  Future<TreatmentPlanModel?> update(TreatmentPlanModel plan) async {
    return _save(() => ref.read(treatmentPlansRepositoryProvider).update(plan));
  }

  Future<bool> delete(TreatmentPlanModel plan) async {
    state = state.copyWith(isSaving: true, clearError: true);
    try {
      await ref.read(treatmentPlansRepositoryProvider).delete(plan);
      _refresh(plan);
      state = const TreatmentPlanFormState();
      return true;
    } catch (error) {
      state = TreatmentPlanFormState(errorMessage: error.toString());
      return false;
    }
  }

  Future<TreatmentPlanModel?> submit(TreatmentPlanModel plan) {
    return _save(() => ref.read(treatmentPlansRepositoryProvider).submit(plan));
  }

  Future<TreatmentPlanModel?> approve(TreatmentPlanModel plan, {String? note}) {
    return _save(
      () =>
          ref.read(treatmentPlansRepositoryProvider).approve(plan, note: note),
    );
  }

  Future<TreatmentPlanModel?> reject(TreatmentPlanModel plan, {String? note}) {
    return _save(
      () => ref.read(treatmentPlansRepositoryProvider).reject(plan, note: note),
    );
  }

  Future<TreatmentPlanModel?> patientAccept(TreatmentPlanModel plan) {
    return _save(
      () => ref.read(treatmentPlansRepositoryProvider).patientAccept(plan),
    );
  }

  Future<TreatmentPlanModel?> completeItem({
    required TreatmentPlanModel plan,
    required TreatmentPlanItemModel item,
    String? visitUuid,
  }) {
    return _save(
      () => ref
          .read(treatmentPlansRepositoryProvider)
          .completeItem(plan: plan, item: item, visitUuid: visitUuid),
    );
  }

  Future<TreatmentPlanPdfModel?> pdf(TreatmentPlanModel plan) async {
    state = state.copyWith(isSaving: true, clearError: true);
    try {
      final pdf = await ref.read(treatmentPlansRepositoryProvider).pdf(plan);
      state = const TreatmentPlanFormState();
      return pdf;
    } catch (error) {
      state = TreatmentPlanFormState(errorMessage: error.toString());
      return null;
    }
  }

  Future<TreatmentPlanModel?> createInvoice(TreatmentPlanModel plan) async {
    state = state.copyWith(isSaving: true, clearError: true);
    try {
      await ref.read(treatmentPlansRepositoryProvider).createInvoice(plan);
      ref.invalidate(accounting.invoicesProvider);
      ref.invalidate(accounting.patientInvoicesProvider(plan.patientUuid));
      final fresh = await ref
          .read(treatmentPlansRepositoryProvider)
          .get(plan.uuid);
      if (fresh != null) {
        await _refresh(fresh);
      }
      state = const TreatmentPlanFormState();
      return fresh;
    } catch (error) {
      state = TreatmentPlanFormState(errorMessage: error.toString());
      return null;
    }
  }

  Future<TreatmentPlanModel?> _save(
    Future<TreatmentPlanModel> Function() operation,
  ) async {
    state = state.copyWith(isSaving: true, clearError: true);
    try {
      final saved = await operation();
      await _refresh(saved);
      state = const TreatmentPlanFormState();
      return saved;
    } catch (error) {
      state = TreatmentPlanFormState(errorMessage: error.toString());
      return null;
    }
  }

  Future<void> _refresh(TreatmentPlanModel plan) async {
    ref.invalidate(treatmentPlansProvider);
    ref.invalidate(treatmentPlanDetailsProvider(plan.uuid));
    ref.invalidate(patientTreatmentPlansProvider(plan.patientUuid));
    ref.invalidate(patients.patientDetailsProvider(plan.patientUuid));
    ref.invalidate(patients.patientTimelineProvider(plan.patientUuid));
  }
}

final treatmentPlanControllerProvider =
    NotifierProvider<TreatmentPlanController, TreatmentPlanFormState>(
      TreatmentPlanController.new,
    );
