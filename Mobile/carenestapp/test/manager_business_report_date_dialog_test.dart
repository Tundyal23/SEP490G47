import 'package:carenestapp/features/manager/presentation/manager_business_reports_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('report date picker opens as a compact dialog', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.binding.setSurfaceSize(const Size(1440, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: SingleChildScrollView(
        child: ManagerBusinessReportsPage(),
      )),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.date_range_outlined));
    await tester.pumpAndSettle();

    expect(find.text('Chọn khoảng thời gian'), findsOneWidget);
    expect(find.byType(CalendarDatePicker), findsOneWidget);
    final content = find.byKey(const Key('reportDateDialogContent'));
    expect(tester.getSize(content).width, lessThan(500));
    expect(tester.getSize(content).height, lessThan(700));
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Hủy'));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsNothing);
  });
}
