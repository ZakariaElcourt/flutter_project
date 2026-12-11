import 'package:ai_learning_dashboard/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ai_learning_dashboard/controllers/auth_controller.dart';
import 'package:ai_learning_dashboard/controllers/dashboard_controller.dart';
import 'package:ai_learning_dashboard/data/services/auth_service.dart';
import 'package:ai_learning_dashboard/main.dart';
import 'package:ai_learning_dashboard/models/ai_insights_models.dart';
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

void main() {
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

    final scrollable = find.byType(Scrollable).first;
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

    await tester.tap(find.text('Modules').last);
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

    await tester.tap(find.text('Séances'));
    await tester.pumpAndSettle();
    expect(find.text('Séances de révision'), findsOneWidget);
    expect(find.text('Aucune séance enregistrée'), findsOneWidget);

    await tester.tap(find.text('IA'));
    await tester.pumpAndSettle();
    expect(find.text('Intelligence artificielle'), findsOneWidget);
    expect(find.text('Impossible de charger les résultats IA'), findsOneWidget);

    await tester.tap(find.byTooltip('Recommandations'));
    await tester.pumpAndSettle();
    expect(find.text('Recommandations pédagogiques'), findsOneWidget);
    expect(
      find.text('Impossible de charger les recommandations'),
      findsOneWidget,
    );

    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    expect(find.text('Profil et paramètres'), findsOneWidget);
    expect(find.text('Aucun profil étudiant'), findsOneWidget);

    await tester.tap(find.text('Accueil'));
    await tester.pumpAndSettle();
    expect(find.text('Tableau de bord'), findsOneWidget);
  });

  testWidgets('Recharge le Dashboard au retour depuis un autre onglet', (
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
    expect(repository.dashboardFetchCount, 1);

    await tester.tap(find.text('Modules').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Accueil'));
    await tester.pumpAndSettle();

    expect(repository.dashboardFetchCount, 2);
  });

  testWidgets('Recharge les modules en ouvrant l’onglet Séances', (
    WidgetTester tester,
  ) async {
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
    await tester.tap(find.text('Séances'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();

    expect(find.text('Module ajouté après lancement'), findsOneWidget);
  });

  testWidgets('Les onglets Statistiques et Profil sont accessibles', (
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
        studySessionsRepository: _sessionsRepository(),
        settingsRepository: _settingsRepository(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Statistiques'));
    await tester.pumpAndSettle();
    expect(find.text('Mes statistiques'), findsOneWidget);
    expect(find.text('Impossible de charger les statistiques'), findsOneWidget);

    await tester.tap(find.text('IA'));
    await tester.pumpAndSettle();
    expect(find.text('Intelligence artificielle'), findsOneWidget);

    await tester.tap(find.text('Profil'));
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
    await tester.tap(find.text('Profil'));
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

    final scrollable = find.byType(Scrollable).first;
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

    final scrollable = find.byType(Scrollable).first;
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
