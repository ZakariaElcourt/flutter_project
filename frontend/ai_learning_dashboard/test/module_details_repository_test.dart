import 'dart:convert';

import 'package:ai_learning_dashboard/core/network/api_client.dart';
import 'package:ai_learning_dashboard/models/module_details_models.dart';
import 'package:ai_learning_dashboard/services/module_details_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('Loads the module and only its assessments using integer IDs', () async {
    final requests = <http.Request>[];
    final client = _client((request) async {
      requests.add(request);
      if (request.url.path == '/modules/7') {
        return http.Response(jsonEncode(_moduleJson()), 200);
      }
      return http.Response(jsonEncode([_assessmentJson()]), 200);
    });
    addTearDown(client.close);

    final module = await FastApiModuleDetailsRepository(client: client)
        .fetchModuleDetails('7');

    expect(requests[0].url.path, '/modules/7');
    expect(requests[1].url.path, '/assessments/');
    expect(requests[1].url.queryParameters, {'module_id': '7'});
    expect(module.id, '7');
    expect(module.name, 'Deep Learning');
    expect(module.code, 'IA-405');
    expect(module.coefficient, 3);
    expect(module.assessments.single.id, '15');
    expect(module.assessments.single.date, DateTime(2026, 12, 1));
    expect(module.statistics.average, 16.5);
  });

  test(
    'Returns a real empty assessment state without inventing an average',
    () async {
      final client = _client((request) async {
        if (request.url.path == '/modules/7') {
          return http.Response(jsonEncode(_moduleJson()), 200);
        }
        return http.Response('[]', 200);
      });
      addTearDown(client.close);

      final module = await FastApiModuleDetailsRepository(client: client)
          .fetchModuleDetails('7');

      expect(module.assessments, isEmpty);
      expect(module.statistics.average, isNull);
      expect(module.statistics.bestScore, isNull);
      expect(module.statistics.lastScore, isNull);
      expect(module.statistics.assessmentsCount, 0);
    },
  );

  test('Maps all assessment CRUD calls to FastAPI JSON contracts', () async {
    final requests = <http.Request>[];
    final client = _client((request) async {
      requests.add(request);
      if (request.method == 'DELETE') return http.Response('', 204);
      if (request.method == 'GET' && request.url.path == '/assessments/15') {
        return http.Response(jsonEncode(_assessmentJson()), 200);
      }
      final requestBody = jsonDecode(request.body) as Map<String, dynamic>;
      return http.Response(
        jsonEncode({
          ..._assessmentJson(),
          if (requestBody.containsKey('study_duration'))
            'study_duration': requestBody['study_duration'],
          if (requestBody['title'] != null) 'title': requestBody['title'],
          if (requestBody['score'] != null) 'score': requestBody['score'],
          if (requestBody['assessment_date'] != null)
            'assessment_date': requestBody['assessment_date'],
        }),
        request.method == 'POST' ? 201 : 200,
      );
    });
    addTearDown(client.close);
    final repository = FastApiModuleDetailsRepository(client: client);
    final input = ModuleAssessmentInput(
      studyDuration: 25,
      title: 'Examen final',
      score: 18.5,
      date: DateTime(2026, 12, 8),
    );

    final created = await repository.createAssessment('7', input);
    final fetched = await repository.fetchAssessment('15');
    final updated = await repository.updateAssessment(
      '7',
      '15',
      ModuleAssessmentInput(
        title: input.title,
        score: input.score,
        date: input.date,
        studyDuration: 40,
      ),
    );
    await repository.deleteAssessment('7', '15');

    expect(created.id, '15');
    expect(created.studyDuration, 25);
    expect(fetched.studyDuration, 120);
    expect(updated.studyDuration, 40);
    expect(fetched.title, 'Évaluation existante');
    expect(updated.title, 'Examen final');
    expect(requests.map((request) => '${request.method} ${request.url.path}'), [
      'POST /assessments/',
      'GET /assessments/15',
      'GET /assessments/15',
      'PUT /assessments/15',
      'GET /assessments/15',
      'DELETE /assessments/15',
    ]);
    expect(jsonDecode(requests[0].body), {
      'study_duration': 25,
      'title': 'Examen final',
      'score': 18.5,
      'assessment_date': '2026-12-08',
      'module_id': 7,
    });
    expect(jsonDecode(requests[3].body), {
      'study_duration': 40,
      'title': 'Examen final',
      'score': 18.5,
      'assessment_date': '2026-12-08',
    });
    ModuleAssessmentInput edit(int? minutes) => ModuleAssessmentInput(
      title: input.title,
      score: 15,
      date: input.date,
      studyDuration: minutes,
    );
    expect(edit(null).toJson(), isNot(contains('study_duration')));
    expect(edit(0).toJson()['study_duration'], 0);
  });

  test('Does not allow editing an assessment from another module', () async {
    var putWasSent = false;
    final client = _client((request) async {
      if (request.method == 'PUT') putWasSent = true;
      return http.Response(jsonEncode(_assessmentJson(moduleId: 99)), 200);
    });
    addTearDown(client.close);

    await expectLater(
      FastApiModuleDetailsRepository(client: client)
          .deleteAssessment('7', '15'),
      throwsA(
        isA<ModuleDetailsRepositoryException>().having(
          (error) => error.message,
          'message',
          contains('n’appartient pas à ce module'),
        ),
      ),
    );
    expect(putWasSent, isFalse);
  });

  test(
    'Surfaces HTTP and network errors without inventing module data',
    () async {
      final httpClient = _client(
        (_) async =>
            http.Response(jsonEncode({'detail': 'Module indisponible'}), 500),
      );
      addTearDown(httpClient.close);
      final httpRepository = FastApiModuleDetailsRepository(client: httpClient);

      await expectLater(
        httpRepository.fetchModuleDetails('7'),
        throwsA(
          isA<ModuleDetailsRepositoryException>().having(
            (error) => error.message,
            'message',
            contains('Module indisponible'),
          ),
        ),
      );

      final networkClient = _client(
        (_) async => throw http.ClientException('Connection refused'),
      );
      addTearDown(networkClient.close);

      await expectLater(
        FastApiModuleDetailsRepository(client: networkClient)
            .fetchModuleDetails('7'),
        throwsA(
          isA<ModuleDetailsRepositoryException>().having(
            (error) => error.message,
            'message',
            contains('Impossible de se connecter'),
          ),
        ),
      );
    },
  );
}

ApiClient _client(Future<http.Response> Function(http.Request) handler) {
  return ApiClient(
    baseUrl: 'http://127.0.0.1:8000',
    client: MockClient(handler),
  );
}

Map<String, Object?> _moduleJson() => {
  'id': 7,
  'name': 'Deep Learning',
  'code': 'IA-405',
  'coefficient': 3,
  'description': null,
  'created_at': '2026-12-01T10:00:00',
};

Map<String, Object?> _assessmentJson({int moduleId = 7}) => {
  'id': 15,
  'module_id': moduleId,
  'title': 'Évaluation existante',
  'score': 16.5,
  'assessment_date': '2026-12-01',
  'study_duration': 120,
  'notes': null,
  'created_at': '2026-12-01T12:00:00',
};
