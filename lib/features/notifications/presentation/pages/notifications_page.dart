import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/permissions/permission_keys.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/app_empty_state.dart';
import '../../../../shared/widgets/app_toast.dart';
import '../../../../shared/utils/localized_code_labels.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../data/models/notification_models.dart';
import '../providers/notifications_providers.dart';
import '../widgets/notification_center_button.dart';

class NotificationsPage extends ConsumerWidget {
  const NotificationsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider);
    final l10n = AppLocalizations.of(context);
    final query = ref.watch(notificationsQueryProvider);
    final notifications = ref.watch(notificationsProvider);
    final stats = ref.watch(notificationStatsProvider);

    if (!auth.hasPermission(PermissionKeys.notificationsView)) {
      return ScaffoldPage(
        content: AppEmptyState(
          title: l10n.accessDeniedTitle,
          message: l10n.accessDeniedMessage,
          icon: FluentIcons.lock,
        ),
      );
    }

    return ScaffoldPage(
      header: PageHeader(
        title: Row(
          children: [
            Expanded(child: Text(l10n.notificationCenter)),
            AppButton.secondary(
              label: l10n.schedule,
              icon: FluentIcons.clock,
              compact: true,
              onPressed: auth.hasPermission(PermissionKeys.notificationsManage)
                  ? () => _showScheduleDialog(context, ref)
                  : null,
            ),
            const SizedBox(width: AppSpacing.sm),
            AppButton.secondary(
              label: l10n.refresh,
              icon: FluentIcons.refresh,
              compact: true,
              onPressed: () {
                ref.invalidate(notificationStatsProvider);
                ref.invalidate(notificationsProvider);
              },
            ),
          ],
        ),
      ),
      content: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 310,
              child: ListView(
                children: [
                  stats.when(
                    loading: () => const AppCard(child: ProgressRing()),
                    error: (error, _) => AppCard(child: Text(error.toString())),
                    data: (value) => _StatsPanel(stats: value),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _FiltersPanel(
                    query: query,
                    onChanged: (next) => ref
                        .read(notificationsQueryProvider.notifier)
                        .setQuery(next),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  const _PreferencesPanel(),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.lg),
            Expanded(
              child: notifications.when(
                loading: () => const Center(child: ProgressRing()),
                error: (error, _) => AppEmptyState(
                  title: l10n.unableToLoadNotifications,
                  message: error.toString(),
                  icon: FluentIcons.error,
                ),
                data: (items) {
                  if (items.isEmpty) {
                    return AppEmptyState(
                      title: l10n.noNotifications,
                      message: l10n.noNotificationsMessage,
                      icon: FluentIcons.ringer,
                    );
                  }
                  return ListView.separated(
                    itemCount: items.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacing.sm),
                    itemBuilder: (context, index) =>
                        NotificationListTile(notification: items[index]),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatsPanel extends StatelessWidget {
  const _StatsPanel({required this.stats});

  final NotificationStatsModel stats;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppLocalizations.of(context).overviewLabel,
            style: FluentTheme.of(context).typography.subtitle,
          ),
          const SizedBox(height: AppSpacing.md),
          _StatRow(
            label: AppLocalizations.of(context).unread,
            value: stats.unread,
          ),
          _StatRow(
            label: AppLocalizations.of(context).scheduled,
            value: stats.scheduled,
          ),
          _StatRow(
            label: AppLocalizations.of(context).pushReady,
            value: stats.pushReady,
          ),
          const SizedBox(height: AppSpacing.sm),
          for (final entry in stats.byCategory.entries)
            _StatRow(
              label: localizedCodeLabel(context, entry.key),
              value: entry.value,
            ),
        ],
      ),
    );
  }
}

class _StatRow extends StatelessWidget {
  const _StatRow({required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          Text('$value', style: FluentTheme.of(context).typography.bodyStrong),
        ],
      ),
    );
  }
}

class _FiltersPanel extends StatelessWidget {
  const _FiltersPanel({required this.query, required this.onChanged});

