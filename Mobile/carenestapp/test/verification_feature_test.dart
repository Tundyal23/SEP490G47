import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:carenestapp/features/auth/models/authenticated_user.dart';
import 'package:carenestapp/features/home/presentation/screen/verification_requests_screen.dart';
import 'package:carenestapp/features/verification/data/verification_service.dart';
import 'package:carenestapp/features/home/presentation/account_screens.dart';
import 'package:carenestapp/main.dart';
import 'package:carenestapp/features/auth/presentation/login_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/services.dart';

class FakeVerificationService extends VerificationService {
  final calls = <(int, int?)>[];
  bool fail = false;
  bool empty = false;
  Map<String, dynamic> request = {
    'id': 'draft',
    'requestType': 3,
    'status': 0,
    'documents': <Map<String, dynamic>>[],
  };
  int detailCalls = 0;
  @override
  Future<Map<String, dynamic>> detail(String id) async {
    detailCalls++;
    return request;
  }

  @override
  Future<Map<String, dynamic>> page(int page, int? status) async {
    calls.add((page, status));
    if (fail) throw Exception('Không kết nối');
    if (empty) return {'items': <Map<String, dynamic>>[], 'totalCount': 0};
    return {
      'items': [
        <String, dynamic>{
          'id': 'test',
          'requestType': 1,
          'status': 1,
          'createdAt': '2026-10-30T00:00:00Z',
        },
      ],
      'totalCount': 11,
    };
  }
}

AuthenticatedUser user(String role) => AuthenticatedUser(
  id: 'test-user',
  email: 'test@example.test',
  firstName: 'Test',
  lastName: 'User',
  roles: {role},
);

void main() {
  setUpAll(() async {
    await (FontLoader('Lato')
          ..addFont(rootBundle.load('assets/fonts/Lato-Regular.ttf'))
          ..addFont(rootBundle.load('assets/fonts/Lato-Bold.ttf')))
        .load();
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));
  for (final role in ['caregiver', 'family', 'admin', 'moderator']) {
    testWidgets('Verification menu is caregiver-only: $role', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showAccountMenuForUser(context, user(role)),
                child: const Text('Open account'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open account'));
      await tester.pumpAndSettle();
      expect(
        find.text('Yêu cầu xác minh'),
        role == 'caregiver' ? findsOneWidget : findsNothing,
      );
    });
  }
  for (final signedIn in [false, true]) {
    testWidgets('Direct route rejects family and anonymous: $signedIn', (
      tester,
    ) async {
      await tester.pumpWidget(
        Builder(
          builder: (context) {
            final app = const CareNestApp().build(context) as MaterialApp;
            return MaterialApp(
              theme: app.theme,
              onGenerateRoute: app.onGenerateRoute,
              home: const Scaffold(body: Text('Origin')),
            );
          },
        ),
      );
      final context = tester.element(find.byType(Navigator).first);
      Navigator.of(context).pushNamed(
        '/verifications',
        arguments: signedIn ? user('family') : null,
      );
      await tester.pumpAndSettle();
      if (signedIn) {
        expect(
          find.text('Bạn không có quyền truy cập Verification.'),
          findsOneWidget,
        );
      } else {
        expect(find.byType(LoginScreen), findsOneWidget);
      }
      expect(find.byType(VerificationRequestsScreen), findsNothing);
    });
  }
  testWidgets('Empty list provides an honest empty state', (tester) async {
    final service = FakeVerificationService()..empty = true;
    await tester.pumpWidget(
      MaterialApp(
        home: VerificationRequestsScreen(
          user: user('caregiver'),
          service: service,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Chưa có yêu cầu xác minh phù hợp.'), findsOneWidget);
    expect(find.text('Tổng cộng 0'), findsOneWidget);
  });
  testWidgets(
    'Detail opens and draft requires documents before submit on mobile',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final service = FakeVerificationService();
      await tester.pumpWidget(
        MaterialApp(
          home: VerificationEditor(
            user: user('caregiver'),
            service: service,
            requestId: 'draft',
            profileLoader: () async => {
              'phoneNumber': '000',
              'city': 'Test',
              'certificates': <Map<String, dynamic>>[],
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(service.detailCalls, 1);
      expect(find.text('Chi tiết yêu cầu xác minh'), findsOneWidget);
      await tester.ensureVisible(
        find.byKey(const ValueKey('verification-submit')),
      );
      final button = tester.widget<FilledButton>(
        find.byKey(const ValueKey('verification-submit')),
      );
      expect(button.onPressed, isNull);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('Reviewed requests cannot be submitted or change status', (
    tester,
  ) async {
    final service = FakeVerificationService()
      ..request = {
        'id': 'approved',
        'requestType': 1,
        'status': 2,
        'documents': <Map<String, dynamic>>[],
        'reviewerName': 'Test Moderator',
      };
    await tester.pumpWidget(
      MaterialApp(
        home: VerificationEditor(
          user: user('caregiver'),
          service: service,
          requestId: 'approved',
          profileLoader: () async => {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('verification-submit')), findsNothing);
    expect(find.text('Người duyệt: Test Moderator'), findsOneWidget);
  });
  test('File validation follows API limits and document formats', () {
    expect(validateVerificationFile('identity.pdf', 10, 1), isNotNull);
    expect(
      validateVerificationFile('identity.jpg', 5 * 1024 * 1024, 1),
      isNull,
    );
    expect(
      validateVerificationFile('identity.png', 5 * 1024 * 1024 + 1, 1),
      isNotNull,
    );
    expect(validateVerificationFile('health.PDF', 10 * 1024 * 1024, 5), isNull);
    expect(validateVerificationFile('health.pdf', 0, 5), isNotNull);
    expect(
      validateVerificationFile('certificate.pdf', 10 * 1024 * 1024 + 1, 4),
      isNotNull,
    );
  });
  testWidgets('Family cannot read Verification even through a direct widget', (
    tester,
  ) async {
    final service = FakeVerificationService();
    await tester.pumpWidget(
      MaterialApp(
        home: VerificationRequestsScreen(
          user: user('family'),
          service: service,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('Bạn không có quyền truy cập Verification.'),
      findsOneWidget,
    );
    expect(service.calls, isEmpty);
  });
  testWidgets(
    'Caregiver list supports pagination and filters at narrow widths',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final service = FakeVerificationService();
      await tester.pumpWidget(
        MaterialApp(
          home: VerificationRequestsScreen(
            user: user('caregiver'),
            service: service,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(service.calls.last, (1, null));
      await tester.ensureVisible(find.byIcon(Icons.chevron_right));
      await tester.tap(find.byIcon(Icons.chevron_right));
      await tester.pumpAndSettle();
      expect(service.calls.last, (2, null));
      await tester.ensureVisible(find.byType(DropdownButton<int>));
      await tester.tap(find.byType(DropdownButton<int>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Từ chối').last);
      await tester.pumpAndSettle();
      expect(service.calls.last, (1, 3));
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('Read errors display retry and recover', (tester) async {
    final service = FakeVerificationService()..fail = true;
    await tester.pumpWidget(
      MaterialApp(
        home: VerificationRequestsScreen(
          user: user('caregiver'),
          service: service,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Không kết nối'), findsOneWidget);
    service.fail = false;
    await tester.tap(find.text('Thử lại'));
    await tester.pumpAndSettle();
    expect(find.text('Tổng cộng 11'), findsOneWidget);
  });
}
