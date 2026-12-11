import 'api_json.dart';
import 'assessment_model.dart';
import 'statistics_model.dart';

class DashboardStudySession {
  const DashboardStudySession({
    required this.title,
    required this.moduleName,
    required this.date,
    required this.durationMinutes,
  });

  final String title;
  final String moduleName;
  final DateTime date;
  final int durationMinutes;

  factory DashboardStudySession.fromJson(JsonMap json) => DashboardStudySession(
    title: readJsonString(json, 'title'),
    moduleName: readJsonString(json, 'module_name'),
    date: readJsonDateTime(json, 'session_date'),
    durationMinutes: readJsonInt(json, 'duration_minutes'),
  );
}

class DashboardModel {
  const DashboardModel({
    required this.totalModules,
    required this.totalAssessments,
    required this.totalStudyMinutes,
    required this.totalStudyHours,
    required this.totalStudyTime,
    required this.modules,
    required this.recentAssessments,
    required this.gradeEvolution,
    this.overallAverage,
    this.recentStudySessions = const [],
  });

  final int totalModules;
  final int totalAssessments;
  final double? overallAverage;
  final int totalStudyMinutes;
  final double totalStudyHours;
  final String totalStudyTime;
  final List<ModuleStatisticsModel> modules;
  final List<AssessmentModel> recentAssessments;
  final List<DashboardStudySession> recentStudySessions;
  final List<AssessmentModel> gradeEvolution;

  bool get isEmpty => totalModules == 0 && totalAssessments == 0;

  factory DashboardModel.fromJson(JsonMap json) {
    return DashboardModel(
      totalModules: readJsonInt(json, 'total_modules'),
      totalAssessments: readJsonInt(json, 'total_assessments'),
      overallAverage: readNullableJsonDouble(json, 'overall_average'),
      totalStudyMinutes: readJsonInt(json, 'total_study_minutes'),
      totalStudyHours: readJsonDouble(json, 'total_study_hours'),
      totalStudyTime: readJsonString(json, 'total_study_time'),
      modules: readJsonList(json, 'modules', ModuleStatisticsModel.fromJson),
      recentAssessments: readJsonList(
        json,
        'recent_assessments',
        AssessmentModel.fromJson,
      ),
      recentStudySessions: !json.containsKey('recent_study_sessions')
          ? const []
          : readJsonList(
              json,
              'recent_study_sessions',
              DashboardStudySession.fromJson,
            ),
      gradeEvolution: readJsonList(
        json,
        'grade_evolution',
        AssessmentModel.fromJson,
      ),
    );
  }
}
