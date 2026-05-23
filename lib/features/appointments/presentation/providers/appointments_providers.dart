import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/network/connectivity_service.dart';
import '../../../../core/permissions/permission_keys.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../branches/presentation/providers/branch_context_provider.dart';
import '../../data/datasources/appointments_local_data_source.dart';
import '../../data/datasources/appointments_remote_data_source.dart';
import '../../data/models/appointment_financial_summary_model.dart';
import '../../data/models/appointment_filters.dart';
import '../../data/models/appointment_model.dart';
import '../../data/models/calendar_availability_model.dart';
import '../../data/repositories/appointments_repository.dart';

final appointmentsRemoteDataSourceProvider =
    Provider<AppointmentsRemoteDataSource>((ref) {
      return AppointmentsRemoteDataSource(ref.watch(apiClientProvider));
    });

final appointmentsLocalDataSourceProvider =
    Provider<AppointmentsLocalDataSource>((ref) {
      return AppointmentsLocalDataSource();
    });

final appointmentsRepositoryProvider = Provider<AppointmentsRepository>((ref) {
  return AppointmentsRepository(
    remote: ref.watch(appointmentsRemoteDataSourceProvider),
    local: ref.watch(appointmentsLocalDataSourceProvider),
    connectivity: ref.watch(connectivityServiceProvider),
  );
});

class CalendarFiltersNotifier extends Notifier<AppointmentFilters> {
  @override
  AppointmentFilters build() => AppointmentFilters(
    anchorDate: DateTime(
      DateTime.now().year,
      DateTime.now().month,
      DateTime.now().day,
    ),
  );

  void setFilters(AppointmentFilters filters) {
    state = filters;
  }

  void goToday() {
    final now = DateTime.now();
    state = state.copyWith(anchorDate: DateTime(now.year, now.month, now.day));
  }

  void move(int amount) {
    final delta = switch (state.viewMode) {
      CalendarViewMode.day => Duration(days: amount),
      CalendarViewMode.week => Duration(days: amount * 7),
      CalendarViewMode.month => Duration.zero,
    };
    state = state.copyWith(
      anchorDate: state.viewMode == CalendarViewMode.month
          ? DateTime(state.anchorDate.year, state.anchorDate.month + amount)
          : state.anchorDate.add(delta),
    );
  }
}

final calendarFiltersProvider =
    NotifierProvider<CalendarFiltersNotifier, AppointmentFilters>(
      CalendarFiltersNotifier.new,
    );

class SelectedAppointmentUuidNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String? uuid) {
    state = uuid;
  }
}

final selectedAppointmentUuidProvider =
    NotifierProvider<SelectedAppointmentUuidNotifier, String?>(
      SelectedAppointmentUuidNotifier.new,
    );

final appointmentsCalendarProvider = FutureProvider<List<AppointmentModel>>((
  ref,
) async {
  final auth = ref.watch(authControllerProvider);
  if (!auth.hasPermission(PermissionKeys.appointmentsView)) {
    return const [];
  }
  final branchId = await ref.watch(selectedBranchIdProvider.future);
  final filters = ref
      .watch(calendarFiltersProvider)
      .copyWith(branchId: branchId, clearBranch: branchId == null);

  return ref.watch(appointmentsRepositoryProvider).list(filters);
});

final patientAppointmentsProvider =
    FutureProvider.family<List<AppointmentModel>, String>((
      ref,
      patientUuid,
    ) async {
      final auth = ref.watch(authControllerProvider);
      if (!auth.hasPermission(PermissionKeys.appointmentsView)) {
        return Future.value(const []);
      }

      final branchId = await ref.watch(selectedBranchIdProvider.future);
      return ref
          .watch(appointmentsRepositoryProvider)
          .list(
            AppointmentFilters(
              patientUuid: patientUuid,
              branchId: branchId,
              includeDateRange: false,
              showWaitingList: false,
            ),
          );
    });

final waitingListProvider = FutureProvider<List<AppointmentModel>>((ref) async {
  final auth = ref.watch(authControllerProvider);
  final branchId = await ref.watch(selectedBranchIdProvider.future);
  final filters = ref
      .watch(calendarFiltersProvider)
      .copyWith(branchId: branchId, clearBranch: branchId == null);
  if (!auth.hasPermission(PermissionKeys.appointmentsView) ||
      !filters.showWaitingList) {
    return const [];
  }

  return ref.watch(appointmentsRepositoryProvider).waitingList(filters);
});

final appointmentDetailsProvider =
    FutureProvider.family<AppointmentModel?, String>((ref, uuid) async {
      final auth = ref.watch(authControllerProvider);
      if (!auth.hasPermission(PermissionKeys.appointmentsView)) {
        return null;
      }

      return ref.watch(appointmentsRepositoryProvider).get(uuid);
    });

final appointmentFinancialSummaryProvider =
    FutureProvider.family<AppointmentFinancialSummaryModel?, String>((
      ref,
      uuid,
    ) async {
      final auth = ref.watch(authControllerProvider);
      if (!auth.hasPermission(PermissionKeys.appointmentsView) ||
          !auth.hasPermission(PermissionKeys.financeView)) {
        return null;
      }

      return ref.watch(appointmentsRepositoryProvider).financialSummary(uuid);
    });

