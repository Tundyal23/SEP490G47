import 'package:carenestapp/features/admin/presentation/widgets/admin_full_width_table.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Admin table fills panel width and scrolls on narrow screens', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 1100,
            child: AdminFullWidthTable(
              table: DataTable(
                columns: const [
                  DataColumn(label: Text('Tên')),
                  DataColumn(label: Text('Trạng thái')),
                ],
                rows: const [
                  DataRow(
                    cells: [DataCell(Text('Mai')), DataCell(Text('Hoạt động'))],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(tester.getSize(find.byType(DataTable)).width, 1100);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 230,
            child: AdminFullWidthTable(
              table: DataTable(
                columns: const [
                  DataColumn(label: Text('Tên người dùng')),
                  DataColumn(label: Text('Trạng thái tài khoản')),
                ],
                rows: const [
                  DataRow(
                    cells: [DataCell(Text('Mai')), DataCell(Text('Hoạt động'))],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(tester.getSize(find.byType(DataTable)).width, greaterThan(230));
    expect(tester.takeException(), isNull);
  });
}
