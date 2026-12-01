import 'dart:convert';

import 'package:carenestapp/features/caregivers/data/caregiver_discovery_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('loads twelve caregiver profiles on the first request', () async {
    SharedPreferences.setMockInitialValues({});
    Uri? requestedUri;
    final service = CaregiverDiscoveryService(
      client: MockClient((request) async {
        requestedUri = request.url;
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {'items': [], 'page': 1, 'pageSize': 12, 'totalCount': 0},
          }),
          200,
        );
      }),
    );

    await service.search();

    expect(requestedUri?.queryParameters['page'], '1');
    expect(requestedUri?.queryParameters['pageSize'], '12');
    service.dispose();
  });

  test('forwards an explicit city filter for caregiver discovery', () async {
    SharedPreferences.setMockInitialValues({});
    Uri? requestedUri;
    final service = CaregiverDiscoveryService(
      client: MockClient((request) async {
        requestedUri = request.url;
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {'items': [], 'page': 1, 'pageSize': 12, 'totalCount': 0},
          }),
          200,
        );
      }),
    );

    await service.search(city: 'Hồ Chí Minh');

    expect(requestedUri?.queryParameters['city'], 'Hồ Chí Minh');
    service.dispose();
  });
}
