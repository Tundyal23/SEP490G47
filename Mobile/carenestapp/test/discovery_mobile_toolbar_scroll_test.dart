import 'package:carenestapp/features/caregivers/presentation/caregiver_discovery_page.dart';
import 'package:carenestapp/features/jobs/presentation/jobs_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  for (final page in <Widget>[
    const JobsPage(),
    const CaregiverDiscoveryPage(),
  ]) {
    testWidgets('${page.runtimeType} scrolls the mobile filters away', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(393, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(MaterialApp(home: page));
      await tester.pump();
      expect(tester.takeException(), isNull);

      final subscription = find.text('Gói đăng ký');
      final before = tester.getTopLeft(subscription).dy;
      await tester.drag(subscription, const Offset(0, -240));
      await tester.pump();

      expect(tester.getTopLeft(subscription).dy, lessThan(before));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 3));
    });
  }
}
