import 'package:fluent_ui/fluent_ui.dart';

class AppShadows {
  const AppShadows._();

  static List<BoxShadow> subtle(Color color) {
    return [
      BoxShadow(
        color: color.withValues(alpha: 0.08),
        offset: const Offset(0, 4),
        blurRadius: 14,
      ),
    ];
  }

  static List<BoxShadow> raised(Color color) {
    return [
      BoxShadow(
        color: color.withValues(alpha: 0.14),
        offset: const Offset(0, 10),
        blurRadius: 24,
      ),
    ];
  }
}
