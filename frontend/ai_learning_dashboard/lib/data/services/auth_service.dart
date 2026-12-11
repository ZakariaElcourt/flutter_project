import '../../core/network/api_client.dart';
import '../../models/api/auth_models.dart';
import 'api_response_parser.dart';

class AuthService {
  AuthService(this._client);

  final ApiClient _client;

  Future<AccessTokenResponseModel> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final response = await _client.post(
      '/auth/register',
      body: {
        'full_name': fullName.trim(),
        'email': email.trim(),
        'password': password,
      },
    );
    return AccessTokenResponseModel.fromJson(
      parseJsonObject(response, 'POST /auth/register'),
    );
  }

  Future<AccessTokenResponseModel> login({
    required String email,
    required String password,
  }) async {
    final response = await _client.post(
      '/auth/login',
      body: {'email': email.trim(), 'password': password},
    );
    return AccessTokenResponseModel.fromJson(
      parseJsonObject(response, 'POST /auth/login'),
    );
  }

  Future<AuthUserModel> me() async {
    final response = await _client.get('/auth/me');
    return AuthUserModel.fromJson(parseJsonObject(response, 'GET /auth/me'));
  }
}
