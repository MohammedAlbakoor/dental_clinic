import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/routing/route_names.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/app_toast.dart';
import '../controllers/auth_controller.dart';

class ForgotPasswordPage extends ConsumerStatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  ConsumerState<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends ConsumerState<ForgotPasswordPage> {
  final _emailController = TextEditingController();
  bool _isSending = false;
  String? _error;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return ScaffoldPage(
      content: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    FluentIcons.lock,
                    color: FluentTheme.of(context).accentColor,
                    size: 32,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    l10n.forgotPasswordTitle,
                    style: FluentTheme.of(context).typography.subtitle,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(l10n.forgotPasswordMessage),
                  const SizedBox(height: AppSpacing.lg),
                  InfoLabel(
                    label: l10n.email,
                    child: TextBox(
                      controller: _emailController,
                      enabled: !_isSending,
                      placeholder: 'name@example.com',
                      onSubmitted: (_) => _send(),
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: AppSpacing.sm),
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
                        onPressed: _isSending
                            ? null
                            : () => context.go(RoutePaths.login),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      AppButton.primary(
                        label: l10n.sendResetLink,
                        icon: FluentIcons.mail,
                        onPressed: _isSending ? null : _send,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _send() async {
    final l10n = AppLocalizations.of(context);
    final email = _emailController.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      setState(() => _error = l10n.validEmailRequired);
      return;
    }

    setState(() {
      _isSending = true;
      _error = null;
    });
    try {
      await ref.read(authRepositoryProvider).forgotPassword(email);
      if (!mounted) return;
      await AppToast.show(
        context,
        title: l10n.resetLinkSent,
        message: l10n.resetLinkSentMessage,
        type: AppToastType.success,
      );
      if (!mounted) return;
      context.go(RoutePaths.login);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString());
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
      }
    }
  }
}
