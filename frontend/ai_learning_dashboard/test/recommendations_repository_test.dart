import 'dart:async';
import 'dart:convert';

import 'package:ai_learning_dashboard/core/network/api_client.dart';
import 'package:ai_learning_dashboard/models/api/recommendation_model.dart';
import 'package:ai_learning_dashboard/services/fast_api_recommendations_repository.dart';
import 'package:ai_learning_dashboard/services/recommendations_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

Map<String, dynamic> _recommendation({
  int id = 4,
  String priority = 'HIGH',
  String category = 'PERFORMANCE',
  double? average = 8.5,
  double? trend = -2.0,
}) {
  return {
    'id': id,
    'module_name': 'Algorithmes Avancés',
    'priority': priority,
    'category': category,
    'title': 'Renforcer les acquis',
    'message': 'Planifiez une révision ciblée avant la prochaine évaluation.',
    'reasons': ['La moyenne actuelle est de 8.50/20, sous le seuil de 12/20.'],
    'average': average,
    'trend': trend,
    'generated_at': '2026-12-09T00:30:00Z',
  };
}

Map<String, dynamic> _result({
  List<Map<String, dynamic>>? recommendations,
  int total = 1,
  int high = 1,
  int medium = 0,
  int low = 0,
  int info = 0,
}) {
  return {
    'recommendations': recommendations ?? [_recommendation()],
    'summary': {
      'total_recommendations': total,
      'high_priority_count': high,
      'medium_priority_count': medium,
      'low_priority_count': low,
      'info_count': info,
    },
  };
}

void main() {
  test('sends custom dates with and without a module filter', () async {
    final paths = <String>[];
    final client = _client((request) async {
      paths.add(request.url.path);
      expect(request.url.queryParameters, {
        'start_date': '2026-01-04',
        'end_date': '2026-01-17',
      });
      return http.Response(jsonEncode(_result()), 200);
    });
    addTearDown(client.close);
    final repository = FastApiRecommendationsRepository(client: client);
    for (final moduleId in [null, 4]) {
      await repository.fetchRecommendations(
        moduleId: moduleId,
        startDate: DateTime(2026, 1, 4),
        endDate: DateTime(2026, 1, 17),
      );
    }
    expect(paths, ['/recommendations/', '/recommendations/4']);
  });
  test('parses the exact FastAPI recommendation response', () {
    final result = RecommendationsResultModel.fromJson(_result());
    final recommendation = result.recommendations.single;

    expect(recommendation.id, 4);
    expect(recommendation.moduleName, 'Algorithmes Avancés');
    expect(recommendation.priority, RecommendationPriority.high);
    expect(recommendation.category, RecommendationCategory.performance);
    expect(recommendation.title, 'Renforcer les acquis');
    expect(
      recommendation.message,
      'Planifiez une révision ciblée avant la prochaine évaluation.',
    );
    expect(recommendation.reasons.single, contains('8.50/20'));
    expect(recommendation.average, 8.5);
    expect(recommendation.trend, -2);
    expect(
      recommendation.generatedAt.toUtc(),
      DateTime.utc(2026, 12, 9, 0, 30),
    );
    expect(result.summary.totalRecommendations, 1);
    expect(result.summary.highPriorityCount, 1);
  });

  test(
    'general recommendations call the collection route without a filter',
    () async {
      late http.Request request;
      final client = _client((value) async {
        request = value;
        return http.Response(jsonEncode(_result()), 200);
      });
      addTearDown(client.close);

      final result = await FastApiRecommendationsRepository(client: client)
          .fetchRecommendations();

      expect(request.method, 'GET');
      expect(request.url.path, '/recommendations/');
      expect(request.url.queryParameters, isEmpty);
      expect(result.recommendations.single.moduleName, 'Algorithmes Avancés');
    },
  );

  test('module recommendations call the integer-id detail route', () async {
    late http.Request request;
    final client = _client((value) async {
      request = value;
      return http.Response(jsonEncode(_result()), 200);
    });
    addTearDown(client.close);

    await FastApiRecommendationsRepository(client: client)
        .fetchRecommendations(moduleId: 4);

    expect(request.method, 'GET');
    expect(request.url.path, '/recommendations/4');
    expect(request.url.queryParameters, isEmpty);
  });

  test(
    'empty recommendations and null metrics remain empty and null',
    () async {
      final client = _client(
        (_) async => http.Response(
          jsonEncode(_result(recommendations: [], total: 0, high: 0)),
          200,
        ),
      );
      addTearDown(client.close);

      final result = await FastApiRecommendationsRepository(client: client)
          .fetchRecommendations();

      expect(result.isEmpty, isTrue);
      expect(result.summary.totalRecommendations, 0);
      expect(result.recommendations, isEmpty);

      final model = RecommendationModel.fromJson(
        _recommendation(
          priority: 'INFO',
          category: 'INSUFFICIENT_DATA',
          average: null,
          trend: null,
        ),
      );
      expect(model.priority, RecommendationPriority.info);
      expect(model.category, RecommendationCategory.insufficientData);
      expect(model.average, isNull);
      expect(model.trend, isNull);
    },
  );

  test('HTTP and connection failures are surfaced', () async {
    final httpClient = _client(
      (_) async => http.Response(
        jsonEncode({'detail': 'Le module 99 est introuvable.'}),
        404,
      ),
    );
    addTearDown(httpClient.close);

    await expectLater(
      FastApiRecommendationsRepository(client: httpClient)
          .fetchRecommendations(moduleId: 99),
      throwsA(
        isA<RecommendationsRepositoryException>().having(
          (error) => error.message,
          'message',
          contains('Le module 99 est introuvable.'),
        ),
      ),
    );

    final offlineClient = _client(
      (_) async => throw http.ClientException('Connection refused'),
    );
    addTearDown(offlineClient.close);

    await expectLater(
      FastApiRecommendationsRepository(client: offlineClient)
          .fetchRecommendations(),
      throwsA(
        isA<RecommendationsRepositoryException>().having(
          (error) => error.message,
          'message',
          contains('Impossible de se connecter'),
        ),
      ),
    );
  });

  test('timeouts are surfaced as repository errors', () async {
    final client = ApiClient(
      baseUrl: 'http://127.0.0.1:8000',
      timeout: const Duration(milliseconds: 1),
      client: MockClient((_) => Completer<http.Response>().future),
    );
    addTearDown(client.close);

    await expectLater(
      FastApiRecommendationsRepository(client: client).fetchRecommendations(),
      throwsA(
        isA<RecommendationsRepositoryException>().having(
          (error) => error.message,
          'message',
          contains('dépassé le délai'),
        ),
      ),
    );
  });

  test(
    'invalid module identifiers are rejected before sending a request',
    () async {
      var requestCount = 0;
      final client = _client((_) async {
        requestCount++;
        return http.Response(jsonEncode(_result()), 200);
      });
      addTearDown(client.close);

      await expectLater(
        FastApiRecommendationsRepository(client: client)
            .fetchRecommendations(moduleId: 0),
        throwsA(isA<RecommendationsRepositoryException>()),
      );
      expect(requestCount, 0);
    },
  );
}

ApiClient _client(Future<http.Response> Function(http.Request) handler) {
  return ApiClient(
    baseUrl: 'http://127.0.0.1:8000',
    client: MockClient(handler),
  );
}
