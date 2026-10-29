import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/network/api_config.dart';
import '../models/public_blog_models.dart';

class PublicBlogService {
  PublicBlogService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<PublicBlogPageResult> getBlogs({
    String? search,
    String? categoryId,
    String sort = 'newest',
    int page = 1,
    int pageSize = 9,
  }) async {
    final data = await _get(
      '/Blog',
      query: {
        'search': search,
        'categoryId': categoryId,
        'sort': sort,
        'page': page,
        'pageSize': pageSize,
      },
    );
    return PublicBlogPageResult.fromJson(_asMap(data));
  }

  Future<List<PublicBlogCategory>> getCategories() async {
    final data = await _get('/Blog/categories');
    if (data is! List) return const [];
    return data
        .whereType<Map>()
        .map(
          (item) =>
              PublicBlogCategory.fromJson(Map<String, dynamic>.from(item)),
        )
        .toList(growable: false);
  }

  Future<PublicBlog> getBySlug(String slug) async {
    final data = await _get('/Blog/by-slug/${Uri.encodeComponent(slug)}');
    return PublicBlog.fromJson(_asMap(data));
  }

  Future<dynamic> _get(String path, {Map<String, dynamic>? query}) async {
    final cleanQuery = <String, String>{};
    for (final entry in query?.entries ?? const Iterable.empty()) {
      final text = entry.value?.toString().trim() ?? '';
      if (text.isNotEmpty) cleanQuery[entry.key] = text;
    }
    final uri = Uri.parse('${ApiConfig.baseUrl}$path')
        .replace(queryParameters: cleanQuery.isEmpty ? null : cleanQuery);
    try {
      final response = await _client
          .get(uri, headers: const {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 18));
      final json = _decode(response.body);
      if (response.statusCode >= 400 || json['success'] != true) {
        throw PublicBlogException(
          json['message']?.toString() ?? 'Không thể tải nội dung blog.',
        );
      }
      return json['data'];
    } on TimeoutException {
      throw const PublicBlogException(
        'Máy chủ phản hồi quá lâu. Vui lòng thử lại.',
      );
    } on http.ClientException {
      throw const PublicBlogException(
        'Không thể kết nối tới máy chủ CareNest.',
      );
    }
  }

  Map<String, dynamic> _decode(String body) {
    try {
      final value = jsonDecode(body);
      return value is Map<String, dynamic> ? value : <String, dynamic>{};
    } on FormatException {
      throw const PublicBlogException('Phản hồi blog không hợp lệ.');
    }
  }

  Map<String, dynamic> _asMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    throw const PublicBlogException('Dữ liệu blog không đúng định dạng.');
  }

  void dispose() => _client.close();
}

class PublicBlogException implements Exception {
  const PublicBlogException(this.message);

  final String message;

  @override
  String toString() => message;
}
