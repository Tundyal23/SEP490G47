import 'dart:io';
import 'dart:ui' as ui;

import 'package:carenestapp/core/network/api_client.dart';
import 'package:carenestapp/core/theme/app_theme.dart';
import 'package:carenestapp/features/auth/models/authenticated_user.dart';
import 'package:carenestapp/features/verification/data/verification_service.dart';
import 'package:carenestapp/features/verification/presentation/verification_components.dart';
import 'package:carenestapp/features/verification/presentation/verification_editor.dart';
import 'package:carenestapp/features/verification/presentation/verification_requests_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

// Fixtures are limited to this test. Production screens always use the API.
const _user = AuthenticatedUser(
  id: 'layout-test-caregiver',
  email: 'caregiver@example.test',
  firstName: 'Người chăm sóc',
  lastName: 'Thử nghiệm',
  roles: {'caregiver'},
);

Future<Map<String, dynamic>> _profile() async => {
  'phoneNumber': 'Chưa cập nhật',
  'city': 'Hà Nội',
  'district': 'Cầu Giấy',
  'address': 'Địa chỉ trong hồ sơ thử nghiệm',
  'certificates': [
    {'id': 'test-certificate', 'name': 'Chứng chỉ chăm sóc người cao tuổi'},
  ],
};

class _LayoutService extends VerificationService {
  @override
  Future<Map<String, dynamic>> page(int page, int? status) async => {
    'totalCount': 3,
    'items': [
      {
        'id': 'approved-identity',
        'requestType': 1,
        'status': 2,
        'createdAt': '2026-10-25T02:47:00Z',
        'reviewedAt': '2026-10-27T02:47:00Z',
        'reviewerName': 'Kiểm duyệt viên',
      },
      {
        'id': 'pending-health',
        'requestType': 3,
        'status': 1,
        'createdAt': '2026-10-23T08:30:00Z',
      },
      {
        'id': 'rejected-certificate',
        'requestType': 2,
        'status': 3,
        'createdAt': '2026-10-20T04:12:00Z',
        'reviewedAt': '2026-10-22T09:15:00Z',
        'reviewerName': 'Kiểm duyệt viên',
        'rejectionReason': 'Vui lòng cung cấp bản chụp rõ nét hơn.',
      },
    ],
  };
}

class _VerificationTestBinding extends AutomatedTestWidgetsFlutterBinding {
  @override
  bool get disableShadows =>
      !const bool.fromEnvironment('CAPTURE_VERIFICATION');
}

void _viewport(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<void> _capture(WidgetTester tester, String name) async {
  // Optional local screenshots for visual review; no checked-in golden baselines.
  if (!const bool.fromEnvironment('CAPTURE_VERIFICATION')) return;
  await tester.runAsync(() async {
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(const ValueKey('capture-root')),
    );
    final image = await boundary.toImage(pixelRatio: 1);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    final file = File('build/verification-preview/$name.png');
    await file.parent.create(recursive: true);
    await file.writeAsBytes(data!.buffer.asUint8List());
  });
  await tester.pump();
}

