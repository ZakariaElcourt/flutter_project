import 'package:flutter/foundation.dart';

import 'api/recommendation_model.dart';

@immutable
class RecommendationsSnapshot {
  const RecommendationsSnapshot({
    required this.recommendations,
    required this.summary,
  });

  final List<RecommendationModel> recommendations;
  final RecommendationSummaryModel summary;

  bool get isEmpty => recommendations.isEmpty;

  factory RecommendationsSnapshot.fromApi(RecommendationsResultModel result) {
    return RecommendationsSnapshot(
      recommendations: result.recommendations,
      summary: result.summary,
    );
  }
}
