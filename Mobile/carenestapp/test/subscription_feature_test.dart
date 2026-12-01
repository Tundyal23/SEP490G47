import 'package:carenestapp/features/auth/presentation/session_gate.dart';
import 'package:carenestapp/features/auth/presentation/login_screen.dart';

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:carenestapp/core/network/api_client.dart';
import 'package:carenestapp/core/network/session_store.dart';
import 'package:carenestapp/core/theme/app_theme.dart';
import 'package:carenestapp/features/subscription/data/subscription_service.dart';
import 'package:carenestapp/features/subscription/data/subscription_platform.dart';
import 'package:carenestapp/features/subscription/models/subscription_models.dart';
import 'package:carenestapp/features/subscription/presentation/subscription_screen.dart';
import 'package:carenestapp/features/subscription/presentation/payment_result_screen.dart';
import 'package:carenestapp/shared/widgets/carenest_account_trigger.dart';
import 'package:carenestapp/shared/widgets/site_chrome.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, dynamic> benefits(String role) => {
  'monthlyCareRequestLimit': role == 'Family' ? 4 : 0,
  'monthlyApplicationLimit': role == 'Caregiver' ? 7 : 0,
  'listingDurationDays': role == 'Family' ? 14 : 0,
  'featuredBadge': true,
  'searchPriority': true,
  'canUseRecommendation': true,
};
Map<String, dynamic> plan(String role, {bool premium = false}) => {
  'id': premium ? 'premium-id' : 'plan-id',
  'code': premium
      ? '${role.toUpperCase()}_PRO'
      : '${role.toUpperCase()}_CUSTOM',
  'targetRole': role,
  'name': premium ? 'Premium thực tế' : 'Gói linh hoạt',
  'description': 'Quyền lợi chăm sóc theo cấu hình.',
  'price': premium ? 321000 : 123456,
  'durationDays': premium ? 45 : 17,
  'features': ['Quyền lợi từ máy chủ'],
  'benefits': benefits(role),
};
Map<String, dynamic> own(String role) => {
  'id': 'subscription-id',
  'status': 1,
  'isActive': true,
  'startDate': '2026-10-22T00:00:00Z',
  'endDate': '2026-11-08T00:00:00Z',
  'plan': plan(role),
};
Map<String, dynamic> transaction() => {
  'id': 'transaction-id',
  'paymentGatewayTransactionId': '123456789',
  'planName': 'Gói linh hoạt',
  'amount': 123456,
  'status': 1,
  'createdAt': '2026-10-22T00:00:00Z',
};
Map<String, dynamic> session() => {
  'transactionId': 'transaction-id',
  'planName': 'Gói linh hoạt',
  'amount': 123456,
  'checkoutUrl': 'https://pay.payos.vn/test-only',
  'qrCodeUrl': '',
  'paymentContent': 'TEST ONLY',
  'bankId': '',
  'accountNumber': '',
  'accountName': '',
  'expiresAt': '2026-10-22T00:15:00Z',
};
Map<String, dynamic> status({int value = 1, bool activated = false}) => {
  'transactionId': 'transaction-id',
  'planName': 'Gói linh hoạt',
  'amount': 123456,
  'transactionStatus': value,
  'subscriptionActivated': activated,
  'createdAt': '2026-10-22T00:00:00Z',
  'completedAt': value == 2 ? '2026-10-22T00:05:00Z' : null,
  'subscription': activated ? own('Family') : null,
};
http.Response response(Object? data, {int code = 200}) => http.Response(
  jsonEncode(
    code == 200
        ? {'success': true, 'data': data}
        : {'success': false, 'message': data},
  ),
  code,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

class Backend {
  String role = 'Family';
  bool active = false,
      historyFail = false,
      contextFail = false,
      purchaseFail = false,
      emptyPlans = false;
  int paymentStatus = 1;
  bool activated = false;
  Completer<http.Response>? pendingPurchase;
  List<Map<String, dynamic>>? historyItems;
  final writes = <http.Request>[];
  final reads = <String>[];
  late final service = SubscriptionService(
    client: ApiClient(
      client: MockClient((r) async {
        final path = r.url.path;
        reads.add(r.url.toString());
        if (r.method == 'POST') {
          writes.add(r);
          if (path.endsWith('/cancel-current')) {
            active = false;
            return response(own(role));
          }
          if (path.endsWith('/create-payment')) {
            if (pendingPurchase != null) return pendingPurchase!.future;
            return purchaseFail
                ? response('Không tạo được phiên thanh toán', code: 503)
                : response(session());
          }
          if (path.contains('/mark-transferred/')) {
            return response({'transactionStatus': 5});
          }
        }
        if (path.endsWith('/context')) {
          return contextFail
              ? response('Không tải được gói hiện tại', code: 503)
              : response({
                  'role': role,
                  'canPurchase': !active,
                  'paymentAvailable': true,
                  'hasUnmappedPlans': emptyPlans,
                  'purchaseBlockedReason': active
                      ? 'Gói hiện tại còn hiệu lực'
                      : null,
                  'defaultBenefits': {
                    'monthlyCareRequestLimit': role == 'Family' ? 1 : 0,
                    'monthlyApplicationLimit': role == 'Caregiver' ? 2 : 0,
                    'listingDurationDays': role == 'Family' ? 7 : 0,
                  },
                  'currentSubscription': active ? own(role) : null,
                  'plans': emptyPlans
                      ? []
                      : [plan(role), plan(role, premium: true)],
                });
        }
        if (path.endsWith('/transaction-page')) {
          return historyFail
              ? response('Không tải được lịch sử', code: 503)
              : response({
                  'items': r.url.queryParameters['page'] == '2'
                      ? (historyItems ?? [transaction()])
                      : [],
                  'page': int.parse(r.url.queryParameters['page']!),
                  'hasMore': r.url.queryParameters['page'] == '1',
                });
        }
        if (path.endsWith('/history')) return response([]);
        if (path.contains('/payment-status/')) {
          return response(status(value: paymentStatus, activated: activated));
        }
        throw StateError('Unexpected $path');
      }),
    ),
  );
}

Widget app(Widget child) => MaterialApp(
  theme: AppTheme.light.copyWith(
    textTheme: AppTheme.light.textTheme.apply(fontFamilyFallback: ['Arial']),
  ),
  home: child,
);
Future<void> show(
  WidgetTester t,
  Backend backend, {
  Size size = const Size(1200, 1100),
}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  await t.binding.setSurfaceSize(size);
  addTearDown(() async {
    await t.pumpWidget(const SizedBox());
    await t.binding.setSurfaceSize(null);
    t.view.resetPhysicalSize();
    t.view.resetDevicePixelRatio();
  });
  await t.pumpWidget(app(SubscriptionScreen(service: backend.service)));
  await t.pumpAndSettle();
}

Future<void> tap(WidgetTester t, String label) async {
  await t.ensureVisible(find.text(label).last);
  await t.tap(find.text(label).last);
  await t.pumpAndSettle();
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
    for (final p in [
      'C:/Windows/Fonts/arial.ttf',
      '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',
      '/System/Library/Fonts/Supplemental/Arial.ttf',
    ]) {
      if (await File(p).exists()) {
        final bytes = await File(p).readAsBytes();
        await (FontLoader(
          'Arial',
        )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
        break;
      }
    }
  });
  setUp(() async {
    subscriptionConsumptionOnlyOverride = false;
    SharedPreferences.setMockInitialValues({});
    await SessionStore.save({'accessToken': 'test', 'refreshToken': 'refresh'});
  });
  tearDown(() => subscriptionConsumptionOnlyOverride = null);
  testWidgets('Android shows entitlements without paid checkout', (t) async {
    subscriptionConsumptionOnlyOverride = true;
    final backend = Backend();
    await show(t, backend, size: const Size(390, 1100));
    expect(find.text('Quyền lợi miễn phí'), findsOneWidget);
    expect(find.text('Đăng ký Gói linh hoạt'), findsNothing);
    expect(find.text('Thanh toán qua PayOS'), findsNothing);
    expect(find.text('Xem trạng thái thanh toán'), findsNothing);
    await expectLater(
      backend.service.purchase('plan-id'),
      throwsA(isA<ApiException>()),
    );
    expect(backend.writes, isEmpty);
  });
  testWidgets(
    'Android displays a subscription previously activated elsewhere',
    (t) async {
      subscriptionConsumptionOnlyOverride = true;
      final backend = Backend()..active = true;
      await show(t, backend, size: const Size(390, 1100));
      expect(find.text('Gói linh hoạt'), findsWidgets);
      expect(find.text('Đăng ký Gói linh hoạt'), findsNothing);
      expect(find.textContaining('Hiệu lực đến'), findsOneWidget);
      expect(backend.writes, isEmpty);
    },
  );
  testWidgets('Android payment screen cannot reveal checkout details', (
    t,
  ) async {
    subscriptionConsumptionOnlyOverride = true;
    final backend = Backend();
    await t.pumpWidget(
      app(
        PaymentResultScreen(
          transactionId: 'transaction-id',
          session: PaymentSession.fromJson(session()),
          service: backend.service,
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('Mở trang thanh toán PayOS'), findsNothing);
    expect(find.textContaining('pay.payos.vn'), findsNothing);
    expect(
      find.text('Thông tin gói dịch vụ có trong mục Gói của bạn.'),
      findsOneWidget,
    );
    expect(backend.reads, isEmpty);
  });
  test('benefits never expose unknown JSON and use role-specific limits', () {
    final family = BenefitDisplay.from(
      {...benefits('Family'), 'contactLimit': 5},
      'Family',
      [
        '{"contactLimit":5,"featured":true}',
        {'unknown': true},
        'Quyền lợi từ máy chủ',
      ],
    );
    expect(family.hasUnknown, true);
    expect(family.labels.join(), isNot(contains('contactLimit')));
    expect(family.labels, contains('4 yêu cầu chăm sóc / tháng'));
    expect(family.labels.join(), isNot(contains('lượt ứng tuyển')));
    final caregiver = BenefitDisplay.from(
      benefits('Caregiver'),
      'Caregiver',
      [],
    );
    expect(caregiver.labels, contains('7 lượt ứng tuyển / tháng'));
    expect(
      caregiver.labels.join(),
      isNot(contains('yêu cầu chăm sóc / tháng')),
    );
    expect(money(123456), '123.456 đ');
    expect(money(0), '0 đ');
  });
  testWidgets('subscription uses the shared site chrome and role menu', (
    t,
  ) async {
    await SessionStore.save({
      'accessToken': 'caregiver-token',
      'refreshToken': 'caregiver-refresh',
      'user': {
        'id': 'caregiver-id',
        'email': 'caregiver@example.com',
        'firstName': 'Người',
        'lastName': 'Chăm sóc',
        'roles': ['Caregiver'],
      },
    });

    await show(t, Backend()..role = 'Caregiver');

    expect(find.byType(CareNestSiteHeader), findsOneWidget);
    expect(find.byType(CareNestSiteFooter), findsOneWidget);
    expect(find.byType(CareNestSessionAccountTrigger), findsOneWidget);
    expect(find.text('Người chăm sóc'), findsWidgets);
  });
  for (final role in ['Family', 'Caregiver']) {
    testWidgets('$role reads real prices and shows shared default state', (
      t,
    ) async {
      final b = Backend()..role = role;
      await show(t, b);
      expect(
        find.text(
          role == 'Family'
              ? 'Gói dịch vụ dành cho gia đình'
              : 'Gói dịch vụ dành cho người chăm sóc',
        ),
        findsOneWidget,
      );
      expect(find.text('123.456 đ'), findsOneWidget);
      expect(find.text('/ 17 ngày'), findsOneWidget);
      expect(find.text('Quyền lợi miễn phí'), findsOneWidget);
      await t.ensureVisible(find.text('Bạn chưa có giao dịch thanh toán nào.'));
      expect(
        find.text('Bạn chưa có giao dịch thanh toán nào.'),
        findsOneWidget,
      );
      expect(t.takeException(), isNull);
    });
  }
  testWidgets(
    'current paid plan is highlighted and conflicting purchases are disabled',
    (t) async {
      final b = Backend()..active = true;
      await show(t, b);
      final button = t.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Gói hiện tại của bạn'),
      );
      expect(button.onPressed, isNull);
      expect(find.text('Hủy gói đăng ký'), findsOneWidget);
      expect(find.text('Quyền lợi miễn phí'), findsNothing);
    },
  );
  testWidgets('API failure does not present Free as confirmed current state', (
    t,
  ) async {
    await show(t, Backend()..contextFail = true);
    expect(find.text('Không tải được gói hiện tại'), findsOneWidget);
    expect(find.text('Quyền lợi miễn phí'), findsNothing);
  });
  testWidgets(
    'unmapped plans show configuration dependency without fake prices',
    (t) async {
      await show(t, Backend()..emptyPlans = true);
      expect(
        find.textContaining('chưa được cấu hình đúng vai trò'),
        findsOneWidget,
      );
      expect(find.text('123.456 đ'), findsNothing);
    },
  );
  testWidgets('purchase failure remains visible after authoritative refresh', (
    t,
  ) async {
    final b = Backend()..purchaseFail = true;
    await show(t, b);
    await tap(t, 'Đăng ký Gói linh hoạt');
    await tap(t, 'Tiếp tục');
    expect(find.text('Không tạo được phiên thanh toán'), findsOneWidget);
    expect(b.writes.length, 1);
  });
  testWidgets(
    'duplicate purchase is disabled while backend request is pending',
    (t) async {
      final b = Backend()..pendingPurchase = Completer<http.Response>();
      await show(t, b);
      await tap(t, 'Đăng ký Gói linh hoạt');
      await tap(t, 'Tiếp tục');
      expect(b.writes.length, 1);
      expect(
        t
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Đang xử lý…'),
            )
            .onPressed,
        isNull,
      );
      b.pendingPurchase!.complete(response('Gateway tạm ngừng', code: 503));
      await t.pumpAndSettle();
      expect(find.text('Gateway tạm ngừng'), findsOneWidget);
    },
  );
  testWidgets(
    'cancel dialog explains immediate effect and refreshes from backend',
    (t) async {
      final b = Backend()..active = true;
      await show(t, b);
      await tap(t, 'Hủy gói đăng ký');
      expect(find.textContaining('không tự động hoàn tiền'), findsOneWidget);
      expect(b.writes, isEmpty);
      await tap(t, 'Xác nhận hủy');
      expect(b.writes.single.url.path, endsWith('/cancel-current'));
      expect(find.text('Quyền lợi miễn phí'), findsOneWidget);
    },
  );
  testWidgets(
    'history pagination renders actual reference and pending status',
    (t) async {
      final b = Backend();
      await show(t, b);
      await tap(t, 'Trang sau');
      expect(find.text('Chờ thanh toán'), findsOneWidget);
      expect(find.text('Mã giao dịch: 123456789'), findsOneWidget);
      expect(b.reads.any((r) => r.contains('page=2')), true);
    },
  );
  testWidgets('payment history cards share the available width', (t) async {
    final short = transaction()..['id'] = 'short';
    final long = transaction()
      ..['id'] = 'long'
      ..['planName'] = 'Gói đăng ký dài hơn cho người chăm sóc';
    final b = Backend()..historyItems = [short, long];
    await show(t, b);
    await tap(t, 'Trang sau');

    final first = t.getSize(
      find.byKey(const ValueKey('subscription-transaction-short')),
    );
    final second = t.getSize(
      find.byKey(const ValueKey('subscription-transaction-long')),
    );
    expect(first.width, second.width);
    expect(first.width, greaterThan(800));
  });
  testWidgets('history failure is separate from confirmed current plan', (
    t,
  ) async {
    await show(
      t,
      Backend()
        ..active = true
        ..historyFail = true,
    );
    expect(find.text('Hủy gói đăng ký'), findsOneWidget);
    expect(find.text('Không tải được lịch sử'), findsOneWidget);
  });
  for (final value in [1, 2, 3, 4, 5]) {
    testWidgets('payment result maps backend status $value honestly', (
      t,
    ) async {
      final b = Backend()
        ..paymentStatus = value
        ..activated = value == 2;
      await t.pumpWidget(
        app(
          PaymentResultScreen(
            transactionId: 'transaction-id',
            service: b.service,
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(
        find.text(
          value == 2
              ? 'Thanh toán thành công'
              : value == 3
              ? 'Thanh toán không thành công / đã hủy'
              : value == 4
              ? 'Giao dịch đã hoàn tiền'
              : 'Đang chờ xác nhận thanh toán',
        ),
        findsOneWidget,
      );
      expect(b.writes, isEmpty);
      await t.pumpWidget(const SizedBox());
    });
  }
  testWidgets(
    'paid transaction without activation still waits for server confirmation',
    (t) async {
      final b = Backend()
        ..paymentStatus = 2
        ..activated = false;
      await t.pumpWidget(
        app(
          PaymentResultScreen(
            transactionId: 'transaction-id',
            service: b.service,
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('Thanh toán thành công'), findsNothing);
      expect(find.text('Đang chờ xác nhận thanh toán'), findsOneWidget);
      await t.pumpWidget(const SizedBox());
    },
  );
  testWidgets(
    'checkout uses actual session and never activates on transfer confirmation',
    (t) async {
      final b = Backend();
      await t.pumpWidget(
        app(
          PaymentResultScreen(
            transactionId: 'transaction-id',
            session: PaymentSession.fromJson(session()),
            service: b.service,
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('Mở trang thanh toán PayOS'), findsOneWidget);
      await tap(t, 'Tôi đã chuyển khoản');
      expect(
        b.writes.single.url.path,
        endsWith('/mark-transferred/transaction-id'),
      );
      expect(find.text('Thanh toán thành công'), findsNothing);
      await t.pumpWidget(const SizedBox());
    },
  );
  testWidgets(
    'payment refresh updates only after backend confirms activation',
    (t) async {
      final b = Backend();
      await t.pumpWidget(
        app(
          PaymentResultScreen(
            transactionId: 'transaction-id',
            service: b.service,
          ),
        ),
      );
      await t.pumpAndSettle();
      b.paymentStatus = 2;
      b.activated = true;
      await tap(t, 'Kiểm tra lại trạng thái');
      expect(find.text('Thanh toán thành công'), findsOneWidget);
      await t.pumpWidget(const SizedBox());
    },
  );
  testWidgets('subscription mobile layout has no overflow through history', (
    t,
  ) async {
    await show(t, Backend()..role = 'Caregiver', size: const Size(390, 1100));
    await t.ensureVisible(find.text('Trang sau'));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  });
  for (final role in ['Family', 'Caregiver']) {
    testWidgets('$role subscription visual reference', (t) async {
      await show(t, Backend()..role = role, size: const Size(1320, 1800));
      await expectLater(
        find.byType(SubscriptionScreen),
        matchesGoldenFile('goldens/subscription_${role.toLowerCase()}.png'),
      );
    });
  }
  testWidgets(
    'checkout returns to shared screen and reloads authoritative subscription',
    (t) async {
      final backend = Backend();
      await show(t, backend, size: const Size(390, 1100));
      await tap(t, 'Đăng ký Gói linh hoạt');
      await tap(t, 'Tiếp tục');
      expect(find.byType(PaymentResultScreen), findsOneWidget);
      expect(find.text('Đang chờ xác nhận thanh toán'), findsOneWidget);
      expect(jsonDecode(backend.writes.single.body), {
        'subscriptionPlanId': 'plan-id',
      });
      await tap(t, 'Về gói dịch vụ');
      expect(find.byType(SubscriptionScreen), findsOneWidget);
      expect(backend.reads.where((r) => r.endsWith('/context')).length, 2);
      expect(find.text('Quyền lợi miễn phí'), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );
  testWidgets(
    'payment return destination waits for authenticated session gate',
    (t) async {
      final backend = Backend();
      final authReads = <String>[];
      final authClient = ApiClient(
        client: MockClient((request) async {
          authReads.add(request.url.path);
          if (request.url.path.endsWith('/Profile')) {
            return response({
              'roles': ['Family'],
              'firstName': 'Nguyễn',
              'lastName': 'An',
            });
          }
          return response({'requiresOnboarding': false});
        }),
      );
      await t.pumpWidget(
        app(
          SessionGate(
            client: authClient,
            authenticatedDestination: PaymentResultScreen(
              transactionId: 'transaction-id',
              service: backend.service,
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(authReads, ['/api/Profile', '/api/Onboarding/status']);
      expect(find.text('Đang chờ xác nhận thanh toán'), findsOneWidget);
      expect(backend.writes, isEmpty);
      await t.pumpWidget(const SizedBox());
    },
  );
  testWidgets(
    'private payment return without session opens login without payment reads',
    (t) async {
      await SessionStore.clear();
      final backend = Backend();
      await t.pumpWidget(
        app(
          SessionGate(
            authenticatedDestination: PaymentResultScreen(
              transactionId: 'transaction-id',
              service: backend.service,
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(backend.reads, isEmpty);
    },
  );
}
