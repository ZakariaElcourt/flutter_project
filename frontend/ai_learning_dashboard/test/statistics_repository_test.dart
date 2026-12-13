import 'dart:convert';

import 'package:ai_learning_dashboard/core/network/api_client.dart';
import 'package:ai_learning_dashboard/models/statistics_models.dart';
import 'package:ai_learning_dashboard/services/fast_api_statistics_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

Map<String, dynamic> _module({
  int id = 1,
  String name = 'Deep Learning',
  int assessmentCount = 1,
  int sessionCount = 2,
  double? average = 15.5,
  int duration = 90,
}) {
  return {
    'id': id,
    'name': name,
    'code': 'IA-405',
    'coefficient': 2.0,
    'assessment_count': assessmentCount,
    'study_session_count': sessionCount,
    'average': average,
    'evolution': null,
    'total_study_duration': duration,
    'best_score': average,
    'lowest_score': average,
  };
}

Map<String, dynamic> _statistics({
  int totalModules = 2,
  int totalAssessments = 2,
  int totalSessions = 3,
  double? overallAverage = 14.5,
  int totalDuration = 135,
  List<Map<String, dynamic>>? modules,
  List<Map<String, dynamic>>? evolution,
}) {
  return {
    'total_modules': totalModules,
    'total_assessments': totalAssessments,
    'total_study_sessions': totalSessions,
    'overall_average': overallAverage,
    'total_study_duration': totalDuration,
    'study_hours': totalDuration ~/ 60,
    'study_minutes': totalDuration % 60,
    'modules':
        modules ??
        [
          _module(),
          _module(
            id: 2,
            name: 'Algèbre',
            assessmentCount: 1,
            sessionCount: 1,
            average: null,
            duration: 45,
          ),
        ],
    'evolution':
        evolution ??
        [
          {
            'id': 8,
            'title': 'Contrôle continu',
            'assessment_date': '2026-12-01',
            'score': 13.5,
            'module_id': 1,
            'module_name': 'Deep Learning',
            'study_duration': 600,
          },
          {
            'id': 9,
            'title': 'Examen final',
            'assessment_date': '2026-12-07',
            'score': 15.5,
            'module_id': 1,
            'module_name': 'Deep Learning',
            'study_duration': 400,
          },
        ],
  };
}

