import 'dart:convert';

import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/permissions/permission_keys.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_empty_state.dart';
import '../../../../shared/widgets/app_status_chip.dart';
import '../../../../shared/widgets/app_toast.dart';
import '../../../../shared/utils/localized_code_labels.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../dental_chart/presentation/widgets/consent_template_management_panel.dart';
import '../../data/models/backup_models.dart';
import '../../data/models/settings_models.dart';
import '../providers/backup_providers.dart';
import '../providers/settings_providers.dart';

class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  final Map<String, _SettingDraft> _drafts = {};
  String? _selectedCategory;
  String _fingerprint = '';

  @override
  void dispose() {
    for (final draft in _drafts.values) {
      draft.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bundle = ref.watch(settingsBundleProvider);
    final action = ref.watch(settingsActionControllerProvider);
    final l10n = AppLocalizations.of(context);
    final auth = ref.watch(authControllerProvider);
    final cachedBundle = bundle.maybeWhen(
      data: (value) => value,
      orElse: () => null,
    );
    final readOnlyOffline =
        auth.isOffline || (cachedBundle?.fromCache ?? false);

    return ScaffoldPage(
      header: PageHeader(
        title: Row(
          children: [
            Expanded(child: Text(l10n.enterpriseSettings)),
            AppButton.secondary(
              label: l10n.refresh,
              icon: FluentIcons.refresh,
              compact: true,
              onPressed: () => ref.invalidate(settingsBundleProvider),
            ),
            const SizedBox(width: AppSpacing.sm),
            AppButton.primary(
              label: action.isSaving ? l10n.saving : l10n.saveChanges,
              icon: FluentIcons.save,
              compact: true,
              onPressed: action.isSaving || readOnlyOffline
                  ? null
                  : () => _save(context),
            ),
          ],
        ),
      ),
      content: bundle.when(
        loading: () => const Center(child: ProgressRing()),
        error: (error, _) => AppEmptyState(
          title: l10n.unableToLoadSettings,
          message: error.toString(),
          icon: FluentIcons.error,
        ),
        data: (data) {
          _syncDrafts(data);
          if (data.settings.isEmpty) {
            return AppEmptyState(
              title: l10n.noSettingsAvailable,
              message: l10n.noSettingsAvailableMessage,
              icon: FluentIcons.settings,
            );
          }

          final categories = data.categories.isEmpty
              ? data.settings.map((item) => item.category).toSet().toList()
              : data.categories;
          _selectedCategory ??= categories.firstWhere(
            (category) =>
                data.settings.any((item) => item.category == category),
            orElse: () => data.settings.first.category,
          );
          final selected = _selectedCategory!;
          final settings = data.settings
              .where((item) => item.category == selected)
              .toList();
          final definitions = {
            for (final definition
                in data.schema[selected]?.settings ??
                    const <SettingDefinitionModel>[])
              definition.key: definition,
          };

          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 260,
                child: _SettingsSidebar(
                  categories: categories,
                  selected: selected,
                  counts: {
                    for (final category in categories)
                      category: data.settings
                          .where((item) => item.category == category)
                          .length,
                  },
                  schema: data.schema,
                  onSelected: (category) {
                    setState(() => _selectedCategory = category);
                    ref
                        .read(settingsQueryProvider.notifier)
                        .setCategory(category);
                  },
                ),
              ),
              const Divider(direction: Axis.vertical),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  children: [
                    if (data.fromCache)
                      InfoBar(
                        title: Text(l10n.offlineCache),
                        content: Text(l10n.onlineRequiredMessage),
                        severity: InfoBarSeverity.warning,
                      ),
                    if (data.fromCache) const SizedBox(height: AppSpacing.md),
                    _CategoryHeader(
                      category: selected,
                      canManage: data.schema[selected]?.canManage ?? true,
                      count: settings.length,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    if (selected == 'backup') ...[
                      const _BackupOperationsPanel(),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    const ConsentTemplateManagementPanel(),
                    const SizedBox(height: AppSpacing.md),
                    for (final setting in settings) ...[
                      _SettingEditor(
                        setting: setting,
                        draft: _drafts[setting.uuid]!,
                        definition: definitions[setting.key],
                        enabled:
                            !readOnlyOffline &&
                            (data.schema[selected]?.canManage ?? true),
                        onChanged: () => setState(() {}),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _syncDrafts(SettingsBundleModel bundle) {
    final nextFingerprint = bundle.settings
        .map((item) => '${item.uuid}:${item.syncVersion}:${item.updatedAt}')
        .join('|');
    if (nextFingerprint == _fingerprint) return;
    _fingerprint = nextFingerprint;
    for (final draft in _drafts.values) {
      draft.dispose();
    }
    _drafts
      ..clear()
      ..addEntries(
        bundle.settings.map((item) => MapEntry(item.uuid, _SettingDraft(item))),
      );
  }

  Future<void> _save(BuildContext context) async {
    final bundle = ref
        .read(settingsBundleProvider)
        .maybeWhen(data: (value) => value, orElse: () => null);
    if (bundle == null) return;

    final changed = <EnterpriseSettingModel>[];
    var hasValidationError = false;
    for (final setting in bundle.settings) {
      final draft = _drafts[setting.uuid];
      if (draft == null || !draft.changed) continue;
      final definition = bundle.schema[setting.category]?.settings
          .where((item) => item.key == setting.key)
          .firstOrNull;
      final error = draft.validate(
        setting,
        definition,
        AppLocalizations.of(context),
      );
      draft.errorText = error;
      if (error != null) {
        hasValidationError = true;
        continue;
      }
      changed.add(setting.copyWith(value: draft.toValue()));
    }

    if (hasValidationError) {
      setState(() {});
      await AppToast.show(
        context,
        title: AppLocalizations.of(context).fixSettingValues,
        message: AppLocalizations.of(context).invalidSettingValuesMessage,
        type: AppToastType.error,
      );
      return;
    }

    if (changed.isEmpty) {
      await AppToast.show(
        context,
        title: AppLocalizations.of(context).noChanges,
        message: AppLocalizations.of(context).noChangesMessage,
        type: AppToastType.info,
      );
      return;
    }

    final updated = await ref
        .read(settingsActionControllerProvider.notifier)
        .save(changed);
    if (!context.mounted) return;

    final error = ref.read(settingsActionControllerProvider).errorMessage;
    await AppToast.show(
      context,
      title: error == null
          ? AppLocalizations.of(context).settingsSaved
          : AppLocalizations.of(context).unableToSaveSettings,
      message:
          error ??
          (updated.any((item) => item.syncStatus == 'pending')
              ? AppLocalizations.of(context).settingsQueuedForSync
              : AppLocalizations.of(
                  context,
                ).settingsUpdatedCount(updated.length)),
      type: error == null ? AppToastType.success : AppToastType.error,
    );
  }
}

class _SettingsSidebar extends StatelessWidget {
  const _SettingsSidebar({
    required this.categories,
    required this.selected,
    required this.counts,
    required this.schema,
    required this.onSelected,
  });

  final List<String> categories;
  final String selected;
  final Map<String, int> counts;
  final Map<String, SettingsCategorySchema> schema;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = FluentTheme.of(context);
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        for (final category in categories)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: Button(
              onPressed: () => onSelected(category),
              style: ButtonStyle(
                padding: const WidgetStatePropertyAll(
                  EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.sm,
                  ),
                ),
                backgroundColor: WidgetStatePropertyAll(
                  category == selected
                      ? theme.accentColor.lightest.withValues(alpha: 0.35)
                      : Colors.transparent,
                ),
              ),
              child: Row(
                children: [
                  Icon(_categoryIcon(category), size: 16),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      _categoryLabel(AppLocalizations.of(context), category),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (counts[category] != null && counts[category]! > 0)
                    Text(
                      counts[category]!.toString(),
                      style: theme.typography.caption,
                    ),
                  if (schema[category]?.canManage == false) ...[
                    const SizedBox(width: AppSpacing.xs),
                    const Icon(FluentIcons.lock, size: 12),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _BackupOperationsPanel extends ConsumerStatefulWidget {
  const _BackupOperationsPanel();

  @override
  ConsumerState<_BackupOperationsPanel> createState() =>
      _BackupOperationsPanelState();
}

class _BackupOperationsPanelState
    extends ConsumerState<_BackupOperationsPanel> {
  final _scheduleName = TextEditingController(text: 'Nightly clinic backup');
  final _timeOfDay = TextEditingController(text: '02:00');
  final _timezone = TextEditingController(text: 'UTC');
  final _retentionDays = TextEditingController(text: '30');
  final _cloudDisk = TextEditingController(text: 's3');
  String _frequency = 'daily';
  bool _includeAttachments = false;
  bool _cloudEnabled = false;

  @override
  void dispose() {
    _scheduleName.dispose();
    _timeOfDay.dispose();
    _timezone.dispose();
    _retentionDays.dispose();
    _cloudDisk.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = FluentTheme.of(context);
    final auth = ref.watch(authControllerProvider);
    final action = ref.watch(backupActionControllerProvider);
    final canManage = auth.hasPermission(PermissionKeys.backupsManage);
    final canRestore = auth.hasPermission(PermissionKeys.backupsRestore);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: theme.resources.cardStrokeColorDefault),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  AppLocalizations.of(context).backupOperations,
                  style: theme.typography.bodyStrong,
                ),
              ),
              AppButton.secondary(
                label: AppLocalizations.of(context).refresh,
                icon: FluentIcons.refresh,
                compact: true,
                onPressed: () {
                  ref.invalidate(backupHistoryProvider);
                  ref.invalidate(backupSchedulesProvider);
                },
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.md,
            crossAxisAlignment: WrapCrossAlignment.start,
            children: [
              SizedBox(
                width: 330,
                child: _ManualBackupCard(
                  includeAttachments: _includeAttachments,
                  cloudEnabled: _cloudEnabled,
                  cloudDisk: _cloudDisk,
                  enabled: canManage && !action.isSaving,
                  onIncludeChanged: (value) =>
                      setState(() => _includeAttachments = value),
                  onCloudChanged: (value) =>
                      setState(() => _cloudEnabled = value),
                  onRun: () => _createManualBackup(context),
                ),
              ),
              SizedBox(
                width: 420,
                child: _ScheduleBackupCard(
                  nameController: _scheduleName,
                  timeController: _timeOfDay,
                  timezoneController: _timezone,
                  retentionController: _retentionDays,
                  frequency: _frequency,
                  includeAttachments: _includeAttachments,
                  cloudEnabled: _cloudEnabled,
                  enabled: canManage && !action.isSaving,
                  onFrequencyChanged: (value) =>
                      setState(() => _frequency = value),
                  onSave: () => _saveSchedule(context),
                  onProcessDue: () => _processDue(context),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          _ScheduleSummary(),
          const SizedBox(height: AppSpacing.md),
          _BackupHistoryList(canManage: canManage, canRestore: canRestore),
          if (action.errorMessage != null) ...[
            const SizedBox(height: AppSpacing.sm),
            InfoBar(
              title: Text(AppLocalizations.of(context).backupOperationFailed),
              content: Text(action.errorMessage!),
              severity: InfoBarSeverity.error,
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _createManualBackup(BuildContext context) async {
    final backup = await ref
        .read(backupActionControllerProvider.notifier)
        .createManual(
          includeAttachments: _includeAttachments,
          cloudEnabled: _cloudEnabled,
          cloudDisk: _cloudEnabled ? _cloudDisk.text.trim() : null,
        );
    if (!context.mounted) return;
    await AppToast.show(
      context,
      title: backup == null
          ? AppLocalizations.of(context).backupFailed
          : AppLocalizations.of(context).backupCompleted,
      message:
          backup?.filename ??
          ref.read(backupActionControllerProvider).errorMessage,
      type: backup == null ? AppToastType.error : AppToastType.success,
    );
  }

  Future<void> _saveSchedule(BuildContext context) async {
    final schedule = await ref
        .read(backupActionControllerProvider.notifier)
        .saveSchedule(
          name: _scheduleName.text.trim().isEmpty
              ? AppLocalizations.of(context).clinicBackup
              : _scheduleName.text.trim(),
          enabled: true,
          frequency: _frequency,
          timeOfDay: _timeOfDay.text.trim(),
          timezone: _timezone.text.trim().isEmpty
              ? 'UTC'
              : _timezone.text.trim(),
          retentionDays: int.tryParse(_retentionDays.text.trim()) ?? 30,
          includeAttachments: _includeAttachments,
          cloudEnabled: _cloudEnabled,
          cloudDisk: _cloudEnabled ? _cloudDisk.text.trim() : null,
        );
    if (!context.mounted) return;
    await AppToast.show(
      context,
      title: schedule == null
          ? AppLocalizations.of(context).scheduleFailed
          : AppLocalizations.of(context).scheduleSaved,
      message:
          schedule?.nextRunAt?.toLocal().toString() ??
          ref.read(backupActionControllerProvider).errorMessage,
      type: schedule == null ? AppToastType.error : AppToastType.success,
    );
  }

  Future<void> _processDue(BuildContext context) async {
    final processed = await ref
        .read(backupActionControllerProvider.notifier)
        .processDueSchedules();
    if (!context.mounted) return;
    await AppToast.show(
      context,
      title: processed == null
          ? AppLocalizations.of(context).processingFailed
          : AppLocalizations.of(context).schedulesProcessed,
      message: processed == null
          ? ref.read(backupActionControllerProvider).errorMessage
          : AppLocalizations.of(context).schedulesProcessedCount(processed),
      type: processed == null ? AppToastType.error : AppToastType.success,
    );
  }
}

class _ManualBackupCard extends StatelessWidget {
  const _ManualBackupCard({
    required this.includeAttachments,
    required this.cloudEnabled,
    required this.cloudDisk,
    required this.enabled,
    required this.onIncludeChanged,
    required this.onCloudChanged,
    required this.onRun,
  });

  final bool includeAttachments;
  final bool cloudEnabled;
  final TextEditingController cloudDisk;
  final bool enabled;
  final ValueChanged<bool> onIncludeChanged;
  final ValueChanged<bool> onCloudChanged;
  final VoidCallback onRun;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.manualBackup,
          style: FluentTheme.of(context).typography.bodyStrong,
        ),
        const SizedBox(height: AppSpacing.sm),
        ToggleSwitch(
          checked: includeAttachments,
          onChanged: enabled ? onIncludeChanged : null,
          content: Text(l10n.includeClinicalAttachments),
        ),
        ToggleSwitch(
          checked: cloudEnabled,
          onChanged: enabled ? onCloudChanged : null,
          content: Text(l10n.alsoCopyToCloudDisk),
        ),
        if (cloudEnabled) ...[
          const SizedBox(height: AppSpacing.xs),
          TextBox(controller: cloudDisk, enabled: enabled, placeholder: 's3'),
        ],
        const SizedBox(height: AppSpacing.md),
        AppButton.primary(
          label: l10n.runBackupNow,
          icon: FluentIcons.save,
          onPressed: enabled ? onRun : null,
        ),
      ],
    );
  }
}

class _ScheduleBackupCard extends StatelessWidget {
  const _ScheduleBackupCard({
    required this.nameController,
    required this.timeController,
    required this.timezoneController,
    required this.retentionController,
    required this.frequency,
    required this.includeAttachments,
    required this.cloudEnabled,
    required this.enabled,
    required this.onFrequencyChanged,
    required this.onSave,
    required this.onProcessDue,
  });

  final TextEditingController nameController;
  final TextEditingController timeController;
  final TextEditingController timezoneController;
  final TextEditingController retentionController;
  final String frequency;
  final bool includeAttachments;
  final bool cloudEnabled;
  final bool enabled;
  final ValueChanged<String> onFrequencyChanged;
  final VoidCallback onSave;
  final VoidCallback onProcessDue;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.scheduledBackup,
          style: FluentTheme.of(context).typography.bodyStrong,
        ),
        const SizedBox(height: AppSpacing.sm),
        TextBox(
          controller: nameController,
          enabled: enabled,
          placeholder: l10n.scheduleName,
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            SizedBox(
              width: 130,
              child: ComboBox<String>(
                value: frequency,
                isExpanded: true,
                onChanged: enabled && !cloudEnabled
                    ? (value) => onFrequencyChanged(value ?? 'daily')
                    : enabled
                    ? (value) => onFrequencyChanged(value ?? 'daily')
                    : null,
                items: [
                  ComboBoxItem(value: 'hourly', child: Text(l10n.hourly)),
                  ComboBoxItem(value: 'daily', child: Text(l10n.daily)),
                  ComboBoxItem(value: 'weekly', child: Text(l10n.weekly)),
                  ComboBoxItem(value: 'monthly', child: Text(l10n.monthly)),
                ],
              ),
            ),
            SizedBox(
              width: 90,
              child: TextBox(
                controller: timeController,
                enabled: enabled,
                placeholder: '02:00',
              ),
            ),
            SizedBox(
              width: 90,
              child: TextBox(
                controller: timezoneController,
                enabled: enabled,
                placeholder: 'UTC',
              ),
            ),
            SizedBox(
              width: 90,
              child: TextBox(
                controller: retentionController,
                enabled: enabled,
                placeholder: l10n.days,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          includeAttachments
              ? l10n.attachmentsIncludedScheduledBackups
              : l10n.attachmentFilesExcluded,
          style: FluentTheme.of(context).typography.caption,
        ),
        const SizedBox(height: AppSpacing.md),
        Wrap(
          spacing: AppSpacing.sm,
          children: [
            AppButton.secondary(
              label: l10n.saveSchedule,
              icon: FluentIcons.calendar,
              onPressed: enabled ? onSave : null,
            ),
            AppButton.outline(
              label: l10n.processDue,
              icon: FluentIcons.play,
              onPressed: enabled ? onProcessDue : null,
            ),
          ],
        ),
      ],
    );
  }
}

class _ScheduleSummary extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref
        .watch(backupSchedulesProvider)
        .when(
          loading: () => const ProgressRing(),
          error: (error, _) => InfoBar(
            title: Text(AppLocalizations.of(context).unableToLoadSchedules),
            content: Text(error.toString()),
            severity: InfoBarSeverity.error,
          ),
          data: (schedules) {
            if (schedules.isEmpty) {
              return InfoBar(
                title: Text(AppLocalizations.of(context).noScheduleConfigured),
                content: Text(
                  AppLocalizations.of(context).noScheduleConfiguredMessage,
                ),
                severity: InfoBarSeverity.info,
              );
            }
            final schedule = schedules.first;
            return InfoBar(
              title: Text(schedule.name),
              content: Text(
                '${schedule.frequency} at ${schedule.timeOfDay} ${schedule.timezone}. Next run: ${_formatDate(schedule.nextRunAt)}',
              ),
              severity: schedule.enabled
                  ? InfoBarSeverity.success
                  : InfoBarSeverity.warning,
            );
          },
        );
  }
}

class _BackupHistoryList extends ConsumerWidget {
  const _BackupHistoryList({required this.canManage, required this.canRestore});

  final bool canManage;
  final bool canRestore;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref
        .watch(backupHistoryProvider)
        .when(
          loading: () => const Center(child: ProgressRing()),
          error: (error, _) => AppEmptyState(
            title: AppLocalizations.of(context).unableToLoadBackupHistory,
            message: error.toString(),
            icon: FluentIcons.error,
          ),
          data: (runs) {
            if (runs.isEmpty) {
              return AppEmptyState(
                title: AppLocalizations.of(context).noBackupsYet,
                message: AppLocalizations.of(context).noBackupsMessage,
                icon: FluentIcons.save,
              );
            }
            return Column(
              children: [
                for (final run in runs.take(8))
                  _BackupRunRow(
                    run: run,
                    canManage: canManage,
                    canRestore: canRestore,
                  ),
              ],
            );
          },
        );
  }
}

class _BackupRunRow extends ConsumerWidget {
  const _BackupRunRow({
    required this.run,
    required this.canManage,
    required this.canRestore,
  });

  final BackupRunModel run;
  final bool canManage;
  final bool canRestore;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = FluentTheme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.sm),
        decoration: BoxDecoration(
          border: Border.all(color: theme.resources.cardStrokeColorDefault),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: AppSpacing.sm,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(run.filename ?? run.uuid),
                      AppStatusChip(
                        label: localizedCodeLabel(context, run.status),
                        tone: _backupTone(run.status),
                      ),
                      AppStatusChip(
                        label: localizedCodeLabel(context, run.type),
                        tone: AppStatusTone.info,
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${run.storageDisk} - ${run.sizeLabel} - ${_formatDate(run.completedAt ?? run.createdAt)}',
                    style: theme.typography.caption?.copyWith(
                      color: theme.resources.textFillColorSecondary,
                    ),
                  ),
                  if (run.errorMessage != null)
                    Text(
                      run.errorMessage!,
                      style: theme.typography.caption?.copyWith(
                        color: Colors.red,
                      ),
                    ),
                ],
              ),
            ),
            AppButton.outline(
              label: AppLocalizations.of(context).validate,
              icon: FluentIcons.check_mark,
              compact: true,
              onPressed: canManage ? () => _validate(context, ref) : null,
            ),
            const SizedBox(width: AppSpacing.xs),
            AppButton.danger(
              label: AppLocalizations.of(context).restore,
              icon: FluentIcons.history,
              compact: true,
              onPressed: canRestore && run.status == 'completed'
                  ? () => _restore(context, ref)
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _validate(BuildContext context, WidgetRef ref) async {
    final report = await ref
        .read(backupActionControllerProvider.notifier)
        .validate(run.uuid);
    if (!context.mounted) return;
    await AppToast.show(
      context,
      title: report?['valid'] == true
          ? AppLocalizations.of(context).backupValid
          : AppLocalizations.of(context).backupInvalid,
      message: report == null
          ? ref.read(backupActionControllerProvider).errorMessage
          : AppLocalizations.of(context).backupValidationSummary(
              report['row_count'] ?? 0,
              report['table_count'] ?? 0,
            ),
      type: report?['valid'] == true
          ? AppToastType.success
          : AppToastType.error,
    );
  }

  Future<void> _restore(BuildContext context, WidgetRef ref) async {
    final report = await ref
        .read(backupActionControllerProvider.notifier)
        .validate(run.uuid);
    if (!context.mounted) return;

    if (report?['valid'] != true) {
      await AppToast.show(
        context,
        title: AppLocalizations.of(context).restoreBlocked,
        message: report == null
            ? ref.read(backupActionControllerProvider).errorMessage
            : AppLocalizations.of(
                context,
              ).backupValidationFailedRestoreNotStarted,
        type: AppToastType.error,
      );
      return;
    }

    final confirmation = await _confirmRestore(context, report!);
    if (!context.mounted || confirmation == null) return;

    final restored = await ref
        .read(backupActionControllerProvider.notifier)
        .restore(
          run.uuid,
          mode: confirmation.mode,
          confirmationUuid: confirmation.confirmationUuid,
        );
    if (!context.mounted) return;
    await AppToast.show(
      context,
      title: restored == null
          ? AppLocalizations.of(context).restoreFailed
          : AppLocalizations.of(context).restoreQueued,
      message:
          restored?.status ??
          ref.read(backupActionControllerProvider).errorMessage,
      type: restored == null ? AppToastType.error : AppToastType.success,
    );
  }

  Future<_RestoreConfirmation?> _confirmRestore(
    BuildContext context,
    Map<String, dynamic> report,
  ) async {
    final controller = TextEditingController();
    var mode = 'merge';
    try {
      return await showDialog<_RestoreConfirmation>(
        context: context,
        builder: (dialogContext) {
          return StatefulBuilder(
            builder: (context, setState) {
              final confirmed = controller.text.trim() == run.uuid;
              final warnings = (report['warnings'] as List? ?? const [])
                  .map((item) => item.toString())
                  .toList();
              return ContentDialog(
                title: Text(AppLocalizations.of(context).confirmRestore),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppLocalizations.of(context).backupValidationPassed(
                        report['row_count'] ?? 0,
                        report['table_count'] ?? 0,
                      ),
                    ),
                    if (warnings.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.sm),
                      InfoBar(
                        title: Text(
                          AppLocalizations.of(context).validationWarnings,
                        ),
                        content: Text(warnings.join('\n')),
                        severity: InfoBarSeverity.warning,
                      ),
                    ],
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      AppLocalizations.of(
                        context,
                      ).typeBackupUuidToConfirmRestore,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    SelectableText(run.uuid),
                    const SizedBox(height: AppSpacing.xs),
                    TextBox(
                      controller: controller,
                      placeholder: AppLocalizations.of(context).backupUuid,
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    ComboBox<String>(
                      value: mode,
                      isExpanded: true,
                      items: [
                        ComboBoxItem(
                          value: 'merge',
                          child: Text(AppLocalizations.of(context).merge),
                        ),
                        ComboBoxItem(
                          value: 'replace',
                          child: Text(AppLocalizations.of(context).replace),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null) setState(() => mode = value);
                      },
                    ),
                  ],
                ),
                actions: [
                  Button(
                    child: Text(AppLocalizations.of(context).cancel),
                    onPressed: () => Navigator.pop(dialogContext),
                  ),
                  FilledButton(
                    onPressed: confirmed
                        ? () => Navigator.pop(
                            dialogContext,
                            _RestoreConfirmation(
                              mode: mode,
                              confirmationUuid: controller.text.trim(),
                            ),
                          )
                        : null,
                    child: Text(AppLocalizations.of(context).restore),
                  ),
                ],
              );
            },
          );
        },
      );
    } finally {
      controller.dispose();
    }
  }
}

class _RestoreConfirmation {
  const _RestoreConfirmation({
    required this.mode,
    required this.confirmationUuid,
  });

  final String mode;
  final String confirmationUuid;
}

class _CategoryHeader extends StatelessWidget {
  const _CategoryHeader({
    required this.category,
    required this.canManage,
    required this.count,
  });

  final String category;
  final bool canManage;
  final int count;

  @override
  Widget build(BuildContext context) {
    final theme = FluentTheme.of(context);
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: theme.accentColor.lightest.withValues(alpha: 0.3),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(_categoryIcon(category), color: theme.accentColor),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _categoryLabel(AppLocalizations.of(context), category),
                style: theme.typography.subtitle,
              ),
              Text(
                AppLocalizations.of(context).configurableSettingsCount(count),
                style: theme.typography.caption?.copyWith(
                  color: theme.resources.textFillColorSecondary,
                ),
              ),
            ],
          ),
        ),
        AppStatusChip(
          label: canManage
              ? AppLocalizations.of(context).editable
              : AppLocalizations.of(context).readOnly,
          tone: canManage ? AppStatusTone.success : AppStatusTone.warning,
        ),
      ],
    );
  }
}

