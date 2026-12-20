import 'package:ai_learning_dashboard/l10n/app_localizations.dart';

import 'dart:async';
import 'dart:convert';

import 'package:ai_learning_dashboard/controllers/ai_insights_controller.dart';
import 'package:ai_learning_dashboard/core/network/api_client.dart';
import 'package:ai_learning_dashboard/models/ai_insights_models.dart';
import 'package:ai_learning_dashboard/models/api/ai_models.dart';
import 'package:ai_learning_dashboard/models/module_models.dart';
import 'package:ai_learning_dashboard/screens/ai_insights_screen.dart';
import 'package:ai_learning_dashboard/services/ai_insights_repository.dart';
import 'package:ai_learning_dashboard/services/fast_api_ai_insights_repository.dart';
import 'package:ai_learning_dashboard/services/modules_repository.dart';
import 'package:ai_learning_dashboard/services/fast_api_recommendations_repository.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:ai_learning_dashboard/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('closing insights during loading ignores late responses', () async {
    final controller = AiInsightsController(
      aiInsightsRepository: _ControllableAiRepository(),
      moduleCatalogRepository: _TestModulesRepository(),
    );
    final pending = controller.load();
    controller.dispose();
    await pending;
  });

  test('closing insights during training skips the refresh', () async {
    final repository = _ControllableAiRepository();
    final controller = AiInsightsController(
      aiInsightsRepository: repository,
      moduleCatalogRepository: _TestModulesRepository(),
    );
    final pending = controller.trainModels();
    controller.dispose();
    repository.training.complete(
      AITrainingModel.fromJson(_availableTrainingJson()),
    );
    await pending;
    expect(repository.fetchCalls, 0);
  });

  group('FastApiAiInsightsRepository', () {
    test('loads actual status and model outputs without training', () async {
      final requests = <http.Request>[];
      final repository = _repository((request) async {
        requests.add(request);
        return _jsonResponse(_responseFor(request.url.path));
      });

      final result = await repository.fetchInsights();

      expect(requests.map((request) => request.url.path).toList(), [
        '/api/v1/ai/insights',
      ]);
      expect(requests.every((request) => request.method == 'GET'), isTrue);
      expect(result.status.decisionTree.trained, isFalse);
      expect(result.status.decisionTree.available, isFalse);
      expect(result.status.decisionTree.message, 'Aucun modèle sauvegardé.');
      expect(result.decisionTree.classifications, isEmpty);
      expect(result.clusters.modules, isEmpty);
      expect(
        result.insights.regressionPredictions.single.predictionAvailable,
        isFalse,
      );
      expect(
        result.insights.regressionPredictions.single.predictedScore,
        isNull,
      );
    });

    test('uses the manual training and per-module prediction routes', () async {
      final requests = <http.Request>[];
      final repository = _repository((request) async {
        requests.add(request);
        return _jsonResponse(_responseFor(request.url.path));
      });

      final training = await repository.trainModels();
      final prediction = await repository.predictModuleScore(7);

      expect(requests[0].method, 'POST');
      expect(requests[0].url.path, '/api/v1/ai/train');
      expect(requests[0].url.queryParameters, {'n_clusters': '3'});
      expect(training.decisionTree.trainedThisRun, isFalse);
      expect(
        training.decisionTree.message,
        'Données insuffisantes pour entraîner le modèle.',
      );
      expect(requests[1].method, 'GET');
      expect(requests[1].url.path, '/api/v1/ai/predict/7');
      expect(prediction.moduleId, 7);
      expect(prediction.predictionAvailable, isFalse);
      expect(prediction.predictedScore, isNull);
      expect(
        prediction.explanation,
        'Historique insuffisant pour une prédiction.',
      );
    });

    test(
      'parses available model outputs, scores, metrics and timestamps',
      () async {
        final repository = _repository(
          (request) async =>
              _jsonResponse(_availableResponseFor(request.url.path)),
        );

        final snapshot = await repository.fetchInsights();
        final training = await repository.trainModels();
        final prediction = await repository.predictModuleScore(7);

        expect(snapshot.status.decisionTree.trained, isTrue);
        expect(snapshot.status.decisionTree.lastTrainedAt, isNotNull);
        expect(
          snapshot.decisionTree.classifications.single.predictedPriority,
          'HIGH',
        );
        expect(
          snapshot.decisionTree.classifications.single.explanation,
          'Classe estimée retournée par le backend.',
        );
        expect(snapshot.decisionTree.featureImportances.single.importance, 0.8);
        expect(
          snapshot.insights.regressionPredictions.single.predictedScore,
          15.75,
        );
        expect(snapshot.clusters.clusterCount, 3);
        expect(snapshot.clusters.profiles.single.totalStudyMinutes, 120);
        expect(training.decisionTree.trainedThisRun, isTrue);
        expect(training.decisionTree.lastTrainedAt, isNotNull);
        expect(prediction.predictionAvailable, isTrue);
        expect(prediction.predictedScore, 15.75);
        expect(prediction.lastTrainedAt, isNotNull);
      },
    );

    test(
      'surfaces HTTP and network errors without success-shaped defaults',
      () {
        final httpFailure = _repository(
          (_) async => _jsonResponse({
            'detail': 'Service ML indisponible',
          }, statusCode: 503),
        );
        final networkFailure = _repository(
          (_) async => throw http.ClientException('connexion perdue'),
        );

        expect(
          httpFailure.fetchInsights(),
          throwsA(
            isA<AiInsightsRepositoryException>().having(
              (error) => error.message,
              'message',
              contains('Service ML indisponible'),
            ),
          ),
        );
        expect(
          networkFailure.fetchInsights(),
          throwsA(
            isA<AiInsightsRepositoryException>().having(
              (error) => error.message,
              'message',
              contains('Impossible de se connecter'),
            ),
          ),
        );
        expect(
          httpFailure.trainModels(),
          throwsA(isA<AiInsightsRepositoryException>()),
        );
      },
    );

    test('surfaces request timeouts', () {
      final repository = _repository((_) async {
        await Future<void>.delayed(const Duration(milliseconds: 40));
        return _jsonResponse(_statusJson());
      }, timeout: const Duration(milliseconds: 1));

      expect(
        repository.fetchInsights(),
        throwsA(
          isA<AiInsightsRepositoryException>().having(
            (error) => error.message,
            'message',
            contains('dépassé le délai'),
          ),
        ),
      );
    });

    test('rejects invalid module identifiers before making a request', () {
      var requestCount = 0;
      final repository = _repository((_) async {
        requestCount++;
        return http.Response('{}', 200);
      });

      expect(
        repository.predictModuleScore(0),
        throwsA(isA<AiInsightsRepositoryException>()),
      );
      expect(requestCount, 0);
    });
  });

  test(
    'training is manual, guarded against double taps, and refreshes results',
    () async {
      final repository = _ControllableAiRepository();
      final controller = AiInsightsController(
        aiInsightsRepository: repository,
        moduleCatalogRepository: _TestModulesRepository(),
      );

      await controller.load();
      expect(repository.trainCalls, 0);
      expect(controller.snapshot, isNotNull);

      await controller.selectModule(7);
      expect(repository.predictionCalls, 1);

      final firstRequest = controller.trainModels();
      final duplicateRequest = controller.trainModels();
      expect(repository.trainCalls, 1);
      expect(controller.isTraining, isTrue);

      repository.training.complete(
        AITrainingModel.fromJson(_availableTrainingJson()),
      );
      await Future.wait([firstRequest, duplicateRequest]);

      expect(repository.fetchCalls, 2);
      expect(repository.predictionCalls, 2);
      expect(controller.trainingResult, isNotNull);
      expect(controller.snapshot!.status.decisionTree.available, isTrue);
      expect(controller.modulePrediction!.predictionAvailable, isTrue);
      expect(controller.isTraining, isFalse);
      controller.dispose();
    },
  );

  testWidgets(
    'empty data stays readable in Arabic dark mode without training',
    (tester) async {
      tester.view.physicalSize = const Size(360, 760);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final requests = <http.Request>[];
      final repository = _repository((request) async {
        requests.add(request);
        return _jsonResponse({
          ..._insightsJson(),
          'module_observations': [
            {
              'module_id': 7,
              'module_name': 'Module réel',
              'average_score': null,
              'trend': null,
              'total_study_minutes': 0.0,
              'recent_scores': [],
              'study_session_count': 0,
            },
          ],
          'clusters': {
            ..._clustersJson(),
            'reason': 'no_grades',
            'has_study_sessions': false,
          },
        });
      });

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('ar'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          theme: AppTheme.darkTheme,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(1.3)),
            child: child!,
          ),
          home: AiInsightsScreen(
            repository: repository,
            modulesRepository: _TestModulesRepository(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('تحليلاتي الذكية'), findsOneWidget);
      expect(find.text('لم تُسجّل أي درجات بعد.'), findsWidgets);
      final noSessions = find.text('لم تُسجّل جلسات دراسة لهذه المواد.');
      await tester.scrollUntilVisible(
        noSessions,
        180,
        scrollable: find.byType(Scrollable).first,
      );
      expect(noSessions, findsOneWidget);
      expect(requests.every((request) => request.method == 'GET'), isTrue);
      expect(find.byType(LineChart), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'screen shows authentic grades, cluster labels and advice without diagnostics',
    (tester) async {
      final repository = _repository(
        (request) async => _jsonResponse(_studentInsightsJson()),
      );
      final recommendations = FastApiRecommendationsRepository(
        client: ApiClient(
          client: MockClient((request) async {
            expect(request.url.path, '/api/v1/recommendations/');
            return _jsonResponse({
              'recommendations': [
                {
                  'id': 1,
                  'module_name': 'Module réel',
                  'priority': 'HIGH',
                  'category': 'PERFORMANCE',
                  'title': 'Revoir le chapitre 2',
                  'message': 'Revoir les exercices du chapitre 2.',
                  'reasons': ['Moyenne'],
                  'generated_at': '2026-04-15T10:30:00+00:00',
                },
              ],
              'summary': {
                'total_recommendations': 1,
                'high_priority_count': 1,
                'medium_priority_count': 0,
                'low_priority_count': 0,
                'info_count': 0,
              },
            });
          }),
          baseUrl: 'http://localhost/api/v1/',
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('fr'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          theme: AppTheme.lightTheme,
          home: AiInsightsScreen(
            repository: repository,
            modulesRepository: _TestModulesRepository(),
            recommendationsRepository: recommendations,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final scrollable = find.byType(Scrollable).first;
      expect(find.text('Mes analyses intelligentes'), findsOneWidget);
      expect(find.text('Priorité élevée'), findsOneWidget);
      expect(find.text('Moyenne actuelle : 13,50 / 20'), findsOneWidget);
      expect(find.textContaining('pas une prédiction d’échec'), findsOneWidget);
      expect(find.text('HIGH'), findsNothing);
      expect(find.text('average_score'), findsNothing);

      await tester.scrollUntilVisible(
        find.text('15,75 / 20'),
        200,
        scrollable: scrollable,
      );
      expect(find.text('15,75 / 20'), findsOneWidget);
      expect(find.textContaining('Erreur moyenne sur OULAD'), findsNothing);
      await tester.scrollUntilVisible(
        find.byType(LineChart),
        200,
        scrollable: scrollable,
      );
      expect(find.byType(LineChart), findsOneWidget);

      final group = find.text(
        'Résultats solides · Plus d’étude par évaluation',
      );
      await tester.scrollUntilVisible(group, 200, scrollable: scrollable);
      expect(group, findsOneWidget);
      expect(find.textContaining('silhouette'), findsNothing);
      expect(find.text('Profil retourné par le backend.'), findsNothing);

      final advice = find.text('Revoir les exercices du chapitre 2.');
      await tester.scrollUntilVisible(advice, 200, scrollable: scrollable);
      expect(advice, findsOneWidget);
      expect(find.textContaining('Résultat illustratif'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'server errors are explained without raw implementation details',
    (tester) async {
      var requests = 0;
      final repository = _repository((request) async {
        requests++;
        return _jsonResponse({
          'detail': 'Private SQLite stack trace',
        }, statusCode: 500);
      });
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: AiInsightsScreen(
            repository: repository,
            modulesRepository: _TestModulesRepository(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Your insights couldn’t be loaded right now.'),
        findsOneWidget,
      );
      expect(find.textContaining('SQLite'), findsNothing);
      expect(requests, 1);
      await tester.tap(find.byTooltip('Retry'));
      await tester.pumpAndSettle();
      expect(requests, 2);
    },
  );
}

FastApiAiInsightsRepository _repository(
  Future<http.Response> Function(http.Request) handler, {
  Duration? timeout,
}) {
  return FastApiAiInsightsRepository(
    client: ApiClient(
      client: MockClient(handler),
      baseUrl: 'http://localhost/api/v1/',
      timeout: timeout,
    ),
  );
}

http.Response _jsonResponse(Object body, {int statusCode = 200}) {
  return http.Response(
    jsonEncode(body),
    statusCode,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );
}

Map<String, dynamic> _responseFor(String path) {
  if (path.endsWith('/ai/status')) return _statusJson();
  if (path.endsWith('/ai/insights')) return _insightsJson();
  if (path.endsWith('/ai/decision-tree')) return _decisionTreeJson();
  if (path.endsWith('/ai/clusters')) return _clustersJson();
  if (path.endsWith('/ai/train')) return _trainingJson();
  if (path.endsWith('/ai/predict/7')) return _predictionJson();
  throw StateError('Unexpected endpoint: $path');
}

Map<String, dynamic> _modelStatus(String modelName) => {
  'model_name': modelName,
  'trained': false,
  'available': false,
  'training_sample_count': 0,
  'last_trained_at': null,
  'metrics': <String, double>{},
  'methodology': null,
  'message': 'Aucun modèle sauvegardé.',
};

Map<String, dynamic> _statusJson() => {
  'data_source': 'Données réelles de la base configurée.',
  'decision_tree': _modelStatus('Decision Tree Classifier'),
  'linear_regression': _modelStatus('Linear Regression'),
  'kmeans': _modelStatus('K-Means Clustering'),
};

Map<String, dynamic> _availableModelStatus(String modelName) => {
  ..._modelStatus(modelName),
  'trained': true,
  'available': true,
  'training_sample_count': 8,
  'last_trained_at': '2026-04-15T10:30:00+00:00',
  'metrics': {'accuracy': 0.75},
  'methodology': 'Validation réelle.',
  'message': 'Modèle sauvegardé disponible.',
};

Map<String, dynamic> _availableStatusJson() => {
  'data_source': 'Données réelles de la base configurée.',
  'decision_tree': _availableModelStatus('Decision Tree Classifier'),
  'linear_regression': _availableModelStatus('Linear Regression'),
  'kmeans': _availableModelStatus('K-Means Clustering'),
};

Map<String, dynamic> _decisionTreeJson() => {
  'available': false,
  'model_name': 'Decision Tree Classifier',
  'training_sample_count': 0,
  'label_source': null,
  'metrics': <String, double>{},
  'feature_importances': [],
  'classifications': [],
  'limitations': ['Labels provisoires dérivés de règles.'],
  'explanation': 'Aucun classificateur entraîné n’est disponible.',
  'data_source': 'Données réelles de la base configurée.',
};

Map<String, dynamic> _availableDecisionTreeJson() => {
  ..._decisionTreeJson(),
  'available': true,
  'training_sample_count': 8,
  'label_source': 'Labels provisoires dérivés de règles.',
  'metrics': {'accuracy': 0.75},
  'feature_importances': [
    {'feature': 'average_score', 'importance': 0.8},
  ],
  'classifications': [
    {
      'module_id': 7,
      'module_name': 'Module réel',
      'predicted_priority': 'HIGH',
      'explanation': 'Classe estimée retournée par le backend.',
      'rules_context': ['Contexte de règles retourné par le backend.'],
    },
  ],
  'explanation': 'Explication retournée par le backend.',
};

Map<String, dynamic> _clustersJson() => {
  'available': false,
  'model_name': 'K-Means Clustering',
  'training_sample_count': 0,
  'cluster_count': null,
  'metrics': <String, double>{},
  'modules': [],
  'profiles': [],
  'explanation': 'Aucun modèle K-Means sauvegardé.',
  'data_source': 'Données réelles de la base configurée.',
};

Map<String, dynamic> _availableClustersJson() => {
  ..._clustersJson(),
  'available': true,
  'training_sample_count': 8,
  'cluster_count': 3,
  'metrics': {'silhouette_score': 0.4},
  'modules': [
    {
      'module_id': 7,
      'module_name': 'Module réel',
      'cluster_id': 2,
      'interpretation': 'Interprétation backend du module.',
    },
  ],
  'profiles': [
    {
      'cluster_id': 2,
      'interpretation': 'Profil retourné par le backend.',
      'average_score': 14.5,
      'trend': 1.25,
      'total_study_minutes': 120,
      'assessment_count': 3,
      'score_std': 1.5,
    },
  ],
  'explanation': 'Clusters retournés par le backend.',
};

Map<String, dynamic> _predictionJson() => {
  'module_id': 7,
  'model_name': 'Linear Regression',
  'prediction_available': false,
  'predicted_score': null,
  'explanation': 'Historique insuffisant pour une prédiction.',
  'training_sample_count': 0,
  'evaluation_metrics': <String, double>{},
  'last_trained_at': null,
  'data_source': 'Données réelles de la base configurée.',
};

Map<String, dynamic> _availablePredictionJson() => {
  ..._predictionJson(),
  'prediction_available': true,
  'predicted_score': 15.75,
  'explanation': 'Estimation retournée par le backend.',
  'training_sample_count': 8,
  'evaluation_metrics': {'mae': 1.2},
  'last_trained_at': '2026-04-15T10:30:00+00:00',
};

Map<String, dynamic> _insightsJson() => {
  'data_source': 'Données réelles de la base configurée.',
  'models': _statusJson(),
  'decision_tree': _decisionTreeJson(),
  'linear_regression': _modelStatus('Linear Regression'),
  'regression_predictions': [_predictionJson()],
  'clusters': _clustersJson(),
  'limitations': ['Modèle à interpréter avec précaution.'],
};

Map<String, dynamic> _trainingResult(String modelName) => {
  'model_name': modelName,
  'trained_this_run': false,
  'available': false,
  'training_sample_count': 0,
  'last_trained_at': null,
  'metrics': <String, double>{},
  'methodology': null,
  'message': 'Données insuffisantes pour entraîner le modèle.',
};

Map<String, dynamic> _trainingJson() => {
  'data_source': 'Données réelles de la base configurée.',
  'decision_tree': _trainingResult('Decision Tree Classifier'),
  'linear_regression': _trainingResult('Linear Regression'),
  'kmeans': _trainingResult('K-Means Clustering'),
};

Map<String, dynamic> _availableTrainingResult(String modelName) => {
  ..._trainingResult(modelName),
  'trained_this_run': true,
  'available': true,
  'training_sample_count': 8,
  'last_trained_at': '2026-04-15T10:30:00+00:00',
  'metrics': {'accuracy': 0.75},
  'methodology': 'Validation réelle.',
  'message': 'Entraînement effectué.',
};

Map<String, dynamic> _availableTrainingJson() => {
  'data_source': 'Données réelles de la base configurée.',
  'decision_tree': _availableTrainingResult('Decision Tree Classifier'),
  'linear_regression': _availableTrainingResult('Linear Regression'),
  'kmeans': _availableTrainingResult('K-Means Clustering'),
};

Map<String, dynamic> _availableInsightsJson() => {
  ..._insightsJson(),
  'models': _availableStatusJson(),
  'decision_tree': _availableDecisionTreeJson(),
  'linear_regression': _availableModelStatus('Linear Regression'),
  'regression_predictions': [_availablePredictionJson()],
  'clusters': _availableClustersJson(),
};

Map<String, dynamic> _studentInsightsJson() => {
  ..._availableInsightsJson(),
  'module_observations': [
    {
      'module_id': 7,
      'module_name': 'Module réel',
      'average_score': 13.5,
      'trend': 3.0,
      'total_study_minutes': 90,
      'recent_scores': [12, 15.0],
    },
  ],
  'clusters': {
    ..._availableClustersJson(),
    'has_study_sessions': true,
    'profiles': [
      {
        ...(_availableClustersJson()['profiles'] as List).single
            as Map<String, dynamic>,
        'performance': 'solid',
        'study_pattern': 'higher',
      },
    ],
  },
};

Map<String, dynamic> _availableResponseFor(String path) {
  if (path.endsWith('/ai/status')) return _availableStatusJson();
  if (path.endsWith('/ai/insights')) return _availableInsightsJson();
  if (path.endsWith('/ai/decision-tree')) return _availableDecisionTreeJson();
  if (path.endsWith('/ai/clusters')) return _availableClustersJson();
  if (path.endsWith('/ai/train')) return _availableTrainingJson();
  if (path.endsWith('/ai/predict/7')) return _availablePredictionJson();
  throw StateError('Unexpected endpoint: $path');
}

class _ControllableAiRepository implements AiInsightsRepository {
  final Completer<AITrainingModel> training = Completer<AITrainingModel>();
  int fetchCalls = 0;
  int trainCalls = 0;
  int predictionCalls = 0;

  @override
  Future<AiInsightsSnapshot> fetchInsights() async {
    fetchCalls++;
    return AiInsightsSnapshot(
      status: AIStatusModel.fromJson(
        fetchCalls > 1 ? _availableStatusJson() : _statusJson(),
      ),
      insights: AIInsightsModel.fromJson(
        fetchCalls > 1 ? _availableInsightsJson() : _insightsJson(),
      ),
      decisionTree: DecisionTreeModel.fromJson(
        fetchCalls > 1 ? _availableDecisionTreeJson() : _decisionTreeJson(),
      ),
      clusters: KMeansModel.fromJson(
        fetchCalls > 1 ? _availableClustersJson() : _clustersJson(),
      ),
    );
  }

  @override
  Future<AITrainingModel> trainModels() {
    trainCalls++;
    return training.future;
  }

  @override
  Future<ScorePredictionModel> predictModuleScore(int moduleId) async {
    predictionCalls++;
    return ScorePredictionModel.fromJson(
      trainCalls > 0 ? _availablePredictionJson() : _predictionJson(),
    );
  }
}

class _TestModulesRepository implements ModulesRepository {
  @override
  Future<ModulesCatalogResponse> fetchModules() async {
    return const ModulesCatalogResponse(
      modules: [AcademicModule(id: '7', name: 'Module réel', coefficient: 1)],
    );
  }

  @override
  Future<AcademicModule> fetchModule(String id) => throw UnimplementedError();

  @override
  Future<AcademicModule> createModule(CreateModuleRequest request) =>
      throw UnimplementedError();

  @override
  Future<AcademicModule> updateModule(String id, UpdateModuleRequest request) =>
      throw UnimplementedError();

  @override
  Future<void> deleteModule(String id) => throw UnimplementedError();
}
