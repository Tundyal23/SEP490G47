import '../../../core/network/api_client.dart';
import '../models/moderator_verification_models.dart';

class ModeratorVerificationService {
  Future<ModeratorVerificationPageResult> getRequests({
    int? status,
    int? requestType,
    String? search,
    int page = 1,
    int pageSize = 10,
  }) async {
    final query = <String, String>{
      if (status != null) 'status': '$status',
      if (requestType != null) 'requestType': '$requestType',
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      'page': '$page',
      'pageSize': '$pageSize',
    };
    final data = await ApiClient.shared.request(
      'GET',
      '/moderation/verifications?${Uri(queryParameters: query).query}',
    );
    if (data is! Map) {
      throw const ApiException(
        'Dữ liệu yêu cầu xác minh không đúng định dạng.',
      );
    }
    return ModeratorVerificationPageResult.fromJson(
      Map<String, dynamic>.from(data),
    );
  }

  Future<ModeratorVerificationDetail> getDetail(String id) async {
    final data = await ApiClient.shared.request(
      'GET',
      '/moderation/verifications/$id',
    );
    if (data is! Map) {
      throw const ApiException(
        'Chi tiết yêu cầu xác minh không đúng định dạng.',
      );
    }
    return ModeratorVerificationDetail.fromJson(
      Map<String, dynamic>.from(data),
    );
  }

  Future<void> approve(String id) =>
      ApiClient.shared.request('POST', '/moderation/verifications/$id/approve');

  Future<void> reject({required String id, required String reason}) =>
      ApiClient.shared.request(
        'POST',
        '/moderation/verifications/$id/reject',
        body: {'reason': reason.trim()},
      );
}