final availabilityProvider = FutureProvider<CalendarAvailabilityModel>((
  ref,
) async {
  final auth = ref.watch(authControllerProvider);
  if (!auth.hasPermission(PermissionKeys.appointmentsView)) {
    return Future.value(CalendarAvailabilityModel.empty());
  }

  final branchId = await ref.watch(selectedBranchIdProvider.future);
  final filters = ref
      .watch(calendarFiltersProvider)
      .copyWith(branchId: branchId, clearBranch: branchId == null);
  return ref.watch(appointmentsRepositoryProvider).availability(filters);
});

class AppointmentFormState {
  const AppointmentFormState({this.isSaving = false, this.errorMessage});

  final bool isSaving;
  final String? errorMessage;

  AppointmentFormState copyWith({
    bool? isSaving,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AppointmentFormState(
      isSaving: isSaving ?? this.isSaving,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }
}

class AppointmentFormController extends Notifier<AppointmentFormState> {
  @override
  AppointmentFormState build() => const AppointmentFormState();

  Future<AppointmentModel?> create(AppointmentModel appointment) async {
    state = state.copyWith(isSaving: true, clearError: true);
    try {
      final saved = await ref
          .read(appointmentsRepositoryProvider)
          .create(appointment);
      _refresh(saved.uuid);
      state = const AppointmentFormState();
      return saved;
    } catch (error) {
      state = AppointmentFormState(errorMessage: error.toString());
      return null;
    }
  }

  Future<AppointmentModel?> update(AppointmentModel appointment) async {
    state = state.copyWith(isSaving: true, clearError: true);
    try {
      final saved = await ref
          .read(appointmentsRepositoryProvider)
          .update(appointment);
      _refresh(saved.uuid);
      state = const AppointmentFormState();
      return saved;
    } catch (error) {
      state = AppointmentFormState(errorMessage: error.toString());
      return null;
    }
  }

  Future<bool> delete(AppointmentModel appointment) async {
    state = state.copyWith(isSaving: true, clearError: true);
    try {
      await ref.read(appointmentsRepositoryProvider).delete(appointment);
      _refresh(appointment.uuid);
      state = const AppointmentFormState();
      return true;
    } catch (error) {
      state = AppointmentFormState(errorMessage: error.toString());
      return false;
    }
  }

  Future<AppointmentModel?> confirm(AppointmentModel appointment) async {
    state = state.copyWith(isSaving: true, clearError: true);
    try {
      final saved = await ref
          .read(appointmentsRepositoryProvider)
          .confirm(appointment);
      _refresh(saved.uuid);
      state = const AppointmentFormState();
      return saved;
    } catch (error) {
      state = AppointmentFormState(errorMessage: error.toString());
      return null;
    }
  }

  Future<AppointmentModel?> cancel(
    AppointmentModel appointment, {
    String? notes,
  }) async {
    state = state.copyWith(isSaving: true, clearError: true);
    try {
      final saved = await ref
          .read(appointmentsRepositoryProvider)
          .cancel(appointment, notes: notes);
      _refresh(saved.uuid);
      state = const AppointmentFormState();
      return saved;
    } catch (error) {
      state = AppointmentFormState(errorMessage: error.toString());
      return null;
    }
  }

  Future<AppointmentModel?> reschedule(
    AppointmentModel appointment, {
    required DateTime startAt,
    required DateTime endAt,
    int? doctorId,
    String? doctorUuid,
    int? chairId,
    int? branchId,
    String? notes,
  }) async {
    state = state.copyWith(isSaving: true, clearError: true);
    try {
      final saved = await ref
          .read(appointmentsRepositoryProvider)
          .reschedule(
            appointment,
            startAt: startAt,
            endAt: endAt,
            doctorId: doctorId,
            doctorUuid: doctorUuid,
            chairId: chairId,
            branchId: branchId,
            notes: notes,
          );
      _refresh(saved.uuid);
      state = const AppointmentFormState();
      return saved;
    } catch (error) {
      state = AppointmentFormState(errorMessage: error.toString());
      return null;
    }
  }

  Future<bool> hasLocalConflict(
    AppointmentModel appointment, {
    String? exceptUuid,
  }) {
    return ref
        .read(appointmentsRepositoryProvider)
        .hasLocalConflict(appointment, exceptUuid: exceptUuid);
  }

  void _refresh(String uuid) {
    ref.invalidate(appointmentsCalendarProvider);
    ref.invalidate(waitingListProvider);
    ref.invalidate(availabilityProvider);
    ref.invalidate(appointmentDetailsProvider(uuid));
    ref.invalidate(appointmentFinancialSummaryProvider(uuid));
  }
}

final appointmentFormControllerProvider =
    NotifierProvider<AppointmentFormController, AppointmentFormState>(
      AppointmentFormController.new,
    );
