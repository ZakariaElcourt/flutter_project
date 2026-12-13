import 'api/ai_models.dart';

class AiInsightsSnapshot {
  const AiInsightsSnapshot({
    required this.status,
    required this.insights,
    required this.decisionTree,
    required this.clusters,
  });

  final AIStatusModel status;
  final AIInsightsModel insights;
  final DecisionTreeModel decisionTree;
  final KMeansModel clusters;
}
