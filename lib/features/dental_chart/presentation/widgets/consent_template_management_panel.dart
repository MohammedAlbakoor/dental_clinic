import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/permissions/permission_keys.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_dialog.dart';
import '../../../../shared/widgets/app_empty_state.dart';
import '../../../../shared/widgets/app_form_fields.dart';
import '../../../../shared/widgets/app_status_chip.dart';
import '../../../../shared/widgets/app_table.dart';
import '../../../../shared/widgets/app_toast.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../data/models/dental_chart_clinical_models.dart';
import '../providers/dental_chart_providers.dart';

class ConsentTemplateManagementPanel extends ConsumerWidget {
  const ConsentTemplateManagementPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final auth = ref.watch(authControllerProvider);
    final templates = ref.watch(allConsentTemplatesProvider);
    final canManage = auth.hasPermission(
      PermissionKeys.clinicalConsentFormsManage,
    );

    if (!auth.hasPermission(PermissionKeys.clinicalConsentFormsView)) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.consentTemplates,
                style: FluentTheme.of(context).typography.subtitle,
              ),
            ),
            AppButton.secondary(
              label: l10n.refresh,
              icon: FluentIcons.refresh,
              compact: true,
              onPressed: () => ref.invalidate(allConsentTemplatesProvider),
            ),
            if (canManage) ...[
              const SizedBox(width: AppSpacing.sm),
              AppButton.primary(
                label: l10n.newConsentTemplate,
                icon: FluentIcons.add,
                compact: true,
                onPressed: () => _openEditor(context, null),
              ),
            ],
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        templates.when(
          loading: () => AppTable<ConsentTemplateModel>(
            loading: true,
            rows: const [],
            columns: _columns(context, canManage),
          ),
          error: (error, _) => AppEmptyState(
            title: l10n.operationFailed,
            message: error.toString(),
            icon: FluentIcons.error,
            actionLabel: l10n.retry,
            onActionPressed: () => ref.invalidate(allConsentTemplatesProvider),
          ),
          data: (rows) => AppTable<ConsentTemplateModel>(
            rows: rows,
            columns: _columns(context, canManage),
            onRowPressed: canManage
                ? (template) => _openEditor(context, template)
                : null,
            emptyState: AppEmptyState(
              title: l10n.consentTemplates,
              message: l10n.consentTemplatesEmpty,
              icon: FluentIcons.document,
            ),
          ),
        ),
      ],
    );
  }

  List<AppTableColumn<ConsentTemplateModel>> _columns(
    BuildContext context,
    bool canManage,
  ) {
    final l10n = AppLocalizations.of(context);
    return [
      AppTableColumn(
        label: l10n.templateCode,
        cellBuilder: (_, template) => Text(template.code),
      ),
      AppTableColumn(
        label: l10n.title,
        flex: 2,
        cellBuilder: (_, template) =>
            Text(template.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
      AppTableColumn(
        label: l10n.templateVersion,
        cellBuilder: (_, template) => Text(template.version),
      ),
      AppTableColumn(
        label: l10n.status,
        cellBuilder: (_, template) => AppStatusChip(
          label: template.isActive ? l10n.active : l10n.inactive,
        ),
      ),
      if (canManage)
        AppTableColumn(
          label: '',
          cellBuilder: (context, template) => AppButton.subtle(
            label: l10n.editConsentTemplate,
            icon: FluentIcons.edit,
            compact: true,
            onPressed: () => _openEditor(context, template),
          ),
        ),
    ];
  }

  Future<void> _openEditor(
    BuildContext context,
    ConsentTemplateModel? template,
  ) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _ConsentTemplateEditorDialog(template: template),
    );
  }
}

class _ConsentTemplateEditorDialog extends ConsumerStatefulWidget {
  const _ConsentTemplateEditorDialog({this.template});

  final ConsentTemplateModel? template;

  @override
  ConsumerState<_ConsentTemplateEditorDialog> createState() =>
      _ConsentTemplateEditorDialogState();
}

