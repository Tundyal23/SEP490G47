import 'package:carenestapp/features/auth/models/authenticated_user.dart';
import 'package:carenestapp/features/jobs/presentation/jobs_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  for (final width in [320.0, 393.0, 480.0]) {
    testWidgets('jobs header fits a signed-in phone at $width', (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = Size(width, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const MaterialApp(
          home: JobsPage(
            user: AuthenticatedUser(
              id: 'family-1',
              email: 'family@example.test',
              firstName: 'Family',
              lastName: 'Test',
              roles: {'family'},
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.byTooltip('Mở menu'), findsOneWidget);
      expect(find.byTooltip('Thông báo'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 3));
    });
  }
}
