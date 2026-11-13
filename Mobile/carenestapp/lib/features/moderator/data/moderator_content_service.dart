import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/network/api_client.dart';
import '../../../core/network/api_config.dart';
import '../../../core/network/session_store.dart';
import '../models/moderator_content_models.dart';

class ModeratorContentService {
  ModeratorContentService({http.Client? client})
    : _client = client ?? http.Client();

  final http.Client _client;

  Future<FaqPageResult> getFaqs({
    String? search,
    String? category,
    bool? isActive,
    int page = 1,
    int pageSize = 10,
  }) async {
    final data = await _requestData(
      'GET',
      '/Faq',
      query: {
        'search': search,
        'category': category,
        'isActive': isActive,
        'page': page,
        'pageSize': pageSize,
      },
    );
    return FaqPageResult.fromJson(_asMap(data));
  }

  Future<List<String>> getFaqCategories() async {
    final data = await _requestData('GET', '/Faq/categories');
    if (data is! List) return <String>[];
    return data
        .map((item) => item?.toString().trim() ?? '')
        .where((item) => item.isNotEmpty)
        .toList();
  }

  Future<ApiActionResult> createFaq({
    required String question,
    required String answer,
    required String category,
    required bool isActive,
  }) => _requestAction(
    'POST',
    '/Faq',
    body: {
      'question': question,
      'answer': answer,
      'category': category,
      'isActive': isActive,
    },
  );

  Future<ApiActionResult> updateFaq({
    required String id,
    required String question,
    required String answer,
    required bool isActive,
  }) => _requestAction(
    'PUT',
    '/Faq/$id',
    body: {
      'question': question,
      'answer': answer,
      'isActive': isActive,
      'isDeleted': false,
    },
  );

  Future<ApiActionResult> toggleFaq(String id) =>
      _requestAction('PATCH', '/Faq/$id/toggle-status');

  Future<BlogPageResult> getBlogs({
    String? search,
    int? status,
    bool? isDeleted,
    String? categoryId,
    int page = 1,
    int pageSize = 10,
  }) async {
    final data = await _requestData(
      'GET',
      '/Blog/moderator-view-blog-list',
      query: {
        'search': search,
        'status': status,
        'isDeleted': isDeleted,
        'categoryId': categoryId,
        'page': page,
        'pageSize': pageSize,
        'sort': 'newest',
      },
    );
    return BlogPageResult.fromJson(_asMap(data));
  }

  Future<List<BlogCategoryOption>> getBlogCategories() async {
    final data = await _requestData('GET', '/Blog/categories');
    if (data is! List) return <BlogCategoryOption>[];
    return data
        .whereType<Map>()
        .map(
          (item) =>
              BlogCategoryOption.fromJson(Map<String, dynamic>.from(item)),
        )
        .toList();
  }

  Future<BlogCategoryPageResult> getBlogCategoryList({
    String? search,
    bool? isDeleted,
    int page = 1,
    int pageSize = 10,
  }) async {
    final data = await _requestData(
      'GET',
      '/BlogCategory/moderator-view-blog-category-list',
      query: {
        'search': search,
        'isDeleted': isDeleted,
        'page': page,
        'pageSize': pageSize,
      },
    );
    return BlogCategoryPageResult.fromJson(_asMap(data));
  }

  Future<ApiActionResult> createBlogCategory({
    required String name,
    required String slug,
  }) => _requestAction(
    'POST',
    '/BlogCategory/moderator-create-blog-category',
    body: {'name': name.trim(), 'slug': slug.trim()},
  );

  Future<ApiActionResult> updateBlogCategory({
    required String id,
    required String name,
    required String slug,
  }) => _requestAction(
    'PUT',
    '/BlogCategory/moderator-update-blog-category/$id',
    body: {'name': name.trim(), 'slug': slug.trim()},
  );

  Future<ApiActionResult> toggleBlogCategory({
    required String id,
    required bool activate,
  }) => _requestAction(
    'PUT',
    '/BlogCategory/moderator-toggle-status/$id',
    query: {'activate': activate},
  );

  Future<ApiActionResult> createBlog({
    required String title,
    required String slug,
    required String content,
    required String summary,
    required String thumbnailUrl,
    required String? categoryId,
    required int status,
  }) => _requestAction(
    'POST',
    '/Blog/moderator-create-blog',
    body: {
      'title': title,
      'slug': slug,
      'content': content,
      'summary': _nullIfEmpty(summary),
      'thumbnailUrl': _nullIfEmpty(thumbnailUrl),
      'categoryId': _nullIfEmpty(categoryId),
      'status': status,
    },
  );

