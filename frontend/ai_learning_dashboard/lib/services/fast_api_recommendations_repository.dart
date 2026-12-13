import '../core/network/api_client.dart';
import '../data/services/recommendation_api_service.dart';
import '../models/recommendation_models.dart';
import 'recommendations_repository.dart';

class FastApiRecommendationsRepository implements RecommendationsRepository {
  FastApiRecommendationsRepository({ApiClient? client})
    : _api = RecommendationApiService(client ?? ApiClient());

  final RecommendationApiService _api;

  @override
  Future<RecommendationsSnapshot> fetchRecommendations({
    int? moduleId,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    if (moduleId != null && moduleId <= 0) {
      throw const RecommendationsRepositoryException(
        'Identifiant de module invalide.',
      );
    }

    try {
      final result = moduleId == null
          ? await _api.getRecommendations(
              startDate: startDate,
              endDate: endDate,
            )
          : await _api.getModuleRecommendations(
              moduleId,
              startDate: startDate,
              endDate: endDate,
            );
      return RecommendationsSnapshot.fromApi(result);
    } on ApiException catch (error) {
      throw RecommendationsRepositoryException(error.message);
    }
  }
}

final RecommendationsRepository defaultRecommendationsRepository =
    FastApiRecommendationsRepository(client: sharedApiClient);
