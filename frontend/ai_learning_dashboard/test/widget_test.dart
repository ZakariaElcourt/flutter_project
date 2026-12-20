import 'package:ai_learning_dashboard/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ai_learning_dashboard/controllers/auth_controller.dart';
import 'package:ai_learning_dashboard/controllers/dashboard_controller.dart';
import 'package:ai_learning_dashboard/data/services/auth_service.dart';
import 'package:ai_learning_dashboard/main.dart';
import 'package:ai_learning_dashboard/models/ai_insights_models.dart';
import 'package:ai_learning_dashboard/models/api/dashboard_model.dart';
import 'package:ai_learning_dashboard/models/api/ai_models.dart';
import 'package:ai_learning_dashboard/models/module_models.dart';
import 'package:ai_learning_dashboard/models/recommendation_models.dart';
import 'package:ai_learning_dashboard/screens/dashboard_screen.dart';
import 'package:ai_learning_dashboard/core/network/api_client.dart';
import 'package:ai_learning_dashboard/services/ai_insights_repository.dart';
import 'package:ai_learning_dashboard/theme/app_theme.dart';
import 'package:ai_learning_dashboard/widgets/app_bottom_nav.dart';
import 'package:ai_learning_dashboard/services/study_sessions_repository.dart';
import 'package:ai_learning_dashboard/services/settings_repository.dart';
import 'package:ai_learning_dashboard/services/recommendations_repository.dart';
import 'package:ai_learning_dashboard/models/statistics_models.dart';
import 'package:ai_learning_dashboard/services/statistics_repository.dart';

import 'package:ai_learning_dashboard/services/token_storage.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/dashboard_test_fixtures.dart';
import 'support/module_details_test_fixtures.dart';
import 'support/modules_test_fixtures.dart';
import 'support/study_sessions_test_fixtures.dart';
import 'support/settings_test_fixtures.dart';

class _TestTokenStorage implements TokenStorage {
  String? token = 'test-jwt';
  @override
  Future<String?> readToken() async => token;
  @override
  Future<void> writeToken(String value) async => token = value;
  @override
  Future<void> deleteToken() async => token = null;
}

AuthController _authenticatedController() {
  final apiClient = ApiClient(
    baseUrl: 'http://127.0.0.1:8000',
    client: MockClient((request) async {
      if (request.url.path == '/auth/me') {
        return http.Response(
          '{"id":1,"email":"t@example.com","is_active":true,"created_at":"2026-01-01T00:00:00","updated_at":"2026-01-01T00:00:00"}',
          200,
        );
      }
      return http.Response('{}', 404);
    }),
  );
  return AuthController(
    authService: AuthService(apiClient),
    tokenStorage: _TestTokenStorage(),
    apiClient: apiClient,
  )..initialize();
}

Finder _bottomLabel(String label) =>
    find.descendant(of: find.byType(AppBottomNav), matching: find.text(label));

