import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/permissions/permission_keys.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/app_badge.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_table.dart';
import '../../data/models/permission_model.dart';
import '../../data/models/role_model.dart';
import '../controllers/auth_controller.dart';
import '../utils/permission_display.dart';
import 'access_denied_page.dart';

class PermissionsMatrixPage extends ConsumerWidget {
  const PermissionsMatrixPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final auth = ref.watch(authControllerProvider);
    final permissions = ref.watch(permissionsProvider);
    final roles = ref.watch(rolesProvider);
    final roleRows = roles.maybeWhen(
      data: (rows) => rows,
      orElse: () => const <RoleModel>[],
    );

    if (!auth.hasPermission(PermissionKeys.usersManage)) {
      return const AccessDeniedPage();
    }

    return ScaffoldPage(
      header: PageHeader(
        title: Row(
          children: [
            Expanded(child: Text(l10n.permissionMatrix)),
            AppButton.secondary(
              label: l10n.refresh,
              icon: FluentIcons.refresh,
              compact: true,
              onPressed: () {
                ref.invalidate(permissionsProvider);
                ref.invalidate(rolesProvider);
              },
            ),
          ],
        ),
      ),
      content: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: permissions.when(
          loading: () => AppTable<PermissionModel>(
            loading: true,
            columns: _columns(context, const []),
            rows: const [],
          ),
          error: (error, _) => InfoBar(
            title: Text(l10n.operationFailed),
            content: Text(error.toString()),
            severity: InfoBarSeverity.error,
          ),
          data: (permissionRows) => SingleChildScrollView(
            child: AppTable<PermissionModel>(
              columns: _columns(context, roleRows),
              rows: permissionRows,
            ),
          ),
        ),
      ),
    );
  }

  List<AppTableColumn<PermissionModel>> _columns(
    BuildContext context,
    List<RoleModel> roles,
  ) {
    final l10n = AppLocalizations.of(context);

    return [
      AppTableColumn<PermissionModel>(
        label: l10n.permissions,
        flex: 2,
        cellBuilder: (context, permission) =>
            Text(localizedPermissionLabel(context, permission)),
      ),
      AppTableColumn<PermissionModel>(
        label: l10n.permissionGroup,
        cellBuilder: (context, permission) => AppBadge(
          label: localizedPermissionGroup(context, permission.group),
        ),
      ),
      AppTableColumn<PermissionModel>(
        label: l10n.assignedRoles,
        flex: 3,
        cellBuilder: (context, permission) {
          final assignedRoles = roles
              .where(
                (role) => role.permissions.any(
                  (rolePermission) => rolePermission.key == permission.key,
                ),
              )
              .toList();

          if (assignedRoles.isEmpty) {
            return Text(l10n.noDataTitle);
          }

          return Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              for (final role in assignedRoles) AppBadge(label: role.name),
            ],
          );
        },
      ),
    ];
  }
}
