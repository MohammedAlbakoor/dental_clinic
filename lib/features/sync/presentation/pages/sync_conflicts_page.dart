import 'dart:convert';

import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/sync/sync_conflict.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/app_empty_state.dart';
import '../../../../shared/widgets/app_status_chip.dart';
import '../providers/sync_conflict_providers.dart';

enum _FieldChoice { local, server, custom }

class SyncConflictsPage extends ConsumerStatefulWidget {
  const SyncConflictsPage({super.key});

  @override
  ConsumerState<SyncConflictsPage> createState() => _SyncConflictsPageState();
}

class _SyncConflictsPageState extends ConsumerState<SyncConflictsPage> {
  String? _selectedUuid;
  final Map<String, _FieldChoice> _choices = {};
  final Map<String, TextEditingController> _controllers = {};
  final _noteController = TextEditingController();

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final conflicts = ref.watch(openSyncConflictsProvider);
    final resolution = ref.watch(syncConflictResolutionControllerProvider);

    return ScaffoldPage(
      header: PageHeader(
        title: Text(AppLocalizations.of(context).syncConflicts),
      ),
      content: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: conflicts.when(
          loading: () => const Center(child: ProgressRing()),
          error: (error, _) => AppEmptyState(
            icon: FluentIcons.sync_error,
            title: AppLocalizations.of(context).unableToLoadConflicts,
            message: error.toString(),
          ),
          data: (items) {
            if (items.isEmpty) {
              return AppEmptyState(
                icon: FluentIcons.check_mark,
                title: AppLocalizations.of(context).noSyncConflictsTitle,
                message: AppLocalizations.of(context).noSyncConflictsMessage,
              );
            }

            final selected = _selectedConflict(items);
            final auditLogs = ref.watch(
              syncConflictAuditProvider(selected.uuid),
            );
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 320,
                  child: _ConflictList(
                    conflicts: items,
                    selectedUuid: selected.uuid,
                    onSelected: (conflict) {
                      setState(() {
                        _selectedUuid = conflict.uuid;
                        _resetManualState();
                      });
                    },
                  ),
                ),
                const SizedBox(width: AppSpacing.lg),
                Expanded(
                  child: _ConflictDetails(
                    conflict: selected,
                    auditLogs: auditLogs,
                    choices: _choices,
                    controllers: _controllers,
                    noteController: _noteController,
                    isSaving: resolution.isLoading,
                    onChanged: () => setState(() {}),
                    onResolve: _resolve,
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  SyncConflict _selectedConflict(List<SyncConflict> conflicts) {
    final selected = conflicts.where((item) => item.uuid == _selectedUuid);
    if (selected.isNotEmpty) {
      return selected.first;
    }
    _selectedUuid = conflicts.first.uuid;
    return conflicts.first;
  }

  void _resetManualState() {
    _choices.clear();
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    _controllers.clear();
    _noteController.clear();
  }

  Future<void> _resolve(
    SyncConflict conflict,
    SyncConflictResolutionStrategy strategy,
  ) async {
    final manualValues = strategy == SyncConflictResolutionStrategy.manualMerge
        ? _mergedPayload(conflict)
        : null;
    await ref
        .read(syncConflictResolutionControllerProvider.notifier)
        .resolve(
          conflict: conflict,
          strategy: strategy,
          manualValues: manualValues,
          note: _noteController.text.trim().isEmpty
              ? null
              : _noteController.text.trim(),
        );
    if (mounted) {
      setState(_resetManualState);
    }
  }

  Map<String, dynamic> _mergedPayload(SyncConflict conflict) {
    final merged = Map<String, dynamic>.from(conflict.serverPayload);
    for (final diff in conflict.fieldDiffs) {
      final choice = _choices[diff.field] ?? _FieldChoice.server;
      merged[diff.field] = switch (choice) {
        _FieldChoice.local => diff.localValue,
        _FieldChoice.server => diff.serverValue,
        _FieldChoice.custom => _decodeController(diff.field),
      };
    }
    merged['uuid'] = conflict.entityUuid;
    merged['sync_version'] = conflict.serverVersion;
    return merged;
  }

  Object? _decodeController(String field) {
    final raw = _controllers[field]?.text.trim() ?? '';
    if (raw.isEmpty) {
      return null;
    }
    try {
      return jsonDecode(raw);
    } catch (_) {
      return raw;
    }
  }
}

class _ConflictList extends StatelessWidget {
  const _ConflictList({
    required this.conflicts,
    required this.selectedUuid,
    required this.onSelected,
  });

  final List<SyncConflict> conflicts;
  final String selectedUuid;
  final ValueChanged<SyncConflict> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = FluentTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppLocalizations.of(context).openConflicts,
          style: theme.typography.subtitle,
        ),
        const SizedBox(height: AppSpacing.sm),
        Expanded(
          child: ListView.separated(
            itemBuilder: (context, index) {
              final conflict = conflicts[index];
              final selected = conflict.uuid == selectedUuid;
              return Button(
                style: ButtonStyle(
                  padding: const WidgetStatePropertyAll(
                    EdgeInsets.all(AppSpacing.md),
                  ),
                  backgroundColor: WidgetStatePropertyAll(
                    selected
                        ? theme.accentColor.lightest.withValues(alpha: 0.3)
                        : theme.cardColor,
                  ),
                  shape: WidgetStatePropertyAll(
                    RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadii.md),
                    ),
                  ),
                ),
                onPressed: () => onSelected(conflict),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _entityLabel(context, conflict.entityTable),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.typography.bodyStrong,
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        _syncText(
                          context,
                          'Change waiting for review',
                          'تغيير يحتاج مراجعة',
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.typography.caption,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      AppStatusChip(
                        label: AppLocalizations.of(
                          context,
                        ).fieldsCount(conflict.fieldDiffs.length),
                        icon: FluentIcons.branch_compare,
                        tone: AppStatusTone.warning,
                      ),
                    ],
                  ),
                ),
              );
            },
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
            itemCount: conflicts.length,
          ),
        ),
      ],
    );
  }
}

