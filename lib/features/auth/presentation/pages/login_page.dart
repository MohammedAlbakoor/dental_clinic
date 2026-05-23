import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/network/connectivity_service.dart';
import '../../../../core/routing/route_names.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/app_form_fields.dart';
import '../../../../shared/widgets/app_status_chip.dart';
import '../controllers/auth_controller.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _identifierController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _remember = true;

  @override
  void dispose() {
    _identifierController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final auth = ref.watch(authControllerProvider);
    final connectivity = ref.watch(connectivityStatusProvider);
    final isOnline = connectivity.maybeWhen(
      data: (state) => state.isOnline,
      orElse: () => true,
    );

    return ScaffoldPage(
      content: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: AppCard(
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: FluentTheme.of(context).accentColor.lightest,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          FluentIcons.medical,
                          color: FluentTheme.of(context).accentColor,
                          size: 28,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      l10n.loginTitle,
                      style: FluentTheme.of(context).typography.title,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      l10n.loginSubtitle,
                      style: FluentTheme.of(context).typography.body?.copyWith(
                        color: FluentTheme.of(
                          context,
                        ).resources.textFillColorSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    AppStatusChip(
                      label: auth.isOffline
                          ? l10n.offlineSessionActive
                          : isOnline
                          ? l10n.syncOnline
                          : l10n.syncOffline,
                      tone: auth.isOffline || !isOnline
                          ? AppStatusTone.warning
                          : AppStatusTone.success,
                      icon: auth.isOffline || !isOnline
                          ? FluentIcons.plug_disconnected
                          : FluentIcons.plug_connected,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    AppTextField(
                      label: l10n.emailOrPhone,
                      controller: _identifierController,
                      placeholder: 'admin@example.com',
                      enabled: !auth.isLoading,
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? l10n.requiredField
                          : null,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppPasswordField(
                      label: l10n.password,
                      controller: _passwordController,
                      enabled: !auth.isLoading,
                      validator: (value) => value == null || value.isEmpty
                          ? l10n.requiredField
                          : null,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: [
                        Checkbox(
                          checked: _remember,
                          onChanged: auth.isLoading
                              ? null
                              : (value) =>
                                    setState(() => _remember = value ?? false),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(child: Text(l10n.rememberMe)),
                      ],
                    ),
                    if (auth.errorMessage != null) ...[
                      const SizedBox(height: AppSpacing.md),
                      InfoBar(
                        title: Text(l10n.loginFailed),
                        content: Text(auth.errorMessage!),
                        severity: InfoBarSeverity.error,
                      ),
                    ],
                    const SizedBox(height: AppSpacing.lg),
                    AppButton.primary(
                      label: auth.isLoading ? l10n.loading : l10n.signIn,
                      icon: FluentIcons.signin,
                      onPressed: auth.isLoading ? null : _submit,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    AppButton.subtle(
                      label: l10n.forgotPassword,
                      onPressed: auth.isLoading
                          ? null
                          : () => context.go(RoutePaths.forgotPassword),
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

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final loggedIn = await ref
        .read(authControllerProvider.notifier)
        .login(
          identifier: _identifierController.text.trim(),
          password: _passwordController.text,
          remember: _remember,
        );

    if (loggedIn && mounted) {
      context.go(RoutePaths.dashboard);
    }
  }
}
