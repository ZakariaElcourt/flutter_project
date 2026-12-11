import 'package:ai_learning_dashboard/models/module_models.dart';
import 'package:ai_learning_dashboard/services/modules_repository.dart';

class MemoryModulesRepository implements ModulesRepository {
  MemoryModulesRepository({
    List<AcademicModule> modules = const [],
    this.errorMessage,
  }) : _modules = List.of(modules);

  final List<AcademicModule> _modules;
  final String? errorMessage;
  int fetchCount = 0;
  int _nextId = 100;

  @override
  Future<ModulesCatalogResponse> fetchModules() async {
    fetchCount++;
    _throwIfConfigured();
    return ModulesCatalogResponse(modules: List.unmodifiable(_modules));
  }

  @override
  Future<AcademicModule> fetchModule(String id) async {
    _throwIfConfigured();
    return _modules.firstWhere((module) => module.id == id);
  }

  @override
  Future<AcademicModule> createModule(CreateModuleRequest request) async {
    _throwIfConfigured();
    final module = AcademicModule(
      id: (_nextId++).toString(),
      name: request.name,
      code: request.code,
      coefficient: request.coefficient,
    );
    _modules.add(module);
    return module;
  }

  @override
  Future<AcademicModule> updateModule(
    String id,
    UpdateModuleRequest request,
  ) async {
    _throwIfConfigured();
    final index = _modules.indexWhere((module) => module.id == id);
    if (index < 0) {
      throw const ModulesRepositoryException('Module introuvable.');
    }
    final module = AcademicModule(
      id: id,
      name: request.name,
      code: request.code,
      coefficient: request.coefficient,
      description: _modules[index].description,
    );
    _modules[index] = module;
    return module;
  }

  @override
  Future<void> deleteModule(String id) async {
    _throwIfConfigured();
    _modules.removeWhere((module) => module.id == id);
  }

  void _throwIfConfigured() {
    if (errorMessage != null) {
      throw ModulesRepositoryException(errorMessage!);
    }
  }
}

AcademicModule testModule({
  String id = '1',
  String name = 'Deep Learning',
  String code = 'IA-405',
  double coefficient = 3,
}) {
  return AcademicModule(
    id: id,
    name: name,
    code: code,
    coefficient: coefficient,
  );
}
