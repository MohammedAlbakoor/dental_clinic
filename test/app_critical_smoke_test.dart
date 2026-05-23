import 'package:dental_clinic/app.dart';
import 'package:dental_clinic/core/auth/auth_session.dart';
import 'package:dental_clinic/core/localization/app_localizations.dart';
import 'package:dental_clinic/core/permissions/permission_keys.dart';
import 'package:dental_clinic/core/routing/route_names.dart';
import 'package:dental_clinic/features/auth/data/models/auth_user.dart';
import 'package:dental_clinic/features/auth/presentation/controllers/auth_controller.dart';
import 'package:dental_clinic/shared/providers/app_locale_provider.dart';
import 'package:dental_clinic/shared/providers/theme_mode_provider.dart';
import 'package:dental_clinic/shared/widgets/app_sidebar.dart';
import 'package:dental_clinic/shared/widgets/app_topbar.dart';
import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  testWidgets('login smoke renders in English Arabic light and dark modes', (
    tester,
  ) async {
    for (final locale in const [Locale('en'), Locale('ar')]) {
      for (final mode in const [ThemeMode.light, ThemeMode.dark]) {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appLocaleProvider.overrideWith(() => _FixedLocale(locale)),
              themeModeProvider.overrideWith(() => _FixedThemeMode(mode)),
            ],
            child: const DentalClinicApp(),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byType(FluentApp), findsOneWidget);
        expect(find.byType(TextBox), findsAtLeastNWidgets(2));
      }
    }
  });

  testWidgets(
    'topbar compact actions and theme button render without backend',
    (tester) async {
      tester.view.physicalSize = const Size(560, 720);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authControllerProvider.overrideWith(
              _AuthenticatedAuthController.new,
            ),
            themeModeProvider.overrideWith(ThemeModeNotifier.new),
          ],
          child: const FluentApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: ScaffoldPage(content: AppTopBar()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Dental Clinic ERP'), findsWidgets);
      expect(find.byIcon(FluentIcons.sunny), findsOneWidget);
      expect(find.byIcon(FluentIcons.more), findsOneWidget);

      await tester.tap(find.byIcon(FluentIcons.sunny));
      await tester.pumpAndSettle();

      final container = ProviderScope.containerOf(
        tester.element(find.byType(AppTopBar)),
      );
      expect(container.read(themeModeProvider), ThemeMode.dark);
      expect(tester.takeException(), isNull);

      await tester.tap(find.byIcon(FluentIcons.more));
      await tester.pumpAndSettle();

      expect(find.byType(TextBox), findsAtLeastNWidgets(1));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'sidebar renders navigation for a full-permission admin session',
    (tester) async {
      final router = GoRouter(
        initialLocation: RoutePaths.dashboard,
        routes: [
          ShellRoute(
            builder: (context, state, child) => AppSidebar(child: child),
            routes: [
              GoRoute(
                path: RoutePaths.dashboard,
                builder: (context, state) => const Text('dashboard body'),
              ),
            ],
          ),
          GoRoute(
            path: RoutePaths.login,
            builder: (context, state) => const Text('login target'),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authControllerProvider.overrideWith(
              _AuthenticatedAuthController.new,
            ),
          ],
          child: FluentApp.router(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Dashboard'), findsWidgets);
      expect(find.text('Patients'), findsWidgets);
      expect(find.text('dashboard body'), findsOneWidget);
    },
  );

  testWidgets(
    'sidebar shows a no-permissions state instead of crashing when navigation is empty',
    (tester) async {
      final router = GoRouter(
        initialLocation: '/empty-shell',
        routes: [
          ShellRoute(
            builder: (context, state, child) => AppSidebar(child: child),
            routes: [
              GoRoute(
                path: '/empty-shell',
                builder: (context, state) => const SizedBox.shrink(),
              ),
            ],
          ),
          GoRoute(
            path: RoutePaths.login,
            builder: (context, state) => const Text('login target'),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authControllerProvider.overrideWith(
              _NoPermissionAuthController.new,
            ),
          ],
          child: FluentApp.router(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('No available workspace'), findsOneWidget);
      expect(find.text('Log out'), findsOneWidget);

      await tester.tap(find.text('Log out'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('login target'), findsOneWidget);
    },
  );

  testWidgets(
    'authenticated user with no permissions can log out from access denied',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authControllerProvider.overrideWith(
              _NoPermissionAuthController.new,
            ),
            appLocaleProvider.overrideWith(
              () => _FixedLocale(const Locale('en')),
            ),
            themeModeProvider.overrideWith(
              () => _FixedThemeMode(ThemeMode.light),
            ),
          ],
          child: const DentalClinicApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Access denied'), findsOneWidget);
      expect(find.text('Log out'), findsOneWidget);

      await tester.tap(find.text('Log out'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(TextBox), findsAtLeastNWidgets(2));
    },
  );
}

class _FixedLocale extends AppLocaleNotifier {
  _FixedLocale(this.locale);

  final Locale locale;

  @override
  Locale build() => locale;
}

class _FixedThemeMode extends ThemeModeNotifier {
  _FixedThemeMode(this.mode);

  final ThemeMode mode;

  @override
  ThemeMode build() => mode;
}

class _AuthenticatedAuthController extends AuthController {
  @override
  AuthState build() {
    return AuthState(
      isLoading: false,
      isRestoring: false,
      session: AuthSession(
        userId: '1',
        accessToken: 'test-token',
        permissions: PermissionKeys.all.toSet(),
      ),
      currentUser: const AuthUser(
        id: 1,
        uuid: '00000000-0000-4000-8000-000000000001',
        name: 'QA Admin',
        email: 'qa@example.com',
        status: 'active',
        permissions: PermissionKeys.all,
      ),
    );
  }

  @override
  Future<void> restoreSession() async {}

  @override
  Future<void> logout() async {
    state = AuthState.initial();
  }
}

class _NoPermissionAuthController extends AuthController {
  @override
  AuthState build() {
    return const AuthState(
      isLoading: false,
      isRestoring: false,
      session: AuthSession(
        userId: '2',
        accessToken: 'limited-token',
        permissions: <String>{},
      ),
      currentUser: AuthUser(
        id: 2,
        uuid: '00000000-0000-4000-8000-000000000002',
        name: 'No Permissions',
        email: 'no-permissions@example.com',
        status: 'active',
        permissions: <String>{},
      ),
    );
  }

  @override
  Future<void> restoreSession() async {}

  @override
  Future<void> logout() async {
    state = AuthState.initial();
  }
}