  final NotificationsQuery query;
  final ValueChanged<NotificationsQuery> onChanged;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppLocalizations.of(context).filters,
            style: FluentTheme.of(context).typography.subtitle,
          ),
          const SizedBox(height: AppSpacing.md),
          InfoLabel(
            label: AppLocalizations.of(context).status,
            child: ComboBox<String>(
              value: query.status,
              isExpanded: true,
              items: [
                ComboBoxItem(
                  value: 'all',
                  child: Text(AppLocalizations.of(context).all),
                ),
                ComboBoxItem(
                  value: 'unread',
                  child: Text(AppLocalizations.of(context).unread),
                ),
                ComboBoxItem(
                  value: 'read',
                  child: Text(AppLocalizations.of(context).read),
                ),
                ComboBoxItem(
                  value: 'scheduled',
                  child: Text(AppLocalizations.of(context).scheduled),
                ),
                ComboBoxItem(
                  value: 'dismissed',
                  child: Text(AppLocalizations.of(context).dismissed),
                ),
              ],
              onChanged: (value) {
                if (value != null) onChanged(query.copyWith(status: value));
              },
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          InfoLabel(
            label: AppLocalizations.of(context).category,
            child: ComboBox<String>(
              value: query.category ?? '',
              isExpanded: true,
              items: [
                ComboBoxItem(
                  value: '',
                  child: Text(AppLocalizations.of(context).all),
                ),
                ComboBoxItem(
                  value: 'appointments',
                  child: Text(AppLocalizations.of(context).appointments),
                ),
                ComboBoxItem(
                  value: 'inventory',
                  child: Text(AppLocalizations.of(context).inventory),
                ),
                ComboBoxItem(
                  value: 'lab',
                  child: Text(AppLocalizations.of(context).lab),
                ),
                ComboBoxItem(
                  value: 'payments',
                  child: Text(AppLocalizations.of(context).payments),
                ),
                ComboBoxItem(
                  value: 'system',
                  child: Text(AppLocalizations.of(context).system),
                ),
              ],
              onChanged: (value) => onChanged(
                query.copyWith(category: value, clearCategory: value == ''),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PreferencesPanel extends ConsumerWidget {
  const _PreferencesPanel();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider);
    final preferences = ref.watch(notificationPreferencesProvider);
    final state = ref.watch(notificationActionControllerProvider);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppLocalizations.of(context).preferences,
            style: FluentTheme.of(context).typography.subtitle,
          ),
          const SizedBox(height: AppSpacing.md),
          preferences.when(
            loading: () => const Center(child: ProgressRing()),
            error: (error, _) => Text(error.toString()),
            data: (items) => _PreferenceEditors(
              preferences: items,
              enabled: auth.hasPermission(
                PermissionKeys.notificationPreferencesManage,
              ),
            ),
          ),
          if (state.errorMessage != null) ...[
            const SizedBox(height: AppSpacing.sm),
            InfoBar(
              title: Text(AppLocalizations.of(context).unableToSavePreferences),
              content: Text(state.errorMessage!),
              severity: InfoBarSeverity.error,
            ),
          ],
        ],
      ),
    );
  }
}

class _PreferenceEditors extends ConsumerStatefulWidget {
  const _PreferenceEditors({required this.preferences, required this.enabled});

  final List<NotificationPreferenceModel> preferences;
  final bool enabled;

  @override
  ConsumerState<_PreferenceEditors> createState() => _PreferenceEditorsState();
}

class _PreferenceEditorsState extends ConsumerState<_PreferenceEditors> {
  late List<NotificationPreferenceModel> _items;

  @override
  void initState() {
    super.initState();
    _items = [...widget.preferences];
  }

  @override
  void didUpdateWidget(covariant _PreferenceEditors oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.preferences != widget.preferences) {
      _items = [...widget.preferences];
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(notificationActionControllerProvider);
    return Column(
      children: [
        for (var index = 0; index < _items.length; index += 1)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: _PreferenceRow(
              item: _items[index],
              enabled: widget.enabled,
              onChanged: (item) => setState(() => _items[index] = item),
            ),
          ),
        AppButton.primary(
          label: AppLocalizations.of(context).savePreferences,
          icon: FluentIcons.save,
          compact: true,
          onPressed: !widget.enabled || state.isSaving
              ? null
              : () => ref
                    .read(notificationActionControllerProvider.notifier)
                    .savePreferences(_items),
        ),
      ],
    );
  }
}

class _PreferenceRow extends StatelessWidget {
  const _PreferenceRow({
    required this.item,
    required this.enabled,
    required this.onChanged,
  });

