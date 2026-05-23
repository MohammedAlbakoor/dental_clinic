import 'package:fluent_ui/fluent_ui.dart';

import '../../core/theme/app_radii.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_shadows.dart';

class DetailSidePanel extends StatelessWidget {
  const DetailSidePanel({
    required this.visible,
    required this.title,
    required this.child,
    this.onClose,
    this.actions = const [],
    this.width = 420,
    super.key,
  });

  final bool visible;
  final String title;
  final Widget child;
  final VoidCallback? onClose;
  final List<Widget> actions;
  final double width;

  @override
  Widget build(BuildContext context) {
    final theme = FluentTheme.of(context);
    final direction = Directionality.of(context);
    final hiddenOffset = direction == TextDirection.rtl
        ? const Offset(-1, 0)
        : const Offset(1, 0);

    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth = constraints.maxWidth - (AppSpacing.md * 2);
        final panelWidth = availableWidth <= 0
            ? width
            : width.clamp(280.0, availableWidth).toDouble();

        return IgnorePointer(
          ignoring: !visible,
          child: Align(
            alignment: AlignmentDirectional.centerEnd,
            child: AnimatedSlide(
              offset: visible ? Offset.zero : hiddenOffset,
              duration: theme.mediumAnimationDuration,
              curve: theme.animationCurve,
              child: AnimatedOpacity(
                opacity: visible ? 1 : 0,
                duration: theme.fastAnimationDuration,
                child: Container(
                  width: panelWidth,
                  height: double.infinity,
                  margin: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: theme.cardColor,
                    borderRadius: BorderRadius.circular(AppRadii.md),
                    border: Border.all(
                      color: theme.resources.cardStrokeColorDefault,
                    ),
                    boxShadow: AppShadows.raised(theme.shadowColor),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.typography.subtitle,
                              ),
                            ),
                            ...actions,
                            if (onClose != null)
                              IconButton(
                                icon: const Icon(FluentIcons.chrome_close),
                                onPressed: onClose,
                              ),
                          ],
                        ),
                      ),
                      Divider(
                        style: DividerThemeData(
                          horizontalMargin: EdgeInsets.zero,
                          thickness: 1,
                          decoration: BoxDecoration(
                            color: theme.resources.cardStrokeColorDefault,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          child: child,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
