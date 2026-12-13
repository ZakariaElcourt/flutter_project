import 'package:ai_learning_dashboard/controllers/auth_controller.dart';
import 'package:ai_learning_dashboard/core/network/api_client.dart';
import 'package:ai_learning_dashboard/data/services/auth_service.dart';
import 'package:ai_learning_dashboard/l10n/app_localizations.dart';
import 'package:ai_learning_dashboard/screens/login_screen.dart';
import 'package:ai_learning_dashboard/screens/register_screen.dart';
import 'package:ai_learning_dashboard/services/token_storage.dart';
import 'package:ai_learning_dashboard/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class _Storage implements TokenStorage {
  @override
  Future<String?> readToken() async => null;
  @override
  Future<void> writeToken(String token) async {}
  @override
  Future<void> deleteToken() async {}
}

AuthController _controller() {
  final client = ApiClient(
    baseUrl: 'http://127.0.0.1:8000',
    client: MockClient((_) async => http.Response('{}', 400)),
  );
  return AuthController(
    authService: AuthService(client),
    tokenStorage: _Storage(),
    apiClient: client,
  );
}

Widget _app(Widget screen, {ThemeMode mode = ThemeMode.light}) {
  return MaterialApp(
    theme: AppTheme.lightTheme,
    darkTheme: AppTheme.darkTheme,
    themeMode: mode,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    locale: const Locale('fr'),
    home: screen,
  );
}

void main() {
  testWidgets('small register form remains usable with keyboard in dark mode', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 740);
    tester.view.viewInsets = const FakeViewPadding(bottom: 280);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetViewInsets);
    final controller = _controller();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      _app(RegisterScreen(authController: controller), mode: ThemeMode.dark),
    );
    await tester.pumpAndSettle();
    final fields = find.byType(TextField);
    expect(fields, findsNWidgets(3));
    await tester.ensureVisible(fields.last);
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(fields.last).obscureText, isTrue);
    final show = find.byTooltip('Afficher le mot de passe');
    await tester.ensureVisible(show);
    await tester.tap(show);
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(fields.last).obscureText, isFalse);
    expect(find.byTooltip('Masquer le mot de passe'), findsOneWidget);
    final submit = find.byType(FilledButton);
    await tester.ensureVisible(submit);
    await tester.pumpAndSettle();
    expect(submit.hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('desktop sign-in displays split study brand and sign-in form', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final controller = _controller();
    addTearDown(controller.dispose);
    await tester.pumpWidget(_app(LoginScreen(authController: controller)));
    await tester.pumpAndSettle();
    expect(find.text('AI Learning Dashboard'), findsOneWidget);
    expect(find.text('Connexion'), findsOneWidget);
    expect(find.text('Assistant IA'), findsOneWidget);
    expect(find.byType(TextFormField), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });
}
