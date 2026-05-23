import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/routing/route_names.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/app_badge.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_empty_state.dart';
import '../../../../shared/widgets/app_status_chip.dart';
import '../../../../shared/widgets/app_toast.dart';
import '../../../../shared/utils/localized_code_labels.dart';
import '../../data/models/notification_models.dart';
import '../providers/notifications_providers.dart';

class NotificationCenterButton extends ConsumerStatefulWidget {
  const NotificationCenterButton({super.key});

  @override
  ConsumerState<NotificationCenterButton> createState() =>
      _NotificationCenterButtonState();
}

class _NotificationCenterButtonState
    extends ConsumerState<NotificationCenterButton> {
  final _flyoutController = FlyoutController();
  int? _lastUnread;

  @override
  void dispose() {
    _flyoutController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(notificationStatsProvider, (previous, next) {
      final unread = next.asData?.value.unread;
      if (unread == null) return;
      final last = _lastUnread;
      _lastUnread = unread;
      if (last != null && unread > last && mounted) {
        AppToast.show(
          context,
          title: AppLocalizations.of(context).newNotification,
          message: AppLocalizations.of(
            context,
          ).unreadNotificationsCount(unread),
          type: AppToastType.info,
        );
      }
    });

    final stats = ref.watch(notificationStatsProvider);
    final unread = stats.asData?.value.unread ?? 0;

    return FlyoutTarget(
      controller: _flyoutController,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Tooltip(
            message: AppLocalizations.of(context).notifications,
            child: IconButton(
              icon: const Icon(FluentIcons.ringer),
              onPressed: () {
                _flyoutController.showFlyout<void>(
                  placementMode: FlyoutPlacementMode.bottomRight.resolve(
                    Directionality.of(context),
                  ),
                  builder: (_) => const _NotificationsFlyout(),
                );
              },
            ),
          ),
          if (unread > 0)
            PositionedDirectional(
              top: -2,
              end: -4,
              child: Container(
                constraints: const BoxConstraints(minWidth: 18),
                height: 18,
                padding: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  color: Colors.red,
                  borderRadius: BorderRadius.circular(999),
                ),
                alignment: Alignment.center,
                child: Text(
                  unread > 99 ? '99+' : '$unread',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _NotificationsFlyout extends ConsumerWidget {
  const _NotificationsFlyout();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifications = ref.watch(recentNotificationsProvider);
    final state = ref.watch(notificationActionControllerProvider);
    final l10n = AppLocalizations.of(context);

    return FlyoutContent(
      child: SizedBox(
        width: 390,
        height: 520,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.notifications,
                    style: FluentTheme.of(context).typography.subtitle,
                  ),
                ),
                AppButton.subtle(
                  label: l10n.openCenter,
                  compact: true,
                  onPressed: () => context.go(RoutePaths.notifications),
                ),
              ],
            ),
            if (state.errorMessage != null) ...[
              const SizedBox(height: AppSpacing.sm),
              InfoBar(
                title: Text(l10n.notificationActionFailed),
                content: Text(state.errorMessage!),
                severity: InfoBarSeverity.error,
              ),
            ],
            const SizedBox(height: AppSpacing.sm),
            Expanded(
              child: notifications.when(
                loading: () => const Center(child: ProgressRing()),
                error: (error, _) => AppEmptyState(
                  icon: FluentIcons.error,
                  title: l10n.unableToLoadNotifications,
                  message: error.toString(),
                ),
                data: (items) {
                  final visible = items.take(8).toList();
                  if (visible.isEmpty) {
                    return AppEmptyState(
                      icon: FluentIcons.ringer,
                      title: l10n.noNotifications,
                      message: l10n.noNotificationsMessage,
                    );
                  }
                  return ListView.separated(
                    itemCount: visible.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacing.xs),
                    itemBuilder: (context, index) => _NotificationTile(
                      notification: visible[index],
                      compact: true,
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: AppButton.secondary(
                    label: l10n.markAllRead,
                    icon: FluentIcons.check_mark,
                    compact: true,
                    onPressed: state.isSaving
                        ? null
                        : () => ref
                              .read(
                                notificationActionControllerProvider.notifier,
                              )
                              .markAllRead(),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                AppButton.secondary(
                  label: l10n.refresh,
                  icon: FluentIcons.refresh,
                  compact: true,
                  onPressed: () {
                    ref.invalidate(notificationStatsProvider);
                    ref.invalidate(recentNotificationsProvider);
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class NotificationListTile extends StatelessWidget {
  const NotificationListTile({required this.notification, super.key});

  final AppNotificationModel notification;

  @override
  Widget build(BuildContext context) {
    return _NotificationTile(notification: notification, compact: false);
  }
}

class _NotificationTile extends ConsumerWidget {
  const _NotificationTile({required this.notification, required this.compact});

  final AppNotificationModel notification;
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = FluentTheme.of(context);
    final l10n = AppLocalizations.of(context);
    return Container(
      padding: EdgeInsets.all(compact ? AppSpacing.sm : AppSpacing.md),
      decoration: BoxDecoration(
        color: notification.isUnread
            ? theme.accentColor.lightest.withValues(alpha: 0.22)
            : theme.cardColor,
        border: Border.all(color: theme.resources.cardStrokeColorDefault),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(_categoryIcon(notification.category), size: 18),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      notification.title,
                      maxLines: compact ? 1 : 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.typography.bodyStrong,
                    ),
                    if (notification.body?.isNotEmpty ?? false)
                      Text(
                        notification.body!,
                        maxLines: compact ? 2 : 4,
                        overflow: TextOverflow.ellipsis,
                        style: theme.typography.caption,
                      ),
                  ],
                ),
              ),
              AppStatusChip(
                label: localizedPriorityLabel(context, notification.priority),
                tone: _priorityTone(notification.priority),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              AppBadge(label: notification.category),
              if (notification.isScheduled)
                AppBadge(label: l10n.scheduled, icon: FluentIcons.clock),
              if (notification.pushReady)
                AppBadge(label: l10n.pushReady, icon: FluentIcons.cloud),
              Text(_timeLabel(notification), style: theme.typography.caption),
            ],
          ),
          if (!compact) ...[
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                AppButton.secondary(
                  label: l10n.markRead,
                  icon: FluentIcons.check_mark,
                  compact: true,
                  onPressed: notification.isUnread
                      ? () => ref
                            .read(notificationActionControllerProvider.notifier)
                            .markRead(notification.uuid)
                      : null,
                ),
                const SizedBox(width: AppSpacing.xs),
                AppButton.secondary(
                  label: l10n.dismiss,
                  icon: FluentIcons.clear,
                  compact: true,
                  onPressed: () => ref
                      .read(notificationActionControllerProvider.notifier)
                      .dismiss(notification.uuid),
                ),
                const Spacer(),
                if (notification.actionUrl?.isNotEmpty ?? false)
                  AppButton.primary(
                    label: l10n.open,
                    icon: FluentIcons.open_in_new_window,
                    compact: true,
                    onPressed: () => context.go(notification.actionUrl!),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

IconData _categoryIcon(String category) {
  return switch (category) {
    'appointments' => FluentIcons.calendar,
    'inventory' => FluentIcons.package,
    'lab' => FluentIcons.test_beaker,
    'payments' => FluentIcons.payment_card,
    _ => FluentIcons.info,
  };
}

AppStatusTone _priorityTone(String priority) {
  return switch (priority) {
    'urgent' => AppStatusTone.danger,
    'high' => AppStatusTone.warning,
    'low' => AppStatusTone.neutral,
    _ => AppStatusTone.info,
  };
}

String _timeLabel(AppNotificationModel notification) {
  final value =
      notification.scheduledFor ??
      notification.deliveredAt ??
      notification.createdAt;
  if (value == null) return '';
  return value.toLocal().toString().split('.').first;
}
