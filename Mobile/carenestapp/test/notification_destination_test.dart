import 'package:flutter_test/flutter_test.dart';
import 'package:carenestapp/features/auth/models/authenticated_user.dart';
import 'package:carenestapp/features/notifications/models/app_notification.dart';
import 'package:carenestapp/features/notifications/notification_destination.dart';

void main() {
  AuthenticatedUser user(String role) => AuthenticatedUser(
    id: 'user-1',
    email: 'test@carenest.local',
    firstName: 'Test',
    lastName: 'User',
    roles: {role},
  );

  AppNotification notification(String? url, {int type = 0}) => AppNotification(
    id: 'notification-1',
    title: 'Thông báo',
    content: 'Nội dung',
    type: type,
    typeLabel: 'Thông báo',
    isRead: false,
    createdAt: DateTime(2026),
    actionUrl: url,
  );

  test('moderator opens the exact care request, report, or verification', () {
    final moderator = user('moderator');
    expect(
      notificationDestination(
        notification('/moderator/care-requests/request-1'),
        moderator,
      ),
      '/moderator?section=careRequests&entityId=request-1',
    );
    expect(
      notificationDestination(
        notification('/moderator/reports/report-1'),
        moderator,
      ),
      '/moderator?section=reports&entityId=report-1',
    );
    expect(
      notificationDestination(
        notification('/moderator/verification-requests/verify-1'),
        moderator,
      ),
      '/moderator?section=verifications&entityId=verify-1',
    );
  });

  test('manager opens the escalated report while other roles cannot', () {
    final item = notification('/manager/reports/report-1');
    expect(
      notificationDestination(item, user('manager')),
      '/manager?section=reports&entityId=report-1',
    );
    expect(notificationDestination(item, user('caregiver')), isNull);
  });

  test(
    'family application notification opens applications for that request',
    () {
      expect(
        notificationDestination(
          notification('/care-requests/request-1', type: 23),
          user('family'),
        ),
        '/jobs?view=history&careRequestId=request-1&openApplications=true',
      );
    },
  );

  test('caregiver application and care task links retain their ids', () {
    final caregiver = user('caregiver');
    expect(
      notificationDestination(
        notification('/care-applications/application-1'),
        caregiver,
      ),
      '/applications?applicationId=application-1',
    );
    expect(
      notificationDestination(
        notification('/care-tasks/occurrences/occurrence-1'),
        caregiver,
      ),
      '/care-tasks?occurrenceId=occurrence-1',
    );
    expect(
      notificationDestination(
        notification('/verification-requests/verify-1'),
        caregiver,
      ),
      '/verifications?requestId=verify-1',
    );
  });

  test('booking and contract notifications open the related agreement', () {
    final family = user('family');
    expect(
      notificationDestination(notification('/bookings/booking-1'), family),
      '/contracts?bookingId=booking-1',
    );
    expect(
      notificationDestination(notification('/contracts/contract-1'), family),
      '/contracts?contractId=contract-1',
    );
  });

  test('moderator message link retains its conversation id', () {
    expect(
      notificationDestination(
        notification('/messages?conversationId=conversation-1'),
        user('moderator'),
      ),
      '/messages?conversationId=conversation-1',
    );
  });

  test('staff links open the relevant dashboard section', () {
    expect(
      notificationDestination(
        notification('/admin/system-announcements'),
        user('admin'),
      ),
      '/admin?section=system-announcements',
    );
    expect(
      notificationDestination(
        notification('/finance/transactions'),
        user('financestaff'),
      ),
      '/finance?section=transactions',
    );
  });

  test('unknown and external links do not open another page', () {
    final family = user('family');
    expect(notificationDestination(notification(null), family), isNull);
    expect(notificationDestination(notification('/unknown/1'), family), isNull);
    expect(
      notificationDestination(notification('https://example.com'), family),
      isNull,
    );
  });
}
