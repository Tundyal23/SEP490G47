import 'package:carenestapp/features/manager/models/manager_dashboard_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses manager operational dashboard statistics', () {
    final stats = ManagerDashboardStats.fromJson({
      'careOperations': {
        'totalCareRequests': 12,
        'pendingModerationCareRequests': 2,
        'publicCareRequests': 7,
        'hiddenCareRequests': 1,
        'expiredCareRequests': 1,
        'rejectedCareRequests': 1,
        'totalApplications': 20,
        'pendingApplications': 5,
        'approvedApplications': 10,
        'rejectedApplications': 3,
        'withdrawnApplications': 2,
        'totalBookings': 8,
        'confirmedBookings': 6,
        'upcomingBookings': 3,
        'activeBookings': 2,
      },
      'contractOverview': {
        'totalContracts': 8,
        'fullySignedContracts': 6,
        'pendingSignatureContracts': 2,
        'activeContracts': 3,
        'completedContracts': 2,
      },
      'seriousReportOverview': {'pendingManagerDecisions': 1},
      'activityOverview': {
        'activitiesLast24Hours': 4,
        'activitiesLast7Days': 12,
        'recentActivities': [
          {
            'action': 'Moderator.CareRequest.Approved',
            'entityType': 'CareRequest',
            'actorName': 'Minh Kiem Duyet',
            'createdAt': '2026-11-02T10:00:00Z',
          },
        ],
      },
    });

    expect(stats.careOperations.pendingApplications, 5);
    expect(stats.contracts.pendingSignatureContracts, 2);
    expect(stats.seriousReports.pendingManagerDecisions, 1);
    expect(
      stats.activities.recentActivities.single.actorName,
      'Minh Kiem Duyet',
    );
  });
}
