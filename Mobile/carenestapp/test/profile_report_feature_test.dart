import 'dart:convert';

import 'package:carenestapp/core/network/api_client.dart';
import 'package:carenestapp/core/network/session_store.dart';
import 'package:carenestapp/features/home/data/profile_service.dart';
import 'package:carenestapp/features/home/presentation/screen/profile_screen.dart';
import 'package:carenestapp/features/reports/data/profile_report_service.dart';
import 'package:carenestapp/features/reports/presentation/profile_report_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

http.Response ok(Object data) => http.Response(
  jsonEncode({'success': true, 'data': data}),
  200,
  headers: {'content-type': 'application/json'},
);

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await SessionStore.save({
      'accessToken': 'test-token',
      'refreshToken': 'test-refresh',
      'user': {
        'id': 'caregiver-1',
        'email': 'caregiver@example.test',
        'firstName': 'Caregiver',
        'lastName': 'Test',
        'roles': ['Caregiver'],
      },
    });
  });

  test(
    'profile report sends JSON without attachments and multipart with files',
    () async {
      final requests = <http.Request>[];
      final service = ProfileReportService(
        client: ApiClient(
          client: MockClient((request) async {
            requests.add(request);
            return ok({'reportId': 'report-1'});
          }),
        ),
      );

      await service.submit(
        targetUserId: 'family-1',
        reason: '  Nội dung không phù hợp  ',
        evidence: '  Mô tả thêm  ',
      );
      await service.submit(
        targetUserId: 'family-1',
        reason: 'Có bằng chứng',
        files: const [
          ApiFile(
            bytes: [0x89, 0x50],
            filename: 'one.png',
            mimeType: 'image/png',
          ),
          ApiFile(
            bytes: [0xff, 0xd8],
            filename: 'two.jpg',
            mimeType: 'image/jpeg',
          ),
        ],
      );

      expect(requests[0].url.path, endsWith('/reports/profiles/family-1'));
      expect(jsonDecode(requests[0].body), {
        'reason': 'Nội dung không phù hợp',
        'evidence': 'Mô tả thêm',
      });
      expect(
        requests[1].url.path,
        endsWith('/reports/profiles/family-1/with-media'),
      );
      expect(
        requests[1].headers['content-type'],
        startsWith('multipart/form-data'),
      );
      expect(requests[1].headers['authorization'], 'Bearer test-token');
      final body = utf8.decode(requests[1].bodyBytes, allowMalformed: true);
      expect(body, contains('name="Reason"'));
      expect(body, contains('name="Files"; filename="one.png"'));
      expect(body, contains('name="Files"; filename="two.jpg"'));
    },
  );

  testWidgets(
    'public profile can be reported without replacing other actions',
    (tester) async {
      tester.view.physicalSize = const Size(320, 850);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final requests = <http.Request>[];
      final reportService = ProfileReportService(
        client: ApiClient(
          client: MockClient((request) async {
            requests.add(request);
            return ok({'reportId': 'report-1'});
          }),
        ),
      );
      final profileService = ProfileService(
        client: MockClient(
          (request) async => ok({
            'userId': 'family-1',
            'firstName': 'Family',
            'lastName': 'Test',
          }),
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: ProfileScreen(
            fullName: 'Family Test',
            email: '',
            role: 'Family',
            readOnly: true,
            initialProfileData: const {
              'userId': 'family-1',
              'firstName': 'Family',
              'lastName': 'Test',
            },
            profileService: profileService,
            reportService: reportService,
            headerAction: TextButton(
              onPressed: () {},
              child: const Text('Nhắn tin'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Nhắn tin'), findsOneWidget);
      expect(find.text('Báo cáo hồ sơ'), findsOneWidget);
      await tester.tap(find.text('Báo cáo hồ sơ'));
      await tester.pumpAndSettle();
      final dialog = find.byType(ProfileReportDialog);
      expect(dialog, findsOneWidget);
      await tester.enterText(
        find.descendant(of: dialog, matching: find.byType(TextFormField)).first,
        'Thông tin hồ sơ không đúng',
      );
      await tester.tap(find.text('Gửi báo cáo'));
      await tester.pumpAndSettle();

      expect(requests.single.url.path, endsWith('/reports/profiles/family-1'));
      expect(
        find.text('Báo cáo hồ sơ đã được gửi thành công.'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('report action is hidden on the viewer own profile', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ProfileScreen(
          fullName: 'Caregiver Test',
          email: '',
          role: 'Caregiver',
          readOnly: true,
          initialProfileData: const {'userId': 'caregiver-1'},
          profileService: ProfileService(
            client: MockClient(
              (request) async => ok({'userId': 'caregiver-1'}),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Báo cáo hồ sơ'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 10));
  });
}
