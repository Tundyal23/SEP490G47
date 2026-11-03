import 'package:flutter/foundation.dart';

abstract final class ApiConfig {
  static const googleWebClientId = String.fromEnvironment(
    'GOOGLE_WEB_CLIENT_ID',
    defaultValue: '746157667946-7paqsdok1a3kdb78stbuvrmc34umc0r5.apps.googleusercontent.com',
  );

  static String get baseUrl {
    const configured = String.fromEnvironment('API_BASE_URL');
    if (configured.isNotEmpty) return configured;

    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:5006/api';
    }

    return 'http://localhost:5006/api';
  }

  static String get hostUrl {
    final base = baseUrl;
    if (base.endsWith('/api')) {
      return base.substring(0, base.length - 4);
    }
    return base;
 
  }
}
