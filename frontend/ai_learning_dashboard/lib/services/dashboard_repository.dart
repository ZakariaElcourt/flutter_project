import '../core/network/api_client.dart';
import '../data/services/assessment_api_service.dart';
import '../data/services/dashboard_api_service.dart';
import '../data/services/module_api_service.dart';
import '../models/api/assessment_model.dart';
import '../models/api/dashboard_model.dart';
import '../models/api/module_model.dart';

class DashboardAssessmentInput {
  const DashboardAssessmentInput({
    required this.title,
    required this.moduleId,
    required this.score,
    required this.assessmentDate,
    required this.studyDuration,
  });

  final String title;
  final int moduleId;
  final double score;
  final DateTime assessmentDate;
  final int studyDuration;
}

abstract interface class DashboardRepository {
  Future<DashboardModel> fetchDashboard();

  Future<List<ModuleModel>> fetchModules();

  Future<AssessmentModel> createAssessment(DashboardAssessmentInput input);
}

class FastApiDashboardRepository implements DashboardRepository {
  FastApiDashboardRepository({ApiClient? client})
    : _client = client ?? ApiClient() {
    _dashboardApi = DashboardApiService(_client);
    _moduleApi = ModuleApiService(_client);
    _assessmentApi = AssessmentApiService(_client);
  }

  final ApiClient _client;
  late final DashboardApiService _dashboardApi;
  late final ModuleApiService _moduleApi;
  late final AssessmentApiService _assessmentApi;

  @override
  Future<DashboardModel> fetchDashboard() => _dashboardApi.getDashboard();

  @override
  Future<List<ModuleModel>> fetchModules() => _moduleApi.getModules();

  @override
  Future<AssessmentModel> createAssessment(DashboardAssessmentInput input) {
    return _assessmentApi.createAssessment({
      'title': input.title,
      'module_id': input.moduleId,
      'score': input.score,
      'assessment_date': _formatDate(input.assessmentDate),
      'study_duration': input.studyDuration,
    });
  }

  String _formatDate(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  void close() => _client.close();
}

final DashboardRepository defaultDashboardRepository =
    FastApiDashboardRepository(client: sharedApiClient);
