import 'package:flutter/foundation.dart';

import '../models/api/study_session_model.dart';
import '../models/module_models.dart';
import '../services/modules_repository.dart';
import '../services/study_sessions_repository.dart';

enum StudySessionsStatus { loading, loaded, empty, error }

class StudySessionsController extends ChangeNotifier {
  StudySessionsController({
    required this.repository,
    required this.modulesRepository,
  });

  final StudySessionsRepository repository;
  final ModulesRepository modulesRepository;

  StudySessionsStatus _status = StudySessionsStatus.loading;
  List<StudySessionModel> _sessions = const [];
  List<AcademicModule> _modules = const [];
  String? _selectedModuleId;
  String? _errorMessage;
  bool _isMutating = false;
  int _loadRequestId = 0;

  StudySessionsStatus get status => _status;
  List<StudySessionModel> get sessions => _sessions;
  List<AcademicModule> get modules => _modules;
  String? get selectedModuleId => _selectedModuleId;
  String? get errorMessage => _errorMessage;
  bool get isMutating => _isMutating;
  int get totalDurationMinutes =>
      _sessions.fold(0, (total, session) => total + session.durationMinutes);

  Future<void> load() async {
    final requestId = ++_loadRequestId;
    _status = StudySessionsStatus.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      final results = await Future.wait<Object>([
        modulesRepository.fetchModules(),
        repository.fetchStudySessions(),
      ]);
      if (requestId != _loadRequestId) return;

      final modulesResponse = results[0] as ModulesCatalogResponse;
      _modules = modulesResponse.modules;
      if (!_modules.any((module) => module.id == _selectedModuleId)) {
        _selectedModuleId = null;
      }
      _sessions = results[1] as List<StudySessionModel>;
      _status = _sessions.isEmpty
          ? StudySessionsStatus.empty
          : StudySessionsStatus.loaded;
    } on ModulesRepositoryException catch (error) {
      if (requestId != _loadRequestId) return;
      _errorMessage = error.message;
      _status = StudySessionsStatus.error;
    } on StudySessionsRepositoryException catch (error) {
      if (requestId != _loadRequestId) return;
      _errorMessage = error.message;
      _status = StudySessionsStatus.error;
    } catch (error) {
      if (requestId != _loadRequestId) return;
      _errorMessage =
          'Erreur inattendue lors du chargement des séances : $error';
      _status = StudySessionsStatus.error;
    }

    if (requestId == _loadRequestId) notifyListeners();
  }

  Future<void> refresh() => _loadSessions();

  Future<void> setModuleFilter(String? moduleId) async {
    if (moduleId == _selectedModuleId) return;
    if (moduleId != null) {
      final parsedId = int.tryParse(moduleId);
      if (parsedId == null || parsedId <= 0) {
        _loadRequestId++;
        _errorMessage = 'Identifiant de module invalide : "$moduleId".';
        _status = StudySessionsStatus.error;
        notifyListeners();
        return;
      }
    }
    _selectedModuleId = moduleId;
    await _loadSessions();
  }

  Future<bool> createStudySession(StudySessionInput input) {
    return _runMutation(() => repository.createStudySession(input));
  }

  Future<bool> updateStudySession(int id, StudySessionInput input) {
    return _runMutation(() => repository.updateStudySession(id, input));
  }

  Future<bool> deleteStudySession(int id) {
    return _runMutation(() => repository.deleteStudySession(id));
  }

  Future<bool> _runMutation<T>(Future<T> Function() operation) async {
    if (_isMutating) return false;
    _isMutating = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await operation();
    } on StudySessionsRepositoryException catch (error) {
      _errorMessage = error.message;
      _isMutating = false;
      notifyListeners();
      return false;
    } catch (error) {
      _errorMessage = 'Erreur inattendue pendant l’enregistrement : $error';
      _isMutating = false;
      notifyListeners();
      return false;
    }

    await _loadSessions();
    _isMutating = false;
    notifyListeners();
    return true;
  }

  Future<void> _loadSessions() async {
    final requestId = ++_loadRequestId;
    _status = StudySessionsStatus.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      final moduleId = _selectedModuleId == null
          ? null
          : int.parse(_selectedModuleId!);
      final sessions = await repository.fetchStudySessions(moduleId: moduleId);
      if (requestId != _loadRequestId) return;
      _sessions = sessions;
      _status = _sessions.isEmpty
          ? StudySessionsStatus.empty
          : StudySessionsStatus.loaded;
    } on StudySessionsRepositoryException catch (error) {
      if (requestId != _loadRequestId) return;
      _errorMessage = error.message;
      _status = StudySessionsStatus.error;
    } catch (error) {
      if (requestId != _loadRequestId) return;
      _errorMessage =
          'Erreur inattendue lors du chargement des séances : $error';
      _status = StudySessionsStatus.error;
    }

    if (requestId == _loadRequestId) notifyListeners();
  }
}
