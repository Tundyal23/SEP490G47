import '../../../core/network/api_client.dart';
import '../models/moderator_report_models.dart';

class ModeratorReportService {
  Future<ModeratorReportPageResult> getReports({
    int? status,
    String? entityType,
    String? search,
    int page = 1,
    int pageSize = 10,
  }) async {
    final query = <String, String>{
      if (status != null) 'status': '$status',
      if (entityType != null && entityType.isNotEmpty) 'entityType': entityType,
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      'page': '$page',
      'pageSize': '$pageSize',
    };
    final data = await ApiClient.shared.request(
      'GET',
      '/reports/moderator-view-report-list?${Uri(queryParameters: query).query}',
    );
    if (data is! Map) {
      throw const ApiException('Dữ liệu khiếu nại không đúng định dạng.');
    }
    return ModeratorReportPageResult.fromJson(Map<String, dynamic>.from(data));
  }

  Future<ModeratorReportDetail> getDetail(String id) async {
    final data = await ApiClient.shared.request(
      'GET',
      '/reports/moderator-view-report-detail/$id',
    );
    if (data is! Map) {
      throw const ApiException('Chi tiết khiếu nại không đúng định dạng.');
    }
    return ModeratorReportDetail.fromJson(Map<String, dynamic>.from(data));
  }

  Future<Map<String, dynamic>> getReportedProfile(String userId) async {
    final data = await ApiClient.shared.request(
      'GET',
      '/Profile/public/$userId',
    );
    if (data is! Map) {
      throw const ApiException('Hồ sơ người dùng không đúng định dạng.');
    }
    return Map<String, dynamic>.from(data);
  }

  Future<void> lockReportedAccount({
    required String userId,
    required String reason,
  }) => ApiClient.shared.request(
    'PATCH',
    '/moderator/accounts/$userId/status',
    body: {'status': 4, 'reason': reason.trim()},
  );

  Future<void> resolve({
    required String id,
    required int severity,
    required String resolution,
    required String actionTaken,
    String? offenderNotificationMessage,
  }) => ApiClient.shared.request(
    'PATCH',
    '/reports/moderator-resolve-report/$id',
    body: {
      'severity': severity,
      'resolution': resolution.trim(),
      'actionTaken': actionTaken.trim(),
      if (offenderNotificationMessage != null &&
          offenderNotificationMessage.trim().isNotEmpty)
        'offenderNotificationMessage': offenderNotificationMessage.trim(),
    },
  );

  Future<void> setActive({required String id, required bool isActive}) =>
      ApiClient.shared.request(
        'PATCH',
        '/reports/moderator-toggle-report-status/$id',
        body: {'isActive': isActive},
      );

  Future<void> escalate({
    required String id,
    required int severity,
    required String reason,
    String? recommendation,
  }) => ApiClient.shared.request(
    'PATCH',
    '/reports/moderator-escalate-report/$id',
    body: {
      'severity': severity,
      'escalationReason': reason.trim(),
      'moderatorRecommendation': recommendation?.trim(),
    },
  );
}
