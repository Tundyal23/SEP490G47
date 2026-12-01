import 'dart:convert';

import 'package:carenestapp/features/auth/data/auth_service.dart';
import 'package:carenestapp/core/network/api_client.dart';
import 'package:carenestapp/core/network/session_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test(
    'login sends the expected route and payload and preserves HTTP errors',
    () async {
      for (final status in [401, 403, 404, 500]) {
        final service = AuthService(
          client: MockClient((request) async {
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
          }),
        );
        final result = await service.login(
          email: ' check@example.invalid ',
          password: 'Invalid123!',
        );
        expect(result.success, isFalse);
        expect(result.message, 'HTTP $status');
      }
    },
  );

  test('transport failures and malformed responses are distinct', () async {
    final offline = AuthService(
      client: MockClient((_) async {
        throw http.ClientException('Connection refused');
      }),
    );
    final malformed = AuthService(
      client: MockClient(
        (_) async => http.Response('<html>Server error</html>', 500),
      ),
    );
    final offlineResult = await offline.login(email: 'a@b.test', password: 'x');
    final malformedResult = await malformed.login(
      email: 'a@b.test',
      password: 'x',
    );
    expect(offlineResult.message, contains('Không thể kết nối'));
    expect(malformedResult.message, contains('không hợp lệ'));
  });

  test(
    'restoreUser refreshes an expired session before returning its user',
    () async {
      final expired = DateTime.now().toUtc().subtract(
        const Duration(minutes: 1),
      );
      await SessionStore.save({
        'accessToken': 'expired-access-token',
        'refreshToken': 'old-refresh-token',
        'expiresAt': expired.toIso8601String(),
        'user': {
          'id': 'moderator-id',
          'email': 'moderator@example.invalid',
          'firstName': 'Minh',
          'lastName': 'Moderator',
          'roles': ['moderator'],
        },
      });
      final client = ApiClient(
        client: MockClient((request) async {
          expect(request.method, 'POST');
          expect(request.url.path, '/api/Auth/refresh');
          expect(jsonDecode(request.body), {
            'accessToken': 'expired-access-token',
            'refreshToken': 'old-refresh-token',
          });
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'accessToken': 'fresh-access-token',
                'refreshToken': 'fresh-refresh-token',
                'expiresAt': DateTime.now()
                    .toUtc()
                    .add(const Duration(hours: 1))
                    .toIso8601String(),
                'user': {
                  'id': 'moderator-id',
                  'email': 'moderator@example.invalid',
                  'firstName': 'Minh',
                  'lastName': 'Moderator',
                  'roles': ['moderator'],
                },
              },
            }),
            200,
          );
        }),
      );

      final user = await AuthService(apiClient: client).restoreUser();

      expect(user, isNotNull);
      expect(user!.hasRole('moderator'), isTrue);
      expect((await SessionStore.read())?['accessToken'], 'fresh-access-token');
    },
  );

  test(
    'restoreUser clears an expired session when its refresh is rejected',
    () async {
      await SessionStore.save({
        'accessToken': 'expired-access-token',
        'refreshToken': 'revoked-refresh-token',
        'expiresAt': DateTime.now()
            .toUtc()
            .subtract(const Duration(minutes: 1))
            .toIso8601String(),
        'user': {
          'id': 'moderator-id',
          'email': 'moderator@example.invalid',
          'firstName': 'Minh',
          'lastName': 'Moderator',
          'roles': ['moderator'],
        },
      });
      final client = ApiClient(
        client: MockClient(
          (_) async => http.Response(
            jsonEncode({'success': false, 'message': 'Session expired'}),
            401,
          ),
        ),
      );

      final user = await AuthService(apiClient: client).restoreUser();

      expect(user, isNull);
      expect(await SessionStore.read(), isNull);
    },
  );

  test(
    'malformed refresh responses do not crash or erase the session',
    () async {
      for (final response in [
        http.Response('', 200),
        http.Response('<html>Bad Request</html>', 400),
        http.Response('{"success":true,"data":null}', 200),
      ]) {
        SharedPreferences.setMockInitialValues({});
        await SessionStore.save({
          'accessToken': 'expired-access-token',
          'refreshToken': 'still-available-refresh-token',
          'expiresAt': DateTime.now()
              .toUtc()
              .subtract(const Duration(minutes: 1))
              .toIso8601String(),
          'user': {
            'id': 'moderator-id',
            'email': 'moderator@example.invalid',
            'firstName': 'Minh',
            'lastName': 'Moderator',
            'roles': ['moderator'],
          },
        });
        final client = ApiClient(client: MockClient((_) async => response));

        expect(await AuthService(apiClient: client).restoreUser(), isNull);
        expect(
          (await SessionStore.read())?['accessToken'],
          'expired-access-token',
        );
      }
    },
  );

  test('network failure during refresh returns a controlled error', () async {
    await SessionStore.save({
      'accessToken': 'expired-access-token',
      'refreshToken': 'still-available-refresh-token',
    });
    final client = ApiClient(
      client: MockClient((_) async => throw http.ClientException('offline')),
    );

    await expectLater(
      client.refreshSession(),
      throwsA(
        isA<ApiException>().having(
          (error) => error.message,
          'message',
          contains('Không thể kết nối'),
        ),
      ),
    );
    expect((await SessionStore.read())?['accessToken'], 'expired-access-token');
  });
}