Future<void> _pump(WidgetTester tester, Widget page) async {
  await tester.pumpWidget(
    RepaintBoundary(
      key: const ValueKey('capture-root'),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light.copyWith(
          textTheme: AppTheme.light.textTheme.apply(
            fontFamilyFallback: const ['VerificationPreviewFallback'],
          ),
        ),
        home: page,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  _VerificationTestBinding();
  setUpAll(() async {
    await (FontLoader('Lato')
          ..addFont(rootBundle.load('assets/fonts/Lato-Regular.ttf'))
          ..addFont(rootBundle.load('assets/fonts/Lato-Bold.ttf')))
        .load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
    // The app's Lato assets use the browser/system font for Vietnamese glyphs.
    // Flutter's test engine has no system fallback; supply it for local previews.
    if (const bool.fromEnvironment('CAPTURE_VERIFICATION')) {
      final fallback = File('C:/Windows/Fonts/arial.ttf');
      if (await fallback.exists()) {
        await (FontLoader(
          'VerificationPreviewFallback',
        )..addFont(fallback.readAsBytes().then(ByteData.sublistView))).load();
      }
    }
  });

  for (final width in [320.0, 390.0, 768.0, 1280.0]) {
    testWidgets('List keeps all columns accessible at width $width', (
      tester,
    ) async {
      _viewport(tester, Size(width, 900));
      await _pump(
        tester,
        VerificationRequestsScreen(user: _user, service: _LayoutService()),
      );
      expect(find.text('Tổng cộng 3'), findsOneWidget);
      expect(find.text('Đã duyệt'), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(
              find.byKey(const ValueKey('verification-new-request')),
            )
            .style!
            .backgroundColor!
            .resolve({}),
        CareNestColors.forest,
      );
      expect(tester.takeException(), isNull);
      await _capture(tester, 'list-${width.toInt()}');
      if (width < 1160) {
        final horizontal = find.byWidgetPredicate(
          (widget) =>
              widget is SingleChildScrollView &&
              widget.scrollDirection == Axis.horizontal,
        );
        await tester.drag(horizontal, const Offset(-1000, 0));
        await tester.pumpAndSettle();
        expect(find.byTooltip('Xem chi tiết').hitTestable(), findsWidgets);
      }
    });
  }

  for (final width in [320.0, 390.0, 768.0, 1320.0]) {
    testWidgets('Create form adapts sidebar and tabs at width $width', (
      tester,
    ) async {
      _viewport(tester, Size(width, width < 600 ? 2100 : 1000));
      await _pump(
        tester,
        VerificationEditor(
          user: _user,
          service: _LayoutService(),
          profileLoader: _profile,
        ),
      );
      final profile = tester.getRect(
        find.byKey(const ValueKey('verification-profile-card')),
      );
      final form = tester.getRect(
        find.byKey(const ValueKey('verification-form-card')),
      );
      if (width >= 960) {
        expect(profile.right, lessThan(form.left));
        expect(profile.top, form.top);
      } else {
        expect(profile.bottom, lessThan(form.top));
      }
      expect(
        find.byKey(const ValueKey('verification-upload-1')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('verification-upload-2')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('verification-upload-3')),
        findsOneWidget,
      );
      final tabs = [1, 3, 2]
          .map(
            (id) =>
                tester.getTopLeft(find.byKey(ValueKey('verification-tab-$id'))),
          )
          .toList();
      expect(tabs[0].dy, lessThanOrEqualTo(tabs[1].dy));
      expect(tabs[1].dy, lessThanOrEqualTo(tabs[2].dy));
      expect(tester.takeException(), isNull);
      await _capture(tester, 'create-${width.toInt()}');

      await tester.ensureVisible(
        find.byKey(const ValueKey('verification-tab-3')),
      );
      await tester.tap(find.byKey(const ValueKey('verification-tab-3')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('verification-upload-5')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('verification-issue-date')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('verification-upload-1')), findsNothing);
      expect(
        tester
            .widget<FilledButton>(
              find.byKey(const ValueKey('verification-submit')),
            )
            .onPressed,
        isNull,
      );
      await _capture(tester, 'health-${width.toInt()}');

      await tester.ensureVisible(
        find.byKey(const ValueKey('verification-tab-2')),
      );
      await tester.tap(find.byKey(const ValueKey('verification-tab-2')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('certificate-name')), findsOneWidget);
      await tester.tap(find.text('Chứng chỉ đã khai trong hồ sơ'));
      await tester.pumpAndSettle();
      expect(find.byType(DropdownButtonFormField<String>), findsOneWidget);
      expect(
        find.byKey(const ValueKey('verification-upload-4')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('verification-issue-date')),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'Selected document can be replaced or removed from its upload tile',
    (tester) async {
      var picked = false;
      var removed = false;
      await _pump(
        tester,
        Scaffold(
          body: Center(
            child: SizedBox(
              width: 320,
              child: VerificationUploadTile(
                title: 'Giấy khám sức khỏe',
                identity: false,
                file: const ApiFile(
                  bytes: [1],
                  filename: 'giay-kham.pdf',
                  mimeType: 'application/pdf',
                ),
                onPick: () => picked = true,
                onRemove: () => removed = true,
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Nhấn để thay file'));
      expect(picked, isTrue);
      await tester.tap(find.byTooltip('Bỏ file giay-kham.pdf'));
      expect(removed, isTrue);
      expect(tester.takeException(), isNull);
    },
  );
}
