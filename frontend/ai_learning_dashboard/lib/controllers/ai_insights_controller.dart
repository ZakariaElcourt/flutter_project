import 'package:flutter/foundation.dart';

import '../models/ai_insights_models.dart';
import '../models/api/ai_models.dart';
import '../models/api/recommendation_model.dart';
import '../models/module_models.dart';
import '../services/ai_insights_repository.dart';
import '../services/modules_repository.dart';
import '../services/recommendations_repository.dart';

class AiInsightsController extends ChangeNotifier {
  AiInsightsController({
    required AiInsightsRepository aiInsightsRepository,
    required ModulesRepository moduleCatalogRepository,
    this.recommendationsRepository,
  }) : _repository = aiInsightsRepository,
       _modulesRepository = moduleCatalogRepository;

  final AiInsightsRepository _repository;
  final ModulesRepository _modulesRepository;
  final RecommendationsRepository? recommendationsRepository;
  List<RecommendationModel> _recommendations = const [];
  bool _recommendationsFailed = false;

  AiInsightsSnapshot? _snapshot;
  List<AcademicModule> _modules = const [];
  AITrainingModel? _trainingResult;
  ScorePredictionModel? _modulePrediction;
  int? _selectedModuleId;
  String? _errorMessage;
  String? _moduleErrorMessage;
  String? _predictionErrorMessage;
  String? _trainingErrorMessage;
  bool _isLoading = true;
  bool _isLoadingPrediction = false;
  bool _isTraining = false;
  int _loadRequestId = 0;
  int _predictionRequestId = 0;
  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    _loadRequestId++;
    _predictionRequestId++;
    super.dispose();
  }

  AiInsightsSnapshot? get snapshot => _snapshot;
  List<AcademicModule> get modules => _modules;
  List<RecommendationModel> get recommendations => _recommendations;
  bool get recommendationsFailed => _recommendationsFailed;
  AITrainingModel? get trainingResult => _trainingResult;
  ScorePredictionModel? get modulePrediction => _modulePrediction;
  int? get selectedModuleId => _selectedModuleId;
  String? get errorMessage => _errorMessage;
  String? get moduleErrorMessage => _moduleErrorMessage;
  String? get predictionErrorMessage => _predictionErrorMessage;
  String? get trainingErrorMessage => _trainingErrorMessage;
  bool get isLoading => _isLoading;
  bool get isLoadingPrediction => _isLoadingPrediction;
  bool get isTraining => _isTraining;

  Future<void> load() async {
    final requestId = ++_loadRequestId;
    _isLoading = true;
    _errorMessage = null;
    _moduleErrorMessage = null;
    _recommendationsFailed = false;
    _modulePrediction = null;
    _predictionErrorMessage = null;
    _isLoadingPrediction = false;
    _predictionRequestId++;
    notifyListeners();

    final recommendationRequest = _loadRecommendations(requestId);
    try {
      final result = await _repository.fetchInsights();
      if (requestId == _loadRequestId) {
        _snapshot = result;
        _errorMessage = null;
      }
    } catch (error) {
      if (requestId == _loadRequestId) {
        _errorMessage = error.toString();
      }
    }

    if (requestId != _loadRequestId) return;
    try {
      final catalog = await _modulesRepository.fetchModules();
      if (requestId == _loadRequestId) {
        _modules = catalog.modules;
      }
    } catch (error) {
      if (requestId == _loadRequestId) {
        _moduleErrorMessage = error.toString();
      }
    }

    await recommendationRequest;
    if (requestId == _loadRequestId) {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _loadRecommendations(int requestId) async {
    final repository = recommendationsRepository;
    if (repository == null) return;
    try {
      final result = await repository.fetchRecommendations();
      if (requestId == _loadRequestId) {
        _recommendations = result.recommendations;
      }
    } catch (_) {
      if (requestId == _loadRequestId) {
        _recommendations = const [];
        _recommendationsFailed = true;
      }
    }
  }

  Future<void> selectModule(int? moduleId) async {
    _selectedModuleId = moduleId;
    _modulePrediction = null;
    _predictionErrorMessage = null;
    final requestId = ++_predictionRequestId;

    if (moduleId == null) {
      _isLoadingPrediction = false;
      notifyListeners();
      return;
    }

    _isLoadingPrediction = true;
    notifyListeners();
    await _loadPrediction(moduleId, requestId);
  }

  Future<void> retryModulePrediction() async {
    final moduleId = _selectedModuleId;
    if (moduleId == null) return;
    final requestId = ++_predictionRequestId;
    _predictionErrorMessage = null;
    _isLoadingPrediction = true;
    notifyListeners();
    await _loadPrediction(moduleId, requestId);
  }

  Future<void> _loadPrediction(int moduleId, int requestId) async {
    try {
      final prediction = await _repository.predictModuleScore(moduleId);
      if (prediction.moduleId != moduleId) {
        throw const AiInsightsRepositoryException(
          'L’API a retourné une prédiction pour un autre module.',
        );
      }
      if (requestId == _predictionRequestId) {
        _modulePrediction = prediction;
        _predictionErrorMessage = null;
      }
    } catch (error) {
      if (requestId == _predictionRequestId) {
        _predictionErrorMessage = error.toString();
      }
    } finally {
      if (requestId == _predictionRequestId) {
        _isLoadingPrediction = false;
        notifyListeners();
      }
    }
  }

  Future<void> trainModels() async {
    if (_isTraining) return;

    _isTraining = true;
    _trainingErrorMessage = null;
    _trainingResult = null;
    notifyListeners();

    try {
      _trainingResult = await _repository.trainModels();
      if (_disposed) return;
      notifyListeners();
      await load();
      if (_disposed) return;
      final moduleId = _selectedModuleId;
      if (moduleId != null && _errorMessage == null) {
        final requestId = ++_predictionRequestId;
        _isLoadingPrediction = true;
        notifyListeners();
        await _loadPrediction(moduleId, requestId);
      }
    } catch (error) {
      _trainingErrorMessage = error.toString();
    } finally {
      _isTraining = false;
      if (!_disposed) notifyListeners();
    }
  }
}
