import 'dart:convert';

import 'package:ai_learning_dashboard/controllers/auth_controller.dart';
import 'package:ai_learning_dashboard/core/network/api_client.dart';
import 'package:ai_learning_dashboard/data/services/auth_service.dart';
import 'package:ai_learning_dashboard/services/token_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class _InMemoryTokenStorage implements TokenStorage {
  String? token;

  @override
  Future<String?> readToken() async => token;

  @override
  Future<void> writeToken(String value) async {
    token = value;
  }

  @override
  Future<void> deleteToken() async {
    token = null;
  }
}

Map<String, Object?> _userJson({String email = 'student@example.com'}) => {
  'id': 1,
  'email': email,
  'is_active': true,
  'created_at': '2026-01-01T00:00:00',
  'updated_at': '2026-01-01T00:00:00',
};

Map<String, Object?> _tokenJson({String token = 'jwt-token-123'}) => {
  'access_token': token,
  'token_type': 'bearer',
  'expires_in': 1800,
  'user': _userJson(),
};

void main() {
  test(
    'login distinguishes network failure from invalid credentials',
    () async {
      var offline = true;
      final api = ApiClient(
        client: MockClient((request) async {
          if (offline) throw http.ClientException('offline', request.url);
          return http.Response('{}', 401);
        }),
      );
      addTearDown(api.close);
      final auth = AuthController(
        authService: AuthService(api),
        tokenStorage: _InMemoryTokenStorage(),
        apiClient: api,
      );
      addTearDown(auth.dispose);
      await auth.initialize();
      await auth.login(email: 'student@example.com', password: 'test');
      expect(auth.loginOffline, isTrue);
      offline = false;
      await auth.login(email: 'student@example.com', password: 'test');
      expect(auth.loginOffline, isFalse);
    },
  );

  test('startup without token sets unauthenticated', () async {
    final storage = _InMemoryTokenStorage();
    final apiClient = ApiClient(
      baseUrl: 'http://127.0.0.1:8000',
      client: MockClient((_) async => http.Response('{}', 500)),
    );
    final controller = AuthController(
      authService: AuthService(apiClient),
      tokenStorage: storage,
      apiClient: apiClient,
    );

    await controller.initialize();

    expect(controller.status, AuthStatus.unauthenticated);
    expect(controller.user, isNull);
    expect(apiClient.authToken, isNull);
  });

  test(
    'startup with valid token authenticates and sends Bearer header',
    () async {
      final storage = _InMemoryTokenStorage()..token = 'valid-jwt';
      String? receivedAuthHeader;
      final apiClient = ApiClient(
        baseUrl: 'http://127.0.0.1:8000',
        client: MockClient((request) async {
          receivedAuthHeader = request.headers['Authorization'];
          return http.Response(jsonEncode(_userJson()), 200);
        }),
      );
      final controller = AuthController(
        authService: AuthService(apiClient),
        tokenStorage: storage,
        apiClient: apiClient,
      );

      await controller.initialize();

      expect(controller.status, AuthStatus.authenticated);
      expect(controller.user?.email, 'student@example.com');
      expect(receivedAuthHeader, 'Bearer valid-jwt');
    },
  );

  test(
    'startup with invalid token (401) deletes token and sets unauthenticated',
    () async {
      final storage = _InMemoryTokenStorage()..token = 'expired-jwt';
      final apiClient = ApiClient(
        baseUrl: 'http://127.0.0.1:8000',
        client: MockClient(
          (_) async => http.Response('{"detail":"Invalid"}', 401),
        ),
      );
      final controller = AuthController(
        authService: AuthService(apiClient),
        tokenStorage: storage,
        apiClient: apiClient,
      );

      await controller.initialize();

      expect(controller.status, AuthStatus.unauthenticated);
      expect(storage.token, isNull);
      expect(apiClient.authToken, isNull);
    },
  );

  test('login, business request Bearer header, and logout', () async {
    final storage = _InMemoryTokenStorage();
    String? businessAuthHeader, logoutHeader;
    final apiClient = ApiClient(
      baseUrl: 'http://127.0.0.1:8000',
      client: MockClient((request) async {
        if (request.url.path == '/auth/login') {
          return http.Response(jsonEncode(_tokenJson(token: 'login-jwt')), 200);
        }
        if (request.url.path == '/auth/logout') {
          logoutHeader = request.headers['Authorization'];
          return http.Response('', 204);
        }
        if (request.url.path == '/modules/') {
          businessAuthHeader = request.headers['Authorization'];
          return http.Response('[]', 200);
        }
        return http.Response('{}', 404);
      }),
    );
    final controller = AuthController(
      authService: AuthService(apiClient),
      tokenStorage: storage,
      apiClient: apiClient,
    );

    final ok = await controller.login(
      email: 'student@example.com',
      password: 'password1234',
    );
    expect(ok, isTrue);
    expect(controller.status, AuthStatus.authenticated);
    expect(storage.token, 'login-jwt');

    await apiClient.get('/modules/');
    expect(businessAuthHeader, 'Bearer login-jwt');

    const path = '/uploads/avatars/user_1_0123456789abcdef0123456789abcdef.png';
    expect(
      apiClient.avatarHeaders('http://127.0.0.1:8000$path')?['Authorization'],
      'Bearer login-jwt',
    );
    expect(apiClient.avatarHeaders('https://example.com$path'), isNull);
    await controller.logout();
    expect(logoutHeader, 'Bearer login-jwt');
    expect(apiClient.avatarHeaders('http://127.0.0.1:8000$path'), isNull);
    expect(controller.status, AuthStatus.unauthenticated);
    expect(storage.token, isNull);
    expect(apiClient.authToken, isNull);
  });

  test(
    'register sends full_name, does not auto-login, and keeps unauthenticated',
    () async {
      final storage = _InMemoryTokenStorage();
      Map<String, Object?>? sentBody;
      final apiClient = ApiClient(
        baseUrl: 'http://127.0.0.1:8000',
        client: MockClient((request) async {
          expect(request.url.path, '/auth/register');
          sentBody = jsonDecode(request.body) as Map<String, Object?>;
          return http.Response(jsonEncode(_tokenJson(token: 'reg-jwt')), 201);
        }),
      );
      final controller = AuthController(
        authService: AuthService(apiClient),
        tokenStorage: storage,
        apiClient: apiClient,
      );

      final ok = await controller.register(
        fullName: 'Zakaria Test',
        email: 'student@gmail.com',
        password: 'password123456',
      );

      expect(ok, isTrue);
      expect(sentBody?['full_name'], 'Zakaria Test');
      expect(sentBody?['email'], 'student@gmail.com');
      expect(controller.status, AuthStatus.unauthenticated);
      expect(storage.token, isNull);
      expect(apiClient.authToken, isNull);
    },
  );
}
