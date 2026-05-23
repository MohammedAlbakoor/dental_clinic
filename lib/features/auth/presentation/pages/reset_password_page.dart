import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/routing/route_names.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/app_form_fields.dart';
import '../../../../shared/widgets/app_toast.dart';
import '../controllers/auth_controller.dart';

class ResetPasswordPage extends ConsumerStatefulWidget {
  const ResetPasswordPage({required this.token, this.email, super.key});

  final String token;
  final String? email;

  @override
  ConsumerState<ResetPasswordPage> createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends ConsumerState<ResetPasswordPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _emailController;
  late final TextEditingController _tokenController;
  final _passwordController = TextEditingController();
  final _confirmationController = TextEditingController();
  bool _isSaving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController(text: widget.email ?? '');
    _tokenController = TextEditingController(text: widget.token);
  }

  @override
  void dispose() {
    _emailController.dispose();
    _tokenController.dispose();
    _passwordController.dispose();
    _confirmationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return ScaffoldPage(
      content: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: AppCard(
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      FluentIcons.password_field,
                      color: FluentTheme.of(context).accentColor,
                      size: 32,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      l10n.resetPasswordTitle,
                      style: FluentTheme.of(context).typography.subtitle,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(l10n.resetPasswordMessage),
                    const SizedBox(height: AppSpacing.lg),
                    AppTextField(
                      label: l10n.email,
                      controller: _emailController,
                      enabled: !_isSaving,
                      placeholder: 'name@example.com',
                      validator: (value) {
                        final email = value?.trim() ?? '';
                        return email.isEmpty || !email.contains('@')
                            ? l10n.validEmailRequired
                            : null;
                      },
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppTextField(
                      label: l10n.resetToken,
                      controller: _tokenController,
                      enabled: !_isSaving,
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? l10n.requiredField
                          : null,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppPasswordField(
                      label: l10n.newPassword,
                      controller: _passwordController,
                      enabled: !_isSaving,
                      validator: _validatePassword,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppPasswordField(
                      label: l10n.confirmPassword,
                      controller: _confirmationController,
                      enabled: !_isSaving,
                      validator: (value) {
                        if (value != _passwordController.text) {
                          return l10n.passwordConfirmationMismatch;
                        }
                        return null;
                      },
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: AppSpacing.md),
                      InfoBar(
                        title: Text(l10n.operationFailed),
                        content: Text(_error!),
                        severity: InfoBarSeverity.error,
                      ),
                    ],
                    const SizedBox(height: AppSpacing.lg),
                    Row(
                      children: [
                        AppButton.secondary(
                          label: l10n.backToLogin,
                          icon: FluentIcons.back,
                          onPressed: _isSaving
                              ? null
                              : () => context.go(RoutePaths.login),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        AppButton.primary(
                          label: _isSaving
                              ? l10n.loading
                              : l10n.resetPasswordAction,
                          icon: FluentIcons.accept,
                          onPressed: _isSaving ? null : _submit,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  String? _validatePassword(String? value) {
    final l10n = AppLocalizations.of(context);
    final password = value ?? '';
    final strong =
        password.length >= 10 &&
        RegExp('[A-Z]').hasMatch(password) &&
        RegExp('[a-z]').hasMatch(password) &&
        RegExp('[0-9]').hasMatch(password) &&
        RegExp(r'[^A-Za-z0-9]').hasMatch(password);

    return strong ? null : l10n.passwordStrongRequirement;
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    setState(() {
      _isSaving = true;
      _error = null;
    });

    try {
      await ref
          .read(authRepositoryProvider)
          .resetPassword(
            email: _emailController.text.trim(),
            token: _tokenController.text.trim(),
            password: _passwordController.text,
            passwordConfirmation: _confirmationController.text,
          );
      if (!mounted) return;
      await AppToast.show(
        context,
        title: l10n.passwordReset,
        message: l10n.passwordResetSuccessMessage,
        type: AppToastType.success,
      );
      if (mounted) {
        context.go(RoutePaths.login);
      }
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString());
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }
}
