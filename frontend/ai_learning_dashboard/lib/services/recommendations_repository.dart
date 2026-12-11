import '../models/recommendation_models.dart';

/// Loads recommendation results from the FastAPI recommendations endpoints.
abstract interface class RecommendationsRepository {
  Future<RecommendationsSnapshot> fetchRecommendations({
    int? moduleId,
    DateTime? startDate,
    DateTime? endDate,
  });
}

class RecommendationsRepositoryException implements Exception {
  const RecommendationsRepositoryException(this.message);

  final String message;

  @override
  String toString() => message;
}
