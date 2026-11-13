import '../../../core/network/api_client.dart';
import '../models/moderator_dashboard_models.dart';

class ModeratorDashboardService {
  Future<ModeratorDashboardStats> getDashboard() async {
    final data = await ApiClient.shared.request(
      'GET',
      '/Dashboard/moderator/dashboard',
    );
    if (data is! Map) {
      throw const ApiException('Dữ liệu bảng điều khiển không đúng định dạng.');
    }
    return ModeratorDashboardStats.fromJson(Map<String, dynamic>.from(data));
  }
}
