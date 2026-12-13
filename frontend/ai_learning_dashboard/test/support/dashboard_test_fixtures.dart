import 'package:ai_learning_dashboard/models/api/assessment_model.dart';
import 'package:ai_learning_dashboard/models/api/dashboard_model.dart';
import 'package:ai_learning_dashboard/models/api/module_model.dart';
import 'package:ai_learning_dashboard/models/api/statistics_model.dart';
import 'package:ai_learning_dashboard/services/dashboard_repository.dart';

DashboardModel sampleDashboardModel() {
  final firstAssessment = AssessmentModel(
    id: 21,
    moduleId: 1,
    title: 'Projet Réseaux de Neurones',
    score: 17.5,
    assessmentDate: DateTime(2026, 12, 6),
    studyDuration: 75,
    moduleName: 'Deep Learning',
  );
  final secondAssessment = AssessmentModel(
    id: 20,
    moduleId: 2,
    title: 'TP Programmation Dynamique',
    score: 10.5,
    assessmentDate: DateTime(2026, 12, 3),
    studyDuration: 60,
    moduleName: 'Algorithmes Avancés',
  );

  return DashboardModel(
    totalModules: 2,
    totalAssessments: 2,
    overallAverage: 15.4,
    totalStudyMinutes: 135,
    totalStudyHours: 2.25,
    totalStudyTime: '2 h 15 min',
    modules: [
      ModuleStatisticsModel(
        id: 1,
        name: 'Deep Learning',
        code: 'IA-405',
        coefficient: 3,
        assessmentCount: 1,
        studySessionCount: 1,
        average: 17.5,
        evolution: null,
        totalStudyDuration: 75,
        bestScore: 17.5,
        lowestScore: 17.5,
      ),
      ModuleStatisticsModel(
        id: 2,
        name: 'Algorithmes Avancés',
        code: 'INFO-402',
        coefficient: 2,
        assessmentCount: 1,
        studySessionCount: 1,
        average: 10.5,
        evolution: -1,
        totalStudyDuration: 60,
        bestScore: 10.5,
        lowestScore: 10.5,
      ),
    ],
    recentAssessments: [firstAssessment, secondAssessment],
    gradeEvolution: [secondAssessment, firstAssessment],
  );
}

DashboardModel emptyDashboardModel() {
  return const DashboardModel(
    totalModules: 0,
    totalAssessments: 0,
    overallAverage: null,
    totalStudyMinutes: 0,
    totalStudyHours: 0,
    totalStudyTime: '0 h 0 min',
    modules: [],
    recentAssessments: [],
    gradeEvolution: [],
  );
}

DashboardModel moduleWithoutAssessmentsDashboardModel() {
  return DashboardModel(
    totalModules: 1,
    totalAssessments: 0,
    overallAverage: null,
    totalStudyMinutes: 0,
    totalStudyHours: 0,
    totalStudyTime: '0 h 0 min',
    modules: const [
      ModuleStatisticsModel(
        id: 8,
        name: 'Algèbre',
        code: 'MAT-101',
        coefficient: 2,
        assessmentCount: 0,
        studySessionCount: 0,
        totalStudyDuration: 0,
      ),
    ],
    recentAssessments: const [],
    gradeEvolution: const [],
  );
}

class TestDashboardRepository implements DashboardRepository {
  TestDashboardRepository({
    DashboardModel? data,
    this.error,
    List<ModuleModel>? modules,
  }) : data = data ?? sampleDashboardModel(),
       modules =
           modules ??
           const [
             ModuleModel(
               id: 1,
               name: 'Deep Learning',
               code: 'IA-405',
               coefficient: 3,
             ),
             ModuleModel(
               id: 2,
               name: 'Algorithmes Avancés',
               code: 'INFO-402',
               coefficient: 2,
             ),
           ];

  DashboardModel data;
  final Object? error;
  final List<ModuleModel> modules;
  int dashboardFetchCount = 0;
  int modulesFetchCount = 0;
  final List<DashboardAssessmentInput> createdAssessments = [];

  @override
  Future<DashboardModel> fetchDashboard() async {
    dashboardFetchCount++;
    if (error != null) throw error!;
    return data;
  }

  @override
  Future<List<ModuleModel>> fetchModules() async {
    modulesFetchCount++;
    if (error != null) throw error!;
    return modules;
  }

  @override
  Future<AssessmentModel> createAssessment(
    DashboardAssessmentInput input,
  ) async {
    createdAssessments.add(input);
    final module = modules.firstWhere((item) => item.id == input.moduleId);
    final created = AssessmentModel(
      id: 99,
      moduleId: input.moduleId,
      title: input.title,
      score: input.score,
      assessmentDate: input.assessmentDate,
      studyDuration: input.studyDuration,
      moduleName: module.name,
    );
    data = DashboardModel(
      totalModules: data.totalModules,
      totalAssessments: data.totalAssessments + 1,
      overallAverage: data.overallAverage,
      totalStudyMinutes: data.totalStudyMinutes + input.studyDuration,
      totalStudyHours: (data.totalStudyMinutes + input.studyDuration) / 60,
      totalStudyTime: '${data.totalStudyMinutes + input.studyDuration} min',
      modules: data.modules,
      recentAssessments: [created, ...data.recentAssessments],
      gradeEvolution: [...data.gradeEvolution, created],
    );
    return created;
  }
}