  final NotificationPreferenceModel item;
  final bool enabled;
  final ValueChanged<NotificationPreferenceModel> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(item.category),
        const SizedBox(height: AppSpacing.xs),
        ToggleSwitch(
          checked: item.inAppEnabled,
          content: Text(AppLocalizations.of(context).inApp),
          onChanged: enabled
              ? (value) => onChanged(item.copyWith(inAppEnabled: value))
              : null,
        ),
        ToggleSwitch(
          checked: item.pushEnabled,
          content: Text(AppLocalizations.of(context).pushReady),
          onChanged: enabled
              ? (value) => onChanged(item.copyWith(pushEnabled: value))
              : null,
        ),
      ],
    );
  }
}

Future<void> _showScheduleDialog(BuildContext context, WidgetRef ref) async {
  final l10n = AppLocalizations.of(context);
  final titleController = TextEditingController();
  final bodyController = TextEditingController();
  String category = 'system';
  String priority = 'normal';
  DateTime scheduledFor = DateTime.now().add(const Duration(hours: 1));

  await showDialog<void>(
    context: context,
    builder: (context) => ContentDialog(
      title: Text(l10n.scheduleNotification),
      content: StatefulBuilder(
        builder: (context, setState) => SizedBox(
          width: 520,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              InfoLabel(
                label: l10n.title,
                child: TextBox(controller: titleController),
              ),
              const SizedBox(height: AppSpacing.md),
              InfoLabel(
                label: l10n.body,
                child: TextBox(controller: bodyController, maxLines: 3),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: InfoLabel(
                      label: l10n.category,
                      child: ComboBox<String>(
                        value: category,
                        isExpanded: true,
                        items: [
                          ComboBoxItem(
                            value: 'system',
                            child: Text(l10n.system),
                          ),
                          ComboBoxItem(
                            value: 'appointments',
                            child: Text(l10n.appointments),
                          ),
                          ComboBoxItem(
                            value: 'inventory',
                            child: Text(l10n.inventory),
                          ),
                          ComboBoxItem(value: 'lab', child: Text(l10n.lab)),
                          ComboBoxItem(
                            value: 'payments',
                            child: Text(l10n.payments),
                          ),
                        ],
                        onChanged: (value) =>
                            setState(() => category = value ?? 'system'),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: InfoLabel(
                      label: l10n.priority,
                      child: ComboBox<String>(
                        value: priority,
                        isExpanded: true,
                        items: [
                          ComboBoxItem(value: 'low', child: Text(l10n.low)),
                          ComboBoxItem(
                            value: 'normal',
                            child: Text(l10n.medium),
                          ),
                          ComboBoxItem(value: 'high', child: Text(l10n.high)),
                          ComboBoxItem(
                            value: 'urgent',
                            child: Text(l10n.urgent),
                          ),
                        ],
                        onChanged: (value) =>
                            setState(() => priority = value ?? 'normal'),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              DatePicker(
                selected: scheduledFor,
                onChanged: (date) => setState(() {
                  scheduledFor = DateTime(
                    date.year,
                    date.month,
                    date.day,
                    scheduledFor.hour,
                    scheduledFor.minute,
                  );
                }),
              ),
              const SizedBox(height: AppSpacing.sm),
              TimePicker(
                selected: scheduledFor,
                hourFormat: HourFormat.HH,
                onChanged: (time) => setState(() {
                  scheduledFor = DateTime(
                    scheduledFor.year,
                    scheduledFor.month,
                    scheduledFor.day,
                    time.hour,
                    time.minute,
                  );
                }),
              ),
            ],
          ),
        ),
      ),
      actions: [
        Button(
          child: Text(l10n.cancel),
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
        ),
        FilledButton(
          child: Text(l10n.schedule),
          onPressed: () async {
            if (titleController.text.trim().isEmpty) {
              await AppToast.show(
                context,
                title: l10n.titleRequired,
                type: AppToastType.warning,
              );
              return;
            }
            await ref
                .read(notificationActionControllerProvider.notifier)
                .create(
                  title: titleController.text.trim(),
                  category: category,
                  body: bodyController.text.trim(),
                  priority: priority,
                  scheduledFor: scheduledFor,
                );
            if (context.mounted) {
              Navigator.of(context, rootNavigator: true).pop();
            }
          },
        ),
      ],
    ),
  );

  titleController.dispose();
  bodyController.dispose();
}