class _ConsentTemplateEditorDialogState
    extends ConsumerState<_ConsentTemplateEditorDialog> {
  static const _uuid = Uuid();

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _codeController;
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _versionController;
  late final TextEditingController _bodyController;
  late bool _isActive;

  @override
  void initState() {
    super.initState();
    final template = widget.template;
    _codeController = TextEditingController(text: template?.code ?? '');
    _titleController = TextEditingController(text: template?.title ?? '');
    _descriptionController = TextEditingController(
      text: template?.description ?? '',
    );
    _versionController = TextEditingController(
      text: template?.version ?? '1.0',
    );
    _bodyController = TextEditingController(text: template?.body ?? '');
    _isActive = template?.isActive ?? true;
  }

  @override
  void dispose() {
    _codeController.dispose();
    _titleController.dispose();
    _descriptionController.dispose();
    _versionController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(dentalChartFormControllerProvider);
    final isNew = widget.template == null;

    return AppDialog(
      title: isNew ? l10n.newConsentTemplate : l10n.editConsentTemplate,
      icon: FluentIcons.document,
      maxWidth: 680,
      content: Form(
        key: _formKey,
        child: SizedBox(
          height: 520,
          child: ListView(
            children: [
              Row(
                children: [
                  Expanded(
                    child: AppTextField(
                      label: l10n.templateCode,
                      controller: _codeController,
                      validator: _required(l10n),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  SizedBox(
                    width: 140,
                    child: AppTextField(
                      label: l10n.templateVersion,
                      controller: _versionController,
                      validator: _required(l10n),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              AppTextField(
                label: l10n.title,
                controller: _titleController,
                validator: _required(l10n),
              ),
              const SizedBox(height: AppSpacing.sm),
              AppTextField(
                label: l10n.description,
                controller: _descriptionController,
                maxLines: 2,
              ),
              const SizedBox(height: AppSpacing.sm),
              AppTextField(
                label: l10n.templateBody,
                controller: _bodyController,
                validator: _required(l10n),
                maxLines: 10,
              ),
              const SizedBox(height: AppSpacing.sm),
              AppCheckboxField(
                label: l10n.active,
                checked: _isActive,
                onChanged: state.isSaving
                    ? null
                    : (value) => setState(() => _isActive = value),
              ),
            ],
          ),
        ),
      ),
      actions: [
        AppButton.secondary(
          label: l10n.cancel,
          onPressed: state.isSaving
              ? null
              : () => Navigator.of(context, rootNavigator: true).pop(),
        ),
        AppButton.primary(
          label: state.isSaving ? l10n.saving : l10n.save,
          icon: FluentIcons.save,
          onPressed: state.isSaving ? null : _save,
        ),
      ],
    );
  }

  FormFieldValidator<String> _required(AppLocalizations l10n) {
    return (value) {
      if (value == null || value.trim().isEmpty) {
        return l10n.requiredField;
      }
      return null;
    };
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final l10n = AppLocalizations.of(context);
    final existing = widget.template;
    final now = DateTime.now();
    final template = ConsentTemplateModel(
      uuid: existing?.uuid ?? _uuid.v4(),
      code: _codeController.text.trim(),
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim().isEmpty
          ? null
          : _descriptionController.text.trim(),
      body: _bodyController.text.trim(),
      version: _versionController.text.trim(),
      isActive: _isActive,
      syncVersion: existing?.syncVersion ?? 1,
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
    );
    final saved = await ref
        .read(dentalChartFormControllerProvider.notifier)
        .saveConsentTemplate(template, isNew: existing == null);
    if (!mounted) return;
    await AppToast.show(
      context,
      title: saved == null ? l10n.operationFailed : l10n.consentTemplateSaved,
      message: saved == null
          ? ref.read(dentalChartFormControllerProvider).errorMessage
          : null,
      type: saved == null ? AppToastType.error : AppToastType.success,
    );
    if (saved != null && mounted) {
      Navigator.of(context, rootNavigator: true).pop();
    }
  }
}
