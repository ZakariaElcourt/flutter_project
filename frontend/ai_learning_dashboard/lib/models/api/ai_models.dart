import 'api_json.dart';

Map<String, double> _readMetrics(JsonMap json, String key) {
  final value = json[key];
  if (value is! Map) {
    throw FormatException('Expected an object in "$key".');
  }
  final metrics = <String, double>{};
  for (final entry in value.entries) {
    if (entry.value is! num) {
      throw FormatException('Expected numeric metric "${entry.key}".');
    }
    metrics[entry.key.toString()] = (entry.value as num).toDouble();
  }
  return Map.unmodifiable(metrics);
}

class AIModelStatusModel {
  const AIModelStatusModel({
    required this.modelName,
    required this.trained,
    required this.available,
    required this.trainingSampleCount,
    required this.metrics,
    required this.message,
    this.lastTrainedAt,
    this.methodology,
  });

  final String modelName;
  final bool trained;
  final bool available;
  final int trainingSampleCount;
  final DateTime? lastTrainedAt;
  final Map<String, double> metrics;
  final String? methodology;
  final String message;

  factory AIModelStatusModel.fromJson(JsonMap json) {
    return AIModelStatusModel(
      modelName: readJsonString(json, 'model_name'),
      trained: json['trained'] as bool,
      available: json['available'] as bool,
      trainingSampleCount: readJsonInt(json, 'training_sample_count'),
      lastTrainedAt: readNullableJsonDateTime(json, 'last_trained_at'),
      metrics: _readMetrics(json, 'metrics'),
      methodology: readNullableJsonString(json, 'methodology'),
      message: readJsonString(json, 'message'),
    );
  }
}

class AIStatusModel {
  const AIStatusModel({
    required this.dataSource,
    required this.decisionTree,
    required this.linearRegression,
    required this.kmeans,
  });

  final String dataSource;
  final AIModelStatusModel decisionTree;
  final AIModelStatusModel linearRegression;
  final AIModelStatusModel kmeans;

  factory AIStatusModel.fromJson(JsonMap json) {
    return AIStatusModel(
      dataSource: readJsonString(json, 'data_source'),
      decisionTree: AIModelStatusModel.fromJson(
        requireJsonMap(json['decision_tree'], context: 'decision_tree'),
      ),
      linearRegression: AIModelStatusModel.fromJson(
        requireJsonMap(json['linear_regression'], context: 'linear_regression'),
      ),
      kmeans: AIModelStatusModel.fromJson(
        requireJsonMap(json['kmeans'], context: 'kmeans'),
      ),
    );
  }
}

class AITrainingModelResult {
  const AITrainingModelResult({
    required this.modelName,
    required this.trainedThisRun,
    required this.available,
    required this.trainingSampleCount,
    required this.metrics,
    required this.message,
    this.lastTrainedAt,
    this.methodology,
  });

  final String modelName;
  final bool trainedThisRun;
  final bool available;
  final int trainingSampleCount;
  final DateTime? lastTrainedAt;
  final Map<String, double> metrics;
  final String? methodology;
  final String message;

  factory AITrainingModelResult.fromJson(JsonMap json) {
    return AITrainingModelResult(
      modelName: readJsonString(json, 'model_name'),
      trainedThisRun: json['trained_this_run'] as bool,
      available: json['available'] as bool,
      trainingSampleCount: readJsonInt(json, 'training_sample_count'),
      lastTrainedAt: readNullableJsonDateTime(json, 'last_trained_at'),
      metrics: _readMetrics(json, 'metrics'),
      methodology: readNullableJsonString(json, 'methodology'),
      message: readJsonString(json, 'message'),
    );
  }
}

class AITrainingModel {
  const AITrainingModel({
    required this.dataSource,
    required this.decisionTree,
    required this.linearRegression,
    required this.kmeans,
  });

  final String dataSource;
  final AITrainingModelResult decisionTree;
  final AITrainingModelResult linearRegression;
  final AITrainingModelResult kmeans;

  factory AITrainingModel.fromJson(JsonMap json) {
    return AITrainingModel(
      dataSource: readJsonString(json, 'data_source'),
      decisionTree: AITrainingModelResult.fromJson(
        requireJsonMap(json['decision_tree'], context: 'decision_tree'),
      ),
      linearRegression: AITrainingModelResult.fromJson(
        requireJsonMap(json['linear_regression'], context: 'linear_regression'),
      ),
      kmeans: AITrainingModelResult.fromJson(
        requireJsonMap(json['kmeans'], context: 'kmeans'),
      ),
    );
  }
}

class FeatureImportanceModel {
  const FeatureImportanceModel({
    required this.feature,
    required this.importance,
  });

  final String feature;
  final double importance;

  factory FeatureImportanceModel.fromJson(JsonMap json) {
    return FeatureImportanceModel(
      feature: readJsonString(json, 'feature'),
      importance: readJsonDouble(json, 'importance'),
    );
  }
}

