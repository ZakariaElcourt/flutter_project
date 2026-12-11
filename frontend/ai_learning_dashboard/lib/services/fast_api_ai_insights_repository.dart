import '../core/network/api_client.dart';
import '../data/services/ai_api_service.dart';
import '../models/ai_insights_models.dart';
import '../models/api/ai_models.dart';
import 'ai_insights_repository.dart';

class FastApiAiInsightsRepository implements AiInsightsRepository {
  FastApiAiInsightsRepository({ApiClient? client})
    : _api = AiApiService(client ?? ApiClient());

  final AiApiService _api;

  @override
  Future<AiInsightsSnapshot> fetchInsights() async {
    try {
      final status = await _api.getAIStatus();
      final insights = await _api.getAIInsights();
      final decisionTree = await _api.getDecisionTree();
      final clusters = await _api.getClusters();
      return AiInsightsSnapshot(
        status: status,
        insights: insights,
        decisionTree: decisionTree,
        clusters: clusters,
      );
    } on ApiException catch (error) {
      throw AiInsightsRepositoryException(error.message);
    } on FormatException catch (error) {
      throw AiInsightsRepositoryException(
        'Réponse IA invalide : ${error.message}',
      );
    }
  }

  @override
  Future<AITrainingModel> trainModels() async {
    try {
      return await _api.trainModels();
    } on ApiException catch (error) {
      throw AiInsightsRepositoryException(error.message);
    } on FormatException catch (error) {
      throw AiInsightsRepositoryException(
        'Réponse d’entraînement invalide : ${error.message}',
      );
    }
  }

  @override
  Future<ScorePredictionModel> predictModuleScore(int moduleId) async {
    if (moduleId <= 0) {
      throw const AiInsightsRepositoryException(
        'Identifiant de module invalide.',
      );
    }

    try {
      return await _api.predictNextScore(moduleId);
    } on ApiException catch (error) {
      throw AiInsightsRepositoryException(error.message);
    } on FormatException catch (error) {
      throw AiInsightsRepositoryException(
        'Réponse de prédiction invalide : ${error.message}',
      );
    }
  }
}

final AiInsightsRepository defaultAiInsightsRepository =
    FastApiAiInsightsRepository(client: sharedApiClient);
