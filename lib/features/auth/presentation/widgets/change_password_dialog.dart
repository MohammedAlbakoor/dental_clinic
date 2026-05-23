import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_dialog.dart';
import '../../../../shared/widgets/app_toast.dart';
import '../controllers/auth_controller.dart';

Future<void> showChangePasswordDialog({
  required BuildContext context,
  required WidgetRef ref,
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const _ChangePasswordDialog(),
  );
}

class _ChangePasswordDialog extends ConsumerStatefulWidget {
  const _ChangePasswordDialog();

  @override
  ConsumerState<_ChangePasswordDialog> createState() =>
      _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends ConsumerState<_ChangePasswordDialog> {
  final _currentController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmationController = TextEditingController();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _currentController.dispose();
    _passwordController.dispose();
    _confirmationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return AppDialog(
      title: l10n.changePassword,
      icon: FluentIcons.lock,
      maxWidth: 460,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InfoLabel(
            label: l10n.currentPassword,
            child: TextBox(
              controller: _currentController,
              enabled: !_saving,
              obscureText: true,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          InfoLabel(
            label: l10n.newPassword,
            child: TextBox(
              controller: _passwordController,
              enabled: !_saving,
              obscureText: true,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          InfoLabel(
            label: l10n.confirmPassword,
            child: TextBox(
              controller: _confirmationController,
              enabled: !_saving,
              obscureText: true,
              onSubmitted: (_) => _save(),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            l10n.passwordStrongRequirement,
            style: FluentTheme.of(context).typography.caption,
          ),
          if (_error != null) ...[
            const SizedBox(height: AppSpacing.sm),
            InfoBar(
              title: Text(l10n.operationFailed),
              content: Text(_error!),
              severity: InfoBarSeverity.error,
            ),
          ],
        ],
      ),
      actions: [
        AppButton.secondary(
          label: l10n.cancel,
          onPressed: _saving
              ? null
              : () => Navigator.of(context, rootNavigator: true).pop(),
        ),
        AppButton.primary(
          label: l10n.save,
          icon: FluentIcons.save,
          onPressed: _saving ? null : _save,
        ),
      ],
    );
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final validationError = _validate(l10n);
    if (validationError != null) {
      setState(() => _error = validationError);
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      await ref
          .read(authRepositoryProvider)
          .changePassword(
            currentPassword: _currentController.text,
            password: _passwordController.text,
            passwordConfirmation: _confirmationController.text,
          );
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop();
      await AppToast.show(
        context,
        title: l10n.passwordChanged,
        type: AppToastType.success,
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = error is ApiException ? error.message : error.toString();
      });
    }
  }

  String? _validate(AppLocalizations l10n) {
    final current = _currentController.text;
    final password = _passwordController.text;
    final confirmation = _confirmationController.text;

    if (current.isEmpty || password.isEmpty || confirmation.isEmpty) {
      return l10n.requiredField;
    }
    if (password != confirmation) {
      return l10n.passwordConfirmationMismatch;
    }
    if (!_strongPassword(password)) {
      return l10n.passwordStrongRequirement;
    }
    if (current == password) {
      return l10n.passwordMustBeDifferent;
    }

    return null;
  }
}

bool _strongPassword(String value) {
  return value.length >= 10 &&
      RegExp(r'[a-z]').hasMatch(value) &&
      RegExp(r'[A-Z]').hasMatch(value) &&
      RegExp(r'\d').hasMatch(value) &&
      RegExp(r'[^A-Za-z0-9]').hasMatch(value);
}
