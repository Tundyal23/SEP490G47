import 'package:carenestapp/features/jobs/models/caregiver_application_history_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'parses caregiver application history with dates and withdrawal access',
    () {
      final page = CaregiverApplicationHistoryResult.fromJson({
        'total': 14,
        'page': 2,
        'pageSize': 10,
        'items': [
          {
            'id': 'application-1',
            'careRequestId': 'request-1',
            'careRequestTitle': 'Chăm sóc tại nhà',
            'familyName': 'Gia đình CareNest',
            'city': 'Hồ Chí Minh',
            'district': 'Quận 1',
            'status': 0,
            'statusLabel': 'Đang chờ duyệt',
            'canWithdraw': true,
            'appliedAt': '2026-11-04T09:30:00Z',
          },
        ],
      });

      expect(page.totalPages, 2);
      expect(page.items.single.area, 'Quận 1, Hồ Chí Minh');
      expect(page.items.single.canWithdraw, isTrue);
      expect(page.items.single.appliedAt, isNotNull);
    },
  );
}
