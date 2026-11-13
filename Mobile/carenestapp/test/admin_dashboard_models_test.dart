import 'package:carenestapp/features/admin/models/admin_dashboard_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses admin dashboard statistics', () {
    final stats = AdminDashboardStats.fromJson({
      'accountOverview': {
        'totalUsers': 30,
        'families': 12,
        'caregivers': 15,
        'admins': 1,
        'managers': 2,
        'moderators': 3,
        'financeStaff': 1,
        'activeUsers': 24,
        'inactiveUsers': 2,
        'pendingUsers': 3,
        'bannedUsers': 1,
        'newUsersLast7Days': 4,
      },
      'masterDataOverview': {
        'totalSkills': 11,
        'activeSkills': 8,
        'inactiveSkills': 3,
        'totalContractTemplates': 4,
        'activeContractTemplates': 3,
        'inactiveContractTemplates': 1,
      },
      'announcementOverview': {
        'activeAnnouncements': 2,
        'archivedAnnouncements': 1,
        'createdLast7Days': 1,
      },
      'auditOverview': {
        'activitiesLast24Hours': 4,
        'activitiesLast7Days': 11,
        'recentActivities': [
          {
            'action': 'Admin.Account.Updated',
            'entityType': 'User',
            'actorName': 'Nguyen An',
            'createdAt': '2026-11-02T10:00:00Z',
          },
        ],
      },
    });

    expect(stats.accounts.totalUsers, 30);
    expect(stats.accounts.newUsersLast7Days, 4);
    expect(stats.masterData.activeSkills, 8);
    expect(stats.announcements.activeAnnouncements, 2);
    expect(stats.audit.recentActivities.single.actorName, 'Nguyen An');
  });
}
