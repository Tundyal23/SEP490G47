import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:carenestapp/core/network/api_client.dart';
import 'package:carenestapp/core/network/session_store.dart';
import 'package:carenestapp/core/theme/app_theme.dart';
import 'package:carenestapp/features/profile/data/profile_service.dart';
import 'package:carenestapp/features/profile/models/avatar_selection.dart';
import 'package:carenestapp/features/profile/presentation/family_profile_form.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

http.Response response(Object? data, {int status = 200}) => http.Response(
  jsonEncode(
    status == 200
        ? {'success': true, 'data': data}
        : {'success': false, 'message': data},
  ),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);
final locations = [
  {
    'code': 1,
    'name': 'Thành phố Hà Nội',
    'districts': [
      {
        'code': 1,
        'name': 'Quận Ba Đình',
        'wards': [
          {'code': 1, 'name': 'Phường Điện Biên'},
        ],
      },
      {
        'code': 2,
        'name': 'Quận Hoàn Kiếm',
        'wards': [
          {'code': 2, 'name': 'Phường Hàng Bạc'},
        ],
      },
    ],
  },
  {
    'code': 2,
    'name': 'Thành phố Hồ Chí Minh',
    'districts': [
      {'code': 3, 'name': 'Quận 1', 'wards': []},
    ],
  },
];
const samplePng =
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+aOZkAAAAASUVORK5CYII=';

class Backend {
  final profile = <String, dynamic>{
    'firstName': 'Nguyễn',
    'lastName': 'An',
    'phoneNumber': '0912345678',
    'dateOfBirth': '1980-08-02',
    'gender': 0,
    'city': 'Thành phố Hà Nội',
    'district': 'Quận Ba Đình',
    'ward': 'Phường Điện Biên',
    'familyDescription': 'Gia đình cần hỗ trợ chăm sóc người cao tuổi.',
    'numberOfElders': 1,
    'elders': <Map<String, dynamic>>[],
  };
  final requests = <http.Request>[];
  bool failStatus = false;
  bool failLocation = false;
  Completer<http.Response>? familyPending;
  int elderPosts = 0;
  Future<http.Response> handle(http.Request request) async {
    requests.add(request);
    final path = request.url.path;
    if (path.endsWith('/address/location-tree')) {
      return failLocation
          ? response('Không tải được địa chỉ', status: 503)
          : response(locations);
    }
    if (path.endsWith('/Profile/upload-avatar')) {
      return response('https://example.com/avatar.png');
    }
    if (path.endsWith('/Profile') && request.method == 'GET') {
      return response(profile);
    }
    if (path.endsWith('/Profile') && request.method == 'PUT') {
      profile.addAll(jsonDecode(request.body) as Map<String, dynamic>);
      return response(profile);
    }
    if (path.endsWith('/onboarding/family/profile')) {
      if (familyPending != null) return familyPending!.future;
      profile.addAll(jsonDecode(request.body) as Map<String, dynamic>);
      return response(null);
    }
    if (path.endsWith('/Onboarding/status')) {
      if (failStatus) {
        failStatus = false;
        return response('Không kiểm tra được trạng thái', status: 500);
      }
      return response({
        'requiresOnboarding': false,
        'role': 'Family',
        'nextStep': 'Completed',
      });
    }
    if (path.contains('/Profile/elderly')) {
      final data = Map<String, dynamic>.from(jsonDecode(request.body) as Map);
      if (request.method == 'POST') {
        elderPosts++;
        data['id'] =
            '00000000-0000-0000-0000-${elderPosts.toString().padLeft(12, '0')}';
        (profile['elders'] as List).add(data);
      } else {
        data['id'] = path.split('/').last;
      }
      return response(data);
    }
    throw StateError('Unexpected request ${request.method} $path');
  }

  ProfileService get service =>
      ProfileService(client: ApiClient(client: MockClient(handle)));
}

