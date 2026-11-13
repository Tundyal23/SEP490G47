import 'package:carenestapp/features/auth/models/authenticated_user.dart';
import 'package:carenestapp/features/auth/presentation/login_screen.dart';
import 'package:carenestapp/features/home/presentation/home_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:carenestapp/core/theme/app_theme.dart';
import 'package:carenestapp/features/auth/presentation/verification_pending_screen.dart';
import 'package:carenestapp/features/moderator/presentation/moderator_shell.dart';
import 'package:carenestapp/main.dart';

void main() {
  setUpAll(() async {
    await (FontLoader('Lato')
          ..addFont(rootBundle.load('assets/fonts/Lato-Regular.ttf'))
          ..addFont(rootBundle.load('assets/fonts/Lato-Bold.ttf')))
        .load();
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('CareNest opens the public home screen', (tester) async {
    await tester.pumpWidget(const CareNestApp());
    await tester.pumpAndSettle();

    expect(find.byType(HomePage), findsOneWidget);
    expect(find.byType(LoginScreen), findsNothing);
    expect(find.text('CareNest'), findsWidgets);
  });

  testWidgets('OTP verification renders six input fields', (tester) async {
    await tester.pumpWidget(
      const CareNestAppForTest(
        child: VerificationPendingScreen(
          email: 'family@carenest.vn',
          message: 'Vui lòng xác thực email.',
        ),
      ),
    );

    expect(find.text('Xác thực email'), findsOneWidget);
    expect(find.text('family@carenest.vn'), findsOneWidget);
    expect(find.byType(EditableText), findsNWidgets(6));
    expect(find.text('Xác nhận mã OTP'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('moderator desktop shell exposes Blog and FAQ navigation', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const CareNestAppForTest(
        child: ModeratorShell(
          moderatorName: 'Moderator CareNest',
          user: AuthenticatedUser(
            id: 'moderator',
            email: 'moderator@example.invalid',
            firstName: 'Moderator',
            lastName: 'CareNest',
            roles: {'moderator'},
          ),
        ),
      ),
    );

    expect(find.text('Bảng điều khiển'), findsWidgets);
    expect(find.text('Quản lý blog'), findsOneWidget);
    expect(find.text('Quản lý hỏi đáp'), findsOneWidget);
    expect(find.text('Moderator CareNest'), findsWidgets);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
  });
}

class CareNestAppForTest extends StatelessWidget {
  const CareNestAppForTest({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(theme: AppTheme.light, home: child);
  }
}
