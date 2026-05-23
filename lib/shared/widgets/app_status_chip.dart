import 'package:fluent_ui/fluent_ui.dart';

import '../../core/theme/app_colors.dart';
import 'app_badge.dart';

enum AppStatusTone { neutral, success, warning, danger, info }

class AppStatusChip extends StatelessWidget {
  const AppStatusChip({
    required this.label,
    this.tone = AppStatusTone.neutral,
    this.icon,
    super.key,
  });

  final String label;
  final AppStatusTone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return AppBadge(label: label, icon: icon, color: _color(context));
  }

  Color _color(BuildContext context) {
    final theme = FluentTheme.of(context);
    switch (tone) {
      case AppStatusTone.success:
        return AppColors.success;
      case AppStatusTone.warning:
        return AppColors.warning;
      case AppStatusTone.danger:
        return AppColors.danger;
      case AppStatusTone.info:
        return theme.accentColor;
      case AppStatusTone.neutral:
        return theme.resources.textFillColorSecondary;
    }
  }
}
