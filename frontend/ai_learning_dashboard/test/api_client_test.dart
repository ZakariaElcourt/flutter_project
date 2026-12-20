import 'dart:async';
import 'dart:convert';

import 'package:ai_learning_dashboard/core/network/api_client.dart';
import 'package:ai_learning_dashboard/core/network/session_read_cache.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:ai_learning_dashboard/data/services/module_api_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test(
    'offline reads stay scoped to the saved session and original query',
    () async {
      FlutterSecureStorage.setMockInitialValues({});
      var connected = true;
      ApiClient makeClient() => ApiClient(
        baseUrl: 'https://learning.example',
        readCache: SessionReadCache(),
        client: MockClient((request) async {
          if (!connected) throw http.ClientException('offline', request.url);
          return http.Response('{"total_modules":2}', 200);
        }),
      );
      const dates = {'start_date': '2026-12-01', 'end_date': '2026-12-10'};
      final first = makeClient()..setAuthToken('alice');
      addTearDown(first.close);
      await first.cacheCurrentUser({'id': 1});
      expect(first.lastDataSync.value, isNull);
      await first.get('/statistics/', queryParameters: dates);
      final synced = first.lastDataSync.value;
      expect(synced, isNotNull);
      connected = false;

      final reopened = makeClient()..setAuthToken('alice');
      addTearDown(reopened.close);
      expect(await reopened.get('/auth/me'), {'id': 1});
      expect(await reopened.get('/statistics/', queryParameters: dates), {
        'total_modules': 2,
      });
      expect(reopened.isOffline.value, isTrue);
      expect(reopened.lastDataSync.value, synced);
      await expectLater(
        reopened.get('/statistics/'),
        throwsA(isA<ApiException>()),
      );
      await expectLater(
        reopened.post('/assessments/'),
        throwsA(isA<ApiException>()),
      );

      reopened.setAuthToken('bob');
      expect(reopened.lastDataSync.value, isNull);
      await expectLater(reopened.get('/auth/me'), throwsA(isA<ApiException>()));
      expect(reopened.lastDataSync.value, isNull);
      reopened.setAuthToken('alice');
      await reopened.clearAuthSession();
      reopened.setAuthToken('alice');
      await expectLater(reopened.get('/auth/me'), throwsA(isA<ApiException>()));
      expect(reopened.lastDataSync.value, isNull);
      connected = true;
      await reopened.get('/statistics/');
      expect(reopened.isOffline.value, isFalse);
      expect(reopened.lastDataSync.value, isNotNull);
    },
  );
  test('successful HTTP response is decoded into a module model', () async {
    late Uri requestedUri;
    final client = ApiClient(
      baseUrl: 'http://127.0.0.1:8000',
      client: MockClient((request) async {
        requestedUri = request.url;
        return http.Response(
          jsonEncode([
            {
              'id': 4,
              'name': 'Deep Learning',
              'code': 'IA-405',
              'coefficient': 2,
              'description': null,
              'created_at': '2026-01-15T10:00:00',
            },
          ]),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    addTearDown(client.close);

    final modules = await ModuleApiService(client).getModules();

    expect(requestedUri.path, '/modules/');
    expect(modules.single.id, 4);
    expect(modules.single.name, 'Deep Learning');
  });

  test('HTTP validation errors retain the FastAPI detail', () async {
    final client = ApiClient(
      baseUrl: 'http://127.0.0.1:8000',
      client: MockClient((_) async {
        return http.Response(
          jsonEncode({
            'detail': [
              {
                'loc': ['body', 'name'],
                'msg': 'Field required',
              },
            ],
          }),
          422,
        );
      }),
    );
    addTearDown(client.close);

    final error = await client
        .get('/modules/')
        .then<Object?>((_) => null, onError: (Object error) => error);
    expect(error, isA<ApiException>());
    final exception = error as ApiException;
    expect(exception.statusCode, 422);
    expect(exception.isValidationError, isTrue);
    expect(exception.message, contains('body.name: Field required'));
  });

  test('multipart upload sends a file with authentication', () async {
    late http.Request captured;
    final client = ApiClient(
      baseUrl: 'http://127.0.0.1:8000',
      authToken: 'secret-token',
      client: MockClient((request) async {
        captured = request;
        return http.Response(jsonEncode({'ok': true}), 200);
      }),
    );
    addTearDown(client.close);

    final result = await client.postMultipart(
      '/profile/avatar',
      field: 'file',
      bytes: const <int>[0x89, 0x50, 0x4E, 0x47],
      filename: 'photo.png',
    );

    expect(captured.method, 'POST');
    expect(captured.url.path, '/profile/avatar');
    expect(captured.headers['Authorization'], 'Bearer secret-token');
    expect(captured.headers['content-type'], startsWith('multipart/form-data'));
    expect(
      utf8.decode(captured.bodyBytes, allowMalformed: true),
      contains('filename="photo.png"'),
    );
    expect(result, {'ok': true});
  });

  test('server errors expose the server detail', () async {
    final client = ApiClient(
      baseUrl: 'http://127.0.0.1:8000',
      client: MockClient((_) async {
        return http.Response(
          jsonEncode({'detail': 'Service temporarily unavailable'}),
          500,
        );
      }),
    );
    addTearDown(client.close);

    await expectLater(
      client.get('/dashboard/'),
      throwsA(
        isA<ApiException>()
            .having((error) => error.statusCode, 'statusCode', 500)
            .having((error) => error.isServerError, 'isServerError', isTrue)
            .having(
              (error) => error.message,
              'message',
              contains('Service temporarily unavailable'),
            ),
      ),
    );
  });

  test('connection errors are converted to a clear API exception', () async {
    final client = ApiClient(
      baseUrl: 'http://127.0.0.1:8000',
      client: MockClient(
        (_) async => throw http.ClientException('Connection refused'),
      ),
    );
    addTearDown(client.close);

    await expectLater(
      client.get('/modules/'),
      throwsA(
        isA<ApiException>().having(
          (error) => error.type,
          'type',
          ApiErrorType.connection,
        ),
      ),
    );
  });

  test('request timeout is surfaced explicitly', () async {
    final client = ApiClient(
      baseUrl: 'http://127.0.0.1:8000',
      timeout: const Duration(milliseconds: 1),
      client: MockClient((_) => Completer<http.Response>().future),
    );
    addTearDown(client.close);

    await expectLater(
      client.get('/modules/'),
      throwsA(
        isA<ApiException>().having(
          (error) => error.type,
          'type',
          ApiErrorType.timeout,
        ),
      ),
    );
  });
}
