import 'dart:convert';

import 'package:ai_learning_dashboard/core/network/api_client.dart';
import 'package:ai_learning_dashboard/models/api/study_session_model.dart';
import 'package:ai_learning_dashboard/services/study_sessions_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('Maps all study-session routes and exact JSON date fields', () async {
    final requests = <http.Request>[];
    final client = _client((request) async {
      requests.add(request);
      if (request.method == 'DELETE') return http.Response('', 204);
      if (request.method == 'GET' && request.url.path == '/study-sessions/2') {
        return http.Response(jsonEncode(_sessionJson()), 200);
      }
      if (request.method == 'GET') {
        return http.Response(jsonEncode([_sessionJson()]), 200);
      }

      final body = jsonDecode(request.body) as Map<String, dynamic>;
      return http.Response(
        jsonEncode({
          ..._sessionJson(),
          ...body,
          'id': 2,
          'created_at': '2026-12-01T10:00:00',
        }),
        request.method == 'POST' ? 201 : 200,
      );
    });
    addTearDown(client.close);
    final repository = FastApiStudySessionsRepository(client: client);
    final input = StudySessionInput(
      moduleId: 7,
      title: ' Révision Flutter ',
      sessionDate: DateTime(2026, 12, 8, 18, 30),
      durationMinutes: 75,
      description: '  Widgets et navigation  ',
    );

    final all = await repository.fetchStudySessions();
    final filtered = await repository.fetchStudySessions(moduleId: 7);
    final one = await repository.fetchStudySession(2);
    final created = await repository.createStudySession(input);
    final updated = await repository.updateStudySession(2, input);
    await repository.deleteStudySession(2);

    expect(all.single.sessionDate, DateTime(2026, 12, 1));
    expect(filtered.single.durationMinutes, 45);
    expect(one.createdAt, DateTime(2026, 12, 1, 10));
    expect(created.sessionDate, DateTime(2026, 12, 8));
    expect(updated.moduleId, 7);
    expect(requests.map((request) => '${request.method} ${request.url.path}'), [
      'GET /study-sessions/',
      'GET /study-sessions/',
      'GET /study-sessions/2',
      'POST /study-sessions/',
      'PUT /study-sessions/2',
      'DELETE /study-sessions/2',
    ]);
    expect(requests[0].url.queryParameters, isEmpty);
    expect(requests[1].url.queryParameters, {'module_id': '7'});
    expect(jsonDecode(requests[3].body), {
      'module_id': 7,
      'title': 'Révision Flutter',
      'session_date': '2026-12-08',
      'duration_minutes': 75,
      'description': 'Widgets et navigation',
    });
    expect(jsonDecode(requests[4].body), jsonDecode(requests[3].body));
  });

  test('Surfaces HTTP and network errors explicitly', () async {
    final httpClient = _client(
      (_) async =>
          http.Response(jsonEncode({'detail': 'Module introuvable'}), 404),
    );
    addTearDown(httpClient.close);
    await expectLater(
      FastApiStudySessionsRepository(client: httpClient).fetchStudySessions(),
      throwsA(
        isA<StudySessionsRepositoryException>().having(
          (error) => error.message,
          'message',
          contains('Module introuvable'),
        ),
      ),
    );

    final networkClient = _client(
      (_) async => throw http.ClientException('Connection refused'),
    );
    addTearDown(networkClient.close);
    await expectLater(
      FastApiStudySessionsRepository(client: networkClient)
          .fetchStudySessions(),
      throwsA(
        isA<StudySessionsRepositoryException>().having(
          (error) => error.message,
          'message',
          contains('Impossible de se connecter'),
        ),
      ),
    );
  });

  test('Rejects an invalid session ID before sending a request', () async {
    var requestCount = 0;
    final client = _client((_) async {
      requestCount++;
      return http.Response('{}', 200);
    });
    addTearDown(client.close);

    await expectLater(
      FastApiStudySessionsRepository(client: client).fetchStudySession(0),
      throwsA(isA<StudySessionsRepositoryException>()),
    );
    expect(requestCount, 0);
  });
}

ApiClient _client(Future<http.Response> Function(http.Request) handler) {
  return ApiClient(
    baseUrl: 'http://127.0.0.1:8000',
    client: MockClient(handler),
  );
}

Map<String, Object?> _sessionJson() => {
  'id': 2,
  'module_id': 7,
  'title': 'Révision des réseaux',
  'session_date': '2026-12-01',
  'duration_minutes': 45,
  'description': null,
  'created_at': '2026-12-01T10:00:00',
};
