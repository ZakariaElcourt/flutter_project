import 'dart:convert';

import 'package:ai_learning_dashboard/controllers/app_preferences_controller.dart';
import 'package:ai_learning_dashboard/controllers/auth_controller.dart';
import 'package:ai_learning_dashboard/core/network/api_client.dart';
import 'package:ai_learning_dashboard/data/services/auth_service.dart';
import 'package:ai_learning_dashboard/main.dart';
import 'package:ai_learning_dashboard/models/api/user_preferences_model.dart';
import 'package:ai_learning_dashboard/services/dashboard_repository.dart';
import 'package:ai_learning_dashboard/services/modules_repository.dart';
import 'package:ai_learning_dashboard/services/settings_repository.dart';
import 'package:ai_learning_dashboard/services/study_sessions_repository.dart';
import 'package:ai_learning_dashboard/services/token_storage.dart';
import 'package:ai_learning_dashboard/theme/app_theme.dart';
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

class _FakeSettingsRepository implements SettingsRepository {
  UserPreferencesModel? prefs;
  bool failOnUpdate = false;

  @override
  Future<UserPreferencesModel?> fetchPreferences() async => prefs;

  @override
  Future<UserPreferencesModel> updatePreferences(
    int profileId,
    UserPreferencesInput input,
  ) async {
    if (failOnUpdate) {
      throw const SettingsRepositoryException('Erreur réseau simulée');
    }
    prefs = UserPreferencesModel(
      id: 1,
      profileId: profileId,
      theme: input.theme,
      notificationsEnabled: input.notificationsEnabled,
      language: input.language,
      updatedAt: DateTime(2026, 1, 1),
    );
    return prefs!;
  }

  @override
  Future<UserPreferencesModel> createPreferences(
    int profileId,
    UserPreferencesInput input,
  ) => updatePreferences(profileId, input);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('AppPreferencesController loads light/dark/system and resets', () async {
    final repo = _FakeSettingsRepository()
      ..prefs = UserPreferencesModel(
        id: 1,
        profileId: 1,
        theme: 'dark',
        notificationsEnabled: true,
        language: 'fr',
        updatedAt: DateTime(2026, 1, 1),
      );
    final controller = AppPreferencesController(repository: repo);

    await controller.loadForAuthenticatedUser();
    expect(controller.themeMode, ThemeMode.dark);

    final ok = await controller.setTheme('light');
    expect(ok, isTrue);
    expect(controller.themeMode, ThemeMode.light);

    repo.failOnUpdate = true;
    final fail = await controller.setTheme('dark');
    expect(fail, isFalse);
    expect(controller.themeMode, ThemeMode.light);
    expect(controller.errorMessage, isNotNull);

    controller.reset();
    expect(controller.themeMode, ThemeMode.system);
    expect(controller.preferences, isNull);
  });

  testWidgets(
    'App applies user theme on login, resets on logout, and isolates accounts',
    (tester) async {
      final storage = _MemStorage();
      String currentTheme = 'dark';
      final apiClient = ApiClient(
        baseUrl: 'http://127.0.0.1:8000',
        client: MockClient((request) async {
          if (request.url.path == '/auth/login') {
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            final email = body['email'] as String;
            currentTheme = email == 'synthetic-fixture-1@example.com' ? 'dark' : 'light';
            return http.Response(
              jsonEncode({
                'access_token': 'tok-$email',
                'token_type': 'bearer',
                'expires_in': 1800,
                'user': {
                  'id': email == 'synthetic-fixture-1@example.com' ? 1 : 2,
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
                'theme': currentTheme,
                'notifications_enabled': true,
                'language': 'fr',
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
        ),
      );
      await authController.initialize();
      await tester.pumpAndSettle();

      await authController.login(
        email: 'synthetic-fixture-1@example.com',
        password: 'password1234',
      );
      await tester.pumpAndSettle();
      expect(prefsController.themeMode, ThemeMode.dark);
      expect(
        tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
        ThemeMode.dark,
      );
      expect(AppTheme.darkTheme.brightness, Brightness.dark);

      await authController.logout();
      await tester.pumpAndSettle();
      expect(prefsController.themeMode, ThemeMode.system);

      await authController.login(
        email: 'synthetic-fixture-3@example.com',
        password: 'password1234',
      );
      await tester.pumpAndSettle();
      expect(prefsController.themeMode, ThemeMode.light);
    },
  );
}
