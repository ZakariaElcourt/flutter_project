import '../../core/network/api_client.dart';
import '../../models/api/dashboard_model.dart';
import 'api_response_parser.dart';

class DashboardApiService {
  DashboardApiService(this._client);

  final ApiClient _client;

  Future<DashboardModel> getDashboard() async {
    final response = await _client.get('/dashboard/');
    return DashboardModel.fromJson(
      parseJsonObject(response, 'GET /dashboard/'),
    );
  }
}
