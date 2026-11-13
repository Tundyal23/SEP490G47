import 'package:flutter_test/flutter_test.dart';

import 'package:carenestapp/features/moderator/models/moderator_dashboard_models.dart';

void main() {
  test('parses moderator dashboard summary and timelines', () {
    final dashboard = ModeratorDashboardStats.fromJson({
      'userStats': {
        'totalUsers': 24,
        'totalFamilies': 10,
        'totalCaregivers': 12,
        'activeUsers': 21,
      },
      'platformHealth': {'activeCareRequest': 7, 'totalContracts': 4},
      'moderationQueue': {
        'pendingVerifications': 2,
        'pendingCareRequests': 3,
        'pendingReports': 1,
        'last7Days': {
          'timeline': [
            {
              'label': 'T2',
              'pendingVerifications': 2,
              'pendingCareRequests': 3,
              'pendingReports': 1,
            },
          ],
        },
        'last30Days': {'timeline': []},
        'last12Months': {'timeline': []},
      },
      'moderationResults': {
        'last7Days': [
          {
            'label': 'T2',
            'verificationApproved': 2,
            'careApproved': 3,
            'verificationRejected': 1,
            'careRejected': 2,
          },
        ],
        'last30Days': [],
        'last12Months': [],
      },
      'userGrowth': {
        'last7Days': [
          {'label': 'T2', 'newUsers': 4},
        ],
        'last30Days': [],
        'last12Months': [],
      },
    });

    expect(dashboard.users.totalUsers, 24);
    expect(
      dashboard.queue.forPeriod(ModeratorDashboardPeriod.last7Days),
      hasLength(1),
    );
    expect(dashboard.results.last7Days.single.approved, 5);
    expect(dashboard.results.last7Days.single.rejected, 3);
    expect(dashboard.userGrowth.last7Days.single.newUsers, 4);
  });
}
