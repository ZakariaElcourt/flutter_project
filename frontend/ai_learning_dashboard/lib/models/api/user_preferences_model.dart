import 'api_json.dart';

class UserPreferencesModel {
  const UserPreferencesModel({
    required this.id,
    required this.profileId,
    required this.theme,
    required this.notificationsEnabled,
    required this.language,
    required this.updatedAt,
  });

  final int id;
  final int profileId;
  final String theme;
  final bool notificationsEnabled;
  final String language;
  final DateTime updatedAt;

  factory UserPreferencesModel.fromJson(JsonMap json) {
    final theme = readJsonString(json, 'theme');
    final language = readJsonString(json, 'language');
    if (!const {'system', 'light', 'dark'}.contains(theme)) {
      throw FormatException('Invalid theme "$theme" in API response.');
    }
    if (!const {'fr', 'en', 'ar'}.contains(language)) {
      throw FormatException('Invalid language "$language" in API response.');
    }

    return UserPreferencesModel(
      id: readJsonInt(json, 'id'),
      profileId: readJsonInt(json, 'profile_id'),
      theme: theme,
      notificationsEnabled: _readJsonBool(json, 'notifications_enabled'),
      language: language,
      updatedAt: readJsonDateTime(json, 'updated_at'),
    );
  }
}

class UserPreferencesInput {
  const UserPreferencesInput({
    required this.theme,
    required this.notificationsEnabled,
    required this.language,
  });

  final String theme;
  final bool notificationsEnabled;
  final String language;

  Map<String, Object?> toCreateJson(int profileId) => {
    'profile_id': profileId,
    ...toUpdateJson(),
  };

  Map<String, Object?> toUpdateJson() => {
    'theme': theme,
    'notifications_enabled': notificationsEnabled,
    'language': language,
  };
}

bool _readJsonBool(JsonMap json, String key) {
  final value = json[key];
  if (value is bool) return value;
  throw FormatException('Expected a boolean in "$key".');
}
