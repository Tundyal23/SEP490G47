import 'package:carenestapp/features/auth/presentation/login_screen.dart';
import 'package:carenestapp/features/home/presentation/home_page.dart';
import 'package:carenestapp/features/jobs/presentation/jobs_page.dart';
import 'package:carenestapp/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('the root route opens public Home without a session', (
    tester,
  ) async {
    await tester.pumpWidget(const CareNestApp());
    await tester.pumpAndSettle();

    expect(find.byType(HomePage), findsOneWidget);
    expect(find.byType(LoginScreen), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  for (final (label, destination) in [
    ('Trang chủ', HomePage),
    ('Tìm việc chăm sóc', JobsPage),
  ]) {
    testWidgets('login navigation opens $label without a session', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(1600, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(const CareNestApp());
      await tester.pumpAndSettle();
      final context = tester.element(find.byType(HomePage));
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();

      expect(find.byType(destination), findsOneWidget);
      expect(find.byType(LoginScreen), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 3));
    });
  }

  testWidgets('public navigation tabs leave the login screen', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1600, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        home: const LoginScreen(),
        onGenerateRoute: (settings) => MaterialPageRoute<void>(
          builder: (_) => Scaffold(
            body: Center(child: Text('${settings.name} destination')),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Blog'));
    await tester.pumpAndSettle();

    expect(find.text('/blog destination'), findsOneWidget);
    expect(find.byType(LoginScreen), findsNothing);
  });
}
