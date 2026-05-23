import 'package:fluent_ui/fluent_ui.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/theme/app_radii.dart';
import '../../core/theme/app_spacing.dart';
import 'app_button.dart';

class AppDialog extends StatelessWidget {
  const AppDialog({
    required this.title,
    required this.content,
    this.icon,
    this.actions = const [],
    this.maxWidth = 460,
    super.key,
  });

  final String title;
  final Widget content;
  final IconData? icon;
  final List<Widget> actions;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final theme = FluentTheme.of(context);

    return ContentDialog(
      constraints: BoxConstraints(maxWidth: maxWidth),
      style: ContentDialogThemeData(
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(AppRadii.md),
          border: Border.all(color: theme.resources.cardStrokeColorDefault),
        ),
      ),
      title: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, color: theme.accentColor),
            const SizedBox(width: AppSpacing.sm),
          ],
          Expanded(
            child: Text(title, maxLines: 2, overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
      content: Padding(
        padding: const EdgeInsetsDirectional.only(top: AppSpacing.sm),
        child: content,
      ),
      actions: actions,
    );
  }
}

Future<T?> showAppDialog<T>({
  required BuildContext context,
  required String title,
  required Widget content,
  IconData? icon,
  List<Widget> actions = const [],
  double maxWidth = 460,
  bool barrierDismissible = true,
}) {
  return showDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    builder: (context) => AppDialog(
      title: title,
      content: content,
      icon: icon,
      actions: actions,
      maxWidth: maxWidth,
    ),
  );
}

class ConfirmDialog extends StatelessWidget {
  const ConfirmDialog({
    required this.title,
    required this.message,
    this.confirmLabel,
    this.cancelLabel,
    this.destructive = false,
    super.key,
  });

  final String title;
  final String message;
  final String? confirmLabel;
  final String? cancelLabel;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return AppDialog(
      title: title,
      icon: destructive
          ? FluentIcons.delete
          : FluentIcons.status_circle_question_mark,
      content: Text(message),
      actions: [
        AppButton.secondary(
          label: cancelLabel ?? l10n.cancel,
          onPressed: () =>
              Navigator.of(context, rootNavigator: true).pop(false),
        ),
        AppButton(
          label: confirmLabel ?? l10n.confirm,
          variant: destructive
              ? AppButtonVariant.danger
              : AppButtonVariant.primary,
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(true),
        ),
      ],
    );
  }

  static Future<bool> show({
    required BuildContext context,
    required String title,
    required String message,
    String? confirmLabel,
    String? cancelLabel,
    bool destructive = false,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => ConfirmDialog(
        title: title,
        message: message,
        confirmLabel: confirmLabel,
        cancelLabel: cancelLabel,
        destructive: destructive,
      ),
    );

    return confirmed ?? false;
  }
}
