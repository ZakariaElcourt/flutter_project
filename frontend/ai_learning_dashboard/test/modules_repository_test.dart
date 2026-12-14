import 'dart:convert';

import 'package:ai_learning_dashboard/core/network/api_client.dart';
import 'package:ai_learning_dashboard/models/module_models.dart';
import 'package:ai_learning_dashboard/services/modules_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('passes the API average to the module sort and detail sheet', () async {
    final client = _client((request) async {
      final data = {..._moduleJson(), 'average': 13.5};
      return http.Response(jsonEncode(request.url.path == '/modules/' ? [data] : data), 200);
    });
    addTearDown(client.close);
    final repository = FastApiModulesRepository(client: client);
    expect((await repository.fetchModules()).modules.single.average, 13.5);
    expect((await repository.fetchModule('42')).average, 13.5);
  });

  test(
    'Maps list and detail responses from FastAPI without fake statistics',
    () async {
      final requestedPaths = <String>[];
      final client = _client((request) async {
        requestedPaths.add(request.url.path);
        if (request.url.path == '/modules/') {
          return http.Response(jsonEncode([_moduleJson()]), 200);
        }
        return http.Response(jsonEncode(_moduleJson()), 200);
      });
      addTearDown(client.close);
      final repository = FastApiModulesRepository(client: client);

      final modules = (await repository.fetchModules()).modules;
      final module = await repository.fetchModule('42');

      expect(requestedPaths, ['/modules/', '/modules/42']);
      expect(modules.single.id, '42');
      expect(modules.single.code, 'INFO-420');
      expect(modules.single.average, isNull);
      expect(modules.single.assessmentsCount, isNull);
      expect(module.id, '42');
    },
  );

  test(
    'Sends FastAPI create, update and delete requests with integer IDs',
    () async {
      final requests = <http.Request>[];
      final client = _client((request) async {
        requests.add(request);
        if (request.method == 'DELETE') {
          return http.Response('', 204);
        }
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode({
            ..._moduleJson(),
            if (body['name'] != null) 'name': body['name'],
            if (body['code'] != null) 'code': body['code'],
            if (body['coefficient'] != null) 'coefficient': body['coefficient'],
          }),
          request.method == 'POST' ? 201 : 200,
        );
      });
      addTearDown(client.close);
      final repository = FastApiModulesRepository(client: client);
      const createRequest = CreateModuleRequest(
        name: 'Systèmes distribués',
        code: 'INFO-420',
        coefficient: 2.5,
      );
      const updateRequest = UpdateModuleRequest(
        name: 'Systèmes avancés',
        code: 'INFO-421',
        coefficient: 3,
      );

      final created = await repository.createModule(createRequest);
      final updated = await repository.updateModule('42', updateRequest);
      await repository.deleteModule('42');

      expect(created.name, 'Systèmes distribués');
      expect(updated.name, 'Systèmes avancés');
      expect(
        requests.map((request) => '${request.method} ${request.url.path}'),
        ['POST /modules/', 'PUT /modules/42', 'DELETE /modules/42'],
      );
      expect(jsonDecode(requests.first.body), {
        'name': 'Systèmes distribués',
        'code': 'INFO-420',
        'coefficient': 2.5,
      });
      expect(jsonDecode(requests[1].body), {
        'name': 'Systèmes avancés',
        'code': 'INFO-421',
        'coefficient': 3,
      });
    },
  );

  test('Returns an empty list for an empty API response', () async {
    final client = _client((_) async => http.Response('[]', 200));
    addTearDown(client.close);

    expect(
      (await FastApiModulesRepository(client: client).fetchModules()).modules,
      isEmpty,
    );
  });

  test('Preserves HTTP validation errors from FastAPI', () async {
    final client = _client(
      (_) async => http.Response(
        jsonEncode({'detail': 'Code de module invalide.'}),
        422,
      ),
    );
    addTearDown(client.close);

    await expectLater(
      FastApiModulesRepository(client: client).fetchModules(),
      throwsA(
        isA<ModulesRepositoryException>().having(
          (error) => error.message,
          'message',
          contains('Code de module invalide.'),
        ),
      ),
    );
  });

  test('Surfaces network failures and rejects non-integer IDs', () async {
    final client = _client(
      (_) async => throw http.ClientException('Connection refused'),
    );
    addTearDown(client.close);
    final repository = FastApiModulesRepository(client: client);

    await expectLater(
      repository.fetchModules(),
      throwsA(
        isA<ModulesRepositoryException>().having(
          (error) => error.message,
          'message',
          contains('Impossible de se connecter'),
        ),
      ),
    );
    await expectLater(
      repository.deleteModule('module-42'),
      throwsA(
        isA<ModulesRepositoryException>().having(
          (error) => error.message,
          'message',
          contains('Identifiant de module invalide'),
        ),
      ),
    );
  });
}

ApiClient _client(Future<http.Response> Function(http.Request) handler) {
  return ApiClient(
    baseUrl: 'http://127.0.0.1:8000',
    client: MockClient(handler),
  );
}

Map<String, Object?> _moduleJson() => {
  'id': 42,
  'name': 'Systèmes distribués',
  'code': 'INFO-420',
  'coefficient': 2.5,
  'description': 'Architecture et cohérence.',
  'created_at': '2026-03-01T10:00:00',
};
