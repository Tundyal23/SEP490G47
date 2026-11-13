import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/network/api_config.dart';
import '../../../core/network/session_store.dart';
import '../models/caregiver_application_history_models.dart';
import '../models/care_request_models.dart';

class CareRequestService {
  CareRequestService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<CareRequestPageResult> discover({
    String? search,
    String? city,
    String? district,
    int? careType,
    double? minRate,
    double? maxRate,
    String sortBy = 'newest',
    int page = 1,
    int pageSize = 20,
  }) async {
    final data = await _requestData(
      'GET',
      '/caregiver/care-requests',
      query: {
        'search': search,
        'city': city,
        'district': district,
        'careType': careType,
        'minRate': minRate,
        'maxRate': maxRate,
        'sortBy': sortBy,
        'page': page,
        'pageSize': pageSize,
      },
    );
    return CareRequestPageResult.fromJson(_asMap(data));
  }

  Future<CareRequestPageResult> discoverPublic({
    String? search,
    String? city,
    String? district,
    int? careType,
    double? minRate,
    double? maxRate,
    String sortBy = 'newest',
    int page = 1,
    int pageSize = 20,
  }) async {
    final data = await _requestData(
      'GET',
      '/care-requests/public',
      query: {
        'search': search,
        'city': city,
        'district': district,
        'careType': careType,
        'minRate': minRate,
        'maxRate': maxRate,
        'sortBy': sortBy,
        'page': page,
        'pageSize': pageSize,
      },
    );
    return CareRequestPageResult.fromJson(_asMap(data));
  }

  Future<CareRequestFilterOptions> filterOptions() async {
    final data = await _requestData(
      'GET',
      '/caregiver/care-requests/filter-options',
    );
    return CareRequestFilterOptions.fromJson(_asMap(data));
  }

  Future<CareRequestItem> detail(String id) async {
    final data = await _requestData('GET', '/caregiver/care-requests/$id');
    return CareRequestItem.fromJson(_asMap(data));
  }

  Future<CareRequestActionResult> toggleFavorite(String id) =>
      _requestAction('POST', '/caregiver/care-requests/$id/favorite/toggle');

  Future<CareRequestActionResult> apply(String id) =>
      _requestAction('POST', '/care-requests/$id/apply');

  Future<CaregiverApplicationHistoryResult> applicationHistory({
    int page = 1,
    int pageSize = 10,
    int? status,
    String? search,
  }) async {
    final data = await _requestData(
      'GET',
      '/care-applications/me/history',
      query: {
        'page': page,
        'pageSize': pageSize,
        'status': status,
        'search': search,
      },
    );
    return CaregiverApplicationHistoryResult.fromJson(_asMap(data));
  }

  Future<CareRequestActionResult> withdrawApplication(String applicationId) =>
      _requestAction('POST', '/care-applications/$applicationId/withdraw');

  Future<CareRequestActionResult> report({
    required String id,
    required String reason,
    String? evidence,
  }) => _requestAction(
    'POST',
    '/reports/care-requests/$id',
    body: {
      'reason': reason,
      'evidence': evidence?.trim().isEmpty == true ? null : evidence?.trim(),
    },
  );

  Future<List<CareRequestItem>> myRequests() async {
    final data = await _requestData('GET', '/care-requests/my');
    if (data is! List) return const [];
    return data
        .whereType<Map>()
        .map(
          (item) =>
              CareRequestItem.fromJson(Map<String, dynamic>.from(item))
                  .copyWith(isOwner: true),
        )
        .toList();
  }

  Future<CareRequestPrefill> prefill() async {
    final data = await _requestData('GET', '/care-requests/prefill');
    return CareRequestPrefill.fromJson(_asMap(data));
  }

  Future<List<LocationProvince>> locationTree() async {
    final data = await _requestData('GET', '/address/location-tree');
    if (data is! List) return const [];
    return data
        .whereType<Map>()
        .map(
          (item) => LocationProvince.fromJson(Map<String, dynamic>.from(item)),
        )
        .toList();
  }

  Future<CareRequestActionResult> createRequest(Map<String, dynamic> payload) =>
      _requestAction('POST', '/care-requests', body: payload);

  Future<CareRequestActionResult> updateRequest(
    String id,
    Map<String, dynamic> payload,
  ) => _requestAction('PUT', '/care-requests/$id', body: payload);

  Future<Map<String, dynamic>> familyApplications(String careRequestId) async {
    final data = await _requestData(
      'GET',
      '/care-requests/$careRequestId/applications',
    );
    return _asMap(data);
  }

  Future<CareRequestActionResult> reviewApplication({
    required String applicationId,
    required bool approve,
    String? rejectionReason,
  }) => _requestAction(
    'POST',
    '/care-applications/$applicationId/review',
    body: {
      'action': approve ? 1 : 2,
      'rejectionReason': approve ? null : rejectionReason,
    },
  );

  Future<dynamic> _requestData(
    String method,
    String path, {
    Map<String, dynamic>? query,
    Map<String, dynamic>? body,
  }) async {
    final response = await _send(method, path, query: query, body: body);
    final json = _decode(response.body);
    if (response.statusCode >= 400 || json['success'] != true) {
      throw CareRequestApiException(
        _errorMessage(json, response.statusCode),
        statusCode: response.statusCode,
      );
    }
    return json['data'];
  }

  Future<CareRequestActionResult> _requestAction(
    String method,
    String path, {
    Map<String, dynamic>? query,
    Map<String, dynamic>? body,
  }) async {
    try {
      final response = await _send(method, path, query: query, body: body);
      final json = _decode(response.body);
      final success = response.statusCode < 400 && json['success'] == true;
      return CareRequestActionResult(
        success: success,
        message: success
            ? json['message']?.toString() ?? 'Thao tác thành công.'
            : _errorMessage(json, response.statusCode),
        data: json['data'],
      );
    } on CareRequestApiException catch (error) {
      return CareRequestActionResult(success: false, message: error.message);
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
        'PUT' => _client.put(
          uri,
          headers: headers,
          body: body == null ? null : jsonEncode(body),
        ),
        _ => _client.get(uri, headers: headers),
      }).timeout(const Duration(seconds: 18));
    } on TimeoutException {
      throw const CareRequestApiException(
        'Máy chủ phản hồi quá lâu. Vui lòng thử lại.',
      );
    } on http.ClientException {
      throw const CareRequestApiException(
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
      throw const CareRequestApiException('Phản hồi từ máy chủ không hợp lệ.');
    }
  }

  Map<String, dynamic> _asMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    throw const CareRequestApiException(
      'Dữ liệu phản hồi không đúng định dạng.',
    );
  }

  String _errorMessage(Map<String, dynamic> json, int statusCode) {
    final message = json['message']?.toString().trim();
    if (message != null && message.isNotEmpty) return message;
    final errors = json['errors'];
    if (errors is Map) {
      for (final value in errors.values) {
        if (value is List && value.isNotEmpty) return value.first.toString();
      }
    }
    return statusCode == 401
        ? 'Phiên đăng nhập đã hết hạn.'
        : 'Không thể hoàn tất yêu cầu.';
  }

  void dispose() => _client.close();
}

class CareRequestApiException implements Exception {
  const CareRequestApiException(this.message, {this.statusCode});
  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}
