import '../core/network/api_client.dart';
import '../data/services/assessment_api_service.dart';
import '../data/services/module_api_service.dart';
import '../models/api/assessment_model.dart';
import '../models/module_details_models.dart';

abstract interface class ModuleDetailsRepository {
  Future<LearningModule> fetchModuleDetails(String moduleId);

  Future<ModuleAssessment> createAssessment(
    String moduleId,
    ModuleAssessmentInput input,
  );

  Future<ModuleAssessment> updateAssessment(
    String moduleId,
    String assessmentId,
    ModuleAssessmentInput input,
  );

  Future<void> deleteAssessment(String moduleId, String assessmentId);
}

class FastApiModuleDetailsRepository implements ModuleDetailsRepository {
  FastApiModuleDetailsRepository({ApiClient? client})
    : _client = client ?? ApiClient() {
    _moduleApi = ModuleApiService(_client);
    _assessmentApi = AssessmentApiService(_client);
  }

  final ApiClient _client;
  late final ModuleApiService _moduleApi;
  late final AssessmentApiService _assessmentApi;

  @override
  Future<LearningModule> fetchModuleDetails(String moduleId) async {
    final id = _parseId(moduleId, 'module');
    final module = await _withApiErrors(() => _moduleApi.getModule(id));
    final assessments = await _withApiErrors(
      () => _assessmentApi.getAssessments(moduleId: id),
    );
    if (assessments.any((assessment) => assessment.moduleId != id)) {
      throw const ModuleDetailsRepositoryException(
        'L’API a renvoyé une évaluation associée à un autre module.',
      );
    }

    return LearningModule(
      id: module.id.toString(),
      name: module.name,
      code: module.code,
      coefficient: module.coefficient,
      assessments: assessments.map(_toModuleAssessment).toList(growable: false),
    );
  }

  Future<ModuleAssessment> fetchAssessment(String assessmentId) async {
    final id = _parseId(assessmentId, 'assessment');
    final assessment = await _withApiErrors(
      () => _assessmentApi.getAssessment(id),
    );
    return _toModuleAssessment(assessment);
  }

  @override
  Future<ModuleAssessment> createAssessment(
    String moduleId,
    ModuleAssessmentInput input,
  ) async {
    final id = _parseId(moduleId, 'module');
    final payload = <String, Object?>{...input.toJson(), 'module_id': id};
    final assessment = await _withApiErrors(
      () => _assessmentApi.createAssessment(payload),
    );
    if (assessment.moduleId != id) {
      throw const ModuleDetailsRepositoryException(
        'L’API a associé l’évaluation à un autre module.',
      );
    }
    return _toModuleAssessment(assessment);
  }

  @override
  Future<ModuleAssessment> updateAssessment(
    String moduleId,
    String assessmentId,
    ModuleAssessmentInput input,
  ) async {
    final moduleIdInt = _parseId(moduleId, 'module');
    final assessmentIdInt = _parseId(assessmentId, 'assessment');
    await _ensureAssessmentBelongsToModule(assessmentIdInt, moduleIdInt);
    final assessment = await _withApiErrors(
      () => _assessmentApi.updateAssessment(assessmentIdInt, input.toJson()),
    );
    if (assessment.moduleId != moduleIdInt) {
      throw const ModuleDetailsRepositoryException(
        'L’API a renvoyé une évaluation associée à un autre module.',
      );
    }
    return _toModuleAssessment(assessment);
  }

  @override
  Future<void> deleteAssessment(String moduleId, String assessmentId) async {
    final moduleIdInt = _parseId(moduleId, 'module');
    final assessmentIdInt = _parseId(assessmentId, 'assessment');
    await _ensureAssessmentBelongsToModule(assessmentIdInt, moduleIdInt);
    await _withApiErrors(
      () => _assessmentApi.deleteAssessment(assessmentIdInt),
    );
  }

  Future<void> _ensureAssessmentBelongsToModule(
    int assessmentId,
    int moduleId,
  ) async {
    final assessment = await _withApiErrors(
      () => _assessmentApi.getAssessment(assessmentId),
    );
    if (assessment.moduleId != moduleId) {
      throw const ModuleDetailsRepositoryException(
        'Cette évaluation n’appartient pas à ce module.',
      );
    }
  }

  Future<T> _withApiErrors<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on ApiException catch (error) {
      throw ModuleDetailsRepositoryException(error.message);
    }
  }

  int _parseId(String value, String entity) {
    final id = int.tryParse(value);
    if (id == null || id <= 0) {
      throw ModuleDetailsRepositoryException(
        'Identifiant de $entity invalide : "$value".',
      );
    }
    return id;
  }

  ModuleAssessment _toModuleAssessment(AssessmentModel assessment) {
    return ModuleAssessment(
      id: assessment.id.toString(),
      title: assessment.title,
      score: assessment.score,
      date: assessment.assessmentDate,
      studyDuration: assessment.studyDuration,
      notes: assessment.notes,
    );
  }

  void close() => _client.close();
}

final ModuleDetailsRepository defaultModuleDetailsRepository =
    FastApiModuleDetailsRepository(client: sharedApiClient);

class ModuleDetailsRepositoryException implements Exception {
  const ModuleDetailsRepositoryException(this.message);

  final String message;

  @override
  String toString() => message;
}
