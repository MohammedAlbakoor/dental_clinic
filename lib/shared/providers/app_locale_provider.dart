import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/settings/data/datasources/settings_local_cache.dart';

class AppLocaleNotifier extends Notifier<Locale?> {
  @override
  Locale? build() => const Locale('en');

  void setLocale(Locale locale) {
    state = locale;
  }
}

final appLocaleProvider = NotifierProvider<AppLocaleNotifier, Locale?>(
  AppLocaleNotifier.new,
);

final settingsAppLocaleProvider = FutureProvider<Locale?>((ref) async {
  final settings = await SettingsLocalCache().settings(
    category: 'localization',
  );
  final locale = settings
      .where((setting) => setting.key == 'locale')
      .firstOrNull
      ?.value
      ?.toString();
  return switch (locale) {
    'ar' => const Locale('ar'),
    'en' => const Locale('en'),
    _ => null,
  };
});

final effectiveAppLocaleProvider = Provider<Locale>((ref) {
  final manual = ref.watch(appLocaleProvider);
  final saved = ref
      .watch(settingsAppLocaleProvider)
      .maybeWhen(data: (locale) => locale, orElse: () => null);
  return manual ?? saved ?? const Locale('en');
});