class _ConflictDetails extends StatelessWidget {
  const _ConflictDetails({
    required this.conflict,
    required this.auditLogs,
    required this.choices,
    required this.controllers,
    required this.noteController,
    required this.isSaving,
    required this.onChanged,
    required this.onResolve,
  });

  final SyncConflict conflict;
  final AsyncValue<List<SyncConflictAuditLog>> auditLogs;
  final Map<String, _FieldChoice> choices;
  final Map<String, TextEditingController> controllers;
  final TextEditingController noteController;
  final bool isSaving;
  final VoidCallback onChanged;
  final Future<void> Function(
    SyncConflict conflict,
    SyncConflictResolutionStrategy strategy,
  )
  onResolve;

  @override
  Widget build(BuildContext context) {
    final theme = FluentTheme.of(context);
    final diffs = conflict.fieldDiffs;
    final visibleDiffs = _visibleDiffs(diffs);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppCard(
          hoverable: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _syncText(
                            context,
                            'Choose which information to keep',
                            'اختر المعلومات التي تريد حفظها',
                          ),
                          style: theme.typography.subtitle,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          _syncText(
                            context,
                            'This record was changed here and on the server. Choose local for your device changes, or server for the latest saved clinic data.',
                            'تم تعديل هذا السجل على هذا الجهاز وعلى الخادم. اختر المحلي لحفظ تعديل هذا الجهاز، أو الخادم للاحتفاظ بآخر بيانات محفوظة في العيادة.',
                          ),
                          style: theme.typography.caption,
                        ),
                      ],
                    ),
                  ),
                  AppStatusChip(
                    label: _entityLabel(context, conflict.entityTable),
                    icon: FluentIcons.database,
                    tone: AppStatusTone.warning,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  AppStatusChip(
                    label: _versionLabel(context, conflict),
                    icon: FluentIcons.git_graph,
                    tone: AppStatusTone.info,
                  ),
                  Button(
                    onPressed: isSaving
                        ? null
                        : () {
                            for (final diff in visibleDiffs) {
                              choices[diff.field] = _FieldChoice.local;
                            }
                            onChanged();
                          },
                    child: Text(
                      _syncText(
                        context,
                        'Choose all local',
                        'اختيار كل المحلي',
                      ),
                    ),
                  ),
                  Button(
                    onPressed: isSaving
                        ? null
                        : () {
                            for (final diff in visibleDiffs) {
                              choices[diff.field] = _FieldChoice.server;
                            }
                            onChanged();
                          },
                    child: Text(
                      _syncText(
                        context,
                        'Choose all server',
                        'اختيار كل الخادم',
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Expanded(
          child: visibleDiffs.isEmpty
              ? AppEmptyState(
                  icon: FluentIcons.branch_compare,
                  title: _syncText(
                    context,
                    'No visible field differences',
                    'لا توجد فروقات واضحة في الحقول',
                  ),
                  message: _syncText(
                    context,
                    'Only technical synchronization fields changed. Keeping the server copy is usually the right choice.',
                    'التغيير الموجود يخص حقول المزامنة التقنية فقط. غالباً الأفضل الاحتفاظ بنسخة الخادم.',
                  ),
                )
              : ListView.separated(
                  itemBuilder: (context, index) {
                    final diff = visibleDiffs[index];
                    return _FieldDiffRow(
                      diff: diff,
                      choice: choices[diff.field] ?? _FieldChoice.server,
                      controller: controllers.putIfAbsent(
                        diff.field,
                        () => TextEditingController(
                          text: _stringify(diff.serverValue),
                        ),
                      ),
                      onChoiceChanged: (choice) {
                        choices[diff.field] = choice;
                        onChanged();
                      },
                    );
                  },
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.sm),
                  itemCount: visibleDiffs.length,
                ),
        ),
        if (diffs.length != visibleDiffs.length) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            _syncText(
              context,
              'Technical sync fields are hidden to keep this decision simple.',
              'تم إخفاء حقول المزامنة التقنية لتسهيل القرار.',
            ),
            style: theme.typography.caption,
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        _AuditTrail(logs: auditLogs),
        const SizedBox(height: AppSpacing.md),
        TextBox(
          controller: noteController,
          placeholder: _syncText(
            context,
            'Optional note about this decision',
            'ملاحظة اختيارية عن سبب هذا القرار',
          ),
          maxLines: 2,
        ),
        const SizedBox(height: AppSpacing.md),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            AppButton.primary(
              label: _syncText(
                context,
                'Save my choices and sync',
                'حفظ اختياراتي والمزامنة',
              ),
              icon: FluentIcons.merge,
              onPressed: isSaving
                  ? null
                  : () => onResolve(
                      conflict,
                      SyncConflictResolutionStrategy.manualMerge,
                    ),
            ),
            AppButton.secondary(
              label: _syncText(
                context,
                'Keep all local changes',
                'حفظ كل تعديلاتي المحلية',
              ),
              icon: FluentIcons.upload,
              onPressed: isSaving
                  ? null
                  : () => onResolve(
                      conflict,
                      SyncConflictResolutionStrategy.localWins,
                    ),
            ),
            AppButton.outline(
              label: _syncText(
                context,
                'Keep server copy',
                'الاحتفاظ بنسخة الخادم',
              ),
              icon: FluentIcons.download,
              onPressed: isSaving
                  ? null
                  : () => onResolve(
                      conflict,
                      SyncConflictResolutionStrategy.serverWins,
                    ),
            ),
            if (isSaving) const ProgressRing(),
          ],
        ),
      ],
    );
  }

  static List<SyncConflictFieldDiff> _visibleDiffs(
    List<SyncConflictFieldDiff> diffs,
  ) {
    final visible = diffs
        .where((diff) => !_technicalFields.contains(diff.field))
        .toList();
    return visible.isEmpty ? diffs : visible;
  }

  static String _stringify(Object? value) {
    if (value == null) {
      return '';
    }
    if (value is String) {
      return value;
    }
    return const JsonEncoder.withIndent('  ').convert(value);
  }
}

