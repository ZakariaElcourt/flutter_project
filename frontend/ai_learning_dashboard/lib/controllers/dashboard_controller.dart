import 'package:flutter/foundation.dart';

import '../core/network/api_client.dart';
import '../models/api/dashboard_model.dart';
import '../models/api/module_model.dart';
import '../services/dashboard_repository.dart';

enum DashboardStatus { loading, loaded, empty, error }

class DashboardController extends ChangeNotifier {
  DashboardController({required this.repository});

  final DashboardRepository repository;

  DashboardStatus _status = DashboardStatus.loading;
  DashboardModel? _data;
  String? _errorMessage;
  bool _isSubmitting = false;
  Future<void>? _loadInProgress;
  bool _refreshQueued = false;

  DashboardStatus get status => _status;
  DashboardModel? get data => _data;
  String? get errorMessage => _errorMessage;
  bool get isSubmitting => _isSubmitting;

  Future<void> loadDashboard() {
    final inProgress = _loadInProgress;
    if (inProgress != null) return inProgress;

    _status = DashboardStatus.loading;
    _errorMessage = null;
    notifyListeners();

    late final Future<void> request;
    request = _fetchDashboards().whenComplete(() {
      if (identical(_loadInProgress, request)) _loadInProgress = null;
    });
    _loadInProgress = request;
    return request;
  }

  /// Refresh after writes; queued writes trigger a second read after in-flight
  /// reads so a response started before the mutation cannot remain stale.
  Future<void> refreshDashboard({bool afterMutation = false}) {
    final inProgress = _loadInProgress;
    if (inProgress != null) {
      if (afterMutation) _refreshQueued = true;
      return inProgress;
    }
    return loadDashboard();
  }

  Future<List<ModuleModel>> loadModules() => repository.fetchModules();

  Future<void> _fetchDashboards() async {
    do {
      _refreshQueued = false;
      await _fetchDashboard();
    } while (_refreshQueued);
  }

  Future<void> _fetchDashboard() async {
    try {
      final result = await repository.fetchDashboard();
      _data = result;
      _status = result.isEmpty ? DashboardStatus.empty : DashboardStatus.loaded;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      _status = DashboardStatus.error;
    } on FormatException catch (error) {
      _errorMessage = 'Réponse API invalide : ${error.message}';
      _status = DashboardStatus.error;
    } catch (error) {
      _errorMessage = 'Impossible de charger le tableau de bord : $error';
      _status = DashboardStatus.error;
    }

    notifyListeners();
  }

  Future<bool> addAssessment(DashboardAssessmentInput input) async {
    if (_isSubmitting) return false;

    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await repository.createAssessment(input);
      await refreshDashboard(afterMutation: true);
      return true;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      return false;
    } on FormatException catch (error) {
      _errorMessage = 'Réponse API invalide : ${error.message}';
      return false;
    } catch (error) {
      _errorMessage = 'Impossible d\'enregistrer cette évaluation : $error';
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }
}
