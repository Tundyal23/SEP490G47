import 'package:carenestapp/features/auth/models/authenticated_user.dart';
import 'package:carenestapp/features/manager/presentation/manager_shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const user = AuthenticatedUser(
    id: '00000000-0000-0000-0000-000000000001',
    email: 'manager@carenest.local',
    firstName: 'Manager',
    lastName: 'Test',
    roles: {'manager'},
  );

  testWidgets('Manager pages can be replaced without widget tree assertions', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1600, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MaterialApp(home: ManagerShell(user: user)));
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.takeException(), isNull);

    expect(find.text('Báo cáo vi phạm'), findsNothing);
    for (final label in ['Quản lý tài khoản', 'Bảng điều hành']) {
      await tester.tap(find.text(label).first);
      await tester.pump();
      expect(tester.takeException(), isNull, reason: 'Chuyển sang $label');
    }

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
