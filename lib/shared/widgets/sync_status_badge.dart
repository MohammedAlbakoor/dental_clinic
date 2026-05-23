import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/network/connectivity_service.dart';
import '../../features/auth/presentation/controllers/auth_controller.dart';
import '../../features/sync/presentation/providers/sync_conflict_providers.dart';
import 'app_status_chip.dart';

class SyncStatusBadge extends ConsumerWidget {
  const SyncStatusBadge({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final auth = ref.watch(authControllerProvider);
    final status = ref.watch(connectivityStatusProvider);
    final conflicts = ref.watch(openSyncConflictsProvider);

    if (auth.isOffline) {
      return AppStatusChip(
        icon: FluentIcons.offline_storage,
        label: l10n.sessionOffline,
        tone: AppStatusTone.warning,
      );
    }

    final conflictCount = conflicts.maybeWhen(
      data: (items) => items.length,
      orElse: () => 0,
    );
    if (conflictCount > 0) {
      return AppStatusChip(
        icon: FluentIcons.warning,
        label: '$conflictCount sync conflicts',
        tone: AppStatusTone.danger,
      );
    }

    return status.when(
      data: (state) => AppStatusChip(
        icon: state.isOnline
            ? FluentIcons.status_circle_checkmark
            : FluentIcons.cloud_not_synced,
        label: state.isOnline ? l10n.syncOnline : l10n.syncOffline,
        tone: state.isOnline ? AppStatusTone.success : AppStatusTone.warning,
      ),
      loading: () => AppStatusChip(
        icon: FluentIcons.sync,
        label: l10n.syncUnknown,
        tone: AppStatusTone.warning,
      ),
      error: (_, _) => AppStatusChip(
        icon: FluentIcons.sync_error,
        label: l10n.syncUnknown,
        tone: AppStatusTone.danger,
      ),
    );
  }
}
