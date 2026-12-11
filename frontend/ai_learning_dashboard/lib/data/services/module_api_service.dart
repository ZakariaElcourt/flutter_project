import '../../core/network/api_client.dart';
import '../../models/api/module_model.dart';
import 'api_response_parser.dart';

class ModuleApiService {
  ModuleApiService(this._client);

  final ApiClient _client;

  Future<List<ModuleModel>> getModules() async {
    final response = await _client.get('/modules/');
    return parseJsonArray(response, 'GET /modules/', ModuleModel.fromJson);
  }

  Future<ModuleModel> getModule(int id) async {
    final response = await _client.get('/modules/$id');
    return ModuleModel.fromJson(parseJsonObject(response, 'GET /modules/$id'));
  }

  Future<ModuleModel> createModule(Map<String, Object?> data) async {
    final response = await _client.post('/modules/', body: data);
    return ModuleModel.fromJson(parseJsonObject(response, 'POST /modules/'));
  }

  Future<ModuleModel> updateModule(int id, Map<String, Object?> data) async {
    final response = await _client.put('/modules/$id', body: data);
    return ModuleModel.fromJson(parseJsonObject(response, 'PUT /modules/$id'));
  }

  Future<void> deleteModule(int id) async {
    await _client.delete('/modules/$id');
  }
}
