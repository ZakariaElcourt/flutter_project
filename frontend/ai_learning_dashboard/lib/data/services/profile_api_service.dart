import 'dart:typed_data';

import '../../core/network/api_client.dart';
import '../../models/api/student_profile_model.dart';
import 'api_response_parser.dart';

class ProfileApiService {
  ProfileApiService(this._client);

  final ApiClient _client;

  Future<StudentProfileModel> getProfile() async {
    final response = await _client.get('/profile/');
    return StudentProfileModel.fromJson(
      parseJsonObject(response, 'GET /profile/'),
    );
  }

  Future<StudentProfileModel> createProfile(StudentProfileInput input) async {
    final response = await _client.post('/profile/', body: input.toJson());
    return StudentProfileModel.fromJson(
      parseJsonObject(response, 'POST /profile/'),
    );
  }

  Future<StudentProfileModel> updateProfile(StudentProfileInput input) async {
    final response = await _client.put('/profile/', body: input.toJson());
    return StudentProfileModel.fromJson(
      parseJsonObject(response, 'PUT /profile/'),
    );
  }

  Future<StudentProfileModel> uploadAvatar({
    required Uint8List bytes,
    required String filename,
  }) async {
    final response = await _client.postMultipart(
      '/profile/avatar',
      field: 'file',
      bytes: bytes,
      filename: filename,
    );
    return StudentProfileModel.fromJson(
      parseJsonObject(response, 'POST /profile/avatar'),
    );
  }
}
