import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/localization/app_localizations.dart';
import 'core/routing/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/settings/presentation/providers/settings_providers.dart';
import 'shared/providers/app_locale_provider.dart';
import 'shared/providers/theme_mode_provider.dart';

class DentalClinicApp extends ConsumerWidget {
  const DentalClinicApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final locale = ref.watch(effectiveAppLocaleProvider);
    final themeMode = ref.watch(themeModeProvider);
    final accentColor = ref
        .watch(themeAccentColorProvider)
        .maybeWhen(data: (color) => color, orElse: () => null);

    return FluentApp.router(
      title: 'Dental Clinic ERP',
      debugShowCheckedModeBanner: false,
      routerConfig: router,
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      theme: AppTheme.lightWith(accentColor: accentColor),
      darkTheme: AppTheme.darkWith(accentColor: accentColor),
      themeMode: themeMode,
    );
  }
}
