import '../../core/network/api_client.dart';
import '../../models/api/statistics_model.dart';
import 'api_date.dart';
import 'api_response_parser.dart';

class StatisticsApiService {
  StatisticsApiService(this._client);

  final ApiClient _client;

  Future<StatisticsModel> getStatistics({
    int? moduleId,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final response = await _client.get(
      '/statistics/',
      queryParameters: {
        'module_id': moduleId,
        'start_date': formatApiDate(startDate),
        'end_date': formatApiDate(endDate),
      },
    );
    return StatisticsModel.fromJson(
      parseJsonObject(response, 'GET /statistics/'),
    );
  }

  Future<List<ModuleStatisticsModel>> getModulesStatistics({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final response = await _client.get(
      '/statistics/modules',
      queryParameters: {
        'start_date': formatApiDate(startDate),
        'end_date': formatApiDate(endDate),
      },
    );
    return parseJsonArray(
      response,
      'GET /statistics/modules',
      ModuleStatisticsModel.fromJson,
    );
  }

  Future<ModuleStatisticsModel> getModuleStatistics(
    int id, {
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final endpoint = '/statistics/modules/$id';
    final response = await _client.get(
      endpoint,
      queryParameters: {
        'start_date': formatApiDate(startDate),
        'end_date': formatApiDate(endDate),
      },
    );
    return ModuleStatisticsModel.fromJson(
      parseJsonObject(response, 'GET $endpoint'),
    );
  }
}
