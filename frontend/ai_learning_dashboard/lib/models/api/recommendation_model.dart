import 'api_json.dart';

enum RecommendationPriority {
  high,
  medium,
  low,
  info;

  static RecommendationPriority fromJson(String value) {
    switch (value) {
      case 'HIGH':
        return high;
      case 'MEDIUM':
        return medium;
      case 'LOW':
        return low;
      case 'INFO':
        return info;
      default:
        throw FormatException('Unknown recommendation priority "$value".');
    }
  }
}

enum RecommendationCategory {
  performance,
  decline,
  progress,
  insufficientData;

  static RecommendationCategory fromJson(String value) {
    switch (value) {
      case 'PERFORMANCE':
        return performance;
      case 'DECLINE':
        return decline;
      case 'PROGRESS':
        return progress;
      case 'INSUFFICIENT_DATA':
        return insufficientData;
      default:
        throw FormatException('Unknown recommendation category "$value".');
    }
  }
}

class RecommendationModel {
  const RecommendationModel({
    required this.id,
    required this.moduleName,
    required this.priority,
    required this.category,
    required this.title,
    required this.message,
    required this.reasons,
    required this.generatedAt,
    this.average,
    this.reasonCodes = const [],
    this.trend,
  });

  final int id;
  final String moduleName;
  final RecommendationPriority priority;
  final RecommendationCategory category;
  final String title;
  final String message;
  final List<String> reasons;
  final List<String> reasonCodes;
  final double? average;
  final double? trend;
  final DateTime generatedAt;

  factory RecommendationModel.fromJson(JsonMap json) {
    return RecommendationModel(
      id: readJsonInt(json, 'id'),
      moduleName: readJsonString(json, 'module_name'),
      priority: RecommendationPriority.fromJson(
        readJsonString(json, 'priority'),
      ),
      category: RecommendationCategory.fromJson(
        readJsonString(json, 'category'),
      ),
      title: readJsonString(json, 'title'),
      message: readJsonString(json, 'message'),
      reasons: readJsonStringList(json, 'reasons'),
      reasonCodes: json.containsKey('reason_codes')
          ? readJsonStringList(json, 'reason_codes')
          : const [],
      average: readNullableJsonDouble(json, 'average'),
      trend: readNullableJsonDouble(json, 'trend'),
      generatedAt: readJsonDateTime(json, 'generated_at'),
    );
  }
}

class RecommendationSummaryModel {
  const RecommendationSummaryModel({
    required this.totalRecommendations,
    required this.highPriorityCount,
    required this.mediumPriorityCount,
    required this.lowPriorityCount,
    required this.infoCount,
  });

  final int totalRecommendations;
  final int highPriorityCount;
  final int mediumPriorityCount;
  final int lowPriorityCount;
  final int infoCount;

  factory RecommendationSummaryModel.fromJson(JsonMap json) {
    return RecommendationSummaryModel(
      totalRecommendations: readJsonInt(json, 'total_recommendations'),
      highPriorityCount: readJsonInt(json, 'high_priority_count'),
      mediumPriorityCount: readJsonInt(json, 'medium_priority_count'),
      lowPriorityCount: readJsonInt(json, 'low_priority_count'),
      infoCount: readJsonInt(json, 'info_count'),
    );
  }
}

class RecommendationsResultModel {
  const RecommendationsResultModel({
    required this.recommendations,
    required this.summary,
  });

  final List<RecommendationModel> recommendations;
  final RecommendationSummaryModel summary;

  factory RecommendationsResultModel.fromJson(JsonMap json) {
    return RecommendationsResultModel(
      recommendations: readJsonList(
        json,
        'recommendations',
        RecommendationModel.fromJson,
      ),
      summary: RecommendationSummaryModel.fromJson(
        requireJsonMap(json['summary'], context: 'summary'),
      ),
    );
  }
}
