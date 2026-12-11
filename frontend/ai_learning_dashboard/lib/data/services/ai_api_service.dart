import '../../core/network/api_client.dart';
import '../../models/api/ai_models.dart';
import 'api_response_parser.dart';

class AiApiService {
  AiApiService(this._client);

  final ApiClient _client;

  Future<AIStatusModel> getAIStatus() async {
    final response = await _client.get('/ai/status');
    return AIStatusModel.fromJson(parseJsonObject(response, 'GET /ai/status'));
  }

  Future<AITrainingModel> trainModels({int nClusters = 3}) async {
    final response = await _client.post(
      '/ai/train',
      queryParameters: {'n_clusters': nClusters},
    );
    return AITrainingModel.fromJson(
      parseJsonObject(response, 'POST /ai/train'),
    );
  }

  Future<DecisionTreeModel> getDecisionTree() async {
    final response = await _client.get('/ai/decision-tree');
    return DecisionTreeModel.fromJson(
      parseJsonObject(response, 'GET /ai/decision-tree'),
    );
  }

  Future<ScorePredictionModel> predictNextScore(int moduleId) async {
    final endpoint = '/ai/predict/$moduleId';
    final response = await _client.get(endpoint);
    return ScorePredictionModel.fromJson(
      parseJsonObject(response, 'GET $endpoint'),
    );
  }

  Future<KMeansModel> getClusters() async {
    final response = await _client.get('/ai/clusters');
    return KMeansModel.fromJson(parseJsonObject(response, 'GET /ai/clusters'));
  }

  Future<AIInsightsModel> getAIInsights() async {
    final response = await _client.get('/ai/insights');
    return AIInsightsModel.fromJson(
      parseJsonObject(response, 'GET /ai/insights'),
    );
  }
}
