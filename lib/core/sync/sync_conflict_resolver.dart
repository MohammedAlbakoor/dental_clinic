import 'sync_conflict.dart';

class SyncConflictResolver {
  const SyncConflictResolver._();

  static Map<String, dynamic> resolve({
    required SyncConflict conflict,
    required SyncConflictResolutionStrategy strategy,
    Map<String, dynamic>? manualValues,
  }) {
    return switch (strategy) {
      SyncConflictResolutionStrategy.localWins => {
        ...conflict.localPayload,
        'sync_version': conflict.serverVersion,
      },
      SyncConflictResolutionStrategy.serverWins => {
        ...conflict.serverPayload,
        'sync_version': conflict.serverVersion,
      },
      SyncConflictResolutionStrategy.manualMerge => {
        ...conflict.serverPayload,
        ...?manualValues,
        'uuid': conflict.entityUuid,
        'sync_version': conflict.serverVersion,
      },
    };
  }
}
