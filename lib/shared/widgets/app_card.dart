import 'package:fluent_ui/fluent_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radii.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_shadows.dart';

class AppCard extends StatefulWidget {
  const AppCard({
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.margin,
    this.onPressed,
    this.hoverable = true,
    this.borderRadius = AppRadii.md,
    this.backgroundColor,
    this.borderColor,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final VoidCallback? onPressed;
  final bool hoverable;
  final double borderRadius;
  final Color? backgroundColor;
  final Color? borderColor;

  @override
  State<AppCard> createState() => _AppCardState();
}

class _AppCardState extends State<AppCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = FluentTheme.of(context);
    final interactive = widget.onPressed != null;
    final shouldElevate = widget.hoverable && _hovered && interactive;
    final baseColor = widget.backgroundColor ?? theme.cardColor;

    return MouseRegion(
      onEnter: (_) {
        if (widget.hoverable) setState(() => _hovered = true);
      },
      onExit: (_) {
        if (widget.hoverable) setState(() => _hovered = false);
      },
      cursor: widget.onPressed == null
          ? MouseCursor.defer
          : SystemMouseCursors.click,
      child: GestureDetector(
        onTap: widget.onPressed,
        child: AnimatedContainer(
          duration: theme.fastAnimationDuration,
          curve: theme.animationCurve,
          margin: widget.margin,
          transform: Matrix4.translationValues(0, shouldElevate ? -1 : 0, 0),
          decoration: BoxDecoration(
            color: _hovered && interactive
                ? Color.alphaBlend(
                    AppColors.medicalAccent.lightest.withValues(alpha: 0.08),
                    baseColor,
                  )
                : baseColor,
            borderRadius: BorderRadius.circular(widget.borderRadius),
            border: Border.all(
              color:
                  widget.borderColor ?? theme.resources.cardStrokeColorDefault,
            ),
            boxShadow: shouldElevate
                ? AppShadows.raised(theme.shadowColor)
                : AppShadows.subtle(theme.shadowColor),
          ),
          child: Padding(padding: widget.padding, child: widget.child),
        ),
      ),
    );
  }
}
