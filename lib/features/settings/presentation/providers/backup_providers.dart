import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/network/connectivity_service.dart';
import '../../../../core/network/online_scope_guard.dart';
import '../../../../core/permissions/permission_keys.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../data/datasources/backup_local_data_source.dart';
import '../../data/datasources/backup_remote_data_source.dart';
import '../../data/models/backup_models.dart';
import '../../data/repositories/backup_repository.dart';

final backupRemoteDataSourceProvider = Provider<BackupRemoteDataSource>((ref) {
  return BackupRemoteDataSource(ref.watch(apiClientProvider));
});

final backupLocalDataSourceProvider = Provider<BackupLocalDataSource>((ref) {
  return BackupLocalDataSource();
});

final backupRepositoryProvider = Provider<BackupRepository>((ref) {
  return BackupRepository(
    remote: ref.watch(backupRemoteDataSourceProvider),
    local: ref.watch(backupLocalDataSourceProvider),
    connectivity: ref.watch(connectivityServiceProvider),
  );
});

final backupHistoryProvider = FutureProvider<List<BackupRunModel>>((ref) async {
  if (!ref
      .watch(authControllerProvider)
      .hasPermission(PermissionKeys.backupsView)) {
    return const [];
  }
  return ref.watch(backupRepositoryProvider).history();
});

final backupSchedulesProvider = FutureProvider<List<BackupScheduleModel>>((
  ref,
) async {
  if (!ref
      .watch(authControllerProvider)
      .hasPermission(PermissionKeys.backupsView)) {
    return const [];
  }
  return ref.watch(backupRepositoryProvider).schedules();
});

class BackupActionState {
  const BackupActionState({this.isSaving = false, this.errorMessage});

  final bool isSaving;
  final String? errorMessage;
}

class BackupActionController extends Notifier<BackupActionState> {
  @override
  BackupActionState build() => const BackupActionState();

  Future<BackupRunModel?> createManual({
    bool includeAttachments = false,
    bool cloudEnabled = false,
    String? cloudDisk,
  }) async {
    return _run(
      () => ref
          .read(backupRemoteDataSourceProvider)
          .createManualBackup(
            includeAttachments: includeAttachments,
            cloudEnabled: cloudEnabled,
            cloudDisk: cloudDisk,
          ),
    );
  }

  Future<Map<String, dynamic>?> validate(String uuid) async {
    return _run(() => ref.read(backupRemoteDataSourceProvider).validate(uuid));
  }

  Future<BackupRunModel?> restore(
    String uuid, {
    String mode = 'merge',
    required String confirmationUuid,
  }) async {
    return _run(
      () => ref
          .read(backupRemoteDataSourceProvider)
          .restore(uuid, mode: mode, confirmationUuid: confirmationUuid),
    );
  }

  Future<BackupScheduleModel?> saveSchedule({
    String? uuid,
    required String name,
    required bool enabled,
    required String frequency,
    required String timeOfDay,
    required String timezone,
    required int retentionDays,
    required bool includeAttachments,
    required bool cloudEnabled,
    String? cloudDisk,
  }) async {
    state = const BackupActionState(isSaving: true);
    try {
      final schedule = await ref
          .read(backupRepositoryProvider)
          .saveSchedule(
            uuid: uuid,
            name: name,
            enabled: enabled,
            frequency: frequency,
            timeOfDay: timeOfDay,
            timezone: timezone,
            retentionDays: retentionDays,
            includeAttachments: includeAttachments,
            cloudEnabled: cloudEnabled,
            cloudDisk: cloudDisk,
          );
      ref.invalidate(backupSchedulesProvider);
      state = const BackupActionState();
      return schedule;
    } catch (error) {
      state = BackupActionState(errorMessage: error.toString());
      return null;
    }
  }

  Future<int?> processDueSchedules() async {
    return _run(
      () => ref.read(backupRemoteDataSourceProvider).processDueSchedules(),
    );
  }

  Future<T?> _run<T>(Future<T> Function() action) async {
    state = const BackupActionState(isSaving: true);
    try {
      await requireOnline(ref, module: 'Backups');
      final result = await action();
      ref.invalidate(backupHistoryProvider);
      ref.invalidate(backupSchedulesProvider);
      state = const BackupActionState();
      return result;
    } catch (error) {
      state = BackupActionState(errorMessage: error.toString());
      return null;
    }
  }
}

final backupActionControllerProvider =
    NotifierProvider<BackupActionController, BackupActionState>(
      BackupActionController.new,
    );