  Future<ApiActionResult> updateBlog({
    required String id,
    required String title,
    required String slug,
    required String content,
    required String summary,
    required String thumbnailUrl,
    required String? categoryId,
    required int status,
  }) => _requestAction(
    'PUT',
    '/Blog/moderator-update-blog/$id',
    body: {
      'title': title,
      'slug': slug,
      'content': content,
      'summary': _nullIfEmpty(summary),
      'thumbnailUrl': _nullIfEmpty(thumbnailUrl),
      'categoryId': _nullIfEmpty(categoryId),
      'status': status,
    },
  );

  Future<ApiActionResult> toggleBlog({
    required String id,
    required bool activate,
  }) => _requestAction(
    'PUT',
    '/Blog/moderator-toggle-blog-status/$id',
    query: {'activate': activate},
  );

  Future<String> uploadBlogImage({
    required List<int> bytes,
    required String filename,
    required String mimeType,
  }) async {
    try {
      final data = await ApiClient.shared.request(
        'POST',
        '/Blog/moderator-upload-image',
        body: ApiFile(bytes: bytes, filename: filename, mimeType: mimeType),
      );
      final url = data is Map ? data['url']?.toString().trim() : null;
      if (url == null || url.isEmpty) {
        throw const ModeratorApiException(
          'Máy chủ không trả về liên kết ảnh đã tải lên.',
        );
      }
      return url;
    } on ApiException catch (error) {
      throw ModeratorApiException(error.message);
    }
  }

  Future<dynamic> _requestData(
    String method,
    String path, {
    Map<String, dynamic>? query,
    Map<String, dynamic>? body,
  }) async {
    final response = await _send(method, path, query: query, body: body);
    final json = _decode(response.body);
    final success = json['success'] == true && response.statusCode < 400;
    if (!success) {
      throw ModeratorApiException(
        json['message'] as String? ?? 'Không thể hoàn tất yêu cầu.',
        statusCode: response.statusCode,
      );
    }
    return json['data'];
  }

  Future<ApiActionResult> _requestAction(
    String method,
    String path, {
    Map<String, dynamic>? query,
    Map<String, dynamic>? body,
  }) async {
    try {
      final response = await _send(method, path, query: query, body: body);
      final json = _decode(response.body);
      final success = json['success'] == true && response.statusCode < 400;
      return ApiActionResult(
        success: success,
        message:
            json['message'] as String? ??
            (success ? 'Thao tác thành công.' : 'Không thể hoàn tất yêu cầu.'),
      );
    } on ModeratorApiException catch (error) {
      return ApiActionResult(success: false, message: error.message);
    }
  }

  Future<http.Response> _send(
    String method,
    String path, {
    Map<String, dynamic>? query,
    Map<String, dynamic>? body,
  }) async {
    final session = await SessionStore.read();
    final token = session?['accessToken'] as String?;
    final uri = Uri.parse('${ApiConfig.baseUrl}$path')
        .replace(queryParameters: _cleanQuery(query));
    final headers = <String, String>{
      'Accept': 'application/json',
      if (body != null) 'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };

    try {
      return await (switch (method) {
        'POST' => _client.post(uri, headers: headers, body: jsonEncode(body)),
        'PUT' => _client.put(uri, headers: headers, body: jsonEncode(body)),
        'PATCH' => _client.patch(uri, headers: headers, body: jsonEncode(body)),
        _ => _client.get(uri, headers: headers),
      }).timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw const ModeratorApiException(
        'Máy chủ phản hồi quá lâu. Vui lòng thử lại.',
      );
    } on http.ClientException {
      throw const ModeratorApiException(
        'Không thể kết nối tới máy chủ CareNest.',
      );
    }
  }

  Map<String, String>? _cleanQuery(Map<String, dynamic>? query) {
    if (query == null) return null;
    final cleaned = <String, String>{};
    for (final entry in query.entries) {
      final value = entry.value;
      if (value == null || value.toString().trim().isEmpty) continue;
      cleaned[entry.key] = value.toString();
    }
    return cleaned.isEmpty ? null : cleaned;
  }

  Map<String, dynamic> _decode(String source) {
    if (source.trim().isEmpty) return <String, dynamic>{};
    try {
      final decoded = jsonDecode(source);
      if (decoded is Map<String, dynamic>) return decoded;
      throw const FormatException();
    } on FormatException {
      throw const ModeratorApiException(
        'Dữ liệu phản hồi từ máy chủ không hợp lệ.',
      );
    }
  }

  Map<String, dynamic> _asMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    throw const ModeratorApiException('Dữ liệu phản hồi không đúng định dạng.');
  }

  dynamic _nullIfEmpty(String? value) {
    final normalized = value?.trim() ?? '';
    return normalized.isEmpty ? null : normalized;
  }
}

class ModeratorApiException implements Exception {
  const ModeratorApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}
