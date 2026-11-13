import 'dart:convert';

import 'package:carenestapp/core/network/session_store.dart';
import 'package:carenestapp/core/theme/app_theme.dart';
import 'package:carenestapp/features/auth/models/authenticated_user.dart';
import 'package:carenestapp/features/home/data/profile_service.dart';
import 'package:carenestapp/features/home/presentation/home_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _caregiver = AuthenticatedUser(
  id: 'caregiver-user',
  email: 'caregiver@example.com',
  firstName: 'Tuấn',
  lastName: 'Nguyễn',
  roles: {'caregiver'},
);

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await SessionStore.save({
      'accessToken': 'token',
      'refreshToken': 'refresh-token',
      'user': {
        'id': _caregiver.id,
        'email': _caregiver.email,
        'firstName': _caregiver.firstName,
        'lastName': _caregiver.lastName,
        'roles': ['Caregiver'],
      },
    });
  });

  testWidgets('shows the reminder for an unverified caregiver', (tester) async {
    await tester.pumpWidget(
      _app(
        ProfileService(
          client: MockClient(
            (_) async => _response({
              'success': true,
              'data': {
                'verificationStatusCode': 0,
                'hasHealthCertificate': false,
              },
            }),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('CHƯA HOÀN TẤT XÁC MINH'), findsOneWidget);
    expect(find.text('Xác minh hồ sơ ngay'), findsOneWidget);
  });

  testWidgets('does not show the reminder after verification is complete', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        ProfileService(
          client: MockClient(
            (_) async => _response({
              'success': true,
              'data': {
                'verificationStatusCode': 2,
                'hasHealthCertificate': true,
              },
            }),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('CHƯA HOÀN TẤT XÁC MINH'), findsNothing);
  });

  testWidgets('does not show the reminder after the user has logged out', (
    tester,
  ) async {
    await SessionStore.clear();
    await tester.pumpWidget(
      _app(
        ProfileService(
          client: MockClient(
            (_) async => _response({
              'success': true,
              'data': {
                'verificationStatusCode': 0,
                'hasHealthCertificate': false,
              },
            }),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('CHƯA HOÀN TẤT XÁC MINH'), findsNothing);
  });

  testWidgets('shows the reminder only once in the same login session', (
    tester,
  ) async {
    final service = ProfileService(
      client: MockClient(
        (_) async => _response({
          'success': true,
          'data': {'verificationStatusCode': 0, 'hasHealthCertificate': false},
        }),
      ),
    );

    await tester.pumpWidget(_app(service));
    await tester.pumpAndSettle();
    expect(find.text('CHƯA HOÀN TẤT XÁC MINH'), findsOneWidget);

    await tester.tap(find.byTooltip('Đóng'));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await tester.pumpWidget(_app(service));
    await tester.pumpAndSettle();

    expect(find.text('CHƯA HOÀN TẤT XÁC MINH'), findsNothing);
  });

  testWidgets('does not block the jobs tab after the reminder is dismissed', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      _app(
        ProfileService(
          client: MockClient(
            (_) async => _response({
              'success': true,
              'data': {
                'verificationStatusCode': 0,
                'hasHealthCertificate': false,
              },
            }),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Đóng'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tìm công việc').first);
    await tester.pumpAndSettle();

    expect(find.text('Màn hình tìm công việc'), findsOneWidget);
    expect(find.text('CHƯA HOÀN TẤT XÁC MINH'), findsNothing);
  });
}

Widget _app(ProfileService service) => MaterialApp(
  theme: AppTheme.light,
  home: HomePage(user: _caregiver, profileService: service),
  routes: {
    '/jobs': (_) => const Scaffold(body: Text('Màn hình tìm công việc')),
  },
);

http.Response _response(Map<String, dynamic> body) => http.Response(
  jsonEncode(body),
  200,
  headers: const {'content-type': 'application/json; charset=utf-8'},
);
