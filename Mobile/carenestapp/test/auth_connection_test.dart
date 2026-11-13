import 'dart:convert';

import 'package:carenestapp/features/auth/data/auth_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('login sends the expected route and payload and preserves HTTP errors', () async {
    for (final status in [401, 403, 404, 500]) {
      final service = AuthService(client: MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/Auth/login');
        const configuredUrl = String.fromEnvironment('API_BASE_URL');
        if (configuredUrl.isNotEmpty) {
          expect(request.url.toString(), '$configuredUrl/Auth/login');
        }
        expect(jsonDecode(request.body), {
          'email': 'check@example.invalid',
          'password': 'Invalid123!',
        });
        return http.Response(
          jsonEncode({'success': false, 'message': 'HTTP $status'}),
          status,
        );
      }));
      final result = await service.login(
        email: ' check@example.invalid ', password: 'Invalid123!',
      );
      expect(result.success, isFalse);
      expect(result.message, 'HTTP $status');
    }
  });

  test('transport failures and malformed responses are distinct', () async {
    final offline = AuthService(client: MockClient((_) async {
      throw http.ClientException('Connection refused');
    }));
    final malformed = AuthService(client: MockClient((_) async =>
        http.Response('<html>Server error</html>', 500)));
    final offlineResult = await offline.login(email: 'a@b.test', password: 'x');
    final malformedResult = await malformed.login(email: 'a@b.test', password: 'x');
    expect(offlineResult.message, contains('Không thể kết nối'));
    expect(malformedResult.message, contains('không hợp lệ'));
  });
}
