import '../../../core/network/api_client.dart';
import '../models/manager_dashboard_models.dart';

class ManagerDashboardService {
  Future<ManagerDashboardStats> getDashboard() async {
    final data = await ApiClient.shared.request(
      'GET',
      '/Dashboard/manager/dashboard',
    );
    if (data is! Map) {
      throw const ApiException('Dữ liệu bảng điều khiển không đúng định dạng.');
    }
    return ManagerDashboardStats.fromJson(Map<String, dynamic>.from(data));
  }
}
