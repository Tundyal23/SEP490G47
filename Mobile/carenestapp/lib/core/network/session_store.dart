import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class SessionStore {
  static Future<Map<String, dynamic>?> read() async {
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getString('auth_session');
    if (value != null) {
      final data = jsonDecode(value);
      if (data is Map<String, dynamic>) return data;
    }
    final access = prefs.getString('access_token');
    final refresh = prefs.getString('refresh_token');
    if (access == null || refresh == null) return null;
    return {'accessToken': access, 'refreshToken': refresh};
  }

  static Future<void> save(Map<String, dynamic> data) async {
    if (data['accessToken'] is! String || data['refreshToken'] is! String) {
      throw const FormatException('Thông tin phiên đăng nhập không hợp lệ.');
    }
    final prefs = await SharedPreferences.getInstance();
    // A single entry prevents a new access token being paired with an old refresh token.
    if (!await prefs.setString('auth_session', jsonEncode(data))) {
      throw StateError('Không thể lưu phiên đăng nhập.');
    }
    for (final key in ['access_token', 'refresh_token', 'auth_user']) {
      await prefs.remove(key);
    }
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    for (final key in [
      'auth_session',
      'access_token',
      'refresh_token',
      'auth_user',
    ]) {
      await prefs.remove(key);
    }
  }
}
