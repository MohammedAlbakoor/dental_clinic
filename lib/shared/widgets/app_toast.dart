import 'package:fluent_ui/fluent_ui.dart';

enum AppToastType { info, success, warning, error }

class AppToast {
  const AppToast._();

  static Future<void> show(
    BuildContext context, {
    required String title,
    String? message,
    AppToastType type = AppToastType.info,
    Duration duration = const Duration(seconds: 3),
    Alignment alignment = Alignment.bottomCenter,
  }) {
    return displayInfoBar(
      context,
      duration: duration,
      alignment: alignment,
      builder: (context, close) => InfoBar(
        title: Text(title),
        content: message == null ? null : Text(message),
        severity: _severity(type),
        onClose: close,
      ),
    );
  }

  static InfoBarSeverity _severity(AppToastType type) {
    switch (type) {
      case AppToastType.info:
        return InfoBarSeverity.info;
      case AppToastType.success:
        return InfoBarSeverity.success;
      case AppToastType.warning:
        return InfoBarSeverity.warning;
      case AppToastType.error:
        return InfoBarSeverity.error;
    }
  }
}
