import 'dart:typed_data';

import '../core/network/api_client.dart';
import '../data/services/preferences_api_service.dart';
import '../data/services/profile_api_service.dart';
import '../models/api/student_profile_model.dart';
import '../models/api/user_preferences_model.dart';

abstract interface class SettingsRepository {
  Future<StudentProfileModel?> fetchProfile();

  Future<StudentProfileModel> createProfile(StudentProfileInput input);

  Future<StudentProfileModel> updateProfile(StudentProfileInput input);

  Future<StudentProfileModel> uploadAvatar({
    required Uint8List bytes,
    required String filename,
  });

  Future<UserPreferencesModel?> fetchPreferences();

  Future<UserPreferencesModel> createPreferences(
    int profileId,
    UserPreferencesInput input,
  );

  Future<UserPreferencesModel> updatePreferences(
    int profileId,
    UserPreferencesInput input,
  );
}

class FastApiSettingsRepository implements SettingsRepository {
  FastApiSettingsRepository({ApiClient? client})
    : _client = client ?? ApiClient() {
    _profileApi = ProfileApiService(_client);
    _preferencesApi = PreferencesApiService(_client);
  }

  final ApiClient _client;
  late final ProfileApiService _profileApi;
  late final PreferencesApiService _preferencesApi;

  @override
  Future<StudentProfileModel?> fetchProfile() async {
    try {
      return await _profileApi.getProfile();
    } on ApiException catch (error) {
      if (error.isNotFound) return null;
      throw SettingsRepositoryException(error.message);
    }
  }

  @override
  Future<StudentProfileModel> createProfile(StudentProfileInput input) {
    return _withApiErrors(() => _profileApi.createProfile(input));
  }

  @override
  Future<StudentProfileModel> updateProfile(StudentProfileInput input) {
    return _withApiErrors(() => _profileApi.updateProfile(input));
  }

  @override
  Future<StudentProfileModel> uploadAvatar({
    required Uint8List bytes,
    required String filename,
  }) {
    return _withApiErrors(
      () => _profileApi.uploadAvatar(bytes: bytes, filename: filename),
    );
  }

  @override
  Future<UserPreferencesModel?> fetchPreferences() async {
    try {
      return await _preferencesApi.getPreferences();
    } on ApiException catch (error) {
      if (error.isNotFound) return null;
      throw SettingsRepositoryException(error.message);
    }
  }

  @override
  Future<UserPreferencesModel> createPreferences(
    int profileId,
    UserPreferencesInput input,
  ) async {
    _validatePreferencesInput(input);
    final preferences = await _withApiErrors(
      () => _preferencesApi.createPreferences(profileId, input),
    );
    _ensurePreferencesBelongToProfile(preferences, profileId);
    return preferences;
  }

  @override
  Future<UserPreferencesModel> updatePreferences(
    int profileId,
    UserPreferencesInput input,
  ) async {
    _validatePreferencesInput(input);
    final preferences = await _withApiErrors(
      () => _preferencesApi.updatePreferences(input),
    );
    _ensurePreferencesBelongToProfile(preferences, profileId);
    return preferences;
  }

  Future<T> _withApiErrors<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on ApiException catch (error) {
      throw SettingsRepositoryException(error.message);
    }
  }

  void _ensurePreferencesBelongToProfile(
    UserPreferencesModel preferences,
    int profileId,
  ) {
    if (preferences.profileId != profileId) {
      throw const SettingsRepositoryException(
        'L’API a renvoyé des préférences associées à un autre profil.',
      );
    }
  }

  void _validatePreferencesInput(UserPreferencesInput input) {
    if (!const {'system', 'light', 'dark'}.contains(input.theme)) {
      throw const SettingsRepositoryException(
        'Le thème doit être system, light ou dark.',
      );
    }
    if (!const {'fr', 'en', 'ar'}.contains(input.language)) {
      throw const SettingsRepositoryException(
        'La langue doit être fr, en ou ar.',
      );
    }
  }

  void close() => _client.close();
}

final SettingsRepository defaultSettingsRepository = FastApiSettingsRepository(
  client: sharedApiClient,
);

class SettingsRepositoryException implements Exception {
  const SettingsRepositoryException(this.message);

  final String message;

  @override
  String toString() => message;
}