Finder field(String label) => find.byKey(ValueKey('field-$label'));
Future<void> tapText(WidgetTester tester, String label) async {
  await tester.ensureVisible(find.text(label).last);
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

Future<void> show(
  WidgetTester tester,
  Backend backend, {
  Size size = const Size(1000, 1400),
  Future<AvatarSelection?> Function()? picker,
  ProfileService? service,
}) async {
  await tester.binding.setSurfaceSize(size);
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light.copyWith(
        textTheme: AppTheme.light.textTheme.apply(
          fontFamilyFallback: const ['Arial'],
        ),
      ),
      home: FamilyProfileForm(
        service: service ?? backend.service,
        pickAvatar: picker,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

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
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await SessionStore.save({
      'accessToken': 'test',
      'refreshToken': 'test-refresh',
    });
  });
  testWidgets('province changes clear dependent district and ward', (
    tester,
  ) async {
    final backend = Backend();
    await show(tester, backend);
    final province = find.byType(DropdownButtonFormField<String>).first;
    await tester.ensureVisible(province);
    await tester.tap(province);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Thành phố Hồ Chí Minh').last);
    await tester.pumpAndSettle();
    final district = tester.widget<DropdownButtonFormField<String>>(
      find.byType(DropdownButtonFormField<String>).at(1),
    );
    expect(district.initialValue, isNull);
    expect(find.text('Phường Điện Biên'), findsNothing);
    expect(backend.requests.where((r) => r.method != 'GET'), isEmpty);
  });
  testWidgets(
    'lost elder response is reconciled before retrying without duplicate POST',
    (tester) async {
      final backend = Backend();
      var loseResponse = true;
      final service = ProfileService(
        client: ApiClient(
          client: MockClient((request) async {
            final result = await backend.handle(request);
            if (request.method == 'POST' &&
                request.url.path.endsWith('/Profile/elderly') &&
                loseResponse) {
              loseResponse = false;
              return response('Phản hồi bị gián đoạn', status: 503);
            }
            return result;
          }),
        ),
      );
      await show(tester, backend, service: service);
      await tapText(tester, 'Tiếp tục');
      await tapText(tester, 'Thêm hồ sơ người cao tuổi sau');
      final level = find.byType(DropdownButtonFormField<int>).first;
      await tester.ensureVisible(level);
      await tester.tap(level);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cơ bản').last);
      await tester.pumpAndSettle();
      await tapText(tester, 'Hoàn thành');
      expect(backend.elderPosts, 1);
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton).last).onPressed,
        isNull,
      );
      await tapText(tester, 'Kiểm tra trạng thái hồ sơ đã lưu');
      await tapText(tester, 'Hoàn thành');
      expect(backend.elderPosts, 1);
      expect(
        backend.requests.any(
          (r) => r.method == 'PUT' && r.url.path.contains('/Profile/elderly/'),
        ),
        isTrue,
      );
    },
  );
  testWidgets('skipping an entered elder asks before omitting that draft', (
    tester,
  ) async {
    final backend = Backend();
    await show(tester, backend);
    await tapText(tester, 'Tiếp tục');
    await tapText(tester, 'Thêm hồ sơ người cao tuổi sau');
    await tester.ensureVisible(field('Đặc điểm / Tình trạng sức khỏe'));
    await tester.enterText(
      field('Đặc điểm / Tình trạng sức khỏe'),
      'Cần hỗ trợ đi lại',
    );
    await tapText(tester, 'Thêm hồ sơ người cao tuổi sau');
    await tapText(tester, 'Hoàn thành');
    expect(find.text('Thêm hồ sơ người cao tuổi sau?'), findsOneWidget);
    expect(backend.requests.where((r) => r.method != 'GET'), isEmpty);
    await tester.tap(find.text('Kiểm tra lại'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Thêm hồ sơ người cao tuổi sau');
    expect(find.text('Cần hỗ trợ đi lại'), findsOneWidget);
  });
  test(
    'multipart upload can refresh credentials and rebuild the same file',
    () async {
      var uploads = 0;
      final client = ApiClient(
        client: MockClient((request) async {
          if (request.url.path.endsWith('/Auth/refresh')) {
            return response({
              'accessToken': 'renewed',
              'refreshToken': 'renewed-refresh',
            });
          }
          uploads++;
          expect(
            request.headers['content-type'],
            contains('multipart/form-data'),
          );
          expect(
            utf8.decode(request.bodyBytes, allowMalformed: true),
            contains('portrait.png'),
          );
          if (uploads == 1) return http.Response('{}', 401);
          expect(request.headers['Authorization'], 'Bearer renewed');
          return response('https://example.com/avatar.png');
        }),
      );
      final url = await ProfileService(client: client).uploadAvatar(
        AvatarSelection('portrait.png', base64Decode(samplePng)).toFile(),
      );
      expect(url, 'https://example.com/avatar.png');
      expect(uploads, 2);
    },
  );
  testWidgets('step one uses CareNest theme and formats prefilled birthday', (
    tester,
  ) async {
    await show(tester, Backend());
    expect(find.text('Thông tin cơ bản'), findsOneWidget);
    expect(find.text('02/08/1980'), findsOneWidget);
    expect(find.text('Nguyễn An'), findsOneWidget);
    expect(find.text('ĐĂNG KÝ GIA ĐÌNH'), findsOneWidget);
    expect(find.textContaining('trẻ'), findsNothing);
    expect(
      Theme.of(tester.element(find.byType(FamilyProfileForm)))
          .colorScheme
          .primary,
      CareNestColors.forest,
    );
  });
  testWidgets('step one validation is inline and never saves prematurely', (
    tester,
  ) async {
    final backend = Backend();
    backend.profile['dateOfBirth'] = null;
    await show(tester, backend);
    await tester.enterText(field('Họ và tên'), 'An');
    await tester.enterText(field('Số điện thoại'), '123');
    await tapText(tester, 'Tiếp tục');
    expect(find.text('Vui lòng nhập đầy đủ họ và tên.'), findsOneWidget);
    expect(find.text('Vui lòng chọn ngày sinh.'), findsOneWidget);
    expect(
      find.text('Nhập 10 chữ số, bắt đầu bằng 03, 05, 07, 08 hoặc 09.'),
      findsOneWidget,
    );
    expect(backend.requests.where((r) => r.method != 'GET'), isEmpty);
  });
  testWidgets('step navigation retains unsaved values without an API write', (
    tester,
  ) async {
    final backend = Backend();
    await show(tester, backend);
    await tester.enterText(field('Họ và tên'), 'Nguyễn Thị Hoa');
    await tapText(tester, 'Tiếp tục');
    await tester.enterText(field('Mô tả gia đình'), 'Chăm sóc tại nhà');
    await tapText(tester, 'Quay lại');
    expect(find.text('Nguyễn Thị Hoa'), findsOneWidget);
    await tapText(tester, 'Tiếp tục');
    expect(find.text('Chăm sóc tại nhà'), findsOneWidget);
    expect(backend.requests.where((r) => r.method != 'GET'), isEmpty);
  });
  testWidgets(
    'optional elders can be skipped and detailed address stays optional',
    (tester) async {
      final backend = Backend();
      backend.profile['phoneNumber'] = null;
      await show(tester, backend);
      await tapText(tester, 'Tiếp tục');
      expect(
        find.textContaining('ít nhất một hồ sơ người cao tuổi'),
        findsOneWidget,
      );
      expect(find.text('Người cao tuổi thứ 1'), findsNothing);
      await tapText(tester, 'Hoàn thành');
      expect(backend.elderPosts, 0);
      expect(
        backend.requests.any(
          (r) => r.url.path.endsWith('/onboarding/family/profile'),
        ),
        isTrue,
      );
      expect(backend.profile['address'], '');
      expect(backend.profile['phoneNumber'], isNull);
    },
  );
  testWidgets(
    'dynamic elder fields preserve hidden drafts when count shrinks',
    (tester) async {
      final backend = Backend();
      await show(tester, backend);
      await tapText(tester, 'Tiếp tục');
      await tapText(tester, 'Thêm hồ sơ người cao tuổi sau');
      await tester.ensureVisible(field('Số lượng người cao tuổi cần chăm sóc'));
      await tester.enterText(
        field('Số lượng người cao tuổi cần chăm sóc'),
        '2',
      );
      await tester.pumpAndSettle();
      expect(find.text('Người cao tuổi thứ 2'), findsOneWidget);
      final health = field('Đặc điểm / Tình trạng sức khỏe').at(1);
      await tester.ensureVisible(health);
      await tester.enterText(health, 'Cần hỗ trợ đi lại');
      await tester.ensureVisible(field('Số lượng người cao tuổi cần chăm sóc'));
      await tester.enterText(
        field('Số lượng người cao tuổi cần chăm sóc'),
        '1',
      );
      await tester.pumpAndSettle();
      expect(find.text('Người cao tuổi thứ 2'), findsNothing);
      await tester.enterText(
        field('Số lượng người cao tuổi cần chăm sóc'),
        '2',
      );
      await tester.pumpAndSettle();
      expect(find.text('Cần hỗ trợ đi lại'), findsOneWidget);
    },
  );
  testWidgets('elder care level is mandatory when opting into elder details', (
    tester,
  ) async {
    await show(tester, Backend());
    await tapText(tester, 'Tiếp tục');
    await tapText(tester, 'Thêm hồ sơ người cao tuổi sau');
    await tapText(tester, 'Hoàn thành');
    expect(find.text('Vui lòng chọn mức độ chăm sóc.'), findsOneWidget);
  });
  testWidgets(
    'retry after status failure updates confirmed elder instead of creating twice',
    (tester) async {
      final backend = Backend()..failStatus = true;
      backend.profile['elders'] = [
        <String, dynamic>{
          'id': '00000000-0000-0000-0000-000000000001',
          'elderCareLevel': 0,
          'characteristic': 'Đi lại chậm',
        },
      ];
      await show(tester, backend);
      await tapText(tester, 'Tiếp tục');
      await tapText(tester, 'Hoàn thành');
      expect(
        find.textContaining('Một phần thông tin đã được lưu.'),
        findsOneWidget,
      );
      await tapText(tester, 'Hoàn thành');
      expect(backend.elderPosts, 0);
      expect(
        backend.requests
            .where(
              (r) =>
                  r.method == 'PUT' && r.url.path.contains('/Profile/elderly/'),
            )
            .length,
        2,
      );
    },
  );
  testWidgets('submission is disabled while persistence is pending', (
    tester,
  ) async {
    final backend = Backend()..familyPending = Completer<http.Response>();
    await show(tester, backend);
    await tapText(tester, 'Tiếp tục');
    await tester.ensureVisible(find.text('Hoàn thành'));
    await tester.tap(find.text('Hoàn thành'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 20));
    final button = tester.widget<FilledButton>(find.byType(FilledButton).last);
    expect(button.onPressed, isNull);
    expect(
      backend.requests
          .where((r) => r.url.path.endsWith('/onboarding/family/profile'))
          .length,
      1,
    );
    backend.familyPending!.complete(response(null));
    await tester.pumpAndSettle();
  });
  testWidgets(
    'avatar choice previews filename and upload uses authenticated multipart',
    (tester) async {
      final backend = Backend();
      await show(
        tester,
        backend,
        picker: () async =>
            AvatarSelection('portrait.png', base64Decode(samplePng)),
      );
      await tapText(tester, 'Chọn ảnh');
      expect(find.text('portrait.png'), findsOneWidget);
      expect(
        backend.requests.any(
          (r) => r.url.path.endsWith('/Profile/upload-avatar'),
        ),
        isFalse,
      );
      await tapText(tester, 'Tiếp tục');
      await tapText(tester, 'Hoàn thành');
      final upload = backend.requests.singleWhere(
        (r) => r.url.path.endsWith('/Profile/upload-avatar'),
      );
      expect(upload.headers['Authorization'], 'Bearer test');
      expect(upload.headers['content-type'], contains('multipart/form-data'));
      expect(
        utf8.decode(upload.bodyBytes, allowMalformed: true),
        contains('filename="portrait.png"'),
      );
    },
  );
  testWidgets('location failure can be retried without losing entered text', (
    tester,
  ) async {
    final backend = Backend()..failLocation = true;
    await show(tester, backend);
    await tester.enterText(field('Họ và tên'), 'Trần Văn Minh');
    backend.failLocation = false;
    await tapText(tester, 'Tải lại danh sách địa chỉ');
    expect(find.text('Trần Văn Minh'), findsOneWidget);
    await tapText(tester, 'Tiếp tục');
    expect(find.text('Thông tin gia đình và người cao tuổi'), findsOneWidget);
  });
  test('avatar format, size and signature are validated before upload', () {
    expect(
      AvatarSelection('photo.png', base64Decode(samplePng)).validate(),
      isNull,
    );
    expect(
      AvatarSelection('photo.exe', base64Decode(samplePng)).validate(),
      isNotNull,
    );
    expect(
      AvatarSelection('photo.webp', base64Decode(samplePng)).validate(),
      isNotNull,
    );
    expect(
      AvatarSelection('photo.jpg', Uint8List(5 * 1024 * 1024 + 1)).validate(),
      contains('5 MB'),
    );
  });
  for (final width in [390.0, 1000.0]) {
    testWidgets('family steps render without overflow at width $width', (
      tester,
    ) async {
      await show(tester, Backend(), size: Size(width, 900));
      expect(tester.takeException(), isNull);
      await tapText(tester, 'Tiếp tục');
      await tapText(tester, 'Thêm hồ sơ người cao tuổi sau');
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('family form visual references retain project colors', (
    tester,
  ) async {
    final loader = FontLoader('Lato')
      ..addFont(rootBundle.load('assets/fonts/Lato-Regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Lato-Bold.ttf'));
    await loader.load();
    await show(tester, Backend(), size: const Size(1000, 1400));
    await expectLater(
      find.byType(FamilyProfileForm),
      matchesGoldenFile('goldens/family_step_one.png'),
    );
    await tapText(tester, 'Tiếp tục');
    await tapText(tester, 'Thêm hồ sơ người cao tuổi sau');
    await expectLater(
      find.byType(FamilyProfileForm),
      matchesGoldenFile('goldens/family_step_two.png'),
    );
  });
}
