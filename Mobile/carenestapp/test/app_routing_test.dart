import 'package:carenestapp/core/network/session_store.dart';
import 'package:carenestapp/features/auth/models/auth_result.dart';
import 'package:carenestapp/features/auth/presentation/auth_navigation.dart';
import 'package:carenestapp/features/auth/presentation/login_screen.dart';
import 'package:carenestapp/features/auth/presentation/session_gate.dart';
import 'package:carenestapp/features/moderator/presentation/moderator_shell.dart';
import 'package:carenestapp/features/subscription/presentation/payment_result_screen.dart';
import 'package:carenestapp/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() async {
    await (FontLoader('Lato')
          ..addFont(rootBundle.load('assets/fonts/Lato-Regular.ttf'))
          ..addFont(rootBundle.load('assets/fonts/Lato-Bold.ttf')))
        .load();
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));

  for (final path in [
    '/jobs',
    '/messages?conversationId=test-conversation',
    '/subscriptions',
    '/verifications',
    '/moderator',
    '/payment-result?transactionId=12345678-1234-1234-1234-123456789abc',
    '/payment-result?transactionId=invalid',
    '/payment-result',
  ]) {
    testWidgets('anonymous access to $path shows login', (tester) async {
      await tester.pumpWidget(const CareNestApp());
      await tester.pumpAndSettle();

      final context = tester.element(find.byType(LoginScreen));
      Navigator.of(context).pushNamed(path);
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.byType(PaymentResultScreen), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('payment callback preserves the transaction and session gate', (
    tester,
  ) async {
    const transactionId = '12345678-1234-1234-1234-123456789abc';
    const settings = RouteSettings(
      name: '/payment-result?transactionId=$transactionId',
    );
    late MaterialPageRoute<dynamic> route;
    await tester.pumpWidget(
      Builder(
        builder: (context) {
          final app = const CareNestApp().build(context) as MaterialApp;
          route = app.onGenerateRoute!(settings) as MaterialPageRoute<dynamic>;
          return MaterialApp(theme: app.theme, home: route.builder(context));
        },
      ),
    );
    await tester.pumpAndSettle();

    expect(route.settings, same(settings));
    final gate = tester.widget<SessionGate>(find.byType(SessionGate));
    final destination = gate.authenticatedDestination! as PaymentResultScreen;
    expect(destination.transactionId, transactionId);
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
    route.dispose();
  });

  testWidgets('restored moderator session opens the moderator shell', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await SessionStore.save({
      'accessToken': 'test-token',
      'refreshToken': 'test-refresh',
      'user': {
        'id': 'moderator',
        'email': 'moderator@example.invalid',
        'roles': ['Moderator'],
      },
    });
    await tester.pumpWidget(const CareNestApp());
    await tester.pumpAndSettle();
    expect(find.byType(ModeratorShell), findsOneWidget);
    expect(find.byType(LoginScreen), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
    expect(tester.takeException(), isNull);
  });

  testWidgets('successful moderator authentication keeps role navigation', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const CareNestApp());
    await tester.pumpAndSettle();

    navigateAfterAuthentication(
      tester.element(find.byType(LoginScreen)),
      const AuthResult(
        success: true,
        message: 'OK',
        data: {
          'user': {
            'id': 'test-moderator',
            'email': 'moderator@example.invalid',
            'firstName': 'Test',
            'lastName': 'Moderator',
            'roles': ['Moderator'],
          },
        },
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsNothing);
    expect(find.byType(ModeratorShell), findsOneWidget);
    expect(find.text('Quản lý blog'), findsOneWidget);
    expect(find.text('Quản lý hỏi đáp'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
    expect(tester.takeException(), isNull);
  });
}