class ModuleClassificationModel {
  const ModuleClassificationModel({
    required this.moduleId,
    required this.moduleName,
    required this.predictedPriority,
    required this.explanation,
    required this.rulesContext,
  });

  final int moduleId;
  final String moduleName;
  final String predictedPriority;
  final String explanation;
  final List<String> rulesContext;

  factory ModuleClassificationModel.fromJson(JsonMap json) {
    return ModuleClassificationModel(
      moduleId: readJsonInt(json, 'module_id'),
      moduleName: readJsonString(json, 'module_name'),
      predictedPriority: readJsonString(json, 'predicted_priority'),
      explanation: readJsonString(json, 'explanation'),
      rulesContext: readJsonStringList(json, 'rules_context'),
    );
  }
}

class DecisionTreeModel {
  const DecisionTreeModel({
    required this.available,
    required this.modelName,
    required this.trainingSampleCount,
    required this.metrics,
    required this.featureImportances,
    required this.classifications,
    required this.limitations,
    required this.explanation,
    required this.dataSource,
    this.labelSource,
  });

  final bool available;
  final String modelName;
  final int trainingSampleCount;
  final String? labelSource;
  final Map<String, double> metrics;
  final List<FeatureImportanceModel> featureImportances;
  final List<ModuleClassificationModel> classifications;
  final List<String> limitations;
  final String explanation;
  final String dataSource;

  factory DecisionTreeModel.fromJson(JsonMap json) {
    return DecisionTreeModel(
      available: json['available'] as bool,
      modelName: readJsonString(json, 'model_name'),
      trainingSampleCount: readJsonInt(json, 'training_sample_count'),
      labelSource: readNullableJsonString(json, 'label_source'),
      metrics: _readMetrics(json, 'metrics'),
      featureImportances: readJsonList(
        json,
        'feature_importances',
        FeatureImportanceModel.fromJson,
      ),
      classifications: readJsonList(
        json,
        'classifications',
        ModuleClassificationModel.fromJson,
      ),
      limitations: readJsonStringList(json, 'limitations'),
      explanation: readJsonString(json, 'explanation'),
      dataSource: readJsonString(json, 'data_source'),
    );
  }
}

class ScorePredictionModel {
  const ScorePredictionModel({
    required this.moduleId,
    required this.modelName,
    required this.predictionAvailable,
    required this.explanation,
    required this.trainingSampleCount,
    required this.evaluationMetrics,
    required this.dataSource,
    this.predictedScore,
    this.lastTrainedAt,
  });

  final int moduleId;
  final String modelName;
  final bool predictionAvailable;
  final double? predictedScore;
  final String explanation;
  final int trainingSampleCount;
  final Map<String, double> evaluationMetrics;
  final DateTime? lastTrainedAt;
  final String dataSource;

  factory ScorePredictionModel.fromJson(JsonMap json) {
    return ScorePredictionModel(
      moduleId: readJsonInt(json, 'module_id'),
      modelName: readJsonString(json, 'model_name'),
      predictionAvailable: json['prediction_available'] as bool,
      predictedScore: readNullableJsonDouble(json, 'predicted_score'),
      explanation: readJsonString(json, 'explanation'),
      trainingSampleCount: readJsonInt(json, 'training_sample_count'),
      evaluationMetrics: _readMetrics(json, 'evaluation_metrics'),
      lastTrainedAt: readNullableJsonDateTime(json, 'last_trained_at'),
      dataSource: readJsonString(json, 'data_source'),
    );
  }
}

class ClusterProfileModel {
  const ClusterProfileModel({
    required this.clusterId,
    required this.interpretation,
    required this.averageScore,
    required this.trend,
    required this.totalStudyMinutes,
    required this.assessmentCount,
    required this.scoreStd,
    this.performance,
    this.studyPattern,
  });

  final int clusterId;
  final String interpretation;
  final double averageScore;
  final double trend;
  final double totalStudyMinutes;
  final double assessmentCount;
  final double scoreStd;
  final String? performance;
  final String? studyPattern;

  factory ClusterProfileModel.fromJson(JsonMap json) {
    return ClusterProfileModel(
      clusterId: readJsonInt(json, 'cluster_id'),
      interpretation: readJsonString(json, 'interpretation'),
      averageScore: readJsonDouble(json, 'average_score'),
      trend: readJsonDouble(json, 'trend'),
      totalStudyMinutes: readJsonDouble(json, 'total_study_minutes'),
      assessmentCount: readJsonDouble(json, 'assessment_count'),
      scoreStd: readJsonDouble(json, 'score_std'),
      performance: readNullableJsonString(json, 'performance'),
      studyPattern: readNullableJsonString(json, 'study_pattern'),
    );
  }
}

class ModuleClusterModel {
  const ModuleClusterModel({
    required this.moduleId,
    required this.moduleName,
    required this.clusterId,
    required this.interpretation,
  });

