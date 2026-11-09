import 'dart:convert';

import 'package:carenestapp/core/network/api_client.dart';
import 'package:carenestapp/core/network/api_config.dart';
import 'package:carenestapp/core/network/session_store.dart';
import 'package:carenestapp/core/theme/app_theme.dart';
import 'package:carenestapp/features/auth/models/authenticated_user.dart';
import 'package:carenestapp/features/auth/presentation/login_screen.dart';
import 'package:carenestapp/features/home/presentation/home_screen.dart';
import 'package:carenestapp/features/subscription/data/subscription_service.dart';
import 'package:carenestapp/features/subscription/presentation/subscription_screen.dart';
import 'package:carenestapp/main.dart';
import 'package:carenestapp/shared/widgets/carenest_account_trigger.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

AuthenticatedUser user(String role) => AuthenticatedUser(
  id: 'test-user',
  email: 'test@example.invalid',
  firstName: 'Test',
  lastName: 'User',
  roles: {role.toLowerCase()},
);

Future<void> saveSession(String role) => SessionStore.save({
  'accessToken': 'test-access-$role',
  'refreshToken': 'test-refresh-$role',
  'user': {
    'id': 'test-user',
    'email': 'test@example.invalid',
    'roles': [role],
  },
});

void main() {
  setUpAll(() async {
    await (FontLoader('Lato')
          ..addFont(rootBundle.load('assets/fonts/Lato-Regular.ttf'))
          ..addFont(rootBundle.load('assets/fonts/Lato-Bold.ttf')))
        .load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));

  for (final role in ['Family', 'Caregiver']) {
    for (final width in [320.0, 390.0, 1280.0]) {
      testWidgets(
        '$role account menu opens subscription and returns at $width',
        (tester) async {
          tester.view.physicalSize = Size(width, 1000);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          await saveSession(role);
          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.light,
              home: Scaffold(
                appBar: AppBar(
                  actions: [CareNestAccountTrigger(user: user(role))],
                ),
              ),
            ),
          );
          await tester.tap(find.byType(CareNestAccountTrigger));
          await tester.pumpAndSettle();
          expect(find.byKey(const ValueKey('account-menu')), findsOneWidget);
          final menuRect = tester.getRect(
            find.byKey(const ValueKey('account-menu')),
          );
          expect(menuRect.left, greaterThanOrEqualTo(0));
          expect(menuRect.right, lessThanOrEqualTo(width));
          await tester.tap(find.text('Gói của tôi'));
          await tester.pumpAndSettle();
          expect(find.byType(SubscriptionScreen), findsOneWidget);
          expect(find.byKey(const ValueKey('account-menu')), findsNothing);
          expect(find.byType(BackButton), findsOneWidget);
          await tester.tap(find.byType(BackButton));
          await tester.pumpAndSettle();
          expect(find.byType(CareNestAccountTrigger), findsOneWidget);
          expect(find.byType(SubscriptionScreen), findsNothing);
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox());
          await tester.pump(const Duration(seconds: 3));
        },
      );
    }
  }

  testWidgets('legacy home menu opens the same subscription screen', (
    tester,
  ) async {
    await saveSession('Family');
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const HomeScreen(
          fullName: 'Test User',
          email: 'test@example.invalid',
        ),
      ),
    );
    await tester.tap(find.byTooltip('Tài khoản'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gói của tôi'));
    await tester.pumpAndSettle();
    expect(find.byType(SubscriptionScreen), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
  });

  for (final signedIn in [false, true]) {
    testWidgets('/subscriptions uses the session route (signedIn=$signedIn)', (
      tester,
    ) async {
      if (signedIn) await saveSession('Family');
      // Exercise the app's actual route factory without loading the home page's
      // unrelated remote images and requests.
      await tester.pumpWidget(
        Builder(
          builder: (context) {
            final app = const CareNestApp().build(context) as MaterialApp;
            return MaterialApp(
              theme: app.theme,
              onGenerateRoute: app.onGenerateRoute,
              home: const Scaffold(body: Text('Account origin')),
            );
          },
        ),
      );
      await tester.pumpAndSettle();
      final context = tester.element(find.byType(Navigator).first);
      Navigator.of(context).pushNamed('/subscriptions');
      await tester.pumpAndSettle();
      expect(
        find.byType(signedIn ? SubscriptionScreen : LoginScreen),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 3));
    });
  }

  testWidgets('other account menu navigation still opens its existing page', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        onGenerateRoute: (settings) {
          expect(settings.name, '/jobs?view=history');
          expect(
            (settings.arguments as AuthenticatedUser).hasRole('family'),
            isTrue,
          );
          return MaterialPageRoute(
            settings: settings,
            builder: (_) => const Scaffold(body: Text('History route')),
          );
        },
        home: Scaffold(
          appBar: AppBar(
            actions: [CareNestAccountTrigger(user: user('Family'))],
          ),
        ),
      ),
    );
    await tester.tap(find.byType(CareNestAccountTrigger));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lịch sử bài đăng'));
    await tester.pumpAndSettle();
    expect(find.text('History route'), findsOneWidget);
    expect(find.byType(SubscriptionScreen), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
  });

  test(
    'subscription reads use the configured URL and current session token',
    () async {
      final requests = <http.Request>[];
      final service = SubscriptionService(
        client: ApiClient(
          client: MockClient((request) async {
            requests.add(request);
            return http.Response(
              jsonEncode({'success': true, 'data': []}),
              200,
            );
          }),
        ),
      );
      for (final role in ['Family', 'Caregiver']) {
        await saveSession(role);
        await service.history();
        final request = requests.last;
        expect(
          request.url.toString(),
          '${ApiConfig.baseUrl}/subscriptions/history',
        );
        expect(request.method, 'GET');
        expect(request.headers['Authorization'], 'Bearer test-access-$role');
        expect(request.url.queryParameters, isEmpty);
        expect(request.body, isEmpty);
      }
    },
  );
}
