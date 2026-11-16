import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:carenestapp/features/finance/data/finance_plan_service.dart';
import 'package:carenestapp/features/finance/presentation/finance_plan_editor.dart';

void main() {
  testWidgets('only shows benefits for the selected plan role', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: FinancePlanEditor(
              service: FinancePlanService(),
              onCancel: () {},
              onSaved: () {},
            ),
          ),
        ),
      ),
    );

    expect(find.text('Yêu cầu chăm sóc mỗi tháng'), findsOneWidget);
    expect(find.text('Lượt yêu cầu liên hệ mỗi tháng'), findsOneWidget);
    expect(find.text('Thời hạn hiển thị yêu cầu (ngày)'), findsOneWidget);
    expect(find.text('Gợi ý người chăm sóc phù hợp'), findsOneWidget);
    expect(find.text('Lượt ứng tuyển mỗi tháng'), findsNothing);
    expect(find.text('Huy hiệu hồ sơ nổi bật'), findsNothing);

    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Người chăm sóc').last);
    await tester.pumpAndSettle();

    expect(find.text('Lượt ứng tuyển mỗi tháng'), findsOneWidget);
    expect(find.text('Huy hiệu hồ sơ nổi bật'), findsOneWidget);
    expect(find.text('Ưu tiên trong kết quả tìm kiếm'), findsOneWidget);
    expect(find.text('Gợi ý công việc chăm sóc phù hợp'), findsOneWidget);
    expect(find.text('Yêu cầu chăm sóc mỗi tháng'), findsNothing);
    expect(find.text('Lượt yêu cầu liên hệ mỗi tháng'), findsNothing);
    expect(find.text('Thời hạn hiển thị yêu cầu (ngày)'), findsNothing);

    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gia đình').last);
    await tester.pumpAndSettle();

    expect(find.text('Yêu cầu chăm sóc mỗi tháng'), findsOneWidget);
    expect(find.text('Lượt yêu cầu liên hệ mỗi tháng'), findsOneWidget);
    expect(find.text('Lượt ứng tuyển mỗi tháng'), findsNothing);
    expect(find.text('Huy hiệu hồ sơ nổi bật'), findsNothing);
  });
}
