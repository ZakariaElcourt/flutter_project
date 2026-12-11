import 'dart:async';
import 'dart:convert';

import 'package:ai_learning_dashboard/controllers/dashboard_controller.dart';
import 'package:ai_learning_dashboard/core/network/api_client.dart';
import 'package:ai_learning_dashboard/services/dashboard_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/dashboard_test_fixtures.dart';

Map<String, dynamic> _dashboardJson({
  int totalModules = 2,
  int totalAssessments = 1,
  double? overallAverage = 13.5,
  List<Map<String, dynamic>>? modules,
}) {
  return {
    'total_modules': totalModules,
    'total_assessments': totalAssessments,
    'overall_average': overallAverage,
    'total_study_minutes': 45,
    'total_study_hours': 0.75,
    'total_study_time': '45 min',
    'modules':
        modules ??
        [
          {
            'id': 1,
            'name': 'Deep Learning',
            'code': 'IA-405',
            'coefficient': 3,
            'assessment_count': 1,
            'study_session_count': 1,
            'average': 13.5,
            'trend': null,
            'study_duration': 45,
            'best_score': 13.5,
            'lowest_score': 13.5,
          },
          {
            'id': 2,
            'name': 'Algèbre',
            'code': 'MAT-101',
            'coefficient': 2,
            'assessment_count': 0,
            'study_session_count': 0,
            'average': null,
            'trend': null,
            'study_duration': 0,
            'best_score': null,
            'lowest_score': null,
          },
        ],
    'recent_assessments': [
      {
        'id': 11,
        'title': 'Contrôle continu',
        'module_id': 1,
        'module_name': 'Deep Learning',
        'score': 13.5,
        'assessment_date': '2026-12-01',
        'study_duration': 45,
      },
    ],
    'grade_evolution': [
      {
        'id': 11,
        'title': 'Contrôle continu',
        'assessment_date': '2026-12-01',
        'score': 13.5,
        'module_id': 1,
        'module_name': 'Deep Learning',
        'study_duration': 45,
      },
    ],
  };
}

void main() {
  test(
    'repository parses Dashboard statistics and modules from FastAPI',
    () async {
      final client = ApiClient(
        baseUrl: 'http://127.0.0.1:8000',
        client: MockClient(
          (_) async => http.Response(jsonEncode(_dashboardJson()), 200),
        ),
      );
      addTearDown(client.close);
      final repository = FastApiDashboardRepository(client: client);

      final dashboard = await repository.fetchDashboard();

      expect(dashboard.totalModules, 2);
      expect(dashboard.totalAssessments, 1);
      expect(dashboard.overallAverage, 13.5);
      expect(dashboard.totalStudyTime, '45 min');
      expect(dashboard.modules[1].average, isNull);
      expect(dashboard.modules[1].assessmentCount, 0);
      expect(dashboard.recentAssessments.single.moduleName, 'Deep Learning');
      expect(
        dashboard.gradeEvolution.single.assessmentDate,
        DateTime(2026, 12, 1),
      );
    },
  );

  test('assessment creation uses the FastAPI request contract', () async {
    late http.Request capturedRequest;
    final client = ApiClient(
      baseUrl: 'http://127.0.0.1:8000',
      client: MockClient((request) async {
        capturedRequest = request;
        return http.Response(
          jsonEncode({
            'id': 12,
            'module_id': 3,
            'title': 'Examen final',
            'score': 16,
            'assessment_date': '2026-12-07',
            'study_duration': 90,
            'notes': null,
            'created_at': '2026-12-07T10:00:00',
          }),
          201,
        );
      }),
    );
    addTearDown(client.close);
    final repository = FastApiDashboardRepository(client: client);

    await repository.createAssessment(
      DashboardAssessmentInput(
        title: 'Examen final',
        moduleId: 3,
        score: 16,
        assessmentDate: DateTime(2026, 12, 7),
        studyDuration: 90,
      ),
    );

    expect(capturedRequest.method, 'POST');
    expect(capturedRequest.url.path, '/assessments/');
    expect(jsonDecode(capturedRequest.body), {
      'title': 'Examen final',
      'module_id': 3,
      'score': 16,
      'assessment_date': '2026-12-07',
      'study_duration': 90,
    });
  });

  test(
    'empty dashboard response maps to an empty state without defaults',
    () async {
      final client = ApiClient(
        baseUrl: 'http://127.0.0.1:8000',
        client: MockClient(
          (_) async => http.Response(
            jsonEncode(
              _dashboardJson(
                  totalModules: 0,
                  totalAssessments: 0,
                  overallAverage: null,
                  modules: [],
                )
                ..['recent_assessments'] = []
                ..['grade_evolution'] = [],
            ),
            200,
          ),
        ),
      );
      addTearDown(client.close);
      final controller = DashboardController(
        repository: FastApiDashboardRepository(client: client),
      );
      addTearDown(controller.dispose);

      await controller.loadDashboard();

      expect(controller.status, DashboardStatus.empty);
      expect(controller.data?.overallAverage, isNull);
      expect(controller.data?.totalModules, 0);
    },
  );

  test('connection failure is shown as a dashboard error', () async {
    final client = ApiClient(
      baseUrl: 'http://127.0.0.1:8000',
      client: MockClient(
        (_) async => throw http.ClientException('Connection refused'),
      ),
    );
    addTearDown(client.close);
    final controller = DashboardController(
      repository: FastApiDashboardRepository(client: client),
    );
    addTearDown(controller.dispose);

    await controller.loadDashboard();

    expect(controller.status, DashboardStatus.error);
    expect(controller.errorMessage, contains('Impossible de se connecter'));
  });

  test('timeout is shown as a dashboard error', () async {
    final client = ApiClient(
      baseUrl: 'http://127.0.0.1:8000',
      timeout: const Duration(milliseconds: 1),
      client: MockClient((_) => Completer<http.Response>().future),
    );
    addTearDown(client.close);
    final controller = DashboardController(
      repository: FastApiDashboardRepository(client: client),
    );
    addTearDown(controller.dispose);

    await controller.loadDashboard();

    expect(controller.status, DashboardStatus.error);
    expect(controller.errorMessage, contains('dépassé le délai'));
  });

  test('overlapping dashboard loads share one HTTP request', () async {
    final responseCompleter = Completer<http.Response>();
    var requestCount = 0;
    final client = ApiClient(
      baseUrl: 'http://127.0.0.1:8000',
      client: MockClient((_) {
        requestCount++;
        return responseCompleter.future;
      }),
    );
    addTearDown(client.close);
    final controller = DashboardController(
      repository: FastApiDashboardRepository(client: client),
    );
    addTearDown(controller.dispose);

    final firstLoad = controller.loadDashboard();
    final secondLoad = controller.loadDashboard();
    await Future<void>.delayed(Duration.zero);

    expect(requestCount, 1);
    responseCompleter.complete(
      http.Response(jsonEncode(_dashboardJson()), 200),
    );
    await Future.wait([firstLoad, secondLoad]);
    expect(controller.status, DashboardStatus.loaded);
  });

  test(
    'test fixture represents modules with no assessments as loaded',
    () async {
      final controller = DashboardController(
        repository: TestDashboardRepository(
          data: moduleWithoutAssessmentsDashboardModel(),
        ),
      );
      addTearDown(controller.dispose);

      await controller.loadDashboard();

      expect(controller.status, DashboardStatus.loaded);
      expect(controller.data?.modules.single.average, isNull);
      expect(controller.data?.gradeEvolution, isEmpty);
    },
  );
}
