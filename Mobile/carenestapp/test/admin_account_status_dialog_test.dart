import 'package:carenestapp/features/admin/data/admin_account_service.dart';
import 'package:carenestapp/features/admin/models/admin_account_models.dart';
import 'package:carenestapp/features/admin/presentation/admin_account_management_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeAccountService extends AdminAccountService {
  final account = AdminAccount(
    id: '00000000-0000-0000-0000-000000000002',
    email: 'family@example.com',
    firstName: 'Family', lastName: 'Test', phoneNumber: null,
    status: 1, emailConfirmed: true, isDeleted: false,
    createdAt: DateTime(2026, 11, 1), lastLoginAt: null, roles: const ['Family'],
  );
  int? submittedStatus;
  String? resetPasswordValue;
  String? resetReason;

  @override
  Future<AdminAccountPage> getAccounts({String? role, int? status, String? search,
    bool includeDeleted = false, int page = 1, int pageSize = 20}) async =>
    AdminAccountPage(items: [account], totalCount: 1, page: page, pageSize: pageSize);

  @override
  Future<AdminAccount> updateStatus(String id, int status, String reason) async {
    submittedStatus = status;
    return account;
  }

  @override
  Future<void> resetPassword(String id, String newPassword, String reason) async {
    resetPasswordValue = newPassword;
    resetReason = reason;
  }
}

void main() {
  testWidgets('opening and submitting account status dialog keeps widget tree valid', (tester) async {
    final service = _FakeAccountService();
    await tester.binding.setSurfaceSize(const Size(1600, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: SingleChildScrollView(
      child: AdminAccountManagementPage(service: service),
    ))));
    await tester.pump();
    await tester.pump();

    await tester.tap(find.byTooltip('Thao tác'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Đổi trạng thái'));
    await tester.pumpAndSettle();
    expect(find.text('Trạng thái mới'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.enterText(find.widgetWithText(TextFormField, 'Lý do'), 'Kiểm tra trạng thái');
    await tester.tap(find.text('Cập nhật trạng thái'));
    await tester.pumpAndSettle();
    expect(service.submittedStatus, 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('account reset requires matching password and audit reason', (tester) async {
    final service = _FakeAccountService();
    await tester.binding.setSurfaceSize(const Size(1600, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: SingleChildScrollView(
      child: AdminAccountManagementPage(service: service),
    ))));
    await tester.pump();
    await tester.pump();

    await tester.tap(find.byTooltip('Thao tác'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Đặt lại mật khẩu').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Mật khẩu mới'), 'NewPass123!');
    await tester.enterText(find.widgetWithText(TextFormField, 'Nhập lại mật khẩu'), 'NewPass123!');
    await tester.enterText(find.widgetWithText(TextFormField, 'Lý do đặt lại mật khẩu'), 'Khách hàng yêu cầu hỗ trợ');
    await tester.tap(find.text('Đặt lại mật khẩu').last);
    await tester.pumpAndSettle();

    expect(service.resetPasswordValue, 'NewPass123!');
    expect(service.resetReason, 'Khách hàng yêu cầu hỗ trợ');
    expect(tester.takeException(), isNull);
  });
}
