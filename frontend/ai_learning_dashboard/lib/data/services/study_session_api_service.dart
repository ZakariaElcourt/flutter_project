import '../../core/network/api_client.dart';
import '../../models/api/study_session_model.dart';
import 'api_response_parser.dart';

class StudySessionApiService {
  StudySessionApiService(this._client);

  final ApiClient _client;

  Future<List<StudySessionModel>> getStudySessions({int? moduleId}) async {
    final response = await _client.get(
      '/study-sessions/',
      queryParameters: {'module_id': moduleId},
    );
    return parseJsonArray(
      response,
      'GET /study-sessions/',
      StudySessionModel.fromJson,
    );
  }

  Future<StudySessionModel> getStudySession(int id) async {
    final response = await _client.get('/study-sessions/$id');
    return StudySessionModel.fromJson(
      parseJsonObject(response, 'GET /study-sessions/$id'),
    );
  }

  Future<StudySessionModel> createStudySession(StudySessionInput input) async {
    final response = await _client.post(
      '/study-sessions/',
      body: input.toJson(),
    );
    return StudySessionModel.fromJson(
      parseJsonObject(response, 'POST /study-sessions/'),
    );
  }

  Future<StudySessionModel> updateStudySession(
    int id,
    StudySessionInput input,
  ) async {
    final response = await _client.put(
      '/study-sessions/$id',
      body: input.toJson(),
    );
    return StudySessionModel.fromJson(
      parseJsonObject(response, 'PUT /study-sessions/$id'),
    );
  }

  Future<void> deleteStudySession(int id) async {
    await _client.delete('/study-sessions/$id');
  }
}