void main() {
  test('custom dates override presets on all statistics requests', () async {
    final paths = <String>[];
    final client = ApiClient(
      baseUrl: 'http://127.0.0.1:8000',
      client: MockClient((request) async {
        paths.add(request.url.path);
        expect(request.url.queryParameters['start_date'], '2026-01-04');
        expect(request.url.queryParameters['end_date'], '2026-01-17');
        final Object body = switch (request.url.path) {
          '/statistics/' => _statistics(),
          '/statistics/modules' => [_module()],
          '/statistics/modules/1' => _module(),
          _ => throw StateError('Unexpected request'),
        };
        return http.Response(jsonEncode(body), 200);
      }),
    );
    addTearDown(client.close);
    await FastApiStatisticsRepository(client: client).fetchStatistics(
      period: StatisticsPeriod.last7Days,
      moduleId: '1',
      startDate: DateTime(2026, 1, 4),
      endDate: DateTime(2026, 1, 17),
    );
    expect(paths, [
      '/statistics/',
      '/statistics/modules',
      '/statistics/modules/1',
    ]);
  });
  test('loads real aggregates and preserves API evolution order', () async {
    final requests = <http.Request>[];
    final client = ApiClient(
      baseUrl: 'http://127.0.0.1:8000',
      client: MockClient((request) async {
        requests.add(request);
        if (request.url.path == '/statistics/') {
          return http.Response(jsonEncode(_statistics()), 200);
        }
        if (request.url.path == '/statistics/modules') {
          return http.Response(jsonEncode(_statistics()['modules']), 200);
        }
        return http.Response('Not found', 404);
      }),
    );
    addTearDown(client.close);
    final repository = FastApiStatisticsRepository(
      client: client,
      clock: () => DateTime(2026, 12, 9, 15, 30),
    );

    final snapshot = await repository.fetchStatistics(
      period: StatisticsPeriod.last30Days,
    );

    expect(snapshot.totalModules, 2);
    expect(snapshot.totalAssessments, 2);
    expect(snapshot.totalStudySessions, 3);
    expect(snapshot.totalStudyMinutes, 135);
    expect(snapshot.overallAverage, 14.5);
    expect(snapshot.modules[1].average, isNull);
    expect(snapshot.modules[1].studySessionCount, 1);
    expect(snapshot.gradeHistory.map((point) => point.id), [8, 9]);
    expect(snapshot.gradeHistory.map((point) => point.date), [
      DateTime(2026, 12, 1),
      DateTime(2026, 12, 7),
    ]);
    expect(requests, hasLength(2));
    for (final request in requests) {
      expect(request.url.queryParameters['start_date'], '2026-11-10');
      expect(request.url.queryParameters['end_date'], '2026-12-09');
    }
    expect(snapshot.totalStudyMinutes, isNot(600 + 400));
  });

  test(
    'module filter uses its supported endpoints and integer identifier',
    () async {
      final requests = <http.Request>[];
      final client = ApiClient(
        baseUrl: 'http://127.0.0.1:8000',
        client: MockClient((request) async {
          requests.add(request);
          if (request.url.path == '/statistics/') {
            return http.Response(
              jsonEncode(
                _statistics(
                  totalModules: 1,
                  totalAssessments: 1,
                  totalSessions: 2,
                  totalDuration: 90,
                  modules: [_module()],
                  evolution: [],
                ),
              ),
              200,
            );
          }
          if (request.url.path == '/statistics/modules') {
            return http.Response(jsonEncode([_module()]), 200);
          }
          if (request.url.path == '/statistics/modules/1') {
            return http.Response(jsonEncode(_module()), 200);
          }
          return http.Response('Not found', 404);
        }),
      );
      addTearDown(client.close);
      final repository = FastApiStatisticsRepository(
        client: client,
        clock: () => DateTime(2026, 12, 9),
      );

      final snapshot = await repository.fetchStatistics(
        period: StatisticsPeriod.last7Days,
        moduleId: '1',
      );

      expect(snapshot.modules.single.id, 1);
      expect(requests.map((request) => request.url.path), [
        '/statistics/',
        '/statistics/modules',
        '/statistics/modules/1',
      ]);
      expect(requests.first.url.queryParameters['module_id'], '1');
      expect(requests.first.url.queryParameters['start_date'], '2026-12-03');
      expect(requests.first.url.queryParameters['end_date'], '2026-12-09');
    },
  );

  test('all period omits temporal filters', () async {
    final requests = <http.Request>[];
    final client = ApiClient(
      baseUrl: 'http://127.0.0.1:8000',
      client: MockClient((request) async {
        requests.add(request);
        return http.Response(
          jsonEncode(
            request.url.path == '/statistics/'
                ? _statistics()
                : _statistics()['modules'],
          ),
          200,
        );
      }),
    );
    addTearDown(client.close);

    await FastApiStatisticsRepository(
      client: client,
      clock: () => DateTime(2026, 12, 9),
    ).fetchStatistics(period: StatisticsPeriod.all);

    expect(requests, hasLength(2));
    for (final request in requests) {
      expect(request.url.queryParameters, isEmpty);
    }
  });

  test('three-month period clamps to the last valid calendar day', () async {
    final requests = <http.Request>[];
    final client = ApiClient(
      baseUrl: 'http://127.0.0.1:8000',
      client: MockClient((request) async {
        requests.add(request);
        return http.Response(
          jsonEncode(
            request.url.path == '/statistics/'
                ? _statistics()
                : _statistics()['modules'],
          ),
          200,
        );
      }),
    );
    addTearDown(client.close);

    await FastApiStatisticsRepository(
      client: client,
      clock: () => DateTime(2026, 5, 31),
    ).fetchStatistics(period: StatisticsPeriod.last3Months);

    expect(requests.first.url.queryParameters['start_date'], '2026-02-28');
    expect(requests.first.url.queryParameters['end_date'], '2026-05-31');
  });

  test(
    'empty backend response stays empty with null averages and zero totals',
    () async {
      final client = ApiClient(
        baseUrl: 'http://127.0.0.1:8000',
        client: MockClient((request) async {
          return http.Response(
            jsonEncode(
              request.url.path == '/statistics/'
                  ? _statistics(
                      totalModules: 0,
                      totalAssessments: 0,
                      totalSessions: 0,
                      overallAverage: null,
                      totalDuration: 0,
                      modules: [],
                      evolution: [],
                    )
                  : [],
            ),
            200,
          );
        }),
      );
      addTearDown(client.close);

      final snapshot = await FastApiStatisticsRepository(
        client: client,
        clock: () => DateTime(2026, 12, 9),
      ).fetchStatistics(period: StatisticsPeriod.all);

      expect(snapshot.isEmpty, isTrue);
      expect(snapshot.totalAssessments, 0);
      expect(snapshot.totalStudySessions, 0);
      expect(snapshot.totalStudyMinutes, 0);
      expect(snapshot.overallAverage, isNull);
      expect(snapshot.gradeHistory, isEmpty);
      expect(snapshot.modules, isEmpty);
    },
  );

  test('HTTP failures and network failures are surfaced', () async {
    final failingClient = ApiClient(
      baseUrl: 'http://127.0.0.1:8000',
      client: MockClient((_) async => http.Response('server error', 500)),
    );
    addTearDown(failingClient.close);

    await expectLater(
      FastApiStatisticsRepository(
        client: failingClient,
        clock: () => DateTime(2026, 12, 9),
      ).fetchStatistics(period: StatisticsPeriod.all),
      throwsA(
        isA<StatisticsRepositoryException>().having(
          (error) => error.message,
          'message',
          contains('HTTP 500'),
        ),
      ),
    );

    final offlineClient = ApiClient(
      baseUrl: 'http://127.0.0.1:8000',
      client: MockClient(
        (_) async => throw http.ClientException('Connection refused'),
      ),
    );
    addTearDown(offlineClient.close);

    await expectLater(
      FastApiStatisticsRepository(
        client: offlineClient,
        clock: () => DateTime(2026, 12, 9),
      ).fetchStatistics(period: StatisticsPeriod.all),
      throwsA(
        isA<StatisticsRepositoryException>().having(
          (error) => error.message,
          'message',
          contains('Impossible de se connecter'),
        ),
      ),
    );
  });

  test(
    'invalid module identifiers are rejected before HTTP requests',
    () async {
      var requestCount = 0;
      final client = ApiClient(
        baseUrl: 'http://127.0.0.1:8000',
        client: MockClient((_) async {
          requestCount++;
          return http.Response('{}', 200);
        }),
      );
      addTearDown(client.close);

      await expectLater(
        FastApiStatisticsRepository(
          client: client,
        ).fetchStatistics(period: StatisticsPeriod.all, moduleId: 'module-dl'),
        throwsA(isA<StatisticsRepositoryException>()),
      );
      expect(requestCount, 0);
    },
  );
}
