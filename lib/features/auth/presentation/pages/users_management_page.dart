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
import '../../data/models/auth_user.dart';
import '../../data/models/role_model.dart';
import '../controllers/auth_controller.dart';
import 'access_denied_page.dart';

class UsersManagementPage extends ConsumerWidget {
  const UsersManagementPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final auth = ref.watch(authControllerProvider);
    final users = ref.watch(usersProvider);

    if (!auth.hasPermission(PermissionKeys.usersManage)) {
      return const AccessDeniedPage();
    }

    return ScaffoldPage(
      header: PageHeader(
        title: Row(
          children: [
            Expanded(child: Text(l10n.users)),
            AppButton.secondary(
              label: l10n.refresh,
              icon: FluentIcons.refresh,
              compact: true,
              onPressed: () => ref.invalidate(usersProvider),
            ),
            const SizedBox(width: AppSpacing.sm),
            PermissionGate(
              permission: PermissionKeys.usersManage,
              child: AppButton.primary(
                label: l10n.addUser,
                icon: FluentIcons.add,
                compact: true,
                onPressed: () => _showUserDialog(context, ref),
              ),
            ),
          ],
        ),
      ),
      content: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: users.when(
          loading: () => AppTable<AuthUser>(
            loading: true,
            columns: _columns(context, ref),
            rows: const [],
          ),
          error: (error, _) => InfoBar(
            title: Text(l10n.operationFailed),
            content: Text(_errorMessage(error)),
            severity: InfoBarSeverity.error,
          ),
          data: (rows) => SingleChildScrollView(
            child: AppTable<AuthUser>(
              columns: _columns(context, ref),
              rows: rows,
            ),
          ),
        ),
      ),
    );
  }

  List<AppTableColumn<AuthUser>> _columns(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);

    return [
      AppTableColumn<AuthUser>(
        label: l10n.name,
        flex: 2,
        cellBuilder: (context, user) => Text(user.name),
      ),
      AppTableColumn<AuthUser>(
        label: l10n.email,
        flex: 2,
        cellBuilder: (context, user) => Text(user.email),
      ),
      AppTableColumn<AuthUser>(
        label: l10n.role,
        cellBuilder: (context, user) => Text(user.role?.name ?? l10n.noRole),
      ),
      AppTableColumn<AuthUser>(
        label: l10n.status,
        cellBuilder: (context, user) => AppStatusChip(
          label: _statusLabel(l10n, user.status),
          tone: user.status == 'active'
              ? AppStatusTone.success
              : user.status == 'blocked'
              ? AppStatusTone.danger
              : AppStatusTone.warning,
        ),
      ),
      AppTableColumn<AuthUser>(
        label: l10n.actions,
        width: 148,
        cellBuilder: (context, user) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(FluentIcons.edit),
              onPressed: () => _showUserDialog(context, ref, user: user),
            ),
            IconButton(
              icon: const Icon(FluentIcons.delete),
              onPressed: () => _deleteUser(context, ref, user),
            ),
          ],
        ),
      ),
    ];
  }

  static Future<void> _showUserDialog(
    BuildContext context,
    WidgetRef ref, {
    AuthUser? user,
  }) async {
    final l10n = AppLocalizations.of(context);
    final repository = ref.read(authRepositoryProvider);
    final roles = await ref.read(rolesProvider.future);
    if (!context.mounted) {
      return;
    }
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController(text: user?.name);
    final emailController = TextEditingController(text: user?.email);
    final phoneController = TextEditingController(text: user?.phone);
    final passwordController = TextEditingController();
    var status = user?.status ?? 'active';
    var roleId = user?.role?.id;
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
                if (user == null) {
                  await repository.createUser(
                    name: nameController.text.trim(),
                    email: emailController.text.trim(),
                    phone: phoneController.text.trim(),
                    password: passwordController.text,
                    status: status,
                    roleId: roleId,
                  );
                } else {
                  await repository.updateUser(
                    user: user,
                    name: nameController.text.trim(),
                    email: emailController.text.trim(),
                    phone: phoneController.text.trim(),
                    password: passwordController.text,
                    status: status,
                    roleId: roleId,
                  );
                }

                ref.invalidate(usersProvider);
                if (dialogContext.mounted) {
                  Navigator.of(dialogContext).pop();
                  await AppToast.show(
                    context,
                    title: user == null ? l10n.created : l10n.updated,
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
              title: user == null ? l10n.addUser : l10n.editUser,
              icon: FluentIcons.contact_card,
              maxWidth: 560,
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
                      label: l10n.email,
                      controller: emailController,
                      enabled: !saving,
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? l10n.requiredField
                          : null,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppTextField(
                      label: l10n.phone,
                      controller: phoneController,
                      enabled: !saving,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppPasswordField(
                      label: user == null
                          ? l10n.password
                          : l10n.optionalPassword,
                      controller: passwordController,
                      enabled: !saving,
                      validator: (value) {
                        if (user == null &&
                            (value == null || value.length < 8)) {
                          return l10n.passwordMinLength;
                        }
                        if (user != null &&
                            value != null &&
                            value.isNotEmpty &&
                            value.length < 8) {
                          return l10n.passwordMinLength;
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: [
                        Expanded(
                          child: _StatusPicker(
                            value: status,
                            enabled: !saving,
                            onChanged: (value) =>
                                setDialogState(() => status = value ?? status),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: _RolePicker(
                            roles: roles,
                            value: roleId,
                            enabled: !saving,
                            onChanged: (value) => setDialogState(
                              () => roleId = value == 0 ? null : value,
                            ),
                          ),
                        ),
                      ],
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
    emailController.dispose();
    phoneController.dispose();
    passwordController.dispose();
  }

  static Future<void> _deleteUser(
    BuildContext context,
    WidgetRef ref,
    AuthUser user,
  ) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await ConfirmDialog.show(
      context: context,
      title: l10n.deleteUser,
      message: l10n.deleteUserMessage,
      confirmLabel: l10n.delete,
      destructive: true,
    );

    if (!confirmed) {
      return;
    }

    try {
      await ref.read(authRepositoryProvider).deleteUser(user);
      ref.invalidate(usersProvider);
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

class _StatusPicker extends StatelessWidget {
  const _StatusPicker({
    required this.value,
    required this.enabled,
    required this.onChanged,
  });

  final String value;
  final bool enabled;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return InfoLabel(
      label: l10n.status,
      child: ComboBox<String>(
        value: value,
        isExpanded: true,
        items: [
          ComboBoxItem(value: 'active', child: Text(l10n.active)),
          ComboBoxItem(value: 'inactive', child: Text(l10n.inactive)),
          ComboBoxItem(value: 'blocked', child: Text(l10n.blocked)),
        ],
        onChanged: enabled ? onChanged : null,
      ),
    );
  }
}

class _RolePicker extends StatelessWidget {
  const _RolePicker({
    required this.roles,
    required this.value,
    required this.enabled,
    required this.onChanged,
  });

  final List<RoleModel> roles;
  final int? value;
  final bool enabled;
  final ValueChanged<int?> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return InfoLabel(
      label: l10n.role,
      child: ComboBox<int>(
        value: value ?? 0,
        isExpanded: true,
        items: [
          ComboBoxItem(value: 0, child: Text(l10n.noRole)),
          for (final role in roles)
            ComboBoxItem(value: role.id, child: Text(role.name)),
        ],
        onChanged: enabled ? onChanged : null,
      ),
    );
  }
}

String _statusLabel(AppLocalizations l10n, String status) {
  return switch (status) {
    'active' => l10n.active,
    'blocked' => l10n.blocked,
    _ => l10n.inactive,
  };
}

String _errorMessage(Object error) {
  if (error is ApiException) {
    return error.message;
  }

  return error.toString();
}
