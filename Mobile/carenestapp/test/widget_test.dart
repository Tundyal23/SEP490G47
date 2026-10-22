import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:carenestapp/core/theme/app_theme.dart';
import 'package:carenestapp/features/auth/presentation/verification_pending_screen.dart';
import 'package:carenestapp/main.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  testWidgets('CareNest login screen renders', (tester) async {
    await tester.pumpWidget(const CareNestApp());
    await tester.pumpAndSettle();

    expect(find.text('Đăng nhập'), findsWidgets);
    expect(find.text('CareNest'), findsWidgets);
    expect(find.text('Đăng ký ngay'), findsOneWidget);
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
}

class CareNestAppForTest extends StatelessWidget {
  const CareNestAppForTest({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(theme: AppTheme.light, home: child);
  }
}
