import 'package:fluent_ui/fluent_ui.dart';

import 'app_colors.dart';
import 'app_typography.dart';

class AppTheme {
  const AppTheme._();

  static FluentThemeData get light => lightWith();

  static FluentThemeData get dark => darkWith();

  static FluentThemeData lightWith({AccentColor? accentColor}) {
    final accent = accentColor ?? AppColors.medicalAccent;
    return FluentThemeData(
      brightness: Brightness.light,
      accentColor: accent,
      scaffoldBackgroundColor: AppColors.lightScaffold,
      micaBackgroundColor: AppColors.lightPane,
      cardColor: AppColors.lightSurface,
      fontFamily: AppTypography.fontFamily,
      selectionColor: accent.lightest,
    );
  }

  static FluentThemeData darkWith({AccentColor? accentColor}) {
    final accent = accentColor ?? AppColors.medicalAccent;
    return FluentThemeData(
      brightness: Brightness.dark,
      accentColor: accent,
      scaffoldBackgroundColor: AppColors.darkScaffold,
      micaBackgroundColor: AppColors.darkPane,
      cardColor: AppColors.darkSurface,
      fontFamily: AppTypography.fontFamily,
      selectionColor: accent.darker,
    );
  }

  static AccentColor accentFromHex(String? value) {
    final normalized = value?.trim().replaceFirst('#', '');
    if (normalized == null ||
        !RegExp(r'^[0-9A-Fa-f]{6}$').hasMatch(normalized)) {
      return AppColors.medicalAccent;
    }
    final color = Color(0xff000000 | int.parse(normalized, radix: 16));
    return color.toAccentColor();
  }
}
