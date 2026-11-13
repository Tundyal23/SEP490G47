import 'dart:io';
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:carenestapp/core/network/session_store.dart';

import 'dart:convert';

import 'package:carenestapp/core/network/api_client.dart';
import 'package:carenestapp/core/theme/app_theme.dart';
import 'package:carenestapp/features/profile/data/profile_service.dart';
import 'package:carenestapp/features/profile/models/caregiver_onboarding.dart';
import 'package:carenestapp/features/profile/presentation/caregiver_profile_form.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'caregiver_fixtures.dart';

http.Response ok(Object? data) => http.Response(
  jsonEncode({'success': true, 'data': data}),
  200,
  headers: {'content-type': 'application/json; charset=utf-8'},
);
void main() {
  setUpAll(() async {
    await (FontLoader('Lato')
          ..addFont(rootBundle.load('assets/fonts/Lato-Regular.ttf'))
          ..addFont(rootBundle.load('assets/fonts/Lato-Bold.ttf')))
        .load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
    for (final path in [
      'C:/Windows/Fonts/arial.ttf',
      '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',
      '/System/Library/Fonts/Supplemental/Arial.ttf',
    ]) {
      if (await File(path).exists()) {
        final bytes = await File(path).readAsBytes();
        await (FontLoader(
          'Arial',
        )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
        break;
      }
    }
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));
  test('quick templates and Sunday mapping survive restore', () {
    final s = WeeklyAvailability();
    s.apply(ScheduleTemplate.business);
    expect(s.selected.length, 10);
    expect(s.contains(0, 0), false);
    s.apply(ScheduleTemplate.weekends);
    expect(s.selected.length, 8);
    expect(s.toRequest().first['dayOfWeek'], 0);
    expect(s.toRequest().first['night'], true);
    s.toggle(0, 3);
    expect(s.template, ScheduleTemplate.custom);
    expect(s.toRequest().first['night'], false);
    s.apply(ScheduleTemplate.fullTime);
    expect(s.selected.length, 28);
    s.restore([
      {'dayOfWeek': 0, 'timeSlot': 3, 'isAvailable': true},
      {'dayOfWeek': 1, 'timeSlot': 0, 'isAvailable': false},
    ]);
    expect(s.selected, {(0, 3)});
  });
  test('elder labels preserve real IDs and exclude childcare', () {
    final skill = CareSkill.fromJson(caregiverSkills.first);
    expect(skill.label, 'Chăm sóc người cao tuổi');
    expect(skill.id, caregiverSkills.first['skillId']);
    expect(
      CareSkill.fromJson({
        'skillId': 'child',
        'skillName': 'Chăm sóc trẻ sơ sinh',
      }).isElderCare,
      false,
    );
  });
  Future<void> show(
    WidgetTester tester, {
    String initial = 'personal',
    Map<String, dynamic>? profile,
    List<http.Request>? writes,
    Future<http.Response> Function(http.Request)? persist,
    bool complete = false,
    bool onboarding = false,
  }) async {
    await SessionStore.save({'accessToken': 'test', 'refreshToken': 'refresh'});
    final service = ProfileService(
      client: ApiClient(
        client: MockClient((r) async {
          if (r.method == 'PUT') {
            writes?.add(r);
            if (persist != null) return persist(r);
            return ok({});
          }
          if (r.url.path.endsWith('/caregiver/options')) {
            return ok(caregiverOptions);
          }
          if (r.url.path.endsWith('/Onboarding/skills')) {
            return ok(caregiverSkills);
          }
          if (r.url.path.endsWith('/location-tree')) {
            return ok(caregiverLocations);
          }
          if (r.url.path.endsWith('/status')) {
            return ok({
              'requiresOnboarding': !complete,
              'nextStep': 'CaregiverAvailability',
            });
          }
          return ok(profile ?? caregiverProfile());
        }),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light.copyWith(
          textTheme: AppTheme.light.textTheme.apply(
            fontFamilyFallback: ['Arial'],
          ),
        ),
        initialRoute: '/form',
        onGenerateRoute: (settings) => switch (settings.name) {
          '/' => MaterialPageRoute(
            builder: (_) =>
                const Scaffold(body: Center(child: Text('Trang chủ'))),
          ),
          '/form' => MaterialPageRoute(
            builder: (_) => CaregiverProfileForm(
              initialSection: initial,
              service: service,
              onboarding: onboarding,
            ),
          ),
          _ => null,
        },
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String label) async {
    await tester.ensureVisible(find.text(label).last);
    await tester.tap(find.text(label).last);
    await tester.pumpAndSettle();
  }

  testWidgets(
    'four steps preserve salary, proficiency and real weekly payload',
    (t) async {
      final writes = <http.Request>[];
      await show(t, writes: writes);
      await tap(t, 'Tiếp tục');
      expect(find.text('Lương từ (VNĐ/tháng) *'), findsOneWidget);
      await tap(t, 'Tiếp tục');
      expect(find.text('Chăm sóc người cao tuổi'), findsOneWidget);
      await tap(t, 'Quay lại');
      expect(
        t
            .widget<TextFormField>(
              find.byKey(const ValueKey('caregiver-expectedSalaryMin')),
            )
            .controller!
            .text,
        '8000000',
      );
      await tap(t, 'Tiếp tục');
      await tap(t, 'Tiếp tục');
      expect(find.text('Chọn lịch làm việc'), findsOneWidget);
      await tap(t, 'Hoàn tất');
      expect(writes.length, 4);
      final personal = jsonDecode(writes.first.body) as Map;
      expect(personal['bio'], caregiverProfile()['bio']);
      expect(personal.containsKey('isVerified'), false);
      final skills = jsonDecode(writes[2].body)['skills'] as List;
      expect(skills.first['skillId'], caregiverSkills.first['skillId']);
      expect(skills.first['proficiencyLevel'], 3);
      final availability = jsonDecode(writes[3].body)['availability'] as List;
      expect(availability.first['dayOfWeek'], 0);
      expect(availability.first['night'], true);
      expect(find.textContaining('Đã lưu tiến độ.'), findsOneWidget);
    },
  );
  testWidgets('empty skill selection blocks progression', (t) async {
    await show(
      t,
      initial: 'skills',
      profile: {...caregiverProfile(), 'skills': []},
    );
    await tap(t, 'Tiếp tục');
    expect(find.text('Chọn ít nhất một kỹ năng chăm sóc.'), findsOneWidget);
  });
  testWidgets('mobile schedule scrolls to Sunday and toggles night', (t) async {
    t.view.physicalSize = const Size(390, 1000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await show(t, initial: 'availability');
    final sunday = find.byKey(const ValueKey('slot-0-3'));
    await t.ensureVisible(sunday);
    await t.tap(sunday);
    await t.pump();
    expect(find.text('Đã chọn 0 khung giờ / tuần.'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
  testWidgets('unknown rate cycle prevents all writes', (t) async {
    final writes = <http.Request>[];
    await show(
      t,
      initial: 'availability',
      profile: {...caregiverProfile(), 'rateType': 2},
      writes: writes,
    );
    await tap(t, 'Hoàn tất');
    expect(writes, isEmpty);
    expect(find.textContaining('chu kỳ lương khác'), findsOneWidget);
  });
  testWidgets('four caregiver visual references use project colors', (t) async {
    t.view.physicalSize = const Size(1100, 1400);
    t.view.devicePixelRatio = 1;
    await t.binding.setSurfaceSize(const Size(1100, 1400));
    addTearDown(() async {
      t.view.resetPhysicalSize();
      t.view.resetDevicePixelRatio();
      await t.binding.setSurfaceSize(null);
    });
    await show(t);
    for (var i = 0; i < 4; i++) {
      await t.drag(
        find.byType(SingleChildScrollView).first,
        const Offset(0, 2000),
      );
      await t.pumpAndSettle();
      await expectLater(
        find.byType(CaregiverProfileForm),
        matchesGoldenFile('goldens/caregiver_step_${i + 1}.png'),
      );
      if (i < 3) await tap(t, 'Tiếp tục');
    }
  });
  testWidgets(
    'pending save blocks duplicate requests and failure can be retried',
    (t) async {
      final writes = <http.Request>[];
      final pending = Completer<http.Response>();
      var fail = true;
      await show(
        t,
        initial: 'availability',
        writes: writes,
        persist: (r) async {
          if (r.url.path.endsWith('/Profile') && fail) return pending.future;
          return ok({});
        },
      );
      await t.ensureVisible(find.text('Hoàn tất'));
      await t.tap(find.text('Hoàn tất'));
      await t.pump();
      expect(writes.length, 1);
      expect(
        t
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Đang lưu…'),
            )
            .onPressed,
        isNull,
      );
      pending.complete(
        http.Response(
          jsonEncode({'success': false, 'message': 'Thử lại sau'}),
          503,
          headers: {'content-type': 'application/json'},
        ),
      );
      await t.pumpAndSettle();
      expect(find.textContaining('Thử lại sau'), findsOneWidget);
      fail = false;
      await tap(t, 'Hoàn tất');
      expect(writes.length, 5);
    },
  );
  testWidgets(
    'draft accepts missing required fields and keeps nullable proficiency',
    (t) async {
      final writes = <http.Request>[];
      await show(
        t,
        writes: writes,
        profile: {
          ...caregiverProfile(),
          'phoneNumber': null,
          'bio': null,
          'yearsOfExperience': null,
          'educationLevel': null,
          'expectedSalaryMin': null,
          'expectedSalaryMax': null,
          'maxTravelDistance': null,
          'skills': [],
          'availabilities': [],
        },
      );
      await tap(t, 'Lưu và thoát');
      expect(writes.length, 4);
      expect(jsonDecode(writes[2].body)['skills'], isEmpty);
      expect(
        (jsonDecode(writes[3].body)['availability'] as List).every(
          (d) => d['morning'] == false && d['night'] == false,
        ),
        true,
      );
    },
  );
  testWidgets('complete persisted onboarding opens the home page', (t) async {
    final writes = <http.Request>[];
    await show(
      t,
      initial: 'availability',
      writes: writes,
      complete: true,
      onboarding: true,
    );
    await tap(t, 'Hoàn tất');
    expect(find.byType(CaregiverProfileForm), findsNothing);
    expect(find.text('Trang chủ'), findsOneWidget);
    expect(writes.length, 4);
  });
}
