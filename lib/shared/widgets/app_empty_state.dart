import 'package:fluent_ui/fluent_ui.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/theme/app_radii.dart';
import '../../core/theme/app_spacing.dart';
import 'app_button.dart';

class AppEmptyState extends StatelessWidget {
  const AppEmptyState({
    required this.title,
    required this.message,
    this.icon = FluentIcons.inbox,
    this.actionLabel,
    this.onActionPressed,
    super.key,
  });

  final String title;
  final String message;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onActionPressed;

  @override
  Widget build(BuildContext context) {
    final theme = FluentTheme.of(context);
    final l10n = AppLocalizations.of(context);
    final onlineRequired = message.startsWith('Connection required:');
    final effectiveTitle = onlineRequired ? l10n.onlineRequiredTitle : title;
    final effectiveMessage = onlineRequired
        ? l10n.onlineRequiredMessage
        : message;
    final effectiveIcon = onlineRequired ? FluentIcons.cloud_not_synced : icon;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: theme.accentColor.lightest.withValues(alpha: 0.24),
                  borderRadius: BorderRadius.circular(AppRadii.md),
                  border: Border.all(
                    color: theme.accentColor.lightest.withValues(alpha: 0.32),
                  ),
                ),
                child: Icon(effectiveIcon, color: theme.accentColor, size: 28),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                effectiveTitle,
                textAlign: TextAlign.center,
                style: theme.typography.subtitle,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                effectiveMessage,
                textAlign: TextAlign.center,
                style: theme.typography.body?.copyWith(
                  color: theme.resources.textFillColorSecondary,
                ),
              ),
              if (actionLabel != null && onActionPressed != null) ...[
                const SizedBox(height: AppSpacing.lg),
                AppButton.primary(
                  label: actionLabel!,
                  icon: FluentIcons.add,
                  onPressed: onActionPressed,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
