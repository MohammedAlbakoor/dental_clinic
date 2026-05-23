import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/permissions/permission_keys.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_dialog.dart';
import '../../../../shared/widgets/app_form_fields.dart';
import '../../../../shared/widgets/app_status_chip.dart';
import '../../../../shared/widgets/app_table.dart';
import '../../../../shared/widgets/app_toast.dart';
import '../../../../shared/widgets/permission_gate.dart';
import '../../data/models/permission_model.dart';
import '../../data/models/role_model.dart';
import '../controllers/auth_controller.dart';
import '../utils/permission_display.dart';
import 'access_denied_page.dart';

class RolesManagementPage extends ConsumerWidget {
  const RolesManagementPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final auth = ref.watch(authControllerProvider);
    final roles = ref.watch(rolesProvider);
    final permissions = ref.watch(permissionsProvider);
    final permissionRows = permissions.maybeWhen(
      data: (rows) => rows,
      orElse: () => const <PermissionModel>[],
    );

    if (!auth.hasPermission(PermissionKeys.usersManage)) {
      return const AccessDeniedPage();
    }

    return ScaffoldPage(
      header: PageHeader(
        title: Row(
          children: [
            Expanded(child: Text(l10n.roles)),
            AppButton.secondary(
              label: l10n.refresh,
              icon: FluentIcons.refresh,
              compact: true,
              onPressed: () {
                ref.invalidate(rolesProvider);
                ref.invalidate(permissionsProvider);
              },
            ),
            const SizedBox(width: AppSpacing.sm),
            PermissionGate(
              permission: PermissionKeys.usersManage,
              child: AppButton.primary(
                label: l10n.addRole,
                icon: FluentIcons.add,
                compact: true,
                onPressed: () => _showRoleDialog(context, ref, permissionRows),
              ),
            ),
          ],
        ),
      ),
      content: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: roles.when(
          loading: () => AppTable<RoleModel>(
            loading: true,
            columns: _columns(context, ref, permissionRows),
            rows: const [],
          ),
          error: (error, _) => InfoBar(
            title: Text(l10n.operationFailed),
            content: Text(_errorMessage(error)),
            severity: InfoBarSeverity.error,
          ),
          data: (rows) => SingleChildScrollView(
            child: AppTable<RoleModel>(
              columns: _columns(context, ref, permissionRows),
              rows: rows,
            ),
          ),
        ),
      ),
    );
  }

  List<AppTableColumn<RoleModel>> _columns(
    BuildContext context,
    WidgetRef ref,
    List<PermissionModel> permissions,
  ) {
    final l10n = AppLocalizations.of(context);

    return [
      AppTableColumn<RoleModel>(
        label: l10n.name,
        flex: 2,
        cellBuilder: (context, role) => Row(
          children: [
            Flexible(child: Text(role.name)),
            if (role.isSystem) ...[
              const SizedBox(width: AppSpacing.sm),
              AppStatusChip(label: l10n.systemRole, tone: AppStatusTone.info),
            ],
          ],
        ),
      ),
      AppTableColumn<RoleModel>(
        label: l10n.description,
        flex: 2,
        cellBuilder: (context, role) => Text(role.description ?? ''),
      ),
      AppTableColumn<RoleModel>(
        label: l10n.permissions,
        flex: 2,
        cellBuilder: (context, role) =>
            Text(role.permissions.length.toString()),
      ),
      AppTableColumn<RoleModel>(
        label: _uiText(context, 'Scope', 'النطاق'),
        flex: 2,
        cellBuilder: (context, role) => Text(
          '${_scopeLabel(context, role.branchScopeMode)} / '
          '${_scopeLabel(context, role.doctorScopeMode)}',
        ),
      ),
      AppTableColumn<RoleModel>(
        label: l10n.actions,
        width: 148,
        cellBuilder: (context, role) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(FluentIcons.edit),
              onPressed: () =>
                  _showRoleDialog(context, ref, permissions, role: role),
            ),
            IconButton(
              icon: const Icon(FluentIcons.delete),
              onPressed: role.isSystem
                  ? null
                  : () => _deleteRole(context, ref, role),
            ),
          ],
        ),
      ),
    ];
  }

  static Future<void> _showRoleDialog(
    BuildContext context,
    WidgetRef ref,
    List<PermissionModel> permissions, {
    RoleModel? role,
  }) async {
    final l10n = AppLocalizations.of(context);
    final repository = ref.read(authRepositoryProvider);
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController(text: role?.name);
    final descriptionController = TextEditingController(
      text: role?.description,
    );
    var branchScopeMode = role?.branchScopeMode ?? _scopeUnrestricted;
    var doctorScopeMode = role?.doctorScopeMode ?? _scopeUnrestricted;
    final selected =
        role?.permissions.map((permission) => permission.key).toSet() ??
        <String>{};
    var saving = false;
    String? errorMessage;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            Future<void> save() async {
              if (!(formKey.currentState?.validate() ?? false)) {
                return;
              }

              setDialogState(() {
                saving = true;
                errorMessage = null;
              });

              try {
                if (role == null) {
                  await repository.createRole(
                    name: nameController.text.trim(),
                    description: descriptionController.text.trim(),
                    branchScopeMode: branchScopeMode,
                    doctorScopeMode: doctorScopeMode,
                    permissions: selected.toList(),
                  );
                } else {
                  await repository.updateRole(
                    role: role,
                    name: nameController.text.trim(),
                    description: descriptionController.text.trim(),
                    branchScopeMode: branchScopeMode,
                    doctorScopeMode: doctorScopeMode,
                    permissions: selected.toList(),
                  );
                }

                ref.invalidate(rolesProvider);
                if (dialogContext.mounted) {
                  Navigator.of(dialogContext).pop();
                  await AppToast.show(
                    context,
                    title: role == null ? l10n.created : l10n.updated,
                    type: AppToastType.success,
                  );
                }
              } catch (error) {
                setDialogState(() {
                  saving = false;
                  errorMessage = _errorMessage(error);
                });
              }
            }

            return AppDialog(
              title: role == null ? l10n.addRole : l10n.editRole,
              icon: FluentIcons.permissions,
              maxWidth: 620,
              content: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AppTextField(
                      label: l10n.name,
                      controller: nameController,
                      enabled: !saving,
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? l10n.requiredField
                          : null,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppTextField(
                      label: l10n.description,
                      controller: descriptionController,
                      enabled: !saving,
                      maxLines: 3,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: [
                        Expanded(
                          child: InfoLabel(
                            label: _uiText(
                              context,
                              'Branch scope',
                              'نطاق الفروع',
                            ),
                            child: ComboBox<String>(
                              value: branchScopeMode,
                              isExpanded: true,
                              items: _scopeItems(context),
                              onChanged: saving || (role?.isSystem ?? false)
                                  ? null
                                  : (value) => setDialogState(() {
                                      branchScopeMode =
                                          value ?? _scopeUnrestricted;
                                    }),
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: InfoLabel(
                            label: _uiText(
                              context,
                              'Doctor scope',
                              'نطاق الأطباء',
                            ),
                            child: ComboBox<String>(
                              value: doctorScopeMode,
                              isExpanded: true,
                              items: _scopeItems(context),
                              onChanged: saving || (role?.isSystem ?? false)
                                  ? null
                                  : (value) => setDialogState(() {
                                      doctorScopeMode =
                                          value ?? _scopeUnrestricted;
                                    }),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        l10n.permissions,
                        style: FluentTheme.of(context).typography.bodyStrong,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    SizedBox(
                      height: 260,
                      child: ListView(
                        children: [
                          for (final permission in permissions)
                            Checkbox(
                              checked: selected.contains(permission.key),
                              content: _PermissionCheckboxLabel(
                                permission: permission,
                              ),
                              onChanged: saving
                                  ? null
                                  : (checked) => setDialogState(() {
                                      if (checked ?? false) {
                                        selected.add(permission.key);
                                      } else {
                                        selected.remove(permission.key);
                                      }
                                    }),
                            ),
                        ],
                      ),
                    ),
                    if (errorMessage != null) ...[
                      const SizedBox(height: AppSpacing.md),
                      InfoBar(
                        title: Text(l10n.operationFailed),
                        content: Text(errorMessage!),
                        severity: InfoBarSeverity.error,
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                AppButton.secondary(
                  label: l10n.cancel,
                  onPressed: saving
                      ? null
                      : () => Navigator.of(context, rootNavigator: true).pop(),
                ),
                AppButton.primary(
                  label: saving ? l10n.loading : l10n.save,
                  onPressed: saving ? null : save,
                ),
              ],
            );
          },
        );
      },
    );

    nameController.dispose();
    descriptionController.dispose();
  }

  static Future<void> _deleteRole(
    BuildContext context,
    WidgetRef ref,
    RoleModel role,
  ) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await ConfirmDialog.show(
      context: context,
      title: l10n.deleteRole,
      message: l10n.deleteRoleMessage,
      confirmLabel: l10n.delete,
      destructive: true,
    );

    if (!confirmed) {
      return;
    }

    try {
      await ref.read(authRepositoryProvider).deleteRole(role);
      ref.invalidate(rolesProvider);
      if (context.mounted) {
        await AppToast.show(
          context,
          title: l10n.deleted,
          type: AppToastType.success,
        );
      }
    } catch (error) {
      if (context.mounted) {
        await AppToast.show(
          context,
          title: l10n.operationFailed,
          message: _errorMessage(error),
          type: AppToastType.error,
        );
      }
    }
  }
}

String _errorMessage(Object error) {
  if (error is ApiException) {
    return error.message;
  }

  return error.toString();
}

const _scopeUnrestricted = 'unrestricted';
const _scopeScoped = 'scoped';

List<ComboBoxItem<String>> _scopeItems(BuildContext context) {
  return [
    ComboBoxItem<String>(
      value: _scopeUnrestricted,
      child: Text(_scopeLabel(context, _scopeUnrestricted)),
    ),
    ComboBoxItem<String>(
      value: _scopeScoped,
      child: Text(_scopeLabel(context, _scopeScoped)),
    ),
  ];
}

String _scopeLabel(BuildContext context, String mode) {
  return mode == _scopeScoped
      ? _uiText(context, 'Scoped', 'مقيّد')
      : _uiText(context, 'Unrestricted', 'غير مقيّد');
}

String _uiText(BuildContext context, String en, String ar) {
  return Localizations.localeOf(context).languageCode == 'ar' ? ar : en;
}

class _PermissionCheckboxLabel extends StatelessWidget {
  const _PermissionCheckboxLabel({required this.permission});

  final PermissionModel permission;

  @override
  Widget build(BuildContext context) {
    final theme = FluentTheme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          localizedPermissionLabel(context, permission),
          style: theme.typography.body,
        ),
        Text(
          localizedPermissionGroup(context, permission.group),
          style: theme.typography.caption,
        ),
      ],
    );
  }
}
