import 'dart:convert';

import 'package:ai_learning_dashboard/core/network/api_client.dart';
import 'package:ai_learning_dashboard/models/api/student_profile_model.dart';
import 'package:ai_learning_dashboard/models/api/user_preferences_model.dart';
import 'package:ai_learning_dashboard/services/settings_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test(
    'Loads the profile and preferences using response schema fields',
    () async {
      final requests = <http.Request>[];
      final client = _client((request) async {
        requests.add(request);
        if (request.url.path == '/profile/') {
          return http.Response(jsonEncode(_profileJson()), 200);
        }
        return http.Response(jsonEncode(_preferencesJson()), 200);
      });
      addTearDown(client.close);
      final repository = FastApiSettingsRepository(client: client);

      final profile = await repository.fetchProfile();
      final preferences = await repository.fetchPreferences();

      expect(
        requests.map((request) => '${request.method} ${request.url.path}'),
        ['GET /profile/', 'GET /preferences/'],
      );
      expect(profile!.id, 1);
      expect(profile.fullName, 'Samira El Amrani');
      expect(profile.email, 'samira@example.com');
      expect(profile.studentCode, 'STU-001');
      expect(profile.createdAt, DateTime(2026, 12, 1, 10));
      expect(profile.updatedAt, DateTime(2026, 12, 8, 10));
      expect(preferences!.profileId, 1);
      expect(preferences.theme, 'dark');
      expect(preferences.notificationsEnabled, isFalse);
      expect(preferences.language, 'en');
      expect(preferences.updatedAt, DateTime(2026, 12, 8, 10));
    },
  );

  test(
    'Treats profile and preferences 404 as absent, without writing',
    () async {
      final requests = <http.Request>[];
      final client = _client((request) async {
        requests.add(request);
        return http.Response(jsonEncode({'detail': 'Not found'}), 404);
      });
      addTearDown(client.close);
      final repository = FastApiSettingsRepository(client: client);

      expect(await repository.fetchProfile(), isNull);
      expect(await repository.fetchPreferences(), isNull);
      expect(requests.map((request) => request.method), ['GET', 'GET']);
    },
  );

  test('Sends exact profile create and update contracts', () async {
    final requests = <http.Request>[];
    final client = _client((request) async {
      requests.add(request);
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      return http.Response(
        jsonEncode({..._profileJson(), ...body}),
        request.method == 'POST' ? 201 : 200,
      );
    });
    addTearDown(client.close);
    final repository = FastApiSettingsRepository(client: client);
    const input = StudentProfileInput(
      fullName: '  Samira El Amrani  ',
      email: ' samira@example.com ',
      studentCode: ' STU-002 ',
      filiere: '',
      academicYear: '2026-2027',
      avatarUrl: null,
    );

    final created = await repository.createProfile(input);
    final updated = await repository.updateProfile(input);

    expect(created.fullName, 'Samira El Amrani');
    expect(updated.studentCode, 'STU-002');
    expect(requests.map((request) => '${request.method} ${request.url.path}'), [
      'POST /profile/',
      'PUT /profile/',
    ]);
    expect(jsonDecode(requests.first.body), {
      'full_name': 'Samira El Amrani',
      'email': 'samira@example.com',
      'student_code': 'STU-002',
      'filiere': null,
      'academic_year': '2026-2027',
      'avatar_url': null,
    });
    expect(jsonDecode(requests.last.body), jsonDecode(requests.first.body));
  });

  test('Sends profile_id only when creating preferences', () async {
    final requests = <http.Request>[];
    final client = _client((request) async {
      requests.add(request);
      final body = request.body.isEmpty
          ? <String, dynamic>{}
          : jsonDecode(request.body) as Map<String, dynamic>;
      return http.Response(
        jsonEncode({..._preferencesJson(), ...body, 'id': 4}),
        request.method == 'POST' ? 201 : 200,
      );
    });
    addTearDown(client.close);
    final repository = FastApiSettingsRepository(client: client);
    const input = UserPreferencesInput(
      theme: 'light',
      notificationsEnabled: true,
      language: 'ar',
    );

    final created = await repository.createPreferences(1, input);
    final updated = await repository.updatePreferences(1, input);

    expect(created.theme, 'light');
    expect(updated.language, 'ar');
    expect(requests.map((request) => '${request.method} ${request.url.path}'), [
      'POST /preferences/',
      'PUT /preferences/',
    ]);
    expect(jsonDecode(requests.first.body), {
      'profile_id': 1,
      'theme': 'light',
      'notifications_enabled': true,
      'language': 'ar',
    });
    expect(jsonDecode(requests.last.body), {
      'theme': 'light',
      'notifications_enabled': true,
      'language': 'ar',
    });
  });

  test('Rejects unsupported preference options before sending', () async {
    var requestCount = 0;
    final client = _client((_) async {
      requestCount++;
      return http.Response(jsonEncode(_preferencesJson()), 200);
    });
    addTearDown(client.close);
    final repository = FastApiSettingsRepository(client: client);

    await expectLater(
      repository.createPreferences(
        1,
        const UserPreferencesInput(
          theme: 'blue',
          notificationsEnabled: true,
          language: 'es',
        ),
      ),
      throwsA(isA<SettingsRepositoryException>()),
    );
    expect(requestCount, 0);
  });

  test(
    'Surfaces HTTP and network errors without treating them as saved',
    () async {
      final httpClient = _client(
        (_) async => http.Response(
          jsonEncode({'detail': 'Un profil existe déjà.'}),
          409,
        ),
      );
      addTearDown(httpClient.close);
      await expectLater(
        FastApiSettingsRepository(client: httpClient)
            .createProfile(_profileInput()),
        throwsA(
          isA<SettingsRepositoryException>().having(
            (error) => error.message,
            'message',
            contains('Un profil existe déjà'),
          ),
        ),
      );

      final networkClient = _client(
        (_) async => throw http.ClientException('Connection refused'),
      );
      addTearDown(networkClient.close);
      await expectLater(
        FastApiSettingsRepository(client: networkClient)
            .createPreferences(1, _preferencesInput()),
        throwsA(
          isA<SettingsRepositoryException>().having(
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

StudentProfileInput _profileInput() => const StudentProfileInput(
  fullName: 'Samira El Amrani',
  email: 'samira@example.com',
);

UserPreferencesInput _preferencesInput() => const UserPreferencesInput(
  theme: 'system',
  notificationsEnabled: true,
  language: 'fr',
);

Map<String, Object?> _profileJson() => {
  'id': 1,
  'full_name': 'Samira El Amrani',
  'email': 'samira@example.com',
  'student_code': 'STU-001',
  'filiere': 'Informatique',
  'academic_year': '2026-2027',
  'avatar_url': null,
  'created_at': '2026-12-01T10:00:00',
  'updated_at': '2026-12-08T10:00:00',
};

Map<String, Object?> _preferencesJson() => {
  'id': 1,
  'profile_id': 1,
  'theme': 'dark',
  'notifications_enabled': false,
  'language': 'en',
  'updated_at': '2026-12-08T10:00:00',
};
