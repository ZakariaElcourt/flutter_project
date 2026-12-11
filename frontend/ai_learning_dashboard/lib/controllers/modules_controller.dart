import 'package:flutter/foundation.dart';

import '../models/module_models.dart';
import '../services/modules_repository.dart';

/// États d'affichage de l'écran « Mes modules ».
enum ModulesStatus { loading, loaded, empty, error }

/// Contrôleur métier de l'écran « Mes modules ».
class ModulesController extends ChangeNotifier {
  ModulesController({required this.repository});

  final ModulesRepository repository;

  ModulesStatus _status = ModulesStatus.loading;
  List<AcademicModule> _modules = const [];
  String _searchQuery = '';
  String? _errorMessage;
  bool _isMutating = false;

  ModulesStatus get status => _status;
  String get searchQuery => _searchQuery;
  String? get errorMessage => _errorMessage;
  bool get isMutating => _isMutating;

  List<AcademicModule> get allModules => _modules;

  List<AcademicModule> get filteredModules {
    final query = _searchQuery.trim().toLowerCase();
    if (query.isEmpty) return _modules;
    return _modules.where((module) {
      final nameMatch = module.name.toLowerCase().contains(query);
      final codeMatch = (module.code ?? '').toLowerCase().contains(query);
      return nameMatch || codeMatch;
    }).toList();
  }

  /// Charge la liste des modules depuis le repository.
  Future<void> loadModules() async {
    _status = ModulesStatus.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await repository.fetchModules();
      _modules = response.modules;
      _status = _modules.isEmpty ? ModulesStatus.empty : ModulesStatus.loaded;
    } on ModulesRepositoryException catch (error) {
      _errorMessage = error.message;
      _status = ModulesStatus.error;
    } catch (error) {
      _errorMessage =
          'Erreur inattendue lors du chargement des modules : $error';
      _status = ModulesStatus.error;
    }

    notifyListeners();
  }

  /// Met à jour la requête de recherche locale.
  void updateSearchQuery(String query) {
    if (_searchQuery == query) return;
    _searchQuery = query;
    notifyListeners();
  }

  Future<AcademicModule> fetchModule(String id) {
    return repository.fetchModule(id);
  }

  /// Crée un module et rafraîchit la liste.
  Future<bool> createModule(CreateModuleRequest request) {
    return _runMutation(() async {
      await repository.createModule(request);
    }, failureMessage: 'la création');
  }

  /// Met à jour un module existant et rafraîchit la liste.
  Future<bool> updateModule(String id, UpdateModuleRequest request) {
    return _runMutation(() async {
      await repository.updateModule(id, request);
    }, failureMessage: 'la modification');
  }

  /// Supprime un module après confirmation et rafraîchit la liste.
  Future<bool> deleteModule(String id) {
    return _runMutation(
      () => repository.deleteModule(id),
      failureMessage: 'la suppression',
    );
  }

  Future<bool> _runMutation(
    Future<void> Function() operation, {
    required String failureMessage,
  }) async {
    if (_isMutating) return false;
    _isMutating = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await operation();
    } on ModulesRepositoryException catch (error) {
      _errorMessage = error.message;
      _isMutating = false;
      notifyListeners();
      return false;
    } catch (error) {
      _errorMessage =
          'Erreur inattendue pendant $failureMessage du module : $error';
      _isMutating = false;
      notifyListeners();
      return false;
    }

    await loadModules();
    _isMutating = false;
    notifyListeners();
    return true;
  }
}
