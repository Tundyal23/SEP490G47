import '../../../core/network/api_client.dart';
import '../models/admin_account_models.dart';

class AdminAccountService {
  Future<AdminAccountPage> getAccounts({
    String? role,
    int? status,
    String? search,
    bool includeDeleted = false,
    int page = 1,
    int pageSize = 20,
  }) async {
    final query = <String, String>{
      'page': '$page',
      'pageSize': '$pageSize',
      if (role != null && role.isNotEmpty) 'role': role,
      if (status != null) 'status': '$status',
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      if (includeDeleted) 'includeDeleted': 'true',
    };
    final data = await ApiClient.shared.request(
      'GET',
      '/admin/accounts?${Uri(queryParameters: query).query}',
    );
    if (data is! Map) {
      throw const ApiException('Dữ liệu tài khoản không đúng định dạng.');
    }
    return AdminAccountPage.fromJson(Map<String, dynamic>.from(data));
  }

  Future<AdminAccount> getAccount(String id) =>
      _account('GET', '/admin/accounts/$id');

  Future<AdminAccount> createAccount(Map<String, String> request) =>
      _account('POST', '/admin/accounts', body: request);

  Future<AdminAccount> updateAccount(String id, Map<String, String> request) =>
      _account('PUT', '/admin/accounts/$id', body: request);

  Future<AdminAccount> updateRole(String id, String role, String reason) =>
      _account(
        'PATCH',
        '/admin/accounts/$id/role',
        body: {'role': role, 'reason': reason},
      );

  Future<AdminAccount> updateStatus(String id, int status, String reason) =>
      _account(
        'PATCH',
        '/admin/accounts/$id/status',
        body: {'status': status, 'reason': reason},
      );

  Future<void> resetPassword(
    String id,
    String newPassword,
    String reason,
  ) async {
    await ApiClient.shared.request(
      'PATCH',
      '/admin/accounts/$id/reset-password',
      body: {'newPassword': newPassword, 'reason': reason},
    );
  }

  Future<void> deactivate(String id) async {
    await ApiClient.shared.request('DELETE', '/admin/accounts/$id');
  }

  Future<AdminAccount> restore(String id) =>
      _account('PATCH', '/admin/accounts/$id/restore');

  Future<AdminAccount> _account(
    String method,
    String path, {
    Map<String, dynamic>? body,
  }) async {
    final data = await ApiClient.shared.request(method, path, body: body);
    if (data is! Map) {
      throw const ApiException('Phản hồi tài khoản không đúng định dạng.');
    }
    return AdminAccount.fromJson(Map<String, dynamic>.from(data));
  }
}
