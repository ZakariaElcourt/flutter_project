import '../../core/network/api_client.dart';
import '../../models/api/assessment_model.dart';
import 'api_response_parser.dart';

class AssessmentApiService {
  AssessmentApiService(this._client);

  final ApiClient _client;

  Future<List<AssessmentModel>> getAssessments({int? moduleId}) async {
    final response = await _client.get(
      '/assessments/',
      queryParameters: {'module_id': moduleId},
    );
    return parseJsonArray(
      response,
      'GET /assessments/',
      AssessmentModel.fromJson,
    );
  }

  Future<AssessmentModel> getAssessment(int id) async {
    final response = await _client.get('/assessments/$id');
    return AssessmentModel.fromJson(
      parseJsonObject(response, 'GET /assessments/$id'),
    );
  }

  Future<AssessmentModel> createAssessment(Map<String, Object?> data) async {
    final response = await _client.post('/assessments/', body: data);
    return AssessmentModel.fromJson(
      parseJsonObject(response, 'POST /assessments/'),
    );
  }

  Future<AssessmentModel> updateAssessment(
    int id,
    Map<String, Object?> data,
  ) async {
    final response = await _client.put('/assessments/$id', body: data);
    return AssessmentModel.fromJson(
      parseJsonObject(response, 'PUT /assessments/$id'),
    );
  }

  Future<void> deleteAssessment(int id) async {
    await _client.delete('/assessments/$id');
  }
}
