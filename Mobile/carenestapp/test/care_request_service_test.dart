import 'dart:convert';

import 'package:carenestapp/core/network/session_store.dart';
import 'package:carenestapp/features/jobs/data/care_request_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('loads a smaller first page of jobs by default', () async {
    SharedPreferences.setMockInitialValues({});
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
    'loads public jobs without requiring an authenticated request',
    () async {
      SharedPreferences.setMockInitialValues({});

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
}
