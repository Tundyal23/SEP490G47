import 'dart:convert';

import 'package:carenestapp/core/network/api_client.dart';
import 'package:carenestapp/core/network/session_store.dart';
import 'package:carenestapp/features/auth/models/authenticated_user.dart';
import 'package:carenestapp/features/contact_requests/data/contact_request_service.dart';
import 'package:carenestapp/features/contact_requests/presentation/contact_requests_page.dart';
import 'package:carenestapp/shared/widgets/site_chrome.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('contact requests keep the footer after the scrollable cards', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await SessionStore.save({'accessToken': 'test', 'refreshToken': 'test'});
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    Map<String, dynamic> item(int index) => {
      'id': 'request-$index',
      'status': 1,
      'statusLabel': 'Đã chấp nhận',
      'createdAt': '2026-11-17T00:00:00Z',
      'canCancel': false,
      'canRespond': false,
      'family': {'userId': 'family-$index', 'fullName': 'Family $index'},
      'caregiver': {'userId': 'caregiver-1', 'fullName': 'Caregiver'},
    };
    final service = ContactRequestService(
      client: ApiClient(
        client: MockClient(
          (_) async => http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'items': [item(1), item(2)],
                'total': 2,
                'page': 1,
                'pageSize': 50,
              },
            }),
            200,
            headers: {'content-type': 'application/json'},
          ),
        ),
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: ContactRequestsPage(
          user: const AuthenticatedUser(
            id: 'caregiver-1',
            email: 'caregiver@example.test',
            firstName: 'Caregiver',
            lastName: 'Test',
            roles: {'caregiver'},
          ),
          service: service,
        ),
      ),
    );
    await tester.pumpAndSettle();

    final footer = find.byType(CareNestSiteFooter);
    expect(
      find.ancestor(of: footer, matching: find.byType(CustomScrollView)),
      findsOneWidget,
    );
    await tester.ensureVisible(footer);
    await tester.pumpAndSettle();

    final lastCard = find.byKey(
      const ValueKey('contact-request-card-request-2'),
    );
    expect(
      tester.getRect(footer).top - tester.getRect(lastCard).bottom,
      greaterThanOrEqualTo(48),
    );
    expect(tester.takeException(), isNull);
  });
}
