import 'caregiver_fixtures.dart';

import 'dart:async';
import 'dart:convert';

import 'package:carenestapp/core/network/api_client.dart';
import 'package:carenestapp/core/network/session_store.dart';
import 'package:carenestapp/core/theme/app_theme.dart';
import 'package:carenestapp/features/auth/presentation/role_selection_screen.dart';
import 'package:carenestapp/features/auth/presentation/session_gate.dart';
import 'package:carenestapp/features/profile/presentation/profile_edit_screen.dart';
import 'package:carenestapp/features/profile/data/profile_service.dart';
import 'package:carenestapp/features/profile/presentation/profile_completeness_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

http.Response jsonResponse(Object? data, int status) => http.Response(
  jsonEncode(data),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);
http.Response ok(Object? data) =>
    jsonResponse({'success': true, 'data': data}, 200);
Map<String, dynamic> credentials(String token) => {
  'accessToken': token,
  'refreshToken': 'refresh-$token',
  'user': {
    'roles': ['Family'],
  },
};
Map<String, dynamic> completion({int percentage = 30}) => {
  'percentage': percentage,
  'isComplete': percentage == 100,
  'role': 'Family',
  'profile': {
    'firstName': 'An',
    'lastName': 'Nguyen',
    'email': 'an@example.com',
    'phoneNumber': '0912345678',
    'dateOfBirth': '1980-01-01',
    'gender': 0,
    'city': 'Thành phố Hà Nội',
    'district': 'Quận Ba Đình',
    'familyDescription': 'Gia đình cần hỗ trợ chăm sóc',
    'numberOfElders': 1,
  },
  'sections': [
    for (final key in ['personal', 'address', 'profile'])
      {
        'key': key,
        'title': {
          'personal': 'Thông tin cá nhân',
          'address': 'Thông tin địa chỉ',
          'profile': 'Hồ sơ theo vai trò',
        }[key],
        'isComplete': percentage == 100 || key == 'personal',
        'missingFields': percentage == 100 || key == 'personal'
            ? <String>[]
            : ['Cần bổ sung'],
      },
  ],
};
Widget app(Widget child) => MaterialApp(theme: AppTheme.light, home: child);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  testWidgets('personal edits preserve caregiver professional data', (
    tester,
  ) async {
    await SessionStore.save(credentials('old'));
    Map<String, dynamic>? saved;
    final profile = <String, dynamic>{
      ...caregiverProfile(),
      'dateOfBirth': '1980-01-01',
      'gender': 0,
      'bio': 'Experienced caregiver',
      'yearsOfExperience': 5,
      'educationLevel': 1,
      'expectedSalaryMin': 8000000,
      'expectedSalaryMax': 10000000,
      'maxTravelDistance': 10,
    };
    final service = ProfileService(
      client: ApiClient(
        client: MockClient((request) async {
          if (request.method == 'PUT') {
            if (request.url.path.endsWith('/Profile')) {
              saved = Map<String, dynamic>.from(
                jsonDecode(request.body) as Map,
              );
            }
            return ok({});
          }
          if (request.url.path.endsWith('/Onboarding/skills')) {
            return ok(caregiverSkills);
          }
          if (request.url.path.endsWith('/Onboarding/caregiver/options')) {
            return ok(caregiverOptions);
          }
          if (request.url.path.endsWith('/address/location-tree')) {
            return ok(caregiverLocations);
          }
          return ok(profile);
        }),
      ),
    );
    await tester.pumpWidget(
      app(ProfileEditScreen(role: 'Caregiver', service: service)),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Lưu và thoát'),
      200,
      scrollable: find
          .descendant(
            of: find.byType(ProfileEditScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.tap(find.text('Lưu và thoát'));
    await tester.pumpAndSettle();
    expect(saved!['bio'], 'Experienced caregiver');
    expect(saved!['expectedSalaryMin'], 8000000);
    expect(saved!['yearsOfExperience'], 5);
  });
  for (final role in ['Family', 'Caregiver']) {
    testWidgets('$role selection stores new JWT and opens correct onboarding', (
      tester,
    ) async {
      await SessionStore.save(credentials('old'));
      final client = ApiClient(
        client: MockClient((request) async {
          if (request.url.path.endsWith('/Auth/set-role')) {
            return ok(credentials('selected'));
          }
          expect(request.headers['Authorization'], 'Bearer selected');
          if (request.url.path.endsWith('/Onboarding/status')) {
            return ok({'requiresOnboarding': true});
          }
          if (request.url.path.endsWith('/Onboarding/skills')) {
            return ok(caregiverSkills);
          }
          if (request.url.path.endsWith('/Onboarding/caregiver/options')) {
            return ok(caregiverOptions);
          }
          if (request.url.path.endsWith('/address/location-tree')) {
            return ok(caregiverLocations);
          }
          return ok({
            'firstName': 'An',
            'lastName': 'Nguyen',
            'roles': [role],
          });
        }),
      );
      await tester.pumpWidget(app(RoleSelectionScreen(client: client)));
      await tester.tap(
        find.text(role == 'Family' ? 'Gia đình' : 'Người chăm sóc'),
      );
      await tester.pump();
      await tester.tap(find.text('Tiếp tục'));
      await tester.pumpAndSettle();
      expect(find.byType(ProfileEditScreen), findsOneWidget);
      expect(
        tester.widget<ProfileEditScreen>(find.byType(ProfileEditScreen)).role,
        role,
      );
      expect((await SessionStore.read())!['accessToken'], 'selected');
    });
  }
  testWidgets('app restart restores role and resumes onboarding', (
    tester,
  ) async {
    await SessionStore.save(credentials('restored'));
    final client = ApiClient(
      client: MockClient(
        (request) async => request.url.path.endsWith('/Onboarding/status')
            ? ok({'requiresOnboarding': true})
            : ok({
                'firstName': 'An',
                'lastName': 'Nguyen',
                'roles': ['Family'],
              }),
      ),
    );
    await tester.pumpWidget(app(SessionGate(client: client)));
    await tester.pumpAndSettle();
    expect(find.byType(ProfileEditScreen), findsOneWidget);
    expect(find.byType(RoleSelectionScreen), findsNothing);
  });
  testWidgets(
    'returning from profile editor reloads authoritative completeness',
    (tester) async {
      await SessionStore.save(credentials('old'));
      var updated = false;
      final service = ProfileService(
        client: ApiClient(
          client: MockClient((request) async {
            if (request.url.path.endsWith('/Profile/completeness')) {
              return ok(completion(percentage: updated ? 100 : 30));
            }
            if (request.url.path.endsWith('/address/location-tree')) {
              return ok([
                {
                  'name': 'Thành phố Hà Nội',
                  'districts': [
                    {'name': 'Quận Ba Đình', 'wards': []},
                  ],
                },
              ]);
            }
            if (request.method == 'PUT') {
              updated = true;
              return ok({});
            }
            return ok(completion()['profile']);
          }),
        ),
      );
      await tester.pumpWidget(app(ProfileCompletenessScreen(service: service)));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Thông tin cá nhân'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Tiếp tục'),
        200,
        scrollable: find
            .descendant(
              of: find.byType(ProfileEditScreen),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.tap(find.text('Tiếp tục'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Hoàn thành'),
        200,
        scrollable: find
            .descendant(
              of: find.byType(ProfileEditScreen),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.tap(find.text('Hoàn thành'));
      await tester.pumpAndSettle();
      expect(updated, isTrue);
      expect(find.text('100% hồ sơ đã hoàn thành'), findsOneWidget);
    },
  );
  test('legacy credentials are restored and updated as one session', () async {
    SharedPreferences.setMockInitialValues({
      'access_token': 'legacy',
      'refresh_token': 'legacy-refresh',
    });
    expect((await SessionStore.read())!['accessToken'], 'legacy');
    await SessionStore.save(credentials('new'));
    expect((await SessionStore.read())!['accessToken'], 'new');
    expect(
      (await SharedPreferences.getInstance()).getString('access_token'),
      isNull,
    );
  });
  test('expired access token rotates credentials before retry', () async {
    await SessionStore.save(credentials('old'));
    var refreshes = 0;
    final client = ApiClient(
      client: MockClient((request) async {
        if (request.url.path.endsWith('/Auth/refresh')) {
          refreshes++;
          return ok(credentials('new'));
        }
        return request.headers['Authorization'] == 'Bearer old'
            ? http.Response('{}', 401)
            : ok({'value': 42});
      }),
    );
    expect((await client.request('GET', '/Profile'))['value'], 42);
    expect(refreshes, 1);
    expect((await SessionStore.read())!['accessToken'], 'new');
  });
  test('parallel unauthorized requests share refresh', () async {
    await SessionStore.save(credentials('old'));
    var refreshes = 0;
    final client = ApiClient(
      client: MockClient((request) async {
        if (request.url.path.endsWith('/Auth/refresh')) {
          refreshes++;
          await Future<void>.delayed(const Duration(milliseconds: 20));
          return ok(credentials('new'));
        }
        return request.headers['Authorization'] == 'Bearer old'
            ? http.Response('{}', 401)
            : ok({});
      }),
    );
    await Future.wait([
      client.request('GET', '/Profile'),
      client.request('GET', '/Onboarding/status'),
    ]);
    expect(refreshes, 1);
  });
  test('rejected refresh clears the session', () async {
    await SessionStore.save(credentials('old'));
    final client = ApiClient(
      client: MockClient((_) async => http.Response('{}', 401)),
    );
    await expectLater(
      client.request('GET', '/Profile'),
      throwsA(
        isA<ApiException>().having((e) => e.unauthorized, 'unauthorized', true),
      ),
    );
    expect(await SessionStore.read(), isNull);
  });
  test('network errors and validation errors retain credentials', () async {
    await SessionStore.save(credentials('old'));
    for (final response in [
      () async => throw http.ClientException('offline'),
      () async => http.Response(
        jsonEncode({
          'errors': {
            'Role': ['Invalid role'],
          },
        }),
        400,
      ),
      () async => throw TimeoutException('timeout'),
    ]) {
      final client = ApiClient(client: MockClient((_) => response()));
      await expectLater(
        client.request('GET', '/Profile'),
        throwsA(isA<ApiException>()),
      );
      expect(await SessionStore.read(), isNotNull);
    }
  });
  testWidgets(
    'role screen validates selection and allows exactly one selected card',
    (tester) async {
      await tester.pumpWidget(app(const RoleSelectionScreen()));
      await tester.tap(find.text('Tiếp tục'));
      await tester.pump();
      expect(
        find.text('Vui lòng chọn vai trò Family hoặc Caregiver để tiếp tục.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Gia đình'));
      await tester.pump();
      expect(find.byIcon(Icons.radio_button_checked), findsOneWidget);
      await tester.tap(find.text('Người chăm sóc'));
      await tester.pump();
      expect(find.byIcon(Icons.radio_button_checked), findsOneWidget);
    },
  );
  testWidgets(
    'role submission blocks duplicate requests and displays API errors',
    (tester) async {
      await SessionStore.save(credentials('old'));
      final pending = Completer<http.Response>();
      var calls = 0;
      final client = ApiClient(
        client: MockClient((request) {
          calls++;
          expect(jsonDecode(request.body)['role'], 'Caregiver');
          return pending.future;
        }),
      );
      await tester.pumpWidget(app(RoleSelectionScreen(client: client)));
      await tester.tap(find.text('Người chăm sóc'));
      await tester.pump();
      await tester.tap(find.text('Tiếp tục'));
      await tester.pump();
      final button = tester.widget<FilledButton>(find.byType(FilledButton));
      expect(button.onPressed, isNull);
      await tester.pump();
      expect(calls, 1);
      pending.complete(
        jsonResponse({
          'success': false,
          'message': 'Vai trò đã được gán.',
        }, 400),
      );
      await tester.pumpAndSettle();
      expect(find.text('Vai trò đã được gán.'), findsOneWidget);
    },
  );
  testWidgets('completeness loads real summary and section statuses', (
    tester,
  ) async {
    await SessionStore.save(credentials('old'));
    final pending = Completer<http.Response>();
    final service = ProfileService(
      client: ApiClient(client: MockClient((_) => pending.future)),
    );
    await tester.pumpWidget(app(ProfileCompletenessScreen(service: service)));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    pending.complete(ok(completion()));
    await tester.pumpAndSettle();
    expect(find.text('30% hồ sơ đã hoàn thành'), findsOneWidget);
    expect(find.text('An Nguyen'), findsOneWidget);
    expect(find.text('an@example.com'), findsOneWidget);
    expect(find.text('0912345678'), findsOneWidget);
    expect(
      tester
          .widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator))
          .value,
      .3,
    );
    expect(find.text('Thông tin cá nhân'), findsOneWidget);
    expect(find.text('Thông tin địa chỉ'), findsOneWidget);
    expect(find.text('Hồ sơ theo vai trò'), findsOneWidget);
  });
  testWidgets('complete profile hides missing reminders', (tester) async {
    await SessionStore.save(credentials('old'));
    final service = ProfileService(
      client: ApiClient(
        client: MockClient((_) async => ok(completion(percentage: 100))),
      ),
    );
    await tester.pumpWidget(app(ProfileCompletenessScreen(service: service)));
    await tester.pumpAndSettle();
    expect(find.text('100% hồ sơ đã hoàn thành'), findsOneWidget);
    expect(find.textContaining('Còn thiếu:'), findsNothing);
    expect(find.text('Cập nhật hồ sơ'), findsOneWidget);
  });
  testWidgets(
    'failed completeness request offers retry without fabricated percentage',
    (tester) async {
      await SessionStore.save(credentials('old'));
      var attempts = 0;
      final service = ProfileService(
        client: ApiClient(
          client: MockClient((_) async {
            attempts++;
            return attempts == 1
                ? jsonResponse({'message': 'Tải thất bại'}, 500)
                : ok(completion());
          }),
        ),
      );
      await tester.pumpWidget(app(ProfileCompletenessScreen(service: service)));
      await tester.pumpAndSettle();
      expect(find.byType(LinearProgressIndicator), findsNothing);
      await tester.tap(find.text('Thử lại'));
      await tester.pumpAndSettle();
      expect(find.text('30% hồ sơ đã hoàn thành'), findsOneWidget);
    },
  );
  testWidgets('caregiver restart resumes the first missing server step', (
    tester,
  ) async {
    await SessionStore.save(credentials('restored'));
    final client = ApiClient(
      client: MockClient((request) async {
        if (request.url.path.endsWith('/Onboarding/status')) {
          return ok({
            'requiresOnboarding': true,
            'nextStep': 'CaregiverSkills',
          });
        }
        if (request.url.path.endsWith('/caregiver/options')) {
          return ok(caregiverOptions);
        }
        if (request.url.path.endsWith('/Onboarding/skills')) {
          return ok(caregiverSkills);
        }
        if (request.url.path.endsWith('/location-tree')) {
          return ok(caregiverLocations);
        }
        return ok(caregiverProfile());
      }),
    );
    await tester.pumpWidget(app(SessionGate(client: client)));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<ProfileEditScreen>(find.byType(ProfileEditScreen))
          .initialSection,
      'skills',
    );
    expect(find.text('Kỹ năng chăm sóc người cao tuổi'), findsOneWidget);
  });
}