class _SettingEditor extends StatelessWidget {
  const _SettingEditor({
    required this.setting,
    required this.draft,
    required this.definition,
    required this.enabled,
    required this.onChanged,
  });

  final EnterpriseSettingModel setting;
  final _SettingDraft draft;
  final SettingDefinitionModel? definition;
  final bool enabled;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = FluentTheme.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: theme.resources.cardStrokeColorDefault),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth > 760;
          final details = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: AppSpacing.sm,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    _settingLabel(context, setting),
                    style: theme.typography.bodyStrong,
                  ),
                  AppStatusChip(
                    label: _settingsMetaLabel(context, setting.scopeType),
                    tone: AppStatusTone.info,
                  ),
                  if (setting.syncStatus != 'synced')
                    AppStatusChip(
                      label: _settingsMetaLabel(context, setting.syncStatus),
                      tone: AppStatusTone.warning,
                    ),
                ],
              ),
              if (setting.description != null &&
                  setting.description!.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  _settingDescription(context, setting),
                  style: theme.typography.caption?.copyWith(
                    color: theme.resources.textFillColorSecondary,
                  ),
                ),
              ],
              const SizedBox(height: 4),
              Text(
                '${setting.category}.${setting.key}',
                style: theme.typography.caption?.copyWith(
                  color: theme.resources.textFillColorTertiary,
                ),
              ),
            ],
          );

          final editor = _ValueEditor(
            setting: setting,
            draft: draft,
            definition: definition,
            enabled: enabled && !setting.isSensitive,
            onChanged: onChanged,
          );

          if (!wide) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                details,
                const SizedBox(height: AppSpacing.md),
                editor,
                if (draft.errorText != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    draft.errorText!,
                    style: theme.typography.caption?.copyWith(
                      color: Colors.red,
                    ),
                  ),
                ],
              ],
            );
          }

          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: details),
              const SizedBox(width: AppSpacing.lg),
              SizedBox(
                width: 320,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    editor,
                    if (draft.errorText != null) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        draft.errorText!,
                        style: theme.typography.caption?.copyWith(
                          color: Colors.red,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ValueEditor extends StatelessWidget {
  const _ValueEditor({
    required this.setting,
    required this.draft,
    required this.definition,
    required this.enabled,
    required this.onChanged,
  });

  final EnterpriseSettingModel setting;
  final _SettingDraft draft;
  final SettingDefinitionModel? definition;
  final bool enabled;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    if (setting.category == 'theme' && setting.key == 'accent_color') {
      return _AccentColorPicker(
        value: draft.controller.text,
        enabled: enabled,
        onSelected: (value) {
          draft.controller.text = value;
          draft.changed = true;
          draft.errorText = null;
          onChanged();
        },
      );
    }

    if (setting.valueType == 'boolean') {
      return ToggleSwitch(
        checked: draft.boolValue,
        onChanged: enabled
            ? (value) {
                draft.boolValue = value;
                draft.changed = true;
                onChanged();
              }
            : null,
        content: Text(
          draft.boolValue
              ? AppLocalizations.of(context).enabled
              : AppLocalizations.of(context).disabled,
        ),
      );
    }

    if (setting.valueType == 'string' &&
        definition != null &&
        definition!.options.isNotEmpty) {
      final selected = draft.controller.text.trim().isEmpty
          ? null
          : draft.controller.text.trim();
      return ComboBox<String>(
        value: selected,
        isExpanded: true,
        placeholder: Text(setting.valueType),
        items: [
          for (final option in definition!.options.map(
            (item) => item.toString(),
          ))
            ComboBoxItem<String>(
              value: option,
              child: Text(_settingOptionLabel(context, setting, option)),
            ),
        ],
        onChanged: enabled
            ? (value) {
                draft.controller.text = value ?? '';
                draft.changed = true;
                draft.errorText = null;
                onChanged();
              }
            : null,
      );
    }

    return TextBox(
      enabled: enabled,
      controller: draft.controller,
      maxLines: setting.valueType == 'json' ? 5 : 1,
      placeholder: setting.valueType,
      onChanged: (_) {
        draft.changed = true;
        draft.errorText = null;
        onChanged();
      },
    );
  }
}

class _AccentColorPicker extends StatelessWidget {
  const _AccentColorPicker({
    required this.value,
    required this.enabled,
    required this.onSelected,
  });

  final String value;
  final bool enabled;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = FluentTheme.of(context);
    final normalized = _normalizeHex(value);
    return Wrap(
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xs,
      children: [
        for (final option in _accentColorOptions)
          Tooltip(
            message: option.label,
            child: Button(
              onPressed: enabled ? () => onSelected(option.hex) : null,
              style: ButtonStyle(
                padding: const WidgetStatePropertyAll(EdgeInsets.all(3)),
                shape: WidgetStatePropertyAll(
                  RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6),
                    side: BorderSide(
                      color: normalized == option.hex.toUpperCase()
                          ? theme.resources.textFillColorPrimary
                          : theme.resources.cardStrokeColorDefault,
                      width: normalized == option.hex.toUpperCase() ? 2 : 1,
                    ),
                  ),
                ),
              ),
              child: Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: _hexColor(option.hex),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _AccentColorOption {
  const _AccentColorOption(this.hex, this.label);

  final String hex;
  final String label;
}

const _accentColorOptions = [
  _AccentColorOption('#0067B8', 'Blue'),
  _AccentColorOption('#008575', 'Teal'),
  _AccentColorOption('#107C10', 'Green'),
  _AccentColorOption('#C239B3', 'Magenta'),
  _AccentColorOption('#D83B01', 'Orange'),
  _AccentColorOption('#A4262C', 'Red'),
  _AccentColorOption('#5C2D91', 'Purple'),
  _AccentColorOption('#68768A', 'Slate'),
];

String _normalizeHex(String value) {
  final text = value.trim();
  if (text.isEmpty) return '';
  return (text.startsWith('#') ? text : '#$text').toUpperCase();
}

Color _hexColor(String value) {
  final normalized = value.replaceFirst('#', '');
  final parsed = int.tryParse(normalized, radix: 16) ?? 0x0067B8;
  return Color(0xff000000 | parsed);
}

class _SettingDraft {
  _SettingDraft(EnterpriseSettingModel setting)
    : controller = TextEditingController(text: _textValue(setting)),
      boolValue = setting.value == true,
      valueType = setting.valueType;

  final TextEditingController controller;
  final String valueType;
  bool boolValue;
  bool changed = false;
  String? errorText;

  void dispose() {
    controller.dispose();
  }

  Object? toValue() {
    if (valueType == 'boolean') return boolValue;

    final text = controller.text.trim();
    if (valueType == 'integer') return int.tryParse(text) ?? 0;
    if (valueType == 'number') return double.tryParse(text) ?? 0;
    if (valueType == 'json') {
      if (text.isEmpty) return null;
      try {
        return jsonDecode(text);
      } catch (_) {
        return text;
      }
    }

    return text;
  }

  String? validate(
    EnterpriseSettingModel setting,
    SettingDefinitionModel? definition,
    AppLocalizations l10n,
  ) {
    if (valueType == 'boolean') return null;

    final text = controller.text.trim();
    if (valueType == 'integer') {
      final value = int.tryParse(text);
      if (value == null) return l10n.enterWholeNumber;
      return _validateRange(value, definition, l10n);
    }
    if (valueType == 'number') {
      final value = double.tryParse(text);
      if (value == null) return l10n.enterValidNumber;
      return _validateRange(value, definition, l10n);
    }
    if (valueType == 'json' && text.isNotEmpty) {
      try {
        jsonDecode(text);
      } catch (_) {
        return l10n.enterValidJson;
      }
    }
    if (definition != null && definition.options.isNotEmpty) {
      final options = definition.options.map((item) => item.toString()).toSet();
      if (!options.contains(text)) {
        return l10n.chooseAvailableOption;
      }
    }
    if (definition?.pattern != null) {
      final pattern = RegExp(definition!.pattern!);
      if (!pattern.hasMatch(text)) {
        return l10n.useRequiredFormat(setting.label.toLowerCase());
      }
    }
    return null;
  }

  String? _validateRange(
    num value,
    SettingDefinitionModel? definition,
    AppLocalizations l10n,
  ) {
    if (definition?.min != null && value < definition!.min!) {
      return l10n.valueAtLeast(definition.min!);
    }
    if (definition?.max != null && value > definition!.max!) {
      return l10n.valueAtMost(definition.max!);
    }
    return null;
  }

  static String _textValue(EnterpriseSettingModel setting) {
    final value = setting.value;
    if (value == null) return '';
    if (value is Map || value is List) {
      return const JsonEncoder.withIndent('  ').convert(value);
    }
    return value.toString();
  }
}

String _settingLabel(BuildContext context, EnterpriseSettingModel setting) {
  if (AppLocalizations.of(context).localeName != 'ar') return setting.label;
  return _settingLabelAr['${setting.category}.${setting.key}'] ??
      _settingLabelAr[setting.key] ??
      setting.label;
}

String _settingDescription(
  BuildContext context,
  EnterpriseSettingModel setting,
) {
  if (AppLocalizations.of(context).localeName != 'ar') {
    return setting.description ?? '';
  }
  return _settingDescriptionAr['${setting.category}.${setting.key}'] ??
      setting.description ??
      '';
}

String _settingOptionLabel(
  BuildContext context,
  EnterpriseSettingModel setting,
  String option,
) {
  if (AppLocalizations.of(context).localeName != 'ar') return option;
  return _settingOptionAr[option] ?? option;
}

String _settingsMetaLabel(BuildContext context, String value) {
  if (AppLocalizations.of(context).localeName != 'ar') return value;
  return _settingMetaAr[value] ?? value;
}

const _settingLabelAr = {
  'clinic.clinic_name': 'اسم العيادة',
  'clinic.legal_name': 'الاسم القانوني',
  'clinic.phone': 'هاتف العيادة',
  'clinic.email': 'بريد العيادة',
  'clinic.address': 'العنوان',
  'clinic.tax_number': 'الرقم الضريبي',
  'clinic.default_currency': 'العملة الافتراضية',
  'branch.branch_name': 'اسم الفرع',
  'branch.phone': 'هاتف الفرع',
  'branch.address': 'عنوان الفرع',
  'branch.chair_count': 'عدد الكراسي',
  'branch.invoice_prefix': 'بادئة الفاتورة',
  'theme.theme_mode': 'وضع المظهر',
  'theme.accent_color': 'لون الواجهة',
  'theme.compact_mode': 'الوضع المضغوط',
  'theme.high_contrast': 'تباين عال',
  'printer.invoice_printer_name': 'طابعة الفواتير',
  'printer.receipt_printer_name': 'طابعة الإيصالات',
  'printer.paper_size': 'حجم الورق',
  'printer.copies': 'عدد النسخ',
  'printer.silent_printing': 'طباعة صامتة',
  'notifications.appointment_reminder_minutes': 'تذكير الموعد',
  'notifications.inventory_alerts_enabled': 'تنبيهات المخزون',
  'notifications.lab_alerts_enabled': 'تنبيهات المختبر',
  'notifications.payment_alerts_enabled': 'تنبيهات الدفع',
  'backup.backup_enabled': 'تفعيل النسخ الاحتياطي',
  'backup.backup_frequency': 'تكرار النسخ الاحتياطي',
  'backup.retention_days': 'مدة الاحتفاظ بالأيام',
  'backup.include_attachments': 'تضمين المرفقات',
  'localization.locale': 'اللغة',
  'localization.timezone': 'المنطقة الزمنية',
  'localization.date_format': 'تنسيق التاريخ',
  'localization.time_format': 'تنسيق الوقت',
  'security.session_timeout_minutes': 'مهلة الجلسة بالدقائق',
  'security.password_min_length': 'الحد الأدنى لطول كلمة المرور',
  'security.require_2fa': 'طلب التحقق الثنائي',
};

const _settingDescriptionAr = {
  'clinic.clinic_name': 'اسم العيادة الظاهر للمرضى وفي الواجهة.',
  'clinic.legal_name': 'الاسم التجاري المستخدم في المستندات الرسمية.',
  'clinic.phone': 'رقم الهاتف الرئيسي للمرضى.',
  'clinic.email': 'البريد الإلكتروني الرئيسي للعيادة.',
  'clinic.address': 'العنوان المستخدم في الفواتير والتصديرات.',
  'clinic.tax_number': 'رقم التسجيل الضريبي للفواتير.',
  'clinic.default_currency': 'عملة المحاسبة الافتراضية.',
  'branch.branch_name': 'الاسم التشغيلي للفرع الحالي.',
  'branch.phone': 'هاتف الفرع للمواعيد والاستقبال.',
  'branch.address': 'عنوان الفرع للتقارير التشغيلية.',
  'branch.chair_count': 'عدد كراسي الأسنان الفعالة.',
  'branch.invoice_prefix': 'بادئة ترقيم فواتير الفرع.',
  'theme.theme_mode': 'المظهر المفضل للواجهة.',
  'theme.accent_color': 'لون التمييز المستخدم في أزرار وعناصر الواجهة.',
  'theme.compact_mode': 'استخدام مسافات أقل في الشاشات التشغيلية.',
  'theme.high_contrast': 'زيادة وضوح التباين لمحطات العمل السريرية.',
  'printer.invoice_printer_name': 'الطابعة الافتراضية للفواتير.',
  'printer.receipt_printer_name': 'الطابعة الافتراضية للإيصالات.',
  'printer.paper_size': 'حجم الورق الافتراضي للمستندات.',
  'printer.copies': 'عدد النسخ الافتراضي عند الطباعة.',
  'printer.silent_printing':
      'السماح للطابعات الموثوقة بالطباعة دون نافذة تأكيد.',
  'notifications.appointment_reminder_minutes':
      'عدد الدقائق قبل الموعد لإنشاء التذكير.',
  'notifications.inventory_alerts_enabled':
      'إنشاء تنبيهات نقص وانتهاء المخزون.',
  'notifications.lab_alerts_enabled':
      'إنشاء تنبيهات أعمال المختبر المستحقة والمتأخرة.',
  'notifications.payment_alerts_enabled':
      'إنشاء تنبيهات المدفوعات المستحقة والمتأخرة.',
  'backup.backup_enabled': 'تفعيل جدولة النسخ الاحتياطي.',
  'backup.backup_frequency': 'جدول النسخ الاحتياطي المفضل.',
  'backup.retention_days': 'عدد الأيام للاحتفاظ بالنسخ الاحتياطية.',
  'backup.include_attachments': 'تضمين الملفات السريرية ضمن النسخ الاحتياطي.',
  'localization.locale': 'لغة وتنسيق العيادة الافتراضي.',
  'localization.timezone': 'المنطقة الزمنية الافتراضية للعيادة.',
  'localization.date_format': 'تنسيق عرض التاريخ الافتراضي.',
  'localization.time_format': 'تنسيق عرض الوقت الافتراضي.',
};

const _settingOptionAr = {
  'system': 'حسب النظام',
  'light': 'نهاري',
  'dark': 'ليلي',
  'en': 'الإنجليزية',
  'ar': 'العربية',
  'daily': 'يومي',
  'weekly': 'أسبوعي',
  'monthly': 'شهري',
  'A4': 'A4',
  'A5': 'A5',
  'Letter': 'Letter',
  'Receipt-80mm': 'إيصال 80 مم',
};

const _settingMetaAr = {
  'clinic': 'العيادة',
  'branch': 'الفرع',
  'user': 'المستخدم',
  'synced': 'متزامن',
  'pending': 'معلق',
  'pending_create': 'إنشاء معلق',
  'pending_update': 'تعديل معلق',
  'conflict': 'تعارض',
  'failed': 'فشل',
};

String _categoryLabel(AppLocalizations l10n, String category) {
  return switch (category) {
    'clinic' => l10n.clinicSettings,
    'billing' => l10n.billingSettings,
    'branch' => l10n.branchSettings,
    'theme' => l10n.themeSettings,
    'printer' => l10n.printerSettings,
    'notifications' => l10n.notificationSettings,
    'backup' => l10n.backupSettings,
    'localization' => l10n.localizationSettings,
    'security' => l10n.securitySettings,
    'user_preferences' => l10n.userPreferences,
    _ => category,
  };
}

IconData _categoryIcon(String category) {
  return switch (category) {
    'clinic' => FluentIcons.medical,
    'billing' => FluentIcons.money,
    'branch' => FluentIcons.branch_compare,
    'theme' => FluentIcons.settings,
    'printer' => FluentIcons.print,
    'notifications' => FluentIcons.ringer,
    'backup' => FluentIcons.save,
    'localization' => FluentIcons.settings,
    'security' => FluentIcons.security_group,
    'user_preferences' => FluentIcons.contact_card,
    _ => FluentIcons.settings,
  };
}

String _formatDate(DateTime? value) {
  if (value == null) return '-';
  final local = value.toLocal();
  final month = local.month.toString().padLeft(2, '0');
  final day = local.day.toString().padLeft(2, '0');
  final hour = local.hour.toString().padLeft(2, '0');
  final minute = local.minute.toString().padLeft(2, '0');
  return '${local.year}-$month-$day $hour:$minute';
}

AppStatusTone _backupTone(String status) {
  return switch (status) {
    'completed' => AppStatusTone.success,
    'failed' => AppStatusTone.danger,
    'running' => AppStatusTone.info,
    'queued' => AppStatusTone.warning,
    _ => AppStatusTone.neutral,
  };
}
