import 'dart:convert';

import 'package:carenestapp/features/auth/models/authenticated_user.dart';
import 'package:carenestapp/shared/widgets/carenest_account_trigger.dart';
import 'package:carenestapp/shared/widgets/site_chrome.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('mobile header keeps both shortcuts without overflowing', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'auth_session': jsonEncode({
        'accessToken': 'test',
        'refreshToken': 'test',
        'user': {
          'id': 'caregiver-1',
          'email': 'caregiver@example.test',
          'firstName': 'Caregiver',
          'lastName': 'Test',
          'roles': ['caregiver'],
        },
      }),
    });
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const user = AuthenticatedUser(
      id: 'caregiver-1',
      email: 'caregiver@example.test',
      firstName: 'Caregiver',
      lastName: 'Test',
      roles: {'caregiver'},
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          appBar: PreferredSize(
            preferredSize: const Size.fromHeight(76),
            child: CareNestSiteHeader(
              onBack: () {},
              trailing: const CareNestAccountTrigger(user: user),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byTooltip('Tin nhắn'), findsOneWidget);
    expect(find.byTooltip('Thông báo'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
