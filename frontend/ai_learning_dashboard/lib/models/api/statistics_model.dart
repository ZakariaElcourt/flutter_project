import 'api_json.dart';

class ModuleStatisticsModel {
  const ModuleStatisticsModel({
    required this.id,
    required this.name,
    required this.code,
    required this.coefficient,
    required this.assessmentCount,
    required this.studySessionCount,
    required this.totalStudyDuration,
    this.average,
    this.evolution,
    this.bestScore,
    this.lowestScore,
  });

  final int id;
  final String name;
  final String code;
  final double coefficient;
  final int assessmentCount;
  final int studySessionCount;
  final double? average;
  final double? evolution;
  final int totalStudyDuration;
  final double? bestScore;
  final double? lowestScore;

  factory ModuleStatisticsModel.fromJson(JsonMap json) {
    final evolutionKey = json.containsKey('evolution') ? 'evolution' : 'trend';
    final durationKey = json.containsKey('total_study_duration')
        ? 'total_study_duration'
        : 'study_duration';
    return ModuleStatisticsModel(
      id: readJsonInt(json, 'id'),
      name: readJsonString(json, 'name'),
      code: readJsonString(json, 'code'),
      coefficient: readJsonDouble(json, 'coefficient'),
      assessmentCount: readJsonInt(json, 'assessment_count'),
      studySessionCount: readJsonInt(json, 'study_session_count'),
      average: readNullableJsonDouble(json, 'average'),
      evolution: readNullableJsonDouble(json, evolutionKey),
      totalStudyDuration: readJsonInt(json, durationKey),
      bestScore: readNullableJsonDouble(json, 'best_score'),
      lowestScore: readNullableJsonDouble(json, 'lowest_score'),
    );
  }
}

class StatisticsEvolutionModel {
  const StatisticsEvolutionModel({
    required this.id,
    required this.title,
    required this.assessmentDate,
    required this.score,
    required this.moduleId,
    required this.moduleName,
    required this.historicalStudyDuration,
  });

  final int id;
  final String title;
  final DateTime assessmentDate;
  final double score;
  final int moduleId;
  final String moduleName;
  final int historicalStudyDuration;

  factory StatisticsEvolutionModel.fromJson(JsonMap json) {
    return StatisticsEvolutionModel(
      id: readJsonInt(json, 'id'),
      title: readJsonString(json, 'title'),
      assessmentDate: readJsonDateTime(json, 'assessment_date'),
      score: readJsonDouble(json, 'score'),
      moduleId: readJsonInt(json, 'module_id'),
      moduleName: readJsonString(json, 'module_name'),
      historicalStudyDuration: readJsonInt(json, 'study_duration'),
    );
  }
}

class StatisticsModel {
  const StatisticsModel({
    required this.totalModules,
    required this.totalAssessments,
    required this.totalStudySessions,
    required this.totalStudyDuration,
    required this.studyHours,
    required this.studyMinutes,
    required this.modules,
    required this.evolution,
    this.overallAverage,
  });

  final int totalModules;
  final int totalAssessments;
  final int totalStudySessions;
  final double? overallAverage;
  final int totalStudyDuration;
  final int studyHours;
  final int studyMinutes;
  final List<ModuleStatisticsModel> modules;
  final List<StatisticsEvolutionModel> evolution;

  factory StatisticsModel.fromJson(JsonMap json) {
    return StatisticsModel(
      totalModules: readJsonInt(json, 'total_modules'),
      totalAssessments: readJsonInt(json, 'total_assessments'),
      totalStudySessions: readJsonInt(json, 'total_study_sessions'),
      overallAverage: readNullableJsonDouble(json, 'overall_average'),
      totalStudyDuration: readJsonInt(json, 'total_study_duration'),
      studyHours: readJsonInt(json, 'study_hours'),
      studyMinutes: readJsonInt(json, 'study_minutes'),
      modules: readJsonList(json, 'modules', ModuleStatisticsModel.fromJson),
      evolution: readJsonList(
        json,
        'evolution',
        StatisticsEvolutionModel.fromJson,
      ),
    );
  }
}
