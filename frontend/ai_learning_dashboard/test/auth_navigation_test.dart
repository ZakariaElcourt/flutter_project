import 'dart:convert';

import 'package:ai_learning_dashboard/controllers/auth_controller.dart';
import 'package:ai_learning_dashboard/core/network/api_client.dart';
import 'package:ai_learning_dashboard/data/services/auth_service.dart';
import 'package:ai_learning_dashboard/main.dart';
import 'package:ai_learning_dashboard/screens/login_screen.dart';
import 'package:ai_learning_dashboard/services/dashboard_repository.dart';
import 'package:ai_learning_dashboard/services/modules_repository.dart';
import 'package:ai_learning_dashboard/services/settings_repository.dart';
import 'package:ai_learning_dashboard/services/study_sessions_repository.dart';
import 'package:ai_learning_dashboard/services/token_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class _MemoryTokenStorage implements TokenStorage {
  String? token;

  @override
  Future<String?> readToken() async => token;

  @override
  Future<void> writeToken(String value) async => token = value;

  @override
  Future<void> deleteToken() async => token = null;
}

Map<String, Object?> _emptyDashboardJson() => {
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
};

void main() {
  testWidgets(
    'unauthenticated startup shows LoginScreen and no business screen',
    (tester) async {
      final storage = _MemoryTokenStorage();
      final apiClient = ApiClient(
        baseUrl: 'http://127.0.0.1:8000',
        client: MockClient((_) async => http.Response('{}', 500)),
      );
      final authController = AuthController(
        authService: AuthService(apiClient),
        tokenStorage: storage,
        apiClient: apiClient,
      );

      await tester.pumpWidget(
        AiLearningDashboardApp(authController: authController),
      );
      await authController.initialize();
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.text('Connexion'), findsOneWidget);
    },
  );

  testWidgets(
    'login -> dashboard -> logout returns immediately to LoginScreen',
    (tester) async {
      final storage = _MemoryTokenStorage();
      final apiClient = ApiClient(
        baseUrl: 'http://127.0.0.1:8000',
        client: MockClient((request) async {
          if (request.url.path == '/auth/login') {
            return http.Response(
              jsonEncode({
                'access_token': 'tok-1',
                'token_type': 'bearer',
                'expires_in': 1800,
                'user': {
                  'id': 1,
                  'email': 'u1@example.com',
                  'is_active': true,
                  'created_at': '2026-01-01T00:00:00',
                  'updated_at': '2026-01-01T00:00:00',
                },
              }),
              200,
            );
          }
          if (request.url.path == '/dashboard/') {
            return http.Response(jsonEncode(_emptyDashboardJson()), 200);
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

      await tester.pumpWidget(
        AiLearningDashboardApp(
          authController: authController,
          repository: FastApiDashboardRepository(client: apiClient),
          modulesRepository: FastApiModulesRepository(client: apiClient),
          studySessionsRepository: FastApiStudySessionsRepository(
            client: apiClient,
          ),
          settingsRepository: FastApiSettingsRepository(client: apiClient),
        ),
      );
      await authController.initialize();
      await tester.pumpAndSettle();
      expect(find.byType(LoginScreen), findsOneWidget);

      await authController.login(
        email: 'u1@example.com',
        password: 'password1234',
      );
      await tester.pumpAndSettle();
      expect(find.byType(LoginScreen), findsNothing);

      await authController.logout();
      await tester.pumpAndSettle();
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(storage.token, isNull);
    },
  );
}
