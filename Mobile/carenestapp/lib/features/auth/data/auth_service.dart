import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/network/api_config.dart';
import '../models/auth_result.dart';

class AuthService {
  AuthService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<AuthResult> login({
    required String email,
    required String password,
    bool rememberSession = true,
  }) {
    return _post(
      '/Auth/login',
      body: {'email': email.trim(), 'password': password},
      persistSession: rememberSession,
    );
  }

  Future<AuthResult> register({
    required String firstName,
    required String lastName,
    required String email,
    required String password,
    String? phoneNumber,
  }) {
    return _post(
      '/Auth/register',
      body: {
        'firstName': firstName.trim(),
        'lastName': lastName.trim(),
        'email': email.trim(),
        'password': password,
        'phoneNumber': phoneNumber?.trim().isEmpty == true
            ? null
            : phoneNumber?.trim(),
        'role': null,
      },
    );
  }

  Future<AuthResult> verifyEmail({
    required String email,
    required String otpCode,
  }) {
    return _post(
      '/Auth/verify-email',
      body: {'email': email.trim(), 'otpCode': otpCode.trim()},
    );
  }

  Future<AuthResult> resendVerification({required String email}) {
    return _post('/Auth/resend-verify', body: {'email': email.trim()});
  }

  Future<AuthResult> forgotPassword({required String email}) {
    return _post('/Auth/forgot-password', body: {'email': email.trim()});
  }

  Future<AuthResult> resetPassword({
    required String email,
    required String otpCode,
    required String newPassword,
  }) {
    return _post(
      '/Auth/reset-password',
      body: {
        'email': email.trim(),
        'otpCode': otpCode.trim(),
        'newPassword': newPassword,
      },
    );
  }

  // Bổ sung hàm Đổi mật khẩu
  Future<AuthResult> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('access_token');

    if (token == null || token.isEmpty) {
      return const AuthResult(
        success: false,
        message: 'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.',
      );
    }

    return _postWithToken(
      '/Auth/change-password',
      token: token,
      body: {
        'currentPassword': currentPassword,
        'newPassword': newPassword,
      },
    );
  }

  // Bổ sung hàm Chọn vai trò (Gia đình hoặc Hộ lý chăm sóc)
  Future<AuthResult> setRole({required String role}) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('access_token');

    if (token == null || token.isEmpty) {
      return const AuthResult(
        success: false,
        message: 'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.',
      );
    }

    return _postWithToken(
      '/Auth/set-role',
      token: token,
      body: {'role': role},
      persistSession: true,
    );
  }

  Future<AuthResult> _post(
      String path, {
        required Map<String, dynamic> body,
        bool persistSession = false,
      }) async {
    try {
      final response = await _client
          .post(
        Uri.parse('${ApiConfig.baseUrl}$path'),
        headers: const {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      )
          .timeout(const Duration(seconds: 15));

      final json = _decode(response.body);
      final success = json['success'] == true && response.statusCode < 400;
      final data = json['data'] is Map<String, dynamic>
          ? json['data'] as Map<String, dynamic>
          : null;

      if (success && persistSession && data != null) {
        await _saveSession(data);
      } else if (success && !persistSession) {
        await _clearSession();
      }

      return AuthResult(
        success: success,
        needsVerification: json['needsVerification'] == true,
        message:
        (json['message'] as String?) ??
            (success ? 'Thao tác thành công.' : 'Không thể hoàn tất yêu cầu.'),
        data: data,
      );
    } on TimeoutException {
      return const AuthResult(
        success: false,
        message: 'Máy chủ phản hồi quá lâu. Vui lòng thử lại.',
      );
    } on http.ClientException {
      return const AuthResult(
        success: false,
        message: 'Không thể kết nối tới máy chủ CareNest.',
      );
    } on FormatException {
      return const AuthResult(
        success: false,
        message: 'Dữ liệu phản hồi từ máy chủ không hợp lệ.',
      );
    } catch (_) {
      return const AuthResult(
        success: false,
        message: 'Đã xảy ra lỗi. Vui lòng thử lại.',
      );
    }
  }

  // Bổ sung hàm gửi Request kèm Authorization Bearer Token
  Future<AuthResult> _postWithToken(
      String path, {
        required String token,
        required Map<String, dynamic> body,
        bool persistSession = false,
      }) async {
    try {
      final response = await _client
          .post(
        Uri.parse('${ApiConfig.baseUrl}$path'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(body),
      )
          .timeout(const Duration(seconds: 15));

      final json = _decode(response.body);
      final success = json['success'] == true && response.statusCode < 400;
      final data = json['data'] is Map<String, dynamic>
          ? json['data'] as Map<String, dynamic>
          : null;

      if (success && persistSession && data != null) {
        await _saveSession(data);
      }

      return AuthResult(
        success: success,
        needsVerification: json['needsVerification'] == true,
        message:
        (json['message'] as String?) ??
            (success ? 'Thao tác thành công.' : 'Không thể hoàn tất yêu cầu.'),
        data: data,
      );
    } on TimeoutException {
      return const AuthResult(
        success: false,
        message: 'Máy chủ phản hồi quá lâu. Vui lòng thử lại.',
      );
    } on http.ClientException {
      return const AuthResult(
        success: false,
        message: 'Không thể kết nối tới máy chủ CareNest.',
      );
    } on FormatException {
      return const AuthResult(
        success: false,
        message: 'Dữ liệu phản hồi từ máy chủ không hợp lệ.',
      );
    } catch (_) {
      return const AuthResult(
        success: false,
        message: 'Đã xảy ra lỗi. Vui lòng thử lại.',
      );
    }
  }

  Map<String, dynamic> _decode(String source) {
    if (source.trim().isEmpty) return <String, dynamic>{};
    final decoded = jsonDecode(source);
    if (decoded is! Map<String, dynamic>) throw const FormatException();
    return decoded;
  }

  Future<void> _saveSession(Map<String, dynamic> data) async {
    final prefs = await SharedPreferences.getInstance();
    final accessToken = data['accessToken'] as String?;
    final refreshToken = data['refreshToken'] as String?;
    if (accessToken != null) await prefs.setString('access_token', accessToken);
    if (refreshToken != null) {
      await prefs.setString('refresh_token', refreshToken);
    }
    if (data['user'] != null) {
      await prefs.setString('auth_user', jsonEncode(data['user']));
    }
  }

  Future<void> _clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('access_token');
    await prefs.remove('refresh_token');
    await prefs.remove('auth_user');
  }
}