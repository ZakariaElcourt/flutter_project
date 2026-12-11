import '../../core/network/api_client.dart';
import '../../models/api/user_preferences_model.dart';
import 'api_response_parser.dart';

class PreferencesApiService {
  PreferencesApiService(this._client);

  final ApiClient _client;

  Future<UserPreferencesModel> getPreferences() async {
    final response = await _client.get('/preferences/');
    return UserPreferencesModel.fromJson(
      parseJsonObject(response, 'GET /preferences/'),
    );
  }

  Future<UserPreferencesModel> createPreferences(
    int profileId,
    UserPreferencesInput input,
  ) async {
    final response = await _client.post(
      '/preferences/',
      body: input.toCreateJson(profileId),
    );
    return UserPreferencesModel.fromJson(
      parseJsonObject(response, 'POST /preferences/'),
    );
  }

  Future<UserPreferencesModel> updatePreferences(
    UserPreferencesInput input,
  ) async {
    final response = await _client.put(
      '/preferences/',
      body: input.toUpdateJson(),
    );
    return UserPreferencesModel.fromJson(
      parseJsonObject(response, 'PUT /preferences/'),
    );
  }
}