void main() {
  testWidgets('offline banner shows partial sync and clears on recovery', (
    tester,
  ) async {
    var online = true;
    final api = ApiClient(
      client: MockClient((request) async {
        if (!online) throw http.ClientException('offline', request.url);
        if (request.url.path == '/auth/me') {
          return http.Response(
            '{"id":1,"email":"t@example.com","is_active":true,"created_at":"2026-01-01T00:00:00","updated_at":"2026-01-01T00:00:00"}',
            200,
          );
        }
        return http.Response('[]', 200);
      }),
    );
    addTearDown(api.close);
    final auth = AuthController(
      authService: AuthService(api),
      tokenStorage: _TestTokenStorage(),
      apiClient: api,
    );
    addTearDown(auth.dispose);
    await auth.initialize();
    await tester.pumpWidget(
      AiLearningDashboardApp(
        authController: auth,
        repository: TestDashboardRepository(),
        modulesRepository: _modulesRepository(),
        aiInsightsRepository: const _FailingAiInsightsRepository(),
        recommendationsRepository: _recommendationsRepository(),
        statisticsRepository: _statisticsRepository(),
        moduleDetailsRepository: MemoryModuleDetailsRepository(),
        studySessionsRepository: _sessionsRepository(),
        settingsRepository: _settingsRepository(),
      ),
    );
    await tester.pumpAndSettle();
    await api.get('/modules/');
    online = false;
    await expectLater(api.get('/modules/'), throwsA(isA<ApiException>()));
    await tester.pumpAndSettle();
    expect(find.textContaining('Lecture seule'), findsOneWidget);
    expect(
      find.textContaining('Dernière actualisation partielle'),
      findsOneWidget,
    );
    online = true;
    await api.get('/modules/');
    await tester.pumpAndSettle();
    expect(find.textContaining('Lecture seule'), findsNothing);
  });

  testWidgets('Actualise le temps lié après chaque écriture', (tester) async {
    final repository = TestDashboardRepository();
    final controller = DashboardController(repository: repository);
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('fr'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        theme: AppTheme.lightTheme,
        home: DashboardScreen(controller: controller),
      ),
    );
    for (final minutes in [25, 40, 40, 0]) {
      final time = '0 h ${minutes.toString().padLeft(2, '0')} min';
      repository.data = DashboardModel(
        totalModules: 1,
        totalAssessments: minutes == 0 ? 0 : 1,
        totalStudyMinutes: minutes,
        totalStudyHours: minutes / 60,
        totalStudyTime: time,
        modules: moduleWithoutAssessmentsDashboardModel().modules,
        recentAssessments: const [],
        gradeEvolution: const [],
      );
      await controller.refreshDashboard(afterMutation: true);
      await tester.pumpAndSettle();
      expect(find.text(time), findsOneWidget);
    }
  });

  testWidgets('Responsive workspace retains authenticated tabs across widths', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 860);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      AiLearningDashboardApp(
        authController: _authenticatedController(),
        repository: TestDashboardRepository(),
        modulesRepository: _modulesRepository(),
        aiInsightsRepository: const _FailingAiInsightsRepository(),
        recommendationsRepository: _recommendationsRepository(),
        statisticsRepository: _statisticsRepository(),
        moduleDetailsRepository: MemoryModuleDetailsRepository(),
        studySessionsRepository: _sessionsRepository(),
        settingsRepository: _settingsRepository(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(_bottomLabel('Statistiques'));
    await tester.pumpAndSettle();
    for (final width in [360.0, 390.0, 430.0, 768.0, 1024.0, 1440.0]) {
      tester.view.physicalSize = Size(width, 860);
      await tester.pumpAndSettle();
      expect(
        find.text('Mes statistiques'),
        findsOneWidget,
        reason: '$width px',
      );
      expect(
        find.byKey(const ValueKey('assistant-chat-launcher')),
        findsOneWidget,
      );
      if (width < 768) {
        expect(find.byType(AppBottomNav), findsOneWidget);
        expect(find.byType(NavigationRail), findsNothing);
      } else {
        final rail = tester.widget<NavigationRail>(find.byType(NavigationRail));
        expect(rail.selectedIndex, 3);
        expect(rail.extended, width >= 1100);
        expect(find.byType(AppBottomNav), findsNothing);
      }
      expect(tester.takeException(), isNull, reason: 'layout at $width px');
    }
    final rail = find.byType(NavigationRail);
    await tester.tap(
      find.descendant(of: rail, matching: find.byTooltip('Modules')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Mes modules'), findsOneWidget);
  });

  testWidgets('Affiche les données réelles reçues par le Dashboard', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      AiLearningDashboardApp(
        authController: _authenticatedController(),
        repository: TestDashboardRepository(),
        modulesRepository: _modulesRepository(),
        aiInsightsRepository: const _FailingAiInsightsRepository(),
        recommendationsRepository: _recommendationsRepository(),
        statisticsRepository: _statisticsRepository(),
        moduleDetailsRepository: MemoryModuleDetailsRepository(),
        studySessionsRepository: _sessionsRepository(),
        settingsRepository: _settingsRepository(),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Tableau de bord'), findsOneWidget);
    expect(find.text('Démo'), findsNothing);
    expect(find.text('Moyenne générale'), findsOneWidget);
    expect(find.text('15,4'), findsOneWidget);
    expect(find.text('Nombre de modules'), findsOneWidget);
    expect(find.text("Nombre d'évaluations"), findsOneWidget);
    expect(find.text("Temps total d'étude"), findsOneWidget);
    expect(find.text('Ajouter une évaluation'), findsOneWidget);

    final scrollable = find
        .descendant(
          of: find.byType(DashboardScreen),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('Évolution des notes'),
      250,
      scrollable: scrollable,
    );
    expect(find.text('Évolution des notes'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Moyennes par module'),
      250,
      scrollable: scrollable,
    );
    expect(find.text('Moyennes par module'), findsOneWidget);
    expect(find.text('Algorithmes Avancés'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Dernières évaluations'),
      250,
      scrollable: scrollable,
    );
    expect(find.text('Dernières évaluations'), findsOneWidget);
  });

  testWidgets('La navigation inférieure ouvre chaque destination', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(430, 860));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      AiLearningDashboardApp(
        authController: _authenticatedController(),
        repository: TestDashboardRepository(),
        modulesRepository: _modulesRepository(),
        aiInsightsRepository: const _FailingAiInsightsRepository(),
        recommendationsRepository: _recommendationsRepository(),
        statisticsRepository: _statisticsRepository(),
        moduleDetailsRepository: MemoryModuleDetailsRepository(),
        studySessionsRepository: _sessionsRepository(),
        settingsRepository: _settingsRepository(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(_bottomLabel('Modules'));
    await tester.pumpAndSettle();
    expect(find.text('Mes modules'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.visibility_outlined).first);
    await tester.pumpAndSettle();
    expect(find.text('Voir le détail du module'), findsOneWidget);
    await tester.tap(find.text('Voir le détail du module'));
    await tester.pumpAndSettle();
    expect(find.text('Détails du module'), findsOneWidget);
    expect(find.text('Aucune évaluation pour ce module'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    await tester.tap(_bottomLabel('Séances'));
    await tester.pumpAndSettle();
    expect(find.text('Séances de révision'), findsOneWidget);
    expect(find.text('Aucune séance enregistrée'), findsOneWidget);

    await tester.tap(_bottomLabel('IA'));
    await tester.pumpAndSettle();
    expect(find.text('Intelligence artificielle'), findsOneWidget);
    expect(find.text('Poser une question'), findsOneWidget);
    expect(find.text('Entraîner'), findsNothing);
    await tester.tap(find.byTooltip('Analyses avancées'));
    await tester.pumpAndSettle();
    expect(find.text('Mes analyses intelligentes'), findsOneWidget);
    expect(
      find.text('Impossible de charger tes analyses pour le moment.'),
      findsOneWidget,
    );
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Recommandations'));
    await tester.pumpAndSettle();
    expect(find.text('Recommandations pédagogiques'), findsOneWidget);
    expect(
      find.text('Impossible de charger les recommandations'),
      findsOneWidget,
    );

    await tester.tap(_bottomLabel('Profil'));
    await tester.pumpAndSettle();
    expect(find.text('Profil et paramètres'), findsOneWidget);
    expect(find.text('Aucun profil étudiant'), findsOneWidget);

    await tester.tap(_bottomLabel('Accueil'));
    await tester.pumpAndSettle();
    expect(find.text('Tableau de bord'), findsOneWidget);
  });

  testWidgets('Recharge le Dashboard au retour depuis un autre onglet', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(430, 860));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repository = TestDashboardRepository();
    await tester.pumpWidget(
      AiLearningDashboardApp(
        authController: _authenticatedController(),
        repository: repository,
        modulesRepository: _modulesRepository(),
        aiInsightsRepository: const _FailingAiInsightsRepository(),
        recommendationsRepository: _recommendationsRepository(),
        statisticsRepository: _statisticsRepository(),
        studySessionsRepository: _sessionsRepository(),
        settingsRepository: _settingsRepository(),
      ),
    );
    await tester.pumpAndSettle();
    expect(repository.dashboardFetchCount, 1);

    await tester.tap(_bottomLabel('Modules'));
    await tester.pumpAndSettle();
    await tester.tap(_bottomLabel('Accueil'));
    await tester.pumpAndSettle();

    expect(repository.dashboardFetchCount, 2);
  });

  testWidgets('Recharge les modules en ouvrant l’onglet Séances', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(430, 860));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final modulesRepository = MemoryModulesRepository();
    await tester.pumpWidget(
      AiLearningDashboardApp(
        authController: _authenticatedController(),
        repository: TestDashboardRepository(),
        modulesRepository: modulesRepository,
        aiInsightsRepository: const _FailingAiInsightsRepository(),
        recommendationsRepository: _recommendationsRepository(),
        statisticsRepository: _statisticsRepository(),
        studySessionsRepository: _sessionsRepository(),
        settingsRepository: _settingsRepository(),
      ),
    );
    await tester.pumpAndSettle();

    await modulesRepository.createModule(
      const CreateModuleRequest(
        name: 'Module ajouté après lancement',
        code: 'INFO-900',
        coefficient: 2,
      ),
    );
    await tester.tap(_bottomLabel('Séances'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();

    expect(find.text('Module ajouté après lancement'), findsOneWidget);
  });

  testWidgets('Les onglets Statistiques et Profil sont accessibles', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(430, 860));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      AiLearningDashboardApp(
        authController: _authenticatedController(),
        repository: TestDashboardRepository(),
        modulesRepository: _modulesRepository(),
        aiInsightsRepository: const _FailingAiInsightsRepository(),
        recommendationsRepository: _recommendationsRepository(),
        statisticsRepository: _statisticsRepository(),
        studySessionsRepository: _sessionsRepository(),
        settingsRepository: _settingsRepository(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(_bottomLabel('Statistiques'));
    await tester.pumpAndSettle();
    expect(find.text('Mes statistiques'), findsOneWidget);
    expect(find.text('Impossible de charger les statistiques'), findsOneWidget);

    await tester.tap(_bottomLabel('IA'));
    await tester.pumpAndSettle();
    expect(find.text('Intelligence artificielle'), findsOneWidget);

    await tester.tap(_bottomLabel('Profil'));
    await tester.pumpAndSettle();
    expect(find.text('Profil et paramètres'), findsOneWidget);
    expect(find.text('Aucun profil étudiant'), findsOneWidget);
  });

  testWidgets('Les nouveaux onglets restent utilisables sur mobile', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var selectedIndex = 0;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('fr'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(
          bottomNavigationBar: AppBottomNav(
            currentIndex: selectedIndex,
            onDestinationSelected: (index) => selectedIndex = index,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    await tester.tap(_bottomLabel('Profil'));
    await tester.pumpAndSettle();
    expect(selectedIndex, 5);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Affiche état loading puis empty et error avec reprise', (
    WidgetTester tester,
  ) async {
    final emptyController = DashboardController(
      repository: TestDashboardRepository(data: emptyDashboardModel()),
    );

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('fr'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        theme: AppTheme.lightTheme,
        home: DashboardScreen(controller: emptyController),
      ),
    );

    expect(find.text('Chargement du tableau de bord...'), findsOneWidget);

    await emptyController.loadDashboard();
    await tester.pumpAndSettle();

    expect(find.text('Aucun module ou résultat disponible'), findsOneWidget);

    final errorController = DashboardController(
      repository: TestDashboardRepository(
        error: const ApiException(
          type: ApiErrorType.connection,
          message: 'Serveur indisponible',
        ),
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('fr'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        theme: AppTheme.lightTheme,
        home: DashboardScreen(
          key: const ValueKey('error-dashboard'),
          controller: errorController,
        ),
      ),
    );

    await errorController.loadDashboard();
    await tester.pumpAndSettle();

    expect(find.text('Erreur de chargement'), findsOneWidget);
    expect(find.text('Réessayer'), findsOneWidget);
  });

  testWidgets('Un module sans évaluation reste visible sans moyenne inventée', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      AiLearningDashboardApp(
        authController: _authenticatedController(),
        repository: TestDashboardRepository(
          data: moduleWithoutAssessmentsDashboardModel(),
        ),
        modulesRepository: _modulesRepository(),
        aiInsightsRepository: const _FailingAiInsightsRepository(),
        recommendationsRepository: _recommendationsRepository(),
        statisticsRepository: _statisticsRepository(),
        studySessionsRepository: _sessionsRepository(),
        settingsRepository: _settingsRepository(),
      ),
    );
    await tester.pumpAndSettle();

    final scrollable = find
        .descendant(
          of: find.byType(DashboardScreen),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('Moyennes par module'),
      250,
      scrollable: scrollable,
    );
    expect(find.text('Moyennes par module'), findsOneWidget);
    expect(find.text('Algèbre'), findsOneWidget);
    expect(find.text('--'), findsOneWidget);
    expect(find.text('Évolution des notes'), findsOneWidget);
  });

  testWidgets('Permet d\'ajouter une nouvelle évaluation', (
    WidgetTester tester,
  ) async {
    final repository = TestDashboardRepository();
    await tester.pumpWidget(
      AiLearningDashboardApp(
        authController: _authenticatedController(),
        repository: repository,
        modulesRepository: _modulesRepository(),
        aiInsightsRepository: const _FailingAiInsightsRepository(),
        recommendationsRepository: _recommendationsRepository(),
        statisticsRepository: _statisticsRepository(),
        studySessionsRepository: _sessionsRepository(),
        settingsRepository: _settingsRepository(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ajouter une évaluation'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'Soutenance IA Appliquée',
    );
    await tester.enterText(find.byType(TextFormField).at(1), '18.5');

    await tester.tap(find.text('Enregistrer la note'));
    await tester.pumpAndSettle();

    expect(
      repository.createdAssessments.single.title,
      'Soutenance IA Appliquée',
    );
    expect(repository.createdAssessments.single.moduleId, 1);
    expect(repository.dashboardFetchCount, 2);

    final scrollable = find
        .descendant(
          of: find.byType(DashboardScreen),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('Soutenance IA Appliquée'),
      300,
      scrollable: scrollable,
    );
    expect(find.text('Soutenance IA Appliquée'), findsOneWidget);
  });
}

class _FailingAiInsightsRepository implements AiInsightsRepository {
  const _FailingAiInsightsRepository();

  @override
  Future<AiInsightsSnapshot> fetchInsights() async {
    throw StateError('Test API indisponible');
  }

  @override
  Future<AITrainingModel> trainModels() async {
    throw StateError('Test API indisponible');
  }

  @override
  Future<ScorePredictionModel> predictModuleScore(int moduleId) async {
    throw StateError('Test API indisponible');
  }
}

class _FailingRecommendationsRepository implements RecommendationsRepository {
  const _FailingRecommendationsRepository();

  @override
  Future<RecommendationsSnapshot> fetchRecommendations({
    int? moduleId,
    DateTime? startDate,
    DateTime? endDate,
  }) {
    throw StateError('Test API indisponible');
  }
}

RecommendationsRepository _recommendationsRepository() {
  return const _FailingRecommendationsRepository();
}

class _FailingStatisticsRepository implements StatisticsRepository {
  const _FailingStatisticsRepository();

  @override
  Future<StatisticsSnapshot> fetchStatistics({
    required StatisticsPeriod period,
    String? moduleId,
    DateTime? startDate,
    DateTime? endDate,
  }) {
    throw StateError('Test API indisponible');
  }
}

StatisticsRepository _statisticsRepository() {
  return const _FailingStatisticsRepository();
}

MemoryModulesRepository _modulesRepository() {
  return MemoryModulesRepository(modules: [testModule()]);
}

StudySessionsRepository _sessionsRepository() {
  return MemoryStudySessionsRepository();
}

SettingsRepository _settingsRepository() {
  return MemorySettingsRepository();
}
