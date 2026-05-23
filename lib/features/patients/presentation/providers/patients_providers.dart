import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/api/api_exception.dart';
import '../../../../core/network/connectivity_service.dart';
import '../../../../core/permissions/permission_keys.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../branches/presentation/providers/branch_context_provider.dart';
import '../../data/datasources/patients_local_data_source.dart';
import '../../data/datasources/patients_remote_data_source.dart';
import '../../data/models/patient_list_query.dart';
import '../../data/models/patient_medical_history_model.dart';
import '../../data/models/patient_model.dart';
import '../../data/models/patient_summary_model.dart';
import '../../data/models/patient_tag_model.dart';
import '../../data/models/patient_timeline_item_model.dart';
import '../../data/repositories/patients_repository.dart';

enum PatientListViewMode { table, cards }

final patientsRemoteDataSourceProvider = Provider<PatientsRemoteDataSource>((
  ref,
) {
  return PatientsRemoteDataSource(ref.watch(apiClientProvider));
});

final patientsLocalDataSourceProvider = Provider<PatientsLocalDataSource>((
  ref,
) {
  return PatientsLocalDataSource();
});

final patientsRepositoryProvider = Provider<PatientsRepository>((ref) {
  return PatientsRepository(
    remote: ref.watch(patientsRemoteDataSourceProvider),
    local: ref.watch(patientsLocalDataSourceProvider),
    connectivity: ref.watch(connectivityServiceProvider),
  );
});

class PatientListQueryNotifier extends Notifier<PatientListQuery> {
  @override
  PatientListQuery build() => const PatientListQuery();

  void setQuery(PatientListQuery query) {
    state = query;
  }
}

final patientListQueryProvider =
    NotifierProvider<PatientListQueryNotifier, PatientListQuery>(
      PatientListQueryNotifier.new,
    );

class PatientListViewModeNotifier extends Notifier<PatientListViewMode> {
  @override
  PatientListViewMode build() => PatientListViewMode.table;

  void setMode(PatientListViewMode mode) {
    state = mode;
  }
}

final patientListViewModeProvider =
    NotifierProvider<PatientListViewModeNotifier, PatientListViewMode>(
      PatientListViewModeNotifier.new,
    );

final patientsListProvider = FutureProvider<List<PatientModel>>((ref) async {
  final auth = ref.watch(authControllerProvider);
  if (!auth.hasPermission(PermissionKeys.patientsView)) {
    return const [];
  }
  final branchId = await ref.watch(selectedBranchIdProvider.future);
  final query = ref
      .watch(patientListQueryProvider)
      .copyWith(branchId: branchId, clearBranch: branchId == null);

  return ref.watch(patientsRepositoryProvider).list(query);
});

final patientDetailsProvider = FutureProvider.family<PatientModel?, String>((
  ref,
  uuid,
) async {
  final auth = ref.watch(authControllerProvider);
  if (!auth.hasPermission(PermissionKeys.patientsView)) {
    return null;
  }

  return ref.watch(patientsRepositoryProvider).get(uuid);
});

final patientSummaryProvider =
    FutureProvider.family<PatientSummaryModel?, String>((ref, uuid) {
      final auth = ref.watch(authControllerProvider);
      if (!auth.hasPermission(PermissionKeys.patientsView)) {
        return Future.value(null);
      }

      return ref.watch(patientsRepositoryProvider).summary(uuid);
    });

final patientTimelineProvider =
    FutureProvider.family<List<PatientTimelineItemModel>, String>((ref, uuid) {
      final auth = ref.watch(authControllerProvider);
      if (!auth.hasPermission(PermissionKeys.patientsView)) {
        return Future.value(const []);
      }

      return ref.watch(patientsRepositoryProvider).timeline(uuid);
    });

final patientTagsProvider = FutureProvider<List<PatientTagModel>>((ref) async {
  final auth = ref.watch(authControllerProvider);
  if (!auth.hasPermission(PermissionKeys.patientsView)) {
    return const [];
  }

  return ref.watch(patientsRepositoryProvider).tags();
});

class PatientFormState {
  const PatientFormState({this.isSaving = false, this.errorMessage});

  final bool isSaving;
  final String? errorMessage;

  PatientFormState copyWith({
    bool? isSaving,
    String? errorMessage,
    bool clearError = false,
  }) {
    return PatientFormState(
      isSaving: isSaving ?? this.isSaving,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }
}

class PatientFormController extends Notifier<PatientFormState> {
  @override
  PatientFormState build() => const PatientFormState();

  Future<PatientModel?> create(Map<String, Object?> payload) async {
    state = state.copyWith(isSaving: true, clearError: true);
    try {
      final patient = await ref
          .read(patientsRepositoryProvider)
          .create(payload);
      _refresh(patient.uuid);
      state = const PatientFormState();
      return patient;
    } catch (error) {
      state = PatientFormState(errorMessage: _patientFormError(error));
      return null;
    }
  }

  Future<PatientModel?> update(
    String uuid,
    Map<String, Object?> payload,
  ) async {
    state = state.copyWith(isSaving: true, clearError: true);
    try {
      final patient = await ref
          .read(patientsRepositoryProvider)
          .update(uuid, payload);
      _refresh(patient.uuid);
      state = const PatientFormState();
      return patient;
    } catch (error) {
      state = PatientFormState(errorMessage: _patientFormError(error));
      return null;
    }
  }

  Future<PatientModel?> updateMedicalHistory(
    String uuid,
    PatientMedicalHistoryModel medicalHistory,
  ) async {
    state = state.copyWith(isSaving: true, clearError: true);
    try {
      final patient = await ref
          .read(patientsRepositoryProvider)
          .updateMedicalHistory(uuid, medicalHistory);
      _refresh(patient.uuid);
      state = const PatientFormState();
      return patient;
    } catch (error) {
      state = PatientFormState(errorMessage: _patientFormError(error));
      return null;
    }
  }

  Future<bool> delete(PatientModel patient) async {
    state = state.copyWith(isSaving: true, clearError: true);
    try {
      await ref.read(patientsRepositoryProvider).delete(patient);
      ref.invalidate(patientsListProvider);
      state = const PatientFormState();
      return true;
    } catch (error) {
      state = PatientFormState(errorMessage: _patientFormError(error));
      return false;
    }
  }

  void _refresh(String uuid) {
    ref.invalidate(patientsListProvider);
    ref.invalidate(patientDetailsProvider(uuid));
    ref.invalidate(patientSummaryProvider(uuid));
    ref.invalidate(patientTimelineProvider(uuid));
  }
}

final patientFormControllerProvider =
    NotifierProvider<PatientFormController, PatientFormState>(
      PatientFormController.new,
    );

String _patientFormError(Object error) {
  if (error is! ApiException) {
    return error.toString();
  }

  final details = _flattenApiErrors(error.errors);
  if (details.isEmpty) {
    return error.message;
  }

  return '${error.message}\n${details.join('\n')}';
}

List<String> _flattenApiErrors(Object? errors) {
  if (errors is! Map) return const [];
  final messages = <String>[];
  for (final entry in errors.entries) {
    final key = entry.key.toString();
    final value = entry.value;
    if (value is List) {
      for (final item in value) {
        messages.add('$key: $item');
      }
    } else if (value is Map) {
      for (final nested in _flattenApiErrors(value)) {
        messages.add('$key.$nested');
      }
    } else if (value != null) {
      messages.add('$key: $value');
    }
  }
  return messages;
}
