import '../../../core/network/api_client.dart';
import '../models/admin_system_announcement_models.dart';

class AdminSystemAnnouncementService {
  static const _basePath = '/admin/system-announcements';

  Future<AdminSystemAnnouncementListPage> getAnnouncements({
    String? search,
    bool? isArchived,
    int page = 1,
    int pageSize = 20,
  }) async {
    final query = <String, String>{
      'page': '$page',
      'pageSize': '$pageSize',
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      if (isArchived != null) 'isArchived': '$isArchived',
    };
    final data = await ApiClient.shared.request(
      'GET',
      '$_basePath?${Uri(queryParameters: query).query}',
    );
    if (data is! Map) {
      throw const ApiException('Danh sách thông báo không đúng định dạng.');
    }
    return AdminSystemAnnouncementListPage.fromJson(
      Map<String, dynamic>.from(data),
    );
  }

  Future<List<String>> getTargetRoles() async {
    final data = await ApiClient.shared.request(
      'GET',
      '$_basePath/target-roles',
    );
    if (data is! List) {
      throw const ApiException('Danh sách nhóm nhận không đúng định dạng.');
    }
    return data.map((role) => role.toString()).toList();
  }

  Future<AdminSystemAnnouncementDetail> getDetail(String id) =>
      _detail('GET', id);

  Future<AdminSystemAnnouncementDetail> create({
    required String title,
    required String content,
    required String targetType,
    String? targetRole,
  }) async {
    final body = <String, dynamic>{
      'title': title,
      'content': content,
      'targetType': targetType,
    };
    if (targetRole != null) {
      body['targetRole'] = targetRole;
    }
    return _detail('POST', '', body: body);
  }

  Future<AdminSystemAnnouncementDetail> update(
    String id, {
    required String title,
    required String content,
  }) => _detail('PUT', id, body: {'title': title, 'content': content});

  Future<void> updateStatus(
    String id, {
    required bool isArchived,
    required String reason,
  }) async {
    await ApiClient.shared.request(
      'PATCH',
      '$_basePath/$id/status',
      body: {'isArchived': isArchived, 'reason': reason},
    );
  }

  Future<AdminSystemAnnouncementDetail> _detail(
    String method,
    String id, {
    Map<String, dynamic>? body,
  }) async {
    final path = id.isEmpty ? _basePath : '$_basePath/$id';
    final data = await ApiClient.shared.request(method, path, body: body);
    if (data is! Map) {
      throw const ApiException('Thông báo hệ thống không đúng định dạng.');
    }
    return AdminSystemAnnouncementDetail.fromJson(
      Map<String, dynamic>.from(data),
    );
  }
}
