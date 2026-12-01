import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import 'api_config.dart';
import 'session_store.dart';
import '../notifications/push_notification_service.dart';

class ApiException implements Exception {
  const ApiException(this.message, {this.unauthorized = false});
  final String message;
  final bool unauthorized;
  @override
  String toString() => message;
}

class ApiFile {
  const ApiFile({
    required this.bytes,
    required this.filename,
    required this.mimeType,
  });
  final List<int> bytes;
  final String filename;
  final String mimeType;
}

class ApiMultipart {
  const ApiMultipart(this.file, [this.fields = const {}]);

  final ApiFile file;
  final Map<String, String> fields;
}

class ApiMultipartFiles {
  const ApiMultipartFiles({
    required this.files,
    this.fields = const {},
    this.fileFieldName = 'Files',
  });

  final List<ApiFile> files;
  final Map<String, String> fields;
  final String fileFieldName;
}

class ApiDownload {
  const ApiDownload({
    required this.bytes,
    required this.filename,
    required this.mimeType,
  });

  final List<int> bytes;
  final String filename;
  final String mimeType;
}

class ApiClient {
  ApiClient({http.Client? client}) : _client = client ?? http.Client();
  static final shared = ApiClient();
  final http.Client _client;
  Future<void>? _refreshing;

  Future<void> logout() async {
    try {
      final session = await SessionStore.read();
      await PushNotificationService.instance.unregisterCurrentDevice();
      if (session != null) {
        await request(
          'POST',
          '/Auth/logout',
          body: {'refreshToken': session['refreshToken']},
        );
      }
    } finally {
      await SessionStore.clear();
    }
  }

  /// Renews the persisted session before a route is chosen at app startup.
  ///
  /// Normal API calls already refresh after a 401 response. The app entry
  /// point, however, needs this method so it cannot render a role-specific
  /// shell with an expired access token from local storage.
  Future<bool> refreshSession() async {
    final session = await SessionStore.read();
    if (session == null) return false;

    try {
      await (_refreshing ??= _refresh(session)
          .whenComplete(() => _refreshing = null));
      return await SessionStore.read() != null;
    } on ApiException catch (error) {
      if (error.unauthorized) return false;
      rethrow;
    }
  }

  Future<dynamic> request(
    String method,
    String path, {
    Object? body,
    Duration? timeout,
  }) async {
    try {
      var session = await SessionStore.read();
      if (session == null) {
        throw const ApiException('Vui lòng đăng nhập lại.', unauthorized: true);
      }
      var response = await _send(method, path, session, body, timeout);
      if (response.statusCode == 401) {
        // Another request may already have rotated the credentials.
        final current = await SessionStore.read();
        if (current?['accessToken'] == session['accessToken']) {
          await (_refreshing ??= _refresh(session)
              .whenComplete(() => _refreshing = null));
        }
        session = await SessionStore.read();
        if (session == null) {
          throw const ApiException(
            'Phiên đăng nhập đã hết hạn.',
            unauthorized: true,
          );
        }
        response = await _send(method, path, session, body, timeout);
      }
      if (response.statusCode == 401) {
        await SessionStore.clear();
        throw const ApiException(
          'Phiên đăng nhập đã hết hạn.',
          unauthorized: true,
        );
      }
      return _data(response);
    } on TimeoutException {
      throw const ApiException('Máy chủ phản hồi quá lâu. Vui lòng thử lại.');
    } on http.ClientException {
      throw const ApiException('Không thể kết nối tới máy chủ CareNest.');
    } on FormatException {
      throw const ApiException('Dữ liệu phản hồi từ máy chủ không hợp lệ.');
    }
  }

  Future<ApiDownload> download(String path, {String? fallbackFilename}) async {
    try {
      var session = await SessionStore.read();
      if (session == null) {
        throw const ApiException('Vui lòng đăng nhập lại.', unauthorized: true);
      }
      var response = await _send('GET', path, session, null, null);
      if (response.statusCode == 401) {
        final current = await SessionStore.read();
        if (current?['accessToken'] == session['accessToken']) {
          await (_refreshing ??= _refresh(session)
              .whenComplete(() => _refreshing = null));
        }
        session = await SessionStore.read();
        if (session == null) {
          throw const ApiException(
            'Phiên đăng nhập đã hết hạn.',
            unauthorized: true,
          );
        }
        response = await _send('GET', path, session, null, null);
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        _data(response);
        throw const ApiException('Không thể tải tệp báo cáo.');
      }

      final disposition = response.headers['content-disposition'] ?? '';
      final match = RegExp(r'filename="?([^";]+)"?').firstMatch(disposition);
      return ApiDownload(
        bytes: response.bodyBytes,
        filename:
            match?.group(1) ??
            fallbackFilename ??
            'CareNest_Finance_Report.xlsx',
        mimeType:
            response.headers['content-type'] ?? 'application/octet-stream',
      );
    } on TimeoutException {
      throw const ApiException('Máy chủ phản hồi quá lâu. Vui lòng thử lại.');
    } on http.ClientException {
      throw const ApiException('Không thể kết nối tới máy chủ CareNest.');
    }
  }

