import '../../../core/network/api_client.dart';
import '../models/moderator_care_request_models.dart';

class ModeratorCareRequestService {
  Future<ModeratorCareRequestPageResult> getRequests({
    int? status,
    int? moderationStatus,
    String? search,
    int page = 1,
    int pageSize = 10,
  }) async {
    final query = <String, String>{
      if (status != null) 'status': '$status',
      if (moderationStatus != null) 'moderationStatus': '$moderationStatus',
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      'page': '$page',
      'pageSize': '$pageSize',
    };
    final data = await ApiClient.shared.request(
      'GET',
      '/care-requests/moderator-view-care-list?${Uri(queryParameters: query).query}',
    );
    if (data is! Map) {
      throw const ApiException('Dữ liệu bài đăng không đúng định dạng.');
    }
    return ModeratorCareRequestPageResult.fromJson(
      Map<String, dynamic>.from(data),
    );
  }

  Future<ModeratorCareRequest> getDetail(String id) async {
    final data = await ApiClient.shared.request(
      'GET',
      '/care-requests/moderator-view-care-detail/$id',
    );
    if (data is! Map) {
      throw const ApiException('Chi tiết bài đăng không đúng định dạng.');
    }
    return ModeratorCareRequest.fromJson(Map<String, dynamic>.from(data));
  }

  Future<void> review({
    required String id,
    required int action,
    String? note,
  }) => ApiClient.shared.request(
    'PATCH',
    '/care-requests/moderator-review-care-request/$id',
    body: {'action': action, if (note != null) 'note': note.trim()},
  );

  Future<void> deactivate(String id) => ApiClient.shared.request(
    'PATCH',
    '/care-requests/moderator-deactivate-care-request/$id',
  );

  Future<void> restrictReported({
    required String id,
    required int action,
    required String reason,
  }) => ApiClient.shared.request(
    'PATCH',
    '/care-requests/moderator-restrict-reported-care-request/$id',
    body: {'action': action, 'reason': reason.trim()},
  );
}
