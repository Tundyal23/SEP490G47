import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/network/api_config.dart';
import '../../../core/network/session_store.dart';
import '../models/caregiver_discovery_models.dart';

class CaregiverDiscoveryService {
  CaregiverDiscoveryService({http.Client? client})
    : _client = client ?? http.Client();

  final http.Client _client;

  Future<CaregiverDiscoveryPageResult> search({
    String? keyword,
    String? city,
    String? district,
    int? minAge,
    int? maxAge,
    int? minExperience,
    double? minSalary,
    double? maxSalary,
    int? verificationStatus,
    int? dayOfWeek,
    int? timeSlot,
    List<String> skillIds = const [],
    int page = 1,
    int pageSize = 12,
  }) async {
    final data = await _requestData(
      'GET',
      '/caregivers',
      query: {
        'keyword': keyword,
        'city': city,
        'district': district,
        'minAge': minAge,
        'maxAge': maxAge,
        'minExperience': minExperience,
        'minExpectedSalary': minSalary,
        'maxExpectedSalary': maxSalary,
        'verificationStatus': verificationStatus,
        'dayOfWeek': dayOfWeek,
        'timeSlot': timeSlot,
        'skillIds': skillIds.isEmpty ? null : skillIds.join(','),
        'page': page,
        'pageSize': pageSize,
      },
    );
    return CaregiverDiscoveryPageResult.fromJson(_asMap(data));
  }

  Future<CaregiverDiscoveryItem> detail(String caregiverId) async {
    final data = await _requestData('GET', '/caregivers/$caregiverId');
    return CaregiverDiscoveryItem.fromJson(_asMap(data));
  }

  Future<bool> hasApprovedApplicationWith(String caregiverUserId) async {
    final data = await _requestData(
      'GET',
      '/care-applications/relationship/caregivers/$caregiverUserId',
    );
    final relationship = _asMap(data);
    return relationship['hasApprovedApplication'] == true;
  }

  Future<CaregiverDiscoveryPageResult> favorites({
    int page = 1,
    int pageSize = 12,
  }) async {
    final data = await _requestData(
      'GET',
      '/caregivers/favorites/me',
      query: {'page': page, 'pageSize': pageSize},
    );
    return CaregiverDiscoveryPageResult.fromJson(_asMap(data));
  }

  Future<CaregiverActionResult> toggleFavorite(String caregiverId) =>
      _requestAction('POST', '/caregivers/$caregiverId/favorite/toggle');

  Future<dynamic> _requestData(
    String method,
    String path, {
    Map<String, dynamic>? query,
    Map<String, dynamic>? body,
  }) async {
    final response = await _send(method, path, query: query, body: body);
    final json = _decode(response.body);
    if (response.statusCode >= 400 || json['success'] != true) {
      throw CaregiverDiscoveryException(
        _errorMessage(json, response.statusCode),
        statusCode: response.statusCode,
      );
    }
    return json['data'];
  }

  Future<CaregiverActionResult> _requestAction(
    String method,
    String path, {
    Map<String, dynamic>? body,
  }) async {
    try {
      final response = await _send(method, path, body: body);
      final json = _decode(response.body);
      final success = response.statusCode < 400 && json['success'] == true;
      return CaregiverActionResult(
        success: success,
        message: success
            ? json['message']?.toString() ?? 'Thao tác thành công.'
            : _errorMessage(json, response.statusCode),
        data: json['data'],
      );
    } on CaregiverDiscoveryException catch (error) {
      return CaregiverActionResult(success: false, message: error.message);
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
        'POST' => _client.post(
          uri,
          headers: headers,
          body: body == null ? null : jsonEncode(body),
        ),
        _ => _client.get(uri, headers: headers),
      }).timeout(const Duration(seconds: 18));
    } on TimeoutException {
      throw const CaregiverDiscoveryException(
        'Máy chủ phản hồi quá lâu. Vui lòng thử lại.',
      );
    } on http.ClientException {
      throw const CaregiverDiscoveryException(
        'Không thể kết nối tới máy chủ CareNest.',
      );
    }
  }

  Map<String, String>? _cleanQuery(Map<String, dynamic>? query) {
    if (query == null) return null;
    final result = <String, String>{};
    for (final entry in query.entries) {
      final value = entry.value;
      if (value == null || value.toString().trim().isEmpty) continue;
      result[entry.key] = value.toString();
    }
    return result.isEmpty ? null : result;
  }

  Map<String, dynamic> _decode(String body) {
    if (body.trim().isEmpty) return <String, dynamic>{};
    try {
      final decoded = jsonDecode(body);
      return decoded is Map<String, dynamic> ? decoded : <String, dynamic>{};
    } on FormatException {
      throw const CaregiverDiscoveryException(
        'Phản hồi từ máy chủ không hợp lệ.',
      );
    }
  }

  Map<String, dynamic> _asMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    throw const CaregiverDiscoveryException(
      'Dữ liệu người chăm sóc không đúng định dạng.',
    );
  }

  String _errorMessage(Map<String, dynamic> json, int statusCode) {
    final message = json['message']?.toString().trim();
    if (message != null && message.isNotEmpty) return message;
    return switch (statusCode) {
      401 => 'Vui lòng đăng nhập để sử dụng chức năng này.',
      403 => 'Chức năng này chỉ dành cho tài khoản Family.',
      _ => 'Không thể hoàn tất yêu cầu.',
    };
  }

  void dispose() => _client.close();
}

class CaregiverDiscoveryException implements Exception {
  const CaregiverDiscoveryException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}
