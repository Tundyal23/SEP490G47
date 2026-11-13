import 'package:carenestapp/features/admin/models/admin_system_announcement_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses announcement delivery counts and pagination', () {
    final page = AdminSystemAnnouncementListPage.fromJson({
      'totalCount': 23,
      'page': 2,
      'pageSize': 10,
      'items': [
        {
          'id': 'announcement-1',
          'title': 'Bảo trì hệ thống',
          'contentPreview': 'CareNest sẽ bảo trì tối nay.',
          'targetType': 'Role',
          'targetRole': 'Caregiver',
          'isArchived': false,
          'recipientCount': 12,
          'readCount': 7,
          'unreadCount': 5,
          'createdAt': '2026-11-07T08:30:00Z',
        },
      ],
    });

    expect(page.totalPages, 3);
    expect(page.items, hasLength(1));
    expect(page.items.single.audienceLabel, 'Người chăm sóc');
    expect(page.items.single.readCount, 7);
    expect(page.items.single.unreadCount, 5);
  });
}