  Future<http.Response> _send(
    String method,
    String path,
    Map<String, dynamic> session,
    Object? body,
    Duration? timeout,
  ) {
    final url = Uri.parse('${ApiConfig.baseUrl}$path');
    final http.BaseRequest request;
    if (body is ApiFile || body is ApiMultipart || body is ApiMultipartFiles) {
      final multipart = http.MultipartRequest(method, url);
      if (body is ApiMultipartFiles) {
        multipart.fields.addAll(body.fields);
        for (final file in body.files) {
          multipart.files.add(
            http.MultipartFile.fromBytes(
              body.fileFieldName,
              file.bytes,
              filename: file.filename,
              contentType: MediaType.parse(file.mimeType),
            ),
          );
        }
      } else {
        final single = body is ApiMultipart
            ? body
            : ApiMultipart(body as ApiFile);
        multipart.fields.addAll(single.fields);
        multipart.files.add(
          http.MultipartFile.fromBytes(
            'file',
            single.file.bytes,
            filename: single.file.filename,
            contentType: MediaType.parse(single.file.mimeType),
          ),
        );
      }
      request = multipart;
    } else {
      final jsonRequest = http.Request(method, url);
      jsonRequest.headers['Content-Type'] = 'application/json';
      if (body != null) jsonRequest.body = jsonEncode(body);
      request = jsonRequest;
    }
    request.headers['Authorization'] = 'Bearer ${session['accessToken']}';
    return _client
        .send(request)
        .then(http.Response.fromStream)
        .timeout(
          timeout ??
              (body is ApiFile ||
                      body is ApiMultipart ||
                      body is ApiMultipartFiles
                  ? const Duration(minutes: 2)
                  : const Duration(seconds: 15)),
        );
  }

  Future<void> _refresh(Map<String, dynamic> session) async {
    try {
      final response = await _client
          .post(
            Uri.parse('${ApiConfig.baseUrl}/Auth/refresh'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'accessToken': session['accessToken'],
              'refreshToken': session['refreshToken'],
            }),
          )
          .timeout(const Duration(seconds: 15));
      if (response.statusCode == 401) {
        await SessionStore.clear();
        throw const ApiException(
          'Phiên đăng nhập đã hết hạn.',
          unauthorized: true,
        );
      }
      final data = _data(response);
      if (data is! Map<String, dynamic> ||
          data['accessToken'] is! String ||
          data['refreshToken'] is! String) {
        throw const ApiException('Dữ liệu phản hồi từ máy chủ không hợp lệ.');
      }
      await SessionStore.save(data);
    } on TimeoutException {
      throw const ApiException('Máy chủ phản hồi quá lâu. Vui lòng thử lại.');
    } on http.ClientException {
      throw const ApiException('Không thể kết nối tới máy chủ CareNest.');
    } on FormatException {
      throw const ApiException('Dữ liệu phản hồi từ máy chủ không hợp lệ.');
    }
  }

  dynamic _data(http.Response response) {
    if (response.statusCode == 204) return null;
    if (response.statusCode == 403) {
      throw const ApiException('Bạn không có quyền thực hiện thao tác này.');
    }
    dynamic decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException {
      if (response.statusCode >= 500) {
        throw const ApiException(
          'Máy chủ CareNest đang gặp lỗi xử lý. Vui lòng thử lại sau.',
        );
      }
      if (response.statusCode == 404) {
        throw const ApiException(
          'Không tìm thấy chức năng trên máy chủ. Vui lòng kiểm tra backend đã được cập nhật và khởi động lại.',
        );
      }
      rethrow;
    }
    if (decoded is! Map<String, dynamic>) throw const FormatException();
    final json = decoded;
    if (response.statusCode >= 400 || json['success'] != true) {
      final errors = json['errors'];
      final message = errors is Map
          ? errors.values.expand((v) => v is List ? v : [v]).join('\n')
          : null;
      throw ApiException(
        json['message'] as String? ?? message ?? 'Không thể hoàn tất yêu cầu.',
      );
    }
    return json['data'];
  }
}
