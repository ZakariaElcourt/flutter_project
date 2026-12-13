import '../../core/network/api_client.dart';
import '../../models/api/recommendation_model.dart';
import 'api_date.dart';
import 'api_response_parser.dart';

class RecommendationApiService {
  RecommendationApiService(this._client);

  final ApiClient _client;

  Future<RecommendationsResultModel> getRecommendations({
    int? moduleId,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final response = await _client.get(
      '/recommendations/',
      queryParameters: {
        'module_id': moduleId,
        'start_date': formatApiDate(startDate),
        'end_date': formatApiDate(endDate),
      },
    );
    return RecommendationsResultModel.fromJson(
      parseJsonObject(response, 'GET /recommendations/'),
    );
  }

  Future<RecommendationsResultModel> getModuleRecommendations(
    int moduleId, {
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final endpoint = '/recommendations/$moduleId';
    final response = await _client.get(
      endpoint,
      queryParameters: {
        'start_date': formatApiDate(startDate),
        'end_date': formatApiDate(endDate),
      },
    );
    return RecommendationsResultModel.fromJson(
      parseJsonObject(response, 'GET $endpoint'),
    );
  }
}
