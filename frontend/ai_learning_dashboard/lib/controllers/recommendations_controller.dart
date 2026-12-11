import 'package:flutter/material.dart';

import '../models/module_models.dart';
import '../models/recommendation_models.dart';
import '../services/modules_repository.dart';
import '../services/recommendations_repository.dart';

enum RecommendationsStatus { loading, loaded, empty, error }

class RecommendationsController extends ChangeNotifier {
  RecommendationsController({
    required this.repository,
    required this.modulesRepository,
  });

  final RecommendationsRepository repository;
  final ModulesRepository modulesRepository;

  RecommendationsStatus _status = RecommendationsStatus.loading;
  RecommendationsSnapshot? _snapshot;
  List<AcademicModule> _modules = const [];
  String? _selectedModuleId;
  DateTimeRange? _dateRange;
  String? _errorMessage;
  String? _modulesErrorMessage;
  bool _hasLoadedModules = false;
  int _requestId = 0;

  RecommendationsStatus get status => _status;
  RecommendationsSnapshot? get snapshot => _snapshot;
  List<AcademicModule> get modules => _modules;
  String? get selectedModuleId => _selectedModuleId;
  DateTimeRange? get dateRange => _dateRange;
  String? get errorMessage => _errorMessage;
  String? get modulesErrorMessage => _modulesErrorMessage;

  Future<void> load({bool reloadModules = false}) async {
    final requestId = ++_requestId;
    _status = RecommendationsStatus.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      final selectedModuleId = _parseSelectedModuleId();
      final result = await repository.fetchRecommendations(
        moduleId: selectedModuleId,
        startDate: _dateRange?.start,
        endDate: _dateRange?.end,
      );
      if (requestId != _requestId) return;
      _snapshot = result;
      _status = result.isEmpty
          ? RecommendationsStatus.empty
          : RecommendationsStatus.loaded;
    } on RecommendationsRepositoryException catch (error) {
      if (requestId == _requestId) {
        _errorMessage = error.message;
        _status = RecommendationsStatus.error;
      }
    } catch (error) {
      if (requestId == _requestId) {
        _errorMessage =
            'Erreur inattendue lors du chargement des recommandations : $error';
        _status = RecommendationsStatus.error;
      }
    }

    if (requestId != _requestId) return;
    if (reloadModules || !_hasLoadedModules) {
      try {
        final response = await modulesRepository.fetchModules();
        if (requestId != _requestId) return;
        _modules = response.modules;
        _modulesErrorMessage = null;
        _hasLoadedModules = true;
      } on ModulesRepositoryException catch (error) {
        if (requestId == _requestId) {
          _modulesErrorMessage = error.message;
        }
      } catch (error) {
        if (requestId == _requestId) {
          _modulesErrorMessage =
              'Erreur inattendue lors du chargement des modules : $error';
        }
      }
    }

    if (requestId == _requestId) notifyListeners();
  }

  Future<void> selectModule(String? moduleId) async {
    if (moduleId == _selectedModuleId) return;
    _selectedModuleId = moduleId;
    await load();
  }

  Future<void> selectDateRange(DateTimeRange? range) async {
    if (range == _dateRange) return;
    _dateRange = range;
    await load();
  }

  @override
  void dispose() {
    _requestId++;
    super.dispose();
  }

  int? _parseSelectedModuleId() {
    if (_selectedModuleId == null) return null;
    final id = int.tryParse(_selectedModuleId!);
    if (id == null || id <= 0) {
      throw RecommendationsRepositoryException(
        'Identifiant de module invalide : "$_selectedModuleId".',
      );
    }
    return id;
  }
}
