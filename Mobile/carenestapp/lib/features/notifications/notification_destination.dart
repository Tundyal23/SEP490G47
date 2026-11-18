import '../auth/models/authenticated_user.dart';
import 'models/app_notification.dart';

/// Resolves only CareNest routes. A notification never opens an arbitrary URL.
String? notificationDestination(AppNotification item, AuthenticatedUser user) {
  final action = item.actionUrl?.trim();
  if (action == null || action.isEmpty) return null;
  final uri = Uri.tryParse(action);
  if (uri == null || uri.hasScheme || uri.hasAuthority) return null;
  final parts = uri.pathSegments.where((part) => part.isNotEmpty).toList();
  if (parts.isEmpty) return null;
  final id = parts.length > 1 ? parts.last : null;
  String withId(String path, String key) =>
      '$path?$key=${Uri.encodeQueryComponent(id!)}';

  if (parts.length == 1 && parts.first == 'messages') {
    return '/messages${uri.hasQuery ? '?${uri.query}' : ''}';
  }

  if (parts.first == 'moderator' && user.hasRole('moderator')) {
    if (parts.length >= 3 && parts[1] == 'reports') {
      return '/moderator?section=reports&entityId=${Uri.encodeQueryComponent(id!)}';
    }
    if (parts.length >= 3 && parts[1] == 'verification-requests') {
      return '/moderator?section=verifications&entityId=${Uri.encodeQueryComponent(id!)}';
    }
    if (parts.length >= 3 && parts[1] == 'care-requests') {
      return '/moderator?section=careRequests&entityId=${Uri.encodeQueryComponent(id!)}';
    }
    if (parts.length == 2 && parts[1] == 'reports') {
      return '/moderator?section=reports';
    }
    return parts.length == 1 ? '/moderator' : null;
  }
  if (parts.first == 'manager' && user.hasRole('manager')) {
    if (parts.length >= 3 && parts[1] == 'reports') {
      return '/manager?section=reports&entityId=${Uri.encodeQueryComponent(id!)}';
    }
    return parts.length == 1 ? '/manager' : null;
  }
  if (parts.first == 'admin' && user.hasRole('admin')) {
    final section = parts.length > 1 ? parts[1] : '';
    return switch (section) {
      '' => '/admin',
      'accounts' ||
      'master-data' ||
      'system-announcements' ||
      'audit-logs' => '/admin?section=$section',
      _ => null,
    };
  }
  if (parts.first == 'finance' && user.hasRole('financestaff')) {
    final section = parts.length > 1 ? parts[1] : '';
    return switch (section) {
      '' => '/finance',
      'transactions' || 'plans' => '/finance?section=$section',
      _ => null,
    };
  }

  if (!user.hasRole('family') && !user.hasRole('caregiver')) return null;
  switch (parts.first) {
    case 'subscriptions':
      return '/subscriptions';
    case 'contact-requests':
      return '/contact-requests';
    case 'profile':
      return '/profile';
    case 'verification-requests':
      return user.hasRole('caregiver')
          ? (id == null
                ? '/verifications'
                : withId('/verifications', 'requestId'))
          : null;
    case 'care-requests':
      if (id == null) return '/jobs';
      if (user.hasRole('family')) {
        final requestId = Uri.encodeQueryComponent(id);
        final applications = item.type == 23 ? '&openApplications=true' : '';
        return '/jobs?view=history&careRequestId=$requestId$applications';
      }
      return withId('/jobs', 'careRequestId');
    case 'care-applications':
      return user.hasRole('caregiver')
          ? (id == null
                ? '/applications'
                : withId('/applications', 'applicationId'))
          : '/jobs?view=history';
    case 'bookings':
      return id == null ? '/contracts' : withId('/contracts', 'bookingId');
    case 'contracts':
      return id == null ? '/contracts' : withId('/contracts', 'contractId');
    case 'shifts':
      return '/care-tasks';
    case 'care-tasks':
      return id == null ? '/care-tasks' : withId('/care-tasks', 'occurrenceId');
    default:
      return null;
  }
}
