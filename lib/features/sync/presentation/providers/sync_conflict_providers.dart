import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/sync/sync_conflict.dart';
import '../../../../core/sync/sync_engine.dart';

final openSyncConflictsProvider = FutureProvider<List<SyncConflict>>((
  ref,
) async {
  return ref.watch(syncConflictStoreProvider).listOpen();
});

final syncConflictAuditProvider =
    FutureProvider.family<List<SyncConflictAuditLog>, String>((
      ref,
      conflictUuid,
    ) {
      return ref.watch(syncConflictStoreProvider).auditLogs(conflictUuid);
    });

class SyncConflictResolutionController extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  Future<void> resolve({
    required SyncConflict conflict,
    required SyncConflictResolutionStrategy strategy,
    Map<String, dynamic>? manualValues,
    String? note,
  }) async {
    state = const AsyncLoading();
    try {
      await ref
          .read(syncConflictStoreProvider)
          .resolve(
            conflict: conflict,
            strategy: strategy,
            manualValues: manualValues,
            note: note,
          );
      ref.invalidate(openSyncConflictsProvider);
      ref.invalidate(syncConflictAuditProvider(conflict.uuid));

      if (strategy != SyncConflictResolutionStrategy.serverWins) {
        await ref
            .read(syncEngineProvider)
            .syncNow(trigger: 'conflict_resolved', push: true, pull: false);
      }

      state = const AsyncData(null);
    } catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
    }
  }
}

final syncConflictResolutionControllerProvider =
    NotifierProvider<SyncConflictResolutionController, AsyncValue<void>>(
      SyncConflictResolutionController.new,
    );