class _AuditTrail extends StatelessWidget {
  const _AuditTrail({required this.logs});

  final AsyncValue<List<SyncConflictAuditLog>> logs;

  @override
  Widget build(BuildContext context) {
    final theme = FluentTheme.of(context);
    return Container(
      constraints: const BoxConstraints(minHeight: 76, maxHeight: 116),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: theme.cardColor,
        border: Border.all(color: theme.resources.cardStrokeColorDefault),
        borderRadius: BorderRadius.circular(AppRadii.md),
      ),
      child: logs.when(
        loading: () => const Center(child: ProgressRing()),
        error: (error, _) => Text(
          error.toString(),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: theme.typography.caption,
        ),
        data: (items) {
          if (items.isEmpty) {
            return Text(
              AppLocalizations.of(context).noAuditEntries,
              style: theme.typography.caption,
            );
          }

          return ListView.separated(
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.xs),
            itemBuilder: (context, index) {
              final log = items[index];
              return Row(
                children: [
                  Icon(FluentIcons.history, size: 14),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      [
                        log.action,
                        if (log.strategy != null) log.strategy,
                        if (log.note != null && log.note!.isNotEmpty) log.note,
                      ].join(' - '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.typography.caption,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    log.createdAt.toIso8601String(),
                    style: theme.typography.caption,
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _FieldDiffRow extends StatelessWidget {
  const _FieldDiffRow({
    required this.diff,
    required this.choice,
    required this.controller,
    required this.onChoiceChanged,
  });

  final SyncConflictFieldDiff diff;
  final _FieldChoice choice;
  final TextEditingController controller;
  final ValueChanged<_FieldChoice> onChoiceChanged;

  @override
  Widget build(BuildContext context) {
    final theme = FluentTheme.of(context);
    final fieldLabel = _fieldLabel(context, diff.field);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: theme.cardColor,
        border: Border.all(color: theme.resources.cardStrokeColorDefault),
        borderRadius: BorderRadius.circular(AppRadii.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(fieldLabel, style: theme.typography.bodyStrong),
                    if (fieldLabel != diff.field)
                      Text(diff.field, style: theme.typography.caption),
                  ],
                ),
              ),
              if (diff.trueConflict)
                AppStatusChip(
                  label: _syncText(
                    context,
                    'Changed in both places',
                    'تغيرت في المكانين',
                  ),
                  icon: FluentIcons.warning,
                  tone: AppStatusTone.danger,
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _ValuePanel(
                  label: _syncText(context, 'This device', 'هذا الجهاز'),
                  helpText: _syncText(
                    context,
                    'Keep the value entered locally.',
                    'احفظ القيمة التي أدخلها المستخدم على هذا الجهاز.',
                  ),
                  value: diff.localValue,
                  selected: choice == _FieldChoice.local,
                  color: AppColors.warning,
                  onUse: () => onChoiceChanged(_FieldChoice.local),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _ValuePanel(
                  label: _syncText(context, 'Server', 'الخادم'),
                  helpText: _syncText(
                    context,
                    'Keep the latest value already saved on the server.',
                    'احتفظ بآخر قيمة محفوظة على الخادم.',
                  ),
                  value: diff.serverValue,
                  selected: choice == _FieldChoice.server,
                  color: theme.accentColor,
                  onUse: () => onChoiceChanged(_FieldChoice.server),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          ToggleSwitch(
            checked: choice == _FieldChoice.custom,
            content: Text(
              _syncText(
                context,
                'Write a custom value instead',
                'كتابة قيمة مخصصة بدلاً من الاثنين',
              ),
            ),
            onChanged: (checked) {
              onChoiceChanged(
                checked ? _FieldChoice.custom : _FieldChoice.server,
              );
            },
          ),
          if (choice == _FieldChoice.custom) ...[
            const SizedBox(height: AppSpacing.sm),
            TextBox(
              controller: controller,
              maxLines: 3,
              placeholder: _syncText(
                context,
                'Enter the final value to save',
                'أدخل القيمة النهائية التي تريد حفظها',
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ValuePanel extends StatelessWidget {
  const _ValuePanel({
    required this.label,
    required this.helpText,
    required this.value,
    required this.selected,
    required this.color,
    required this.onUse,
  });

  final String label;
  final String helpText;
  final Object? value;
  final bool selected;
  final Color color;
  final VoidCallback onUse;

  @override
  Widget build(BuildContext context) {
    final theme = FluentTheme.of(context);
    return Container(
      constraints: const BoxConstraints(minHeight: 112),
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: selected ? color.withValues(alpha: 0.12) : theme.cardColor,
        border: Border.all(
          color: selected ? color : theme.resources.cardStrokeColorDefault,
        ),
        borderRadius: BorderRadius.circular(AppRadii.sm),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(label, style: theme.typography.bodyStrong)),
              Button(
                onPressed: onUse,
                child: Text(
                  selected
                      ? _syncText(context, 'Selected', 'مختار')
                      : _syncText(context, 'Choose', 'اختيار'),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(helpText, style: theme.typography.caption),
          const SizedBox(height: AppSpacing.sm),
          SelectableText(
            _valueText(context, value),
            style: theme.typography.body,
          ),
        ],
      ),
    );
  }
}

String _syncText(BuildContext context, String en, String ar) {
  return Localizations.localeOf(context).languageCode == 'ar' ? ar : en;
}

String _versionLabel(BuildContext context, SyncConflict conflict) {
  return _syncText(
    context,
    'This device v${conflict.localVersion} / Server v${conflict.serverVersion}',
    'هذا الجهاز نسخة ${conflict.localVersion} / الخادم نسخة ${conflict.serverVersion}',
  );
}

String _entityLabel(BuildContext context, String table) {
  final key = _normalize(table);
  if (Localizations.localeOf(context).languageCode != 'ar') {
    return _titleCase(table);
  }
  return _entityLabelsAr[key] ?? _titleCase(table);
}

String _fieldLabel(BuildContext context, String field) {
  final key = _normalize(field);
  if (Localizations.localeOf(context).languageCode != 'ar') {
    return _titleCase(field);
  }
  return _fieldLabelsAr[key] ?? _titleCase(field);
}

String _valueText(BuildContext context, Object? value) {
  if (value == null) {
    return _syncText(context, 'Empty', 'فارغ');
  }
  if (value is bool) {
    return value
        ? _syncText(context, 'Yes', 'نعم')
        : _syncText(context, 'No', 'لا');
  }
  if (value is num) {
    return value.toString();
  }
  if (value is String) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      return _syncText(context, 'Empty', 'فارغ');
    }
    final date = DateTime.tryParse(trimmed);
    if (date != null) {
      return _dateTime(date);
    }
    return trimmed;
  }
  if (value is List) {
    if (value.isEmpty) {
      return _syncText(context, 'Empty list', 'قائمة فارغة');
    }
    return value.map((item) => _valueText(context, item)).join('\n');
  }
  if (value is Map) {
    if (value.isEmpty) {
      return _syncText(context, 'No details', 'لا توجد تفاصيل');
    }
    return value.entries
        .map(
          (entry) =>
              '${_fieldLabel(context, entry.key.toString())}: ${_valueText(context, entry.value)}',
        )
        .join('\n');
  }
  return value.toString();
}

String _dateTime(DateTime date) {
  final local = date.toLocal();
  return '${local.year}-${local.month.toString().padLeft(2, '0')}-${local.day.toString().padLeft(2, '0')} '
      '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
}

String _normalize(String value) {
  return value
      .trim()
      .toLowerCase()
      .replaceAll('-', '_')
      .replaceAll('.', '_')
      .replaceAll(RegExp(r'\s+'), '_');
}

String _titleCase(String value) {
  final words = value
      .replaceAll('_', ' ')
      .replaceAll('.', ' ')
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty);
  return words
      .map((word) => word[0].toUpperCase() + word.substring(1).toLowerCase())
      .join(' ');
}

const _technicalFields = {
  'id',
  'uuid',
  'local_id',
  'server_id',
  'sync_status',
  'sync_version',
  'version',
  'conflict_payload',
  'created_at',
  'updated_at',
  'deleted_at',
  'last_synced_at',
};

const _entityLabelsAr = {
  'patients': 'مريض',
  'appointments': 'موعد',
  'visits': 'زيارة',
  'dental_chart_items': 'مخطط الأسنان',
  'treatment_plans': 'خطة علاج',
  'invoices': 'فاتورة',
  'invoice_items': 'بند فاتورة',
  'payments': 'دفعة',
  'inventory_items': 'صنف مخزون',
  'purchases': 'شراء',
  'suppliers': 'مورد',
  'assets': 'أصل',
  'settings': 'إعداد',
};

const _fieldLabelsAr = {
  'name': 'الاسم',
  'first_name': 'الاسم الأول',
  'last_name': 'اسم العائلة',
  'full_name': 'الاسم الكامل',
  'title': 'العنوان',
  'description': 'الوصف',
  'notes': 'ملاحظات',
  'internal_notes': 'ملاحظات داخلية',
  'status': 'الحالة',
  'phone': 'الهاتف',
  'mobile': 'الجوال',
  'email': 'البريد الإلكتروني',
  'address': 'العنوان',
  'gender': 'الجنس',
  'birth_date': 'تاريخ الميلاد',
  'date_of_birth': 'تاريخ الميلاد',
  'file_number': 'رقم الملف',
  'patient_id': 'المريض',
  'patient_uuid': 'المريض',
  'patient_name': 'اسم المريض',
  'doctor_id': 'الطبيب',
  'doctor_uuid': 'الطبيب',
  'doctor_name': 'اسم الطبيب',
  'branch_id': 'الفرع',
  'branch_uuid': 'الفرع',
  'chair_id': 'الكرسي',
  'appointment_type': 'نوع الموعد',
  'start_at': 'وقت البداية',
  'end_at': 'وقت النهاية',
  'scheduled_at': 'موعد الجدولة',
  'confirmed_at': 'وقت التأكيد',
  'cancelled_at': 'وقت الإلغاء',
  'cancellation_reason': 'سبب الإلغاء',
  'visit_date': 'تاريخ الزيارة',
  'diagnosis': 'التشخيص',
  'treatment_done': 'العلاج المنفذ',
  'treatment_code': 'الإجراء العلاجي',
  'service_id': 'الخدمة',
  'service_uuid': 'الخدمة',
  'service_name': 'اسم الخدمة',
  'tooth_number': 'رقم السن',
  'tooth_numbers': 'أرقام الأسنان',
  'surface': 'سطح السن',
  'surfaces': 'أسطح السن',
  'condition_code': 'حالة السن',
  'condition_label': 'وصف الحالة',
  'severity': 'الشدة',
  'invoice_number': 'رقم الفاتورة',
  'invoice_date': 'تاريخ الفاتورة',
  'due_date': 'تاريخ الاستحقاق',
  'subtotal': 'الإجمالي الفرعي',
  'discount': 'الخصم',
  'discount_amount': 'مبلغ الخصم',
  'tax': 'الضريبة',
  'tax_amount': 'مبلغ الضريبة',
  'total': 'الإجمالي',
  'paid_amount': 'المبلغ المدفوع',
  'remaining_amount': 'المبلغ المتبقي',
  'amount': 'المبلغ',
  'payment_method': 'طريقة الدفع',
  'payment_date': 'تاريخ الدفع',
  'quantity': 'الكمية',
  'unit': 'الوحدة',
  'unit_price': 'سعر الوحدة',
  'price': 'السعر',
  'base_price': 'السعر الأساسي',
  'cost': 'التكلفة',
  'current_stock': 'المخزون الحالي',
  'minimum_stock': 'حد التنبيه',
  'expiry_date': 'تاريخ الانتهاء',
  'supplier_id': 'المورد',
  'supplier_uuid': 'المورد',
  'supplier_name': 'اسم المورد',
  'purchase_number': 'رقم الشراء',
  'purchase_date': 'تاريخ الشراء',
  'category': 'التصنيف',
  'code': 'الكود',
  'sku': 'رمز المخزون',
  'barcode': 'الباركود',
  'is_active': 'نشط',
  'active': 'نشط',
};
