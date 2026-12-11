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
import 'package:ai_learning_dashboard/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('FastApiAiInsightsRepository', () {
    test('loads actual status and model outputs without training', () async {
      final requests = <http.Request>[];
      final repository = _repository((request) async {
        requests.add(request);
        return _jsonResponse(_responseFor(request.url.path));
      });

      final result = await repository.fetchInsights();

      expect(requests.map((request) => request.url.path).toList(), [
        '/api/v1/ai/status',
        '/api/v1/ai/insights',
        '/api/v1/ai/decision-tree',
        '/api/v1/ai/clusters',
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
    'screen does not train automatically or show unavailable scores',
    (tester) async {
      final requests = <http.Request>[];
      final repository = _repository((request) async {
        requests.add(request);
        return _jsonResponse(_responseFor(request.url.path));
      });

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('fr'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          theme: AppTheme.lightTheme,
          home: AiInsightsScreen(
            repository: repository,
            modulesRepository: _TestModulesRepository(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Modèle non entraîné'), findsWidgets);
      expect(
        find.text('Données insuffisantes pour entraîner le modèle.'),
        findsNothing,
      );
      expect(find.text('Entraîner'), findsOneWidget);
      expect(find.text('17,50 / 20'), findsNothing);
      expect(requests.any((request) => request.method == 'POST'), isFalse);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'screen displays actual available classifications and predictions',
    (tester) async {
      final repository = _repository(
        (request) async =>
            _jsonResponse(_availableResponseFor(request.url.path)),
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
          ),
        ),
      );
      await tester.pumpAndSettle();

      final scrollable = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(
        find.text('HIGH'),
        250,
        scrollable: scrollable,
      );
      expect(find.text('HIGH'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('15,75 / 20'),
        250,
        scrollable: scrollable,
      );
      expect(find.text('15,75 / 20'), findsOneWidget);
      expect(find.text('Confiance calibrée'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('OULAD metrics have readable units and a neutral review signal', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 850);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final regression = {
      ..._availableModelStatus('Linear Regression (OULAD)'),
      'metrics': {
        'oulad_held_out_students_mae': 2.54798,
        'oulad_held_out_students_last_grade_mae': 2.98174,
      },
    };
    final tree = {
      ..._availableDecisionTreeJson(),
      'model_name': 'Decision Tree (OULAD)',
      'label_source': 'oulad_first_two_grades',
      'metrics': {'oulad_precision_fail': 0.3793},
    };
    final status = {
      ..._availableStatusJson(),
      'linear_regression': regression,
      'decision_tree': _availableModelStatus('Decision Tree (OULAD)'),
    };
    final repository = _repository((request) async {
      final path = request.url.path;
      if (path.endsWith('/ai/status')) return _jsonResponse(status);
      if (path.endsWith('/ai/decision-tree')) return _jsonResponse(tree);
      if (path.endsWith('/ai/insights')) {
        return _jsonResponse({
          ..._availableInsightsJson(),
          'models': status,
          'decision_tree': tree,
          'linear_regression': regression,
        });
      }
      return _jsonResponse(_availableResponseFor(path));
    });

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('fr'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        theme: AppTheme.lightTheme,
        home: AiInsightsScreen(
          repository: repository,
          modulesRepository: _TestModulesRepository(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final scrolling = find.byType(Scrollable).first;
    final descriptiveMetric = find.text(
      'Erreur moyenne sur OULAD: 2,55 points sur 20',
    );
    await tester.scrollUntilVisible(
      descriptiveMetric,
      250,
      scrollable: scrolling,
    );
    expect(descriptiveMetric, findsWidgets);
    expect(find.textContaining('oulad_held_out_students_mae'), findsNothing);

    final review = find.text('Révision suggérée');
    await tester.scrollUntilVisible(review, 250, scrollable: scrolling);
    expect(review, findsOneWidget);
    expect(find.text('HIGH'), findsNothing);
    expect(find.textContaining('ne prédit pas'), findsOneWidget);
    expect(
      find.textContaining('Alertes correctes sur OULAD: 37,9'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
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
