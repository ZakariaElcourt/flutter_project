import 'dart:convert';

import 'package:ai_learning_dashboard/controllers/app_preferences_controller.dart';
import 'package:ai_learning_dashboard/controllers/auth_controller.dart';
import 'package:ai_learning_dashboard/core/network/api_client.dart';
import 'package:ai_learning_dashboard/data/services/auth_service.dart';
import 'package:ai_learning_dashboard/l10n/app_localizations.dart';
import 'package:ai_learning_dashboard/main.dart';
import 'package:ai_learning_dashboard/services/dashboard_repository.dart';
import 'package:ai_learning_dashboard/services/fast_api_statistics_repository.dart';
import 'package:ai_learning_dashboard/services/modules_repository.dart';
import 'package:ai_learning_dashboard/services/settings_repository.dart';
import 'package:ai_learning_dashboard/services/study_sessions_repository.dart';
import 'package:ai_learning_dashboard/services/token_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class _MemStorage implements TokenStorage {
  String? token;
  @override
  Future<String?> readToken() async => token;
  @override
  Future<void> writeToken(String value) async => token = value;
  @override
  Future<void> deleteToken() async => token = null;
}

void main() {
  test('FR EN AR use the same pedagogical threshold', () async {
    for (final language in ['fr', 'en', 'ar']) {
      final copy = await AppLocalizations.delegate.load(Locale(language));
      expect(copy.weakModuleReason, contains('12/20'));
      expect(copy.recommendationsExplanation, contains('12/20'));
      final reason = copy.recommendationReasonBelowTwelve('11.99');
      expect(reason, contains(language == 'ar' ? '12 من 20' : '12/20'));
    }
  });

  test(
    'AppLocalizations supports fr, en, ar and translates keys + plurals',
    () async {
      final fr = await AppLocalizations.delegate.load(const Locale('fr'));
      final en = await AppLocalizations.delegate.load(const Locale('en'));
      final ar = await AppLocalizations.delegate.load(const Locale('ar'));

      expect(fr.authLoginTitle, 'Connexion');
      expect(en.authLoginTitle, 'Sign In');
      expect(ar.authLoginTitle, 'تسجيل الدخول');

      expect(fr.modulesAssessmentCount(1), '1 évaluation');
      expect(en.modulesAssessmentCount(2), '2 assessments');
      expect(ar.modulesAssessmentCount(1), 'تقييم واحد');
    },
  );

  testWidgets(
    'Arabic locale activates RTL, persists per user, and resets to fr on logout',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 860));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final storage = _MemStorage();
      String currentLang = 'ar';
      final apiClient = ApiClient(
        baseUrl: 'http://127.0.0.1:8000',
        client: MockClient((request) async {
          if (request.url.path == '/auth/login') {
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            final email = body['email'] as String;
            currentLang = email.split('@').first;
            return http.Response(
              jsonEncode({
                'access_token': 'tok-$email',
                'token_type': 'bearer',
                'expires_in': 1800,
                'user': {
                  'id': email == 'ar@gmail.com' ? 1 : 2,
                  'email': email,
                  'is_active': true,
                  'created_at': '2026-01-01T00:00:00',
                  'updated_at': '2026-01-01T00:00:00',
                },
              }),
              200,
            );
          }
          if (request.url.path == '/preferences/') {
            return http.Response(
              jsonEncode({
                'id': 1,
                'profile_id': 1,
                'theme': 'system',
                'notifications_enabled': true,
                'language': currentLang,
                'updated_at': '2026-01-01T00:00:00',
              }),
              200,
            );
          }
          if (request.url.path == '/dashboard/') {
            return http.Response(
              jsonEncode({
                'total_modules': 0,
                'total_assessments': 0,
                'total_study_sessions': 0,
                'overall_average': null,
                'total_study_minutes': 0,
                'total_study_hours': 0.0,
                'total_study_time': '0 h 00 min',
                'modules': [],
                'recent_assessments': [],
                'grade_evolution': [],
              }),
              200,
            );
          }
          if (request.url.path == '/statistics/') {
            return http.Response(
              jsonEncode({'detail': 'Erreur de test FastAPI'}),
              500,
            );
          }
          if (request.url.path == '/modules/' ||
              request.url.path == '/study-sessions/') {
            return http.Response('[]', 200);
          }
          return http.Response('{}', 404);
        }),
      );

      final authController = AuthController(
        authService: AuthService(apiClient),
        tokenStorage: storage,
        apiClient: apiClient,
      );
      final prefsController = AppPreferencesController(
        repository: FastApiSettingsRepository(client: apiClient),
      );

      await tester.pumpWidget(
        AiLearningDashboardApp(
          authController: authController,
          preferencesController: prefsController,
          repository: FastApiDashboardRepository(client: apiClient),
          modulesRepository: FastApiModulesRepository(client: apiClient),
          studySessionsRepository: FastApiStudySessionsRepository(
            client: apiClient,
          ),
          settingsRepository: FastApiSettingsRepository(client: apiClient),
          statisticsRepository: FastApiStatisticsRepository(client: apiClient),
        ),
      );
      await authController.initialize();
      await tester.pumpAndSettle();

      // Default before login is French LTR
      expect(prefsController.locale, const Locale('fr'));
      expect(
        Directionality.of(tester.element(find.text('Connexion'))),
        TextDirection.ltr,
      );

      for (final language in ['fr', 'en', 'ar']) {
        await authController.login(
          email: '$language@gmail.com',
          password: 'password1234',
        );
        await tester.pumpAndSettle();

        final locale = Locale(language);
        final copy = await AppLocalizations.delegate.load(locale);
        expect(prefsController.locale, locale);
        final navigation = tester.widget<NavigationBar>(
          find.byType(NavigationBar),
        );
        expect(navigation.destinations, hasLength(6));
        expect(
          find.descendant(
            of: find.byType(NavigationBar),
            matching: find.text(copy.navHome),
          ),
          findsOneWidget,
        );
        expect(
          Directionality.of(
            tester.element(
              find.descendant(
                of: find.byType(NavigationBar),
                matching: find.text(copy.navHome),
              ),
            ),
          ),
          language == 'ar' ? TextDirection.rtl : TextDirection.ltr,
        );

        await tester.tap(
          find.descendant(
            of: find.byType(NavigationBar),
            matching: find.text(copy.navModules),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text(copy.modulesEmptyTitle), findsOneWidget);

        await tester.tap(
          find.descendant(
            of: find.byType(NavigationBar),
            matching: find.text(copy.navSessions),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text(copy.sessionsEmptyTitle), findsOneWidget);

        await tester.tap(
          find.descendant(
            of: find.byType(NavigationBar),
            matching: find.text(copy.navStatistics),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text(copy.statisticsLoadErrorTitle), findsOneWidget);
        final dates = find.byTooltip(copy.dateRangeChoose);
        expect(dates, findsOneWidget);
        if (language == 'ar') {
          await tester.tap(dates);
          await tester.pumpAndSettle();
          final picker = find.byType(DateRangePickerDialog);
          expect(picker, findsOneWidget);
          expect(Directionality.of(tester.element(picker)), TextDirection.rtl);
          Navigator.of(tester.element(picker)).pop();
          await tester.pumpAndSettle();
        }
        if (language == 'fr') {
          expect(find.textContaining('Erreur de test FastAPI'), findsOneWidget);
        } else {
          expect(find.text(copy.commonRequestFailed), findsOneWidget);
          expect(find.textContaining('Erreur de test FastAPI'), findsNothing);
        }

        await tester.tap(
          find.descendant(
            of: find.byType(NavigationBar),
            matching: find.text(copy.navProfile),
          ),
        );
        await tester.pumpAndSettle();
        final intro = find.text(copy.settingsProfileIntro);
        expect(intro, findsOneWidget);
        expect(
          Directionality.of(tester.element(intro)),
          language == 'ar' ? TextDirection.rtl : TextDirection.ltr,
        );
        await authController.logout();
        await tester.pumpAndSettle();
        expect(prefsController.locale, const Locale('fr'));
        expect(find.text('Connexion'), findsOneWidget);
      }
    },
  );
}
