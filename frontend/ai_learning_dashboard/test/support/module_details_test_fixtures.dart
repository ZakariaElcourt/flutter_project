import 'package:ai_learning_dashboard/models/module_details_models.dart';
import 'package:ai_learning_dashboard/services/module_details_repository.dart';

class MemoryModuleDetailsRepository implements ModuleDetailsRepository {
  MemoryModuleDetailsRepository({LearningModule? module})
    : _module =
          module ??
          LearningModule(
            id: '1',
            name: 'Intelligence artificielle',
            code: 'IA-001',
            coefficient: 3,
          );

  LearningModule _module;
  int _nextAssessmentId = 1;

  @override
  Future<LearningModule> fetchModuleDetails(String moduleId) async {
    return _module.copyWith(id: moduleId);
  }

  @override
  Future<ModuleAssessment> createAssessment(
    String moduleId,
    ModuleAssessmentInput input,
  ) async {
    final assessment = ModuleAssessment(
      id: (_nextAssessmentId++).toString(),
      title: input.title,
      score: input.score,
      date: input.date,
      notes: input.notes,
    );
    _module = _module.copyWith(
      id: moduleId,
      assessments: [..._module.assessments, assessment],
    );
    return assessment;
  }

  @override
  Future<ModuleAssessment> updateAssessment(
    String moduleId,
    String assessmentId,
    ModuleAssessmentInput input,
  ) async {
    final updated = ModuleAssessment(
      id: assessmentId,
      title: input.title,
      score: input.score,
      date: input.date,
      notes: input.notes,
    );
    _module = _module.copyWith(
      id: moduleId,
      assessments: [
        for (final assessment in _module.assessments)
          if (assessment.id == assessmentId) updated else assessment,
      ],
    );
    return updated;
  }

  @override
  Future<void> deleteAssessment(String moduleId, String assessmentId) async {
    _module = _module.copyWith(
      id: moduleId,
      assessments: _module.assessments
          .where((assessment) => assessment.id != assessmentId)
          .toList(),
    );
  }
}
