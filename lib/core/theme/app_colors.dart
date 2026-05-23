import 'package:fluent_ui/fluent_ui.dart';

class AppColors {
  const AppColors._();

  static final AccentColor medicalAccent = AccentColor.swatch(const {
    'darkest': Color(0xFF043A4A),
    'darker': Color(0xFF075B72),
    'dark': Color(0xFF087D96),
    'normal': Color(0xFF0A9DB5),
    'light': Color(0xFF3CB6C8),
    'lighter': Color(0xFF8FD7E1),
    'lightest': Color(0xFFDDF5F8),
  });

  static const Color lightScaffold = Color(0xFFF5FAFD);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightPane = Color(0xFFEAF4F8);
  static const Color darkScaffold = Color(0xFF101923);
  static const Color darkSurface = Color(0xFF172331);
  static const Color darkPane = Color(0xFF0C141D);
  static const Color success = Color(0xFF149E68);
  static const Color warning = Color(0xFFC77D08);
  static const Color danger = Color(0xFFD13438);
}
