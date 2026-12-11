import 'dart:typed_data';

import 'package:ai_learning_dashboard/models/api/student_profile_model.dart';
import 'package:ai_learning_dashboard/models/api/user_preferences_model.dart';
import 'package:ai_learning_dashboard/services/settings_repository.dart';

class MemorySettingsRepository implements SettingsRepository {
  MemorySettingsRepository({
    this.profile,
    this.preferences,
    this.profileLoadError,
    this.preferencesLoadError,
    this.profileSaveError,
    this.preferencesSaveError,
  });

  StudentProfileModel? profile;
  UserPreferencesModel? preferences;
  final String? profileLoadError;
  final String? preferencesLoadError;
  final String? profileSaveError;
  final String? preferencesSaveError;

  int profileFetchCount = 0;
  int preferencesFetchCount = 0;
  int profileCreateCount = 0;
  int profileUpdateCount = 0;
  int avatarUploadCount = 0;
  int preferencesCreateCount = 0;
  int preferencesUpdateCount = 0;

  @override
  Future<StudentProfileModel?> fetchProfile() async {
    profileFetchCount++;
    if (profileLoadError != null) {
      throw SettingsRepositoryException(profileLoadError!);
    }
    return profile;
  }

  @override
  Future<StudentProfileModel> createProfile(StudentProfileInput input) async {
    profileCreateCount++;
    if (profileSaveError != null) {
      throw SettingsRepositoryException(profileSaveError!);
    }
    profile = StudentProfileModel(
      id: 1,
      fullName: input.fullName.trim(),
      email: input.email.trim(),
      studentCode: input.studentCode,
      filiere: input.filiere,
      academicYear: input.academicYear,
      avatarUrl: input.avatarUrl,
      createdAt: DateTime(2026, 12, 8),
      updatedAt: DateTime(2026, 12, 8),
    );
    return profile!;
  }

  @override
  Future<StudentProfileModel> updateProfile(StudentProfileInput input) async {
    profileUpdateCount++;
    if (profileSaveError != null) {
      throw SettingsRepositoryException(profileSaveError!);
    }
    final existing = profile;
    if (existing == null) {
      throw const SettingsRepositoryException('Profil introuvable.');
    }
    profile = StudentProfileModel(
      id: existing.id,
      fullName: input.fullName.trim(),
      email: input.email.trim(),
      studentCode: input.studentCode,
      filiere: input.filiere,
      academicYear: input.academicYear,
      avatarUrl: input.avatarUrl,
      createdAt: existing.createdAt,
      updatedAt: DateTime(2026, 12, 9),
    );
    return profile!;
  }

  @override
  Future<StudentProfileModel> uploadAvatar({
    required Uint8List bytes,
    required String filename,
  }) async {
    avatarUploadCount++;
    if (profileSaveError != null) {
      throw SettingsRepositoryException(profileSaveError!);
    }
    final existing = profile;
    if (existing == null) {
      throw const SettingsRepositoryException('Profil introuvable.');
    }
    final extension = filename.split('.').last.toLowerCase();
    profile = StudentProfileModel(
      id: existing.id,
      fullName: existing.fullName,
      email: existing.email,
      studentCode: existing.studentCode,
      filiere: existing.filiere,
      academicYear: existing.academicYear,
      avatarUrl: '/uploads/avatars/avatar-test.$extension',
      createdAt: existing.createdAt,
      updatedAt: DateTime(2026, 12, 10),
    );
    return profile!;
  }

  @override
  Future<UserPreferencesModel?> fetchPreferences() async {
    preferencesFetchCount++;
    if (preferencesLoadError != null) {
      throw SettingsRepositoryException(preferencesLoadError!);
    }
    return preferences;
  }

  @override
  Future<UserPreferencesModel> createPreferences(
    int profileId,
    UserPreferencesInput input,
  ) async {
    preferencesCreateCount++;
    if (preferencesSaveError != null) {
      throw SettingsRepositoryException(preferencesSaveError!);
    }
    preferences = UserPreferencesModel(
      id: 1,
      profileId: profileId,
      theme: input.theme,
      notificationsEnabled: input.notificationsEnabled,
      language: input.language,
      updatedAt: DateTime(2026, 12, 8),
    );
    return preferences!;
  }

  @override
  Future<UserPreferencesModel> updatePreferences(
    int profileId,
    UserPreferencesInput input,
  ) async {
    preferencesUpdateCount++;
    if (preferencesSaveError != null) {
      throw SettingsRepositoryException(preferencesSaveError!);
    }
    final existing = preferences;
    if (existing == null) {
      throw const SettingsRepositoryException('Préférences introuvables.');
    }
    preferences = UserPreferencesModel(
      id: existing.id,
      profileId: profileId,
      theme: input.theme,
      notificationsEnabled: input.notificationsEnabled,
      language: input.language,
      updatedAt: DateTime(2026, 12, 9),
    );
    return preferences!;
  }
}

StudentProfileModel testStudentProfile({
  int id = 1,
  String fullName = 'Samira El Amrani',
  String email = 'samira@example.com',
  String? studentCode = 'STU-001',
  String? filiere = 'Informatique',
  String? academicYear = '2026-2027',
  String? avatarUrl,
}) {
  return StudentProfileModel(
    id: id,
    fullName: fullName,
    email: email,
    studentCode: studentCode,
    filiere: filiere,
    academicYear: academicYear,
    avatarUrl: avatarUrl,
    createdAt: DateTime(2026, 12, 1),
    updatedAt: DateTime(2026, 12, 8),
  );
}

UserPreferencesModel testUserPreferences({
  int id = 1,
  int profileId = 1,
  String theme = 'dark',
  bool notificationsEnabled = false,
  String language = 'en',
}) {
  return UserPreferencesModel(
    id: id,
    profileId: profileId,
    theme: theme,
    notificationsEnabled: notificationsEnabled,
    language: language,
    updatedAt: DateTime(2026, 12, 8),
  );
}
