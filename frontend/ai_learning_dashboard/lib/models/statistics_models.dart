import 'api/statistics_model.dart';

enum StatisticsPeriod {
  last7Days('7 jours'),
  last30Days('30 jours'),
  last3Months('3 mois'),
  all('Tout');

  const StatisticsPeriod(this.label);

  final String label;
}

class StatisticsModuleOption {
  const StatisticsModuleOption({required this.id, required this.name});

  final String id;
  final String name;

  factory StatisticsModuleOption.fromStatistics(ModuleStatisticsModel model) {
    return StatisticsModuleOption(id: '${model.id}', name: model.name);
  }
}

class StatisticsGradePoint {
  const StatisticsGradePoint({
    required this.id,
    required this.title,
    required this.moduleId,
    required this.moduleName,
    required this.date,
    required this.score,
  });

  final int id;
  final String title;
  final int moduleId;
  final String moduleName;
  final DateTime date;
  final double score;

  factory StatisticsGradePoint.fromApi(StatisticsEvolutionModel point) {
    return StatisticsGradePoint(
      id: point.id,
      title: point.title,
      moduleId: point.moduleId,
      moduleName: point.moduleName,
      date: point.assessmentDate,
      score: point.score,
    );
  }
}

class ModuleAverage {
  const ModuleAverage({
    required this.moduleId,
    required this.moduleName,
    required this.average,
  });

  final String moduleId;
  final String moduleName;
  final double average;
}

class StatisticsModuleSummary {
  const StatisticsModuleSummary({
    required this.id,
    required this.name,
    required this.code,
    required this.coefficient,
    required this.assessmentCount,
    required this.studySessionCount,
    required this.average,
    required this.evolution,
    required this.totalStudyDuration,
    required this.bestScore,
    required this.lowestScore,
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

  factory StatisticsModuleSummary.fromApi(ModuleStatisticsModel module) {
    return StatisticsModuleSummary(
      id: module.id,
      name: module.name,
      code: module.code,
      coefficient: module.coefficient,
      assessmentCount: module.assessmentCount,
      studySessionCount: module.studySessionCount,
      average: module.average,
      evolution: module.evolution,
      totalStudyDuration: module.totalStudyDuration,
      bestScore: module.bestScore,
      lowestScore: module.lowestScore,
    );
  }
}

class StatisticsSnapshot {
  const StatisticsSnapshot({
    required this.availableModules,
    required this.totalModules,
    required this.totalAssessments,
    required this.totalStudySessions,
    required this.totalStudyMinutes,
    required this.studyHours,
    required this.studyMinutes,
    required this.modules,
    required this.gradeHistory,
    this.overallAverage,
  });

  final List<StatisticsModuleOption> availableModules;
  final int totalModules;
  final int totalAssessments;
  final int totalStudySessions;
  final double? overallAverage;
  final int totalStudyMinutes;
  final int studyHours;
  final int studyMinutes;
  final List<StatisticsModuleSummary> modules;
  final List<StatisticsGradePoint> gradeHistory;

  bool get isEmpty =>
      totalModules == 0 && totalAssessments == 0 && totalStudySessions == 0;

  bool get hasNoActivity => totalAssessments == 0 && totalStudySessions == 0;

  List<ModuleAverage> get moduleAverages => [
    for (final module in modules)
      if (module.average case final average?)
        ModuleAverage(
          moduleId: '${module.id}',
          moduleName: module.name,
          average: average,
        ),
  ];

  factory StatisticsSnapshot.fromApi({
    required StatisticsModel statistics,
    required List<ModuleStatisticsModel> availableModules,
    required List<ModuleStatisticsModel> moduleStatistics,
  }) {
    return StatisticsSnapshot(
      availableModules: availableModules
          .map(StatisticsModuleOption.fromStatistics)
          .toList(),
      totalModules: statistics.totalModules,
      totalAssessments: statistics.totalAssessments,
      totalStudySessions: statistics.totalStudySessions,
      overallAverage: statistics.overallAverage,
      totalStudyMinutes: statistics.totalStudyDuration,
      studyHours: statistics.studyHours,
      studyMinutes: statistics.studyMinutes,
      modules: moduleStatistics.map(StatisticsModuleSummary.fromApi).toList(),
      gradeHistory: statistics.evolution
          .map(StatisticsGradePoint.fromApi)
          .toList(),
    );
  }
}
