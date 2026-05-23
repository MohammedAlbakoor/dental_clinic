import 'package:dental_clinic/app.dart';
import 'package:dental_clinic/core/security/secure_storage_service.dart';
import 'package:dental_clinic/shared/providers/app_locale_provider.dart';
import 'package:dental_clinic/shared/providers/theme_mode_provider.dart';
import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  const runBackendLoginTest = bool.fromEnvironment('RUN_BACKEND_LOGIN_TEST');

  testWidgets('seeded admin can log in through the Flutter UI', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          secureStorageServiceProvider.overrideWithValue(
            _MemorySecureStorageService(),
          ),
          appLocaleProvider.overrideWith(() => _EnglishLocale()),
          themeModeProvider.overrideWith(() => _LightMode()),
        ],
        child: const DentalClinicApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(TextBox), findsAtLeastNWidgets(1));
    expect(find.byType(PasswordBox), findsOneWidget);

    await tester.enterText(find.byType(TextBox).first, 'admin@example.com');
    await tester.enterText(find.byType(PasswordBox), 'password');
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle(const Duration(seconds: 5));

    expect(tester.takeException(), isNull);
    expect(
      find.textContaining('The provided credentials are invalid'),
      findsNothing,
    );
    expect(find.text('Dashboard'), findsWidgets);
  }, skip: !runBackendLoginTest);
}

class _MemorySecureStorageService extends SecureStorageService {
  _MemorySecureStorageService() : super(const FlutterSecureStorage());

  String? _accessToken;
  String? _refreshToken;
  String? _authSessionJson;
  String? _currentUserJson;

  @override
  Future<String?> readAccessToken() async => _accessToken;

  @override
  Future<void> writeAccessToken(String token) async {
    _accessToken = token;
  }

  @override
  Future<String?> readRefreshToken() async => _refreshToken;

  @override
  Future<void> writeRefreshToken(String token) async {
    _refreshToken = token;
  }

  @override
  Future<String?> readAuthSessionJson() async => _authSessionJson;

  @override
  Future<void> writeAuthSessionJson(String value) async {
    _authSessionJson = value;
  }

  @override
  Future<String?> readCurrentUserJson() async => _currentUserJson;

  @override
  Future<void> writeCurrentUserJson(String value) async {
    _currentUserJson = value;
  }

  @override
  Future<void> clearSession() async {
    _accessToken = null;
    _refreshToken = null;
    _authSessionJson = null;
    _currentUserJson = null;
  }
}

class _EnglishLocale extends AppLocaleNotifier {
  @override
  Locale build() => const Locale('en');
}

class _LightMode extends ThemeModeNotifier {
  @override
  ThemeMode build() => ThemeMode.light;
}
