import 'package:fluent_ui/fluent_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radii.dart';
import '../../core/theme/app_spacing.dart';

enum AppButtonVariant { primary, secondary, outline, subtle, danger }

class AppButton extends StatelessWidget {
  const AppButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.variant = AppButtonVariant.secondary,
    this.compact = false,
    super.key,
  });

  const AppButton.primary({
    required this.label,
    required this.onPressed,
    this.icon,
    this.compact = false,
    super.key,
  }) : variant = AppButtonVariant.primary;

  const AppButton.secondary({
    required this.label,
    required this.onPressed,
    this.icon,
    this.compact = false,
    super.key,
  }) : variant = AppButtonVariant.secondary;

  const AppButton.outline({
    required this.label,
    required this.onPressed,
    this.icon,
    this.compact = false,
    super.key,
  }) : variant = AppButtonVariant.outline;

  const AppButton.subtle({
    required this.label,
    required this.onPressed,
    this.icon,
    this.compact = false,
    super.key,
  }) : variant = AppButtonVariant.subtle;

  const AppButton.danger({
    required this.label,
    required this.onPressed,
    this.icon,
    this.compact = false,
    super.key,
  }) : variant = AppButtonVariant.danger;

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final AppButtonVariant variant;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final child = _ButtonContent(label: label, icon: icon, compact: compact);
    final style = _style(context);
    Widget button;

    switch (variant) {
      case AppButtonVariant.primary:
        button = FilledButton(onPressed: onPressed, style: style, child: child);
        break;
      case AppButtonVariant.secondary:
        button = Button(onPressed: onPressed, style: style, child: child);
        break;
      case AppButtonVariant.outline:
        button = OutlinedButton(
          onPressed: onPressed,
          style: style,
          child: child,
        );
        break;
      case AppButtonVariant.subtle:
        button = HyperlinkButton(
          onPressed: onPressed,
          style: style,
          child: child,
        );
        break;
      case AppButtonVariant.danger:
        button = FilledButton(onPressed: onPressed, style: style, child: child);
        break;
    }

    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: compact ? 32 : 36),
      child: button,
    );
  }

  ButtonStyle _style(BuildContext context) {
    final theme = FluentTheme.of(context);
    final padding = compact
        ? const EdgeInsetsDirectional.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.xs,
          )
        : const EdgeInsetsDirectional.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          );

    final base = ButtonStyle(
      padding: WidgetStatePropertyAll(padding),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.sm),
        ),
      ),
    );

    if (variant == AppButtonVariant.danger) {
      return base.merge(
            ButtonStyle(
              backgroundColor: WidgetStateProperty.resolveWith((states) {
                if (states.isDisabled) {
                  return theme.resources.controlFillColorDisabled;
                }
                if (states.isPressed) {
                  return AppColors.danger.withValues(alpha: 0.82);
                }
                if (states.isHovered) {
                  return AppColors.danger.withValues(alpha: 0.92);
                }
                return AppColors.danger;
              }),
              foregroundColor: const WidgetStatePropertyAll(Colors.white),
            ),
          ) ??
          base;
    }

    if (variant == AppButtonVariant.subtle) {
      return base.merge(
            ButtonStyle(
              backgroundColor: WidgetStateProperty.resolveWith((states) {
                if (states.isHovered) {
                  return theme.accentColor.lightest.withValues(alpha: 0.26);
                }
                return Colors.transparent;
              }),
            ),
          ) ??
          base;
    }

    return base;
  }
}

class _ButtonContent extends StatelessWidget {
  const _ButtonContent({required this.label, required this.compact, this.icon});

  final String label;
  final IconData? icon;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final text = Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      textAlign: TextAlign.center,
    );
    if (icon == null) {
      return text;
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: compact ? 14 : 16),
        const SizedBox(width: AppSpacing.xs),
        Flexible(child: text),
      ],
    );
  }
}
