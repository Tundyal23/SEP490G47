import 'dart:convert';

import 'package:carenestapp/core/network/api_client.dart';
import 'package:carenestapp/core/network/session_store.dart';
import 'package:carenestapp/features/notifications/data/notification_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'loads paged notifications and persists read actions through API',
    () async {
      SharedPreferences.setMockInitialValues({});
      await SessionStore.save({
        'accessToken': 'test-access-token',
        'refreshToken': 'test-refresh-token',
      });

      final requests = <http.Request>[];
      final notification = {
        'id': '11111111-1111-1111-1111-111111111111',
        'title': 'Nhiệm vụ mới',
        'content': 'Bắt đầu lúc 09:00',
        'type': 100,
        'typeLabel': 'Nhiệm vụ chăm sóc',
        'isRead': false,
        'createdAt': '2026-11-12T02:00:00Z',
      };
      final client = ApiClient(
        client: MockClient((request) async {
          requests.add(request);
          expect(request.headers['Authorization'], 'Bearer test-access-token');
          final path = request.url.path;
          if (path.endsWith('/notifications/me')) {
            expect(request.url.queryParameters, {
              'page': '2',
              'pageSize': '25',
            });
            return http.Response(
              jsonEncode({
                'success': true,
                'data': [notification],
              }),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          }
          if (path.endsWith('/notifications/unread-count')) {
            return http.Response(
              jsonEncode({
                'success': true,
                'data': {'unreadCount': 73},
              }),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          }
          if (path.endsWith('/mark-read')) {
            return http.Response(
              jsonEncode({
                'success': true,
                'data': {...notification, 'isRead': true},
              }),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          }
          if (path.endsWith('/notifications/mark-all-read')) {
            return http.Response(
              jsonEncode({
                'success': true,
                'data': {'affected': 72},
              }),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          }
          throw StateError('Unexpected endpoint: ${request.url}');
        }),
      );
      final service = NotificationService(client: client);

      final items = await service.getNotifications(page: 2, pageSize: 25);
      expect(items.single.title, 'Nhiệm vụ mới');
      expect(items.single.isRead, isFalse);
      expect(await service.getUnreadCount(), 73);
      expect((await service.markRead(items.single.id)).isRead, isTrue);
      await service.markAllRead();
      expect(requests.map((request) => request.method), [
        'GET',
        'GET',
        'POST',
        'POST',
      ]);
    },
  );
}
