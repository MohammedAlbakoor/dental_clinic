import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/permissions/permission_keys.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_dialog.dart';
import '../../../../shared/widgets/app_form_fields.dart';
import '../../../../shared/widgets/app_toast.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../data/models/branch_model.dart';
import '../providers/branch_context_provider.dart';

class BranchSwitcher extends ConsumerStatefulWidget {
  const BranchSwitcher({super.key});

  @override
  ConsumerState<BranchSwitcher> createState() => _BranchSwitcherState();
}

class _BranchSwitcherState extends ConsumerState<BranchSwitcher> {
  final _controller = FlyoutController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final auth = ref.watch(authControllerProvider);
    final branches = ref.watch(branchesProvider);
    final selectedId = selectedBranchIdValue(
      ref.watch(selectedBranchIdProvider),
    );

    return branches.when(
      loading: () => _BranchButton(label: l10n.loading, onPressed: null),
      error: (_, _) =>
          _BranchButton(label: l10n.operationFailed, onPressed: null),
      data: (items) {
        if (items.isEmpty) {
          return _BranchButton(label: l10n.noDataMessage, onPressed: null);
        }

        final selected = items.firstWhere(
          (branch) => branch.id == selectedId,
          orElse: () => items.first,
        );
        final canManageBranches = auth.hasPermission(
          PermissionKeys.settingsBranchManage,
        );

        return FlyoutTarget(
          controller: _controller,
          child: _BranchButton(
            label: selected.name,
            onPressed: () {
              _controller.showFlyout<void>(
                placementMode: FlyoutPlacementMode.bottomCenter,
                builder: (context) => MenuFlyout(
                  constraints: const BoxConstraints(minWidth: 220),
                  items: [
                    for (final branch in items)
                      MenuFlyoutItem(
                        leading: branch.id == selected.id
                            ? const Icon(FluentIcons.check_mark)
                            : const SizedBox(width: 16),
                        text: Text(
                          branch.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        onPressed: () {
                          ref
                              .read(selectedBranchIdProvider.notifier)
                              .select(branch.id);
                        },
                      ),
                    if (canManageBranches) ...[
                      const MenuFlyoutSeparator(),
                      MenuFlyoutItem(
                        leading: const Icon(FluentIcons.add),
                        text: Text(
                          _branchText(l10n, 'إضافة فرع', 'Add branch'),
                        ),
                        onPressed: () => _showCreateBranchDialog(context),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  Future<void> _showCreateBranchDialog(BuildContext context) async {
    final saved = await showDialog<BranchModel>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const _CreateBranchDialog(),
    );
    if (saved == null) return;

    await ref.read(selectedBranchIdProvider.notifier).select(saved.id);
  }
}

class _BranchButton extends StatelessWidget {
  const _BranchButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 180,
      child: Button(
        onPressed: onPressed,
        child: Row(
          children: [
            const Icon(FluentIcons.branch_compare, size: 16),
            const SizedBox(width: 8),
            Expanded(
              child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
            const Icon(FluentIcons.chevron_down, size: 12),
          ],
        ),
      ),
    );
  }
}

class _CreateBranchDialog extends ConsumerStatefulWidget {
  const _CreateBranchDialog();

  @override
  ConsumerState<_CreateBranchDialog> createState() =>
      _CreateBranchDialogState();
}

class _CreateBranchDialogState extends ConsumerState<_CreateBranchDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _codeController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _codeController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(branchActionControllerProvider);

    return AppDialog(
      title: _branchText(l10n, 'إضافة فرع', 'Add branch'),
      icon: FluentIcons.branch_compare,
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (state.hasError) ...[
              InfoBar(
                title: Text(l10n.operationFailed),
                content: Text(state.error.toString()),
                severity: InfoBarSeverity.error,
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            AppTextField(
              label: l10n.name,
              controller: _nameController,
              validator: (value) => value == null || value.trim().isEmpty
                  ? l10n.requiredField
                  : null,
            ),
            const SizedBox(height: AppSpacing.sm),
            AppTextField(
              label: _branchText(l10n, 'الكود', 'Code'),
              controller: _codeController,
            ),
            const SizedBox(height: AppSpacing.sm),
            AppTextField(label: l10n.phone, controller: _phoneController),
            const SizedBox(height: AppSpacing.sm),
            AppTextField(
              label: _branchText(l10n, 'العنوان', 'Address'),
              controller: _addressController,
              maxLines: 2,
            ),
          ],
        ),
      ),
      actions: [
        AppButton.secondary(
          label: l10n.cancel,
          onPressed: state.isLoading
              ? null
              : () => Navigator.of(context, rootNavigator: true).pop(),
        ),
        AppButton.primary(
          label: _branchText(l10n, 'إنشاء', 'Create'),
          icon: FluentIcons.add,
          onPressed: state.isLoading ? null : _save,
        ),
      ],
    );
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final saved = await ref
        .read(branchActionControllerProvider.notifier)
        .createBranch(
          BranchModel(
            id: 0,
            uuid: '',
            name: _nameController.text.trim(),
            code: _codeController.text.trim(),
            status: 'active',
            phone: _phoneController.text.trim().isEmpty
                ? null
                : _phoneController.text.trim(),
            address: _addressController.text.trim().isEmpty
                ? null
                : _addressController.text.trim(),
          ),
        );

    if (!mounted) return;
    if (saved != null) {
      await AppToast.show(
        context,
        title: _branchText(l10n, 'تمت إضافة الفرع', 'Branch added'),
        type: AppToastType.success,
      );
      if (mounted) Navigator.of(context, rootNavigator: true).pop(saved);
    }
  }
}

String _branchText(AppLocalizations l10n, String ar, String en) {
  return l10n.localeName == 'ar' ? ar : en;
}
