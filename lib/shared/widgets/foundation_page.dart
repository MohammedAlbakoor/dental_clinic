import 'package:fluent_ui/fluent_ui.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/theme/app_spacing.dart';
import 'app_card.dart';
import 'app_error_view.dart';

class FoundationHomePage extends StatelessWidget {
  const FoundationHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return ScaffoldPage(
      header: PageHeader(title: Text(l10n.dashboard)),
      content: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                FluentIcons.build,
                color: FluentTheme.of(context).accentColor,
                size: 32,
              ),
              const SizedBox(height: 16),
              Text(
                l10n.foundationReadyTitle,
                style: FluentTheme.of(context).typography.subtitle,
              ),
              const SizedBox(height: 8),
              Text(l10n.foundationReadyMessage),
            ],
          ),
        ),
      ),
    );
  }
}

class NotFoundPage extends StatelessWidget {
  const NotFoundPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return ScaffoldPage(
      content: AppErrorView(
        title: l10n.notFoundTitle,
        message: l10n.notFoundMessage,
      ),
    );
  }
}
