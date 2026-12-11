import '../models/ai_insights_models.dart';
import '../models/api/ai_models.dart';

abstract interface class AiInsightsRepository {
  Future<AiInsightsSnapshot> fetchInsights();

  Future<AITrainingModel> trainModels();

  Future<ScorePredictionModel> predictModuleScore(int moduleId);
}

class AiInsightsRepositoryException implements Exception {
  const AiInsightsRepositoryException(this.message);

  final String message;

  @override
  String toString() => message;
}
