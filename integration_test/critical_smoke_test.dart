import 'package:dental_clinic/app.dart';
import 'package:dental_clinic/features/auth/presentation/controllers/auth_controller.dart';
import 'package:dental_clinic/shared/providers/app_locale_provider.dart';
import 'package:dental_clinic/shared/providers/theme_mode_provider.dart';
import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('unauthenticated critical smoke renders login in Arabic dark mode', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith(_UnauthenticatedAuthController.new),
          appLocaleProvider.overrideWith(() => _ArabicLocale()),
          themeModeProvider.overrideWith(() => _DarkMode()),
        ],
        child: const DentalClinicApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(FluentApp), findsOneWidget);
    expect(find.byType(TextBox), findsAtLeastNWidgets(2));
    expect(find.byType(PasswordBox), findsOneWidget);
  });
}

class _UnauthenticatedAuthController extends AuthController {
  @override
  AuthState build() => AuthState.initial();

  @override
  Future<void> restoreSession() async {}
}

class _ArabicLocale extends AppLocaleNotifier {
  @override
  Locale build() => const Locale('ar');
}

class _DarkMode extends ThemeModeNotifier {
  @override
  ThemeMode build() => ThemeMode.dark;
}
