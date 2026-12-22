import '../core/network/api_client.dart';
import '../data/services/module_api_service.dart';
import '../models/api/module_model.dart';
import '../models/module_models.dart';

abstract interface class ModulesRepository {
  Future<ModulesCatalogResponse> fetchModules();

  Future<AcademicModule> fetchModule(String id);

  Future<AcademicModule> createModule(CreateModuleRequest request);

  Future<AcademicModule> updateModule(String id, UpdateModuleRequest request);

  Future<void> deleteModule(String id);
}

class FastApiModulesRepository implements ModulesRepository {
  FastApiModulesRepository({ApiClient? client})
    : _api = ModuleApiService(client ?? ApiClient());

  final ModuleApiService _api;

  @override
  Future<ModulesCatalogResponse> fetchModules() async {
    final modules = await _withApiErrors(_api.getModules);
    return ModulesCatalogResponse(
      modules: modules.map(_toAcademicModule).toList(growable: false),
    );
  }

  @override
  Future<AcademicModule> fetchModule(String id) async {
    final module = await _withApiErrors(() => _api.getModule(_parseId(id)));
    return _toAcademicModule(module);
  }

  @override
  Future<AcademicModule> createModule(CreateModuleRequest request) async {
    final module = await _withApiErrors(
      () => _api.createModule(request.toJson()),
    );
    return _toAcademicModule(module);
  }

  @override
  Future<AcademicModule> updateModule(
    String id,
    UpdateModuleRequest request,
  ) async {
    final module = await _withApiErrors(
      () => _api.updateModule(_parseId(id), request.toJson()),
    );
    return _toAcademicModule(module);
  }

  @override
  Future<void> deleteModule(String id) {
    return _withApiErrors(() => _api.deleteModule(_parseId(id)));
  }

  Future<T> _withApiErrors<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on ApiException catch (error) {
      throw ModulesRepositoryException(error.message);
    }
  }

  int _parseId(String id) {
    final parsed = int.tryParse(id);
    if (parsed == null) {
      throw ModulesRepositoryException(
        'Identifiant de module invalide : "$id".',
      );
    }
    return parsed;
  }

  AcademicModule _toAcademicModule(ModuleModel module) {
    return AcademicModule(
      id: module.id.toString(),
      name: module.name,
      code: module.code,
      coefficient: module.coefficient,
      description: module.description,
      average: module.average,
      assessmentsCount: module.assessmentCount,
      studySessionsCount: module.studySessionCount,
      revisionCounts: module.revisionCounts,
    );
  }
}

final ModulesRepository defaultModulesRepository = FastApiModulesRepository(
  client: sharedApiClient,
);

class ModulesRepositoryException implements Exception {
  const ModulesRepositoryException(this.message);

  final String message;

  @override
  String toString() => message;
}