  final int moduleId;
  final String moduleName;
  final int clusterId;
  final String interpretation;

  factory ModuleClusterModel.fromJson(JsonMap json) {
    return ModuleClusterModel(
      moduleId: readJsonInt(json, 'module_id'),
      moduleName: readJsonString(json, 'module_name'),
      clusterId: readJsonInt(json, 'cluster_id'),
      interpretation: readJsonString(json, 'interpretation'),
    );
  }
}

class KMeansModel {
  const KMeansModel({
    required this.available,
    required this.modelName,
    required this.trainingSampleCount,
    required this.metrics,
    required this.modules,
    required this.profiles,
    required this.explanation,
    required this.dataSource,
    this.clusterCount,
    this.reason,
    this.hasStudySessions,
  });

  final bool available;
  final String modelName;
  final int trainingSampleCount;
  final int? clusterCount;
  final String? reason;
  final bool? hasStudySessions;
  final Map<String, double> metrics;
  final List<ModuleClusterModel> modules;
  final List<ClusterProfileModel> profiles;
  final String explanation;
  final String dataSource;

  factory KMeansModel.fromJson(JsonMap json) {
    final clusterCount = json['cluster_count'];
    if (clusterCount != null && clusterCount is! num) {
      throw const FormatException(
        'Expected a number or null in "cluster_count".',
      );
    }
    return KMeansModel(
      available: json['available'] as bool,
      modelName: readJsonString(json, 'model_name'),
      trainingSampleCount: readJsonInt(json, 'training_sample_count'),
      clusterCount: (clusterCount as num?)?.toInt(),
      reason: readNullableJsonString(json, 'reason'),
      hasStudySessions: json['has_study_sessions'] as bool?,
      metrics: _readMetrics(json, 'metrics'),
      modules: readJsonList(json, 'modules', ModuleClusterModel.fromJson),
      profiles: readJsonList(json, 'profiles', ClusterProfileModel.fromJson),
      explanation: readJsonString(json, 'explanation'),
      dataSource: readJsonString(json, 'data_source'),
    );
  }
}

class ModuleObservationModel {
  const ModuleObservationModel({
    required this.moduleId,
    required this.moduleName,
    required this.averageScore,
    required this.trend,
    required this.totalStudyMinutes,
    required this.recentScores,
    this.studySessionCount,
  });

  final int moduleId;
  final String moduleName;
  final double? averageScore;
  final double? trend;
  final double totalStudyMinutes;
  final List<double> recentScores;
  final int? studySessionCount;

  factory ModuleObservationModel.fromJson(JsonMap json) {
    final scores = json['recent_scores'];
    if (scores is! List || scores.any((value) => value is! num)) {
      throw const FormatException('Expected numeric recent scores.');
    }
    return ModuleObservationModel(
      moduleId: readJsonInt(json, 'module_id'),
      moduleName: readJsonString(json, 'module_name'),
      averageScore: readNullableJsonDouble(json, 'average_score'),
      trend: readNullableJsonDouble(json, 'trend'),
      totalStudyMinutes: readJsonDouble(json, 'total_study_minutes'),
      studySessionCount: json['study_session_count'] == null
          ? null
          : readJsonInt(json, 'study_session_count'),
      recentScores: List.unmodifiable(
        scores.cast<num>().map((n) => n.toDouble()),
      ),
    );
  }
}

class AIInsightsModel {
  const AIInsightsModel({
    required this.dataSource,
    required this.models,
    required this.decisionTree,
    required this.linearRegression,
    required this.regressionPredictions,
    required this.clusters,
    required this.limitations,
    this.moduleObservations = const [],
  });

  final String dataSource;
  final AIStatusModel models;
  final DecisionTreeModel decisionTree;
  final AIModelStatusModel linearRegression;
  final List<ScorePredictionModel> regressionPredictions;
  final KMeansModel clusters;
  final List<ModuleObservationModel> moduleObservations;
  final List<String> limitations;

  factory AIInsightsModel.fromJson(JsonMap json) {
    return AIInsightsModel(
      dataSource: readJsonString(json, 'data_source'),
      models: AIStatusModel.fromJson(
        requireJsonMap(json['models'], context: 'models'),
      ),
      decisionTree: DecisionTreeModel.fromJson(
        requireJsonMap(json['decision_tree'], context: 'decision_tree'),
      ),
      linearRegression: AIModelStatusModel.fromJson(
        requireJsonMap(json['linear_regression'], context: 'linear_regression'),
      ),
      regressionPredictions: readJsonList(
        json,
        'regression_predictions',
        ScorePredictionModel.fromJson,
      ),
      clusters: KMeansModel.fromJson(
        requireJsonMap(json['clusters'], context: 'clusters'),
      ),
      limitations: readJsonStringList(json, 'limitations'),
      moduleObservations: json.containsKey('module_observations')
          ? readJsonList(
              json,
              'module_observations',
              ModuleObservationModel.fromJson,
            )
          : const [],
    );
  }
}
