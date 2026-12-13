import 'package:flutter/foundation.dart';

import '../models/module_details_models.dart';
import '../services/module_details_repository.dart';

enum ModuleDetailsStatus { loading, loaded, error }

class ModuleDetailsController extends ChangeNotifier {
  ModuleDetailsController({
    required this.repository,
    LearningModule? module,
    String? moduleId,
  }) : assert((module == null) != (moduleId == null)),
       _module = module,
       _moduleId = module?.id ?? moduleId!,
       _status = module == null
           ? ModuleDetailsStatus.loading
           : ModuleDetailsStatus.loaded;

  final ModuleDetailsRepository repository;
  final String _moduleId;

  LearningModule? _module;
  ModuleDetailsStatus _status;
  String? _errorMessage;
  bool _isMutating = false;
  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  LearningModule? get module => _module;
  ModuleDetailsStatus get status => _status;
  String? get errorMessage => _errorMessage;
  bool get isMutating => _isMutating;

  Future<void> loadModule() async {
    _status = ModuleDetailsStatus.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      _module = await repository.fetchModuleDetails(_moduleId);
      _status = ModuleDetailsStatus.loaded;
    } on ModuleDetailsRepositoryException catch (error) {
      _errorMessage = error.message;
      _status = ModuleDetailsStatus.error;
    } catch (error) {
      _errorMessage = 'Erreur inattendue lors du chargement du module : $error';
      _status = ModuleDetailsStatus.error;
    }

    if (!_disposed) notifyListeners();
  }

  Future<bool> createAssessment(ModuleAssessmentInput input) {
    return _runMutation(() async {
      await repository.createAssessment(_moduleId, input);
    }, action: 'ajout');
  }

  Future<bool> updateAssessment(
    String assessmentId,
    ModuleAssessmentInput input,
  ) {
    return _runMutation(() async {
      await repository.updateAssessment(_moduleId, assessmentId, input);
    }, action: 'modification');
  }

  Future<bool> deleteAssessment(String assessmentId) {
    return _runMutation(() async {
      await repository.deleteAssessment(_moduleId, assessmentId);
    }, action: 'suppression');
  }

  Future<bool> _runMutation(
    Future<void> Function() operation, {
    required String action,
  }) async {
    if (_isMutating) return false;
    _isMutating = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await operation();
    } on ModuleDetailsRepositoryException catch (error) {
      _errorMessage = error.message;
      _isMutating = false;
      if (!_disposed) notifyListeners();
      return false;
    } catch (error) {
      _errorMessage =
          'Erreur inattendue lors de la $action de l’évaluation : $error';
      _isMutating = false;
      if (!_disposed) notifyListeners();
      return false;
    }

    if (!_disposed) await loadModule();
    _isMutating = false;
    if (!_disposed) notifyListeners();
    return true;
  }
}
