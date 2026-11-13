import '../../../core/network/api_client.dart';
import '../models/admin_dashboard_models.dart';

class AdminDashboardService {
  Future<AdminDashboardStats> getDashboard() async {
    final data = await ApiClient.shared.request(
      'GET',
      '/Dashboard/admin/dashboard',
    );
    if (data is! Map) {
      throw const ApiException('Dữ liệu bảng điều khiển không đúng định dạng.');
    }
    return AdminDashboardStats.fromJson(Map<String, dynamic>.from(data));
  }
}
