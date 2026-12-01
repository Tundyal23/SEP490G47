import 'dart:convert';

import 'package:carenestapp/core/network/session_store.dart';
import 'package:carenestapp/features/jobs/data/care_request_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('loads a smaller first page of jobs by default', () async {
    await SessionStore.save({
      'accessToken': 'test-access-token',
      'refreshToken': 'test-refresh-token',
    });

    Uri? requestedUri;
    final service = CareRequestService(
      client: MockClient((request) async {
        requestedUri = request.url;
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'items': [],
              'page': 1,
              'pageSize': 20,
              'totalCount': 0,
              'totalPages': 0,
            },
          }),
          200,
        );
      }),
    );

    await service.discover();

    expect(requestedUri?.queryParameters['pageSize'], '20');
    service.dispose();
  });

  test(
    'keeps the verification reason on a job that cannot be applied to',
    () async {
      await SessionStore.save({
        'accessToken': 'test-access-token',
        'refreshToken': 'test-refresh-token',
      });
      final service = CareRequestService(
        client: MockClient(
          (_) async => http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'items': [
                  {
                    'id': 'job-1',
                    'title': 'Chăm sóc tại nhà',
                    'canApply': false,
                    'applyBlockReason': 'Bạn cần có chứng chỉ đã được duyệt.',
                  },
                ],
                'page': 1,
                'pageSize': 20,
                'totalCount': 1,
                'totalPages': 1,
              },
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          ),
        ),
      );

      final result = await service.discover();
      final item = result.items.single;
      expect(item.canApply, isFalse);
      expect(item.applyBlockReason, contains('chứng chỉ'));
      expect(
        item.copyWith(isFavorite: true).applyBlockReason,
        item.applyBlockReason,
      );
      service.dispose();
    },
  );

  test(
    'loads public jobs without requiring an authenticated request',
    () async {
      Uri? requestedUri;
      String? authorization;
      final service = CareRequestService(
        client: MockClient((request) async {
          requestedUri = request.url;
          authorization = request.headers['authorization'];
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'items': [],
                'page': 1,
                'pageSize': 20,
                'totalCount': 0,
                'totalPages': 0,
              },
            }),
            200,
          );
        }),
      );

      await service.discoverPublic();

      expect(requestedUri?.path, '/api/care-requests/public');
      expect(requestedUri?.queryParameters['pageSize'], '20');
      expect(authorization, isNull);
      service.dispose();
    },
  );

  test('public job discovery sends a city filter', () async {
    Uri? requestedUri;
    final service = CareRequestService(
      client: MockClient((request) async {
        requestedUri = request.url;
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'items': [],
              'page': 1,
              'pageSize': 20,
              'totalCount': 0,
              'totalPages': 0,
            },
          }),
          200,
        );
      }),
    );

    await service.discoverPublic(city: 'Hồ Chí Minh');

    expect(requestedUri?.path, '/api/care-requests/public');
    expect(requestedUri?.queryParameters['city'], 'Hồ Chí Minh');
    expect(requestedUri?.queryParameters.containsKey('search'), isFalse);
    service.dispose();
  });
}
