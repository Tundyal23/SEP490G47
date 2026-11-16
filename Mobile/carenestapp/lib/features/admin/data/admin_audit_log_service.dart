import '../../../core/network/api_client.dart';
import '../models/admin_audit_log_models.dart';

class AdminAuditLogService {
  static const _basePath = '/admin/audit-logs';

  Future<AdminAuditLogResult> getLogs({
    String? roleGroup,
    String? action,
    String? entityType,
    String? actorUserId,
    String? entityId,
    DateTime? fromDateUtc,
    DateTime? toDateUtc,
    String? search,
    int page = 1,
    int pageSize = 20,
  }) async {
    final query = <String, String>{
      'page': '$page',
      'pageSize': '$pageSize',
      if (roleGroup != null && roleGroup.isNotEmpty) 'roleGroup': roleGroup,
      if (action != null && action.isNotEmpty) 'action': action,
      if (entityType != null && entityType.isNotEmpty) 'entityType': entityType,
      if (actorUserId != null && actorUserId.isNotEmpty)
        'actorUserId': actorUserId,
      if (entityId != null && entityId.isNotEmpty) 'entityId': entityId,
      if (fromDateUtc != null)
        'fromDateUtc': fromDateUtc.toUtc().toIso8601String(),
      if (toDateUtc != null) 'toDateUtc': toDateUtc.toUtc().toIso8601String(),
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
    };
    final data = await ApiClient.shared.request(
      'GET',
      '$_basePath?${Uri(queryParameters: query).query}',
    );
    if (data is! Map) {
      throw const ApiException('Dữ liệu nhật ký không đúng định dạng.');
    }
    return AdminAuditLogResult.fromJson(Map<String, dynamic>.from(data));
  }

  Future<AdminAuditFilterOptions> getFilterOptions() async {
    final data = await ApiClient.shared.request(
      'GET',
      '$_basePath/filter-options',
    );
    if (data is! Map) {
      throw const ApiException('Bộ lọc nhật ký không đúng định dạng.');
    }
    return AdminAuditFilterOptions.fromJson(Map<String, dynamic>.from(data));
  }

  Future<AdminAuditLog> getDetail(String id) async {
    final data = await ApiClient.shared.request('GET', '$_basePath/$id');
    if (data is! Map) {
      throw const ApiException('Chi tiết nhật ký không đúng định dạng.');
    }
    return AdminAuditLog.fromJson(Map<String, dynamic>.from(data));
  }
}
