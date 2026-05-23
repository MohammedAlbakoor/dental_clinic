import 'package:fluent_ui/fluent_ui.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/theme/app_spacing.dart';
import 'app_button.dart';

class QuickAddAction {
  const QuickAddAction({
    required this.label,
    required this.onPressed,
    this.icon = FluentIcons.add,
    this.disabledReason,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData icon;
  final String? disabledReason;
}

class QuickAddMenu extends StatefulWidget {
  const QuickAddMenu({
    this.actions = const [],
    this.compact = false,
    super.key,
  });

  final List<QuickAddAction> actions;
  final bool compact;

  @override
  State<QuickAddMenu> createState() => _QuickAddMenuState();
}

class _QuickAddMenuState extends State<QuickAddMenu> {
  final FlyoutController _controller = FlyoutController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return FlyoutTarget(
      controller: _controller,
      child: AppButton.primary(
        label: widget.compact ? '' : l10n.quickAdd,
        icon: FluentIcons.add,
        compact: true,
        onPressed: () {
          _controller.showFlyout<void>(
            placementMode: FlyoutPlacementMode.bottomRight.resolve(
              Directionality.of(context),
            ),
            builder: (context) => MenuFlyout(
              constraints: const BoxConstraints(minWidth: 220),
              items: widget.actions.isEmpty
                  ? [
                      MenuFlyoutItem(
                        leading: const Icon(FluentIcons.info),
                        text: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(l10n.noQuickActionsTitle),
                            const SizedBox(height: AppSpacing.xxs),
                            Text(
                              l10n.noQuickActionsMessage,
                              style: FluentTheme.of(context).typography.caption,
                            ),
                          ],
                        ),
                        onPressed: null,
                      ),
                    ]
                  : [
                      for (final action in widget.actions)
                        MenuFlyoutItem(
                          leading: Icon(action.icon),
                          text: action.disabledReason == null
                              ? Text(action.label)
                              : Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(action.label),
                                    const SizedBox(height: AppSpacing.xxs),
                                    Text(
                                      action.disabledReason!,
                                      style: FluentTheme.of(
                                        context,
                                      ).typography.caption,
                                    ),
                                  ],
                                ),
                          onPressed: action.onPressed,
                        ),
                    ],
            ),
          );
        },
      ),
    );
  }
}
