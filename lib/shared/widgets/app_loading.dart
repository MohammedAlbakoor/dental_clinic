import 'package:fluent_ui/fluent_ui.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/theme/app_spacing.dart';
import 'skeleton_loader.dart';

class AppLoading extends StatelessWidget {
  const AppLoading({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Semantics(
      label: l10n.loading,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: SkeletonLoader.list(),
      ),
    );
  }
}
