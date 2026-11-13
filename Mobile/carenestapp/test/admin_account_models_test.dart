import 'package:carenestapp/features/admin/models/admin_account_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses account page and keeps its single assigned role', () {
    final page = AdminAccountPage.fromJson({
      'items': [
        {
          'id': 'account-1',
          'email': 'admin@carenest.local',
          'firstName': 'Admin',
          'lastName': 'CareNest',
          'phoneNumber': null,
          'status': 1,
          'emailConfirmed': true,
          'isDeleted': false,
          'createdAt': '2026-11-07T09:00:00Z',
          'lastLoginAt': null,
          'roles': ['Admin'],
        },
      ],
      'totalCount': 21,
      'page': 2,
      'pageSize': 20,
    });

    expect(page.totalPages, 2);
    expect(page.items.single.fullName, 'Admin CareNest');
    expect(page.items.single.role, 'Admin');
    expect(page.items.single.isDeleted, isFalse);
  });
}
