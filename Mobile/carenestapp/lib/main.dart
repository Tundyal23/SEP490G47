import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'core/notifications/push_notification_service.dart';
import 'core/theme/app_theme.dart';
import 'firebase_options.dart';
import 'features/auth/data/auth_service.dart';
import 'features/auth/models/authenticated_user.dart';
import 'features/auth/presentation/login_screen.dart';
import 'features/auth/presentation/session_gate.dart';
import 'features/admin/presentation/admin_shell.dart';
import 'features/blog/presentation/blog_page.dart';
import 'features/caregivers/presentation/caregiver_discovery_page.dart';
import 'features/care_tasks/presentation/care_tasks_page.dart';
import 'features/contracts/presentation/care_agreements_page.dart';
import 'features/contact_requests/presentation/contact_requests_page.dart';
import 'features/finance/presentation/finance_shell.dart';
import 'features/faq/presentation/faq_page.dart';
import 'features/home/presentation/home_page.dart';
import 'features/home/presentation/screen/profile_screen.dart';
import 'features/jobs/presentation/jobs_page.dart';
import 'features/messages/presentation/messages_page.dart';
import 'features/moderator/presentation/moderator_shell.dart';
import 'features/notifications/presentation/notifications_page.dart';
import 'features/subscription/presentation/payment_result_screen.dart';
import 'features/subscription/presentation/subscription_screen.dart';
import 'features/subscription/data/subscription_platform.dart';
import 'features/jobs/presentation/caregiver_application_history_page.dart';
import 'features/manager/presentation/manager_shell.dart';
import 'features/home/presentation/screen/saved_posts_screen.dart';
import 'features/verification/presentation/verification_requests_page.dart';

final appNavigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (PushNotificationService.isSupportedPlatform) {
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    } catch (error, stackTrace) {
      if (kDebugMode) {
        debugPrint('Firebase initialization failed: $error\n$stackTrace');
      }
    }
  }

  runApp(CareNestApp(navigatorKey: appNavigatorKey));

  // Push setup must not prevent the app from opening if Firebase is unavailable.
  if (PushNotificationService.isSupportedPlatform && Firebase.apps.isNotEmpty) {
    unawaited(_initializePushNotifications());
  }
}

Future<void> _initializePushNotifications() async {
  try {
    await PushNotificationService.instance.initialize(appNavigatorKey);
  } catch (error, stackTrace) {
    if (kDebugMode) {
      debugPrint(
        'Push notification initialization failed: $error\n$stackTrace',
      );
    }
  }
}

class CareNestApp extends StatelessWidget {
  const CareNestApp({super.key, this.navigatorKey});

  final GlobalKey<NavigatorState>? navigatorKey;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      title: 'CareNest',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      onGenerateRoute: _generateRoute,
      onUnknownRoute: (settings) => _pageRoute(settings, const _SessionEntry()),
    );
  }

  Route<dynamic> _generateRoute(RouteSettings settings) {
    final uri = Uri.parse(settings.name ?? '/');
    final user = settings.arguments is AuthenticatedUser
        ? settings.arguments! as AuthenticatedUser
        : null;

    if (uri.path == '/') {
      return _pageRoute(settings, _SessionEntry(initialUser: user));
    }
    if (uri.path == '/payment-result') {
      if (isPlayConsumptionOnly) {
        return _pageRoute(
          settings,
          const SessionGate(authenticatedDestination: SubscriptionScreen()),
        );
      }
      final id =
          uri.queryParameters['transactionId'] ??
          Uri.base.queryParameters['transactionId'];
      if (id != null &&
          RegExp(r'^[0-9a-fA-F]{8}-(?:[0-9a-fA-F]{4}-){3}[0-9a-fA-F]{12}$')
              .hasMatch(id)) {
        return _pageRoute(
          settings,
          SessionGate(
            authenticatedDestination: PaymentResultScreen(transactionId: id),
          ),
        );
      }
      return _pageRoute(settings, const SessionGate());
    }
    if (uri.path == '/verifications') {
      return _pageRoute(
        settings,
        _SessionRoute(
          initialUser: user,
          requireUser: true,
          builder: (sessionUser) => sessionUser!.hasRole('caregiver')
              ? VerificationRequestsScreen(
                  user: sessionUser,
                  initialRequestId: uri.queryParameters['requestId'],
                )
              : const Scaffold(
                  body: Center(
                    child: Text('Bạn không có quyền truy cập Verification.'),
                  ),
                ),
        ),
      );
    }
    if (uri.path == '/subscriptions') {
      return _pageRoute(
        settings,
        _SessionRoute(
          initialUser: user,
          requireUser: true,
          builder: (_) => const SubscriptionScreen(),
        ),
      );
    }
    if (uri.path == '/jobs') {
      return _pageRoute(
        settings,
        _SessionRoute(
          initialUser: user,
          builder: (sessionUser) => JobsPage(
            user: sessionUser,
            initialViewMode: uri.queryParameters['view'],
            initialCareRequestId: uri.queryParameters['careRequestId'],
            openApplications: uri.queryParameters['openApplications'] == 'true',
          ),
        ),
      );
    }
    if (uri.path == '/caregivers') {
      return _pageRoute(
        settings,
        _SessionRoute(
          initialUser: user,
          builder: (sessionUser) => CaregiverDiscoveryPage(
            user: sessionUser,
            initialKeyword: uri.queryParameters['q'],
          ),
        ),
      );
    }
    if (uri.path == '/applications') {
      return _pageRoute(
        settings,
        _SessionRoute(
          initialUser: user,
          requireUser: true,
          builder: (sessionUser) => sessionUser!.hasRole('caregiver')
              ? CaregiverApplicationHistoryPage(
                  user: sessionUser,
                  initialApplicationId: uri.queryParameters['applicationId'],
                )
              : JobsPage(user: sessionUser),
        ),
      );
    }
    if (uri.path == '/contracts') {
      return _pageRoute(
        settings,
        _SessionRoute(
          initialUser: user,
          requireUser: true,
          builder: (sessionUser) =>
              sessionUser!.hasRole('family') || sessionUser.hasRole('caregiver')
              ? uri.queryParameters['contractId']?.isNotEmpty == true
                    ? CareAgreementDetailPage(
                        user: sessionUser,
                        contractId: uri.queryParameters['contractId']!,
                      )
                    : CareAgreementsPage(
                        user: sessionUser,
                        initialBookingId: uri.queryParameters['bookingId'],
                      )
              : HomePage(user: sessionUser),
        ),
      );
    }
    if (uri.path == '/care-tasks') {
      return _pageRoute(
        settings,
        _SessionRoute(
          initialUser: user,
          requireUser: true,
          builder: (sessionUser) =>
              sessionUser!.hasRole('family') || sessionUser.hasRole('caregiver')
              ? CareTasksPage(
                  user: sessionUser,
                  initialOccurrenceId: uri.queryParameters['occurrenceId'],
                )
              : HomePage(user: sessionUser),
        ),
      );
    }
    if (uri.path == '/contact-requests') {
      return _pageRoute(
        settings,
        _SessionRoute(
          initialUser: user,
          requireUser: true,
          builder: (sessionUser) =>
              sessionUser!.hasRole('family') || sessionUser.hasRole('caregiver')
              ? ContactRequestsPage(user: sessionUser)
              : HomePage(user: sessionUser),
        ),
      );
    }
    if (uri.path == '/profile') {
      return _pageRoute(
        settings,
        _SessionRoute(
          initialUser: user,
          requireUser: true,
          builder: (sessionUser) => ProfileScreen(
            fullName: sessionUser!.displayName,
            email: sessionUser.email,
            role: sessionUser.hasRole('caregiver') ? 'Caregiver' : 'Family',
          ),
        ),
      );
    }
    if (uri.path == '/verifications') {
      return _pageRoute(
        settings,
        _SessionRoute(
          initialUser: user,
          requireUser: true,
          builder: (sessionUser) => sessionUser!.hasRole('caregiver')
              ? VerificationRequestsScreen(user: sessionUser)
              : const Scaffold(
                  body: Center(
                    child: Text('Bạn không có quyền truy cập Verification.'),
                  ),
                ),
        ),
      );
    }
    if (uri.path == '/saved-posts') {
      return _pageRoute(
        settings,
        _SessionRoute(
          initialUser: user,
          requireUser: true,
          builder: (sessionUser) => sessionUser!.hasRole('caregiver')
              ? SavedPostsScreen(user: sessionUser)
              : HomePage(user: sessionUser),
        ),
      );
    }
    if (uri.path == '/blog') {
      return _pageRoute(
        settings,
        _SessionRoute(
          initialUser: user,
          builder: (sessionUser) => BlogPage(user: sessionUser),
        ),
      );
    }
    if (uri.pathSegments.length == 2 && uri.pathSegments.first == 'blog') {
      return _pageRoute(
        settings,
        _SessionRoute(
          initialUser: user,
          builder: (sessionUser) =>
              BlogDetailPage(slug: uri.pathSegments[1], user: sessionUser),
        ),
      );
    }
    if (uri.path == '/faq') {
      return _pageRoute(
        settings,
        _SessionRoute(
          initialUser: user,
          builder: (sessionUser) => FaqPage(user: sessionUser),
        ),
      );
    }
    if (uri.path == '/messages') {
      return _pageRoute(
        settings,
        _SessionRoute(
          initialUser: user,
          requireUser: true,
          builder: (sessionUser) => MessagesPage(
            user: sessionUser!,
            initialConversationId: uri.queryParameters['conversationId'],
          ),
        ),
      );
    }
    if (uri.path == '/notifications') {
      return _pageRoute(
        settings,
        _SessionRoute(
          initialUser: user,
          requireUser: true,
          builder: (sessionUser) => NotificationsPage(
            user: sessionUser!,
            initialNotificationId: uri.queryParameters['notificationId'],
          ),
        ),
      );
    }
    if (uri.path == '/moderator') {
      return _pageRoute(
        settings,
        _SessionRoute(
          initialUser: user,
          requireUser: true,
          builder: (sessionUser) => sessionUser!.hasRole('moderator')
              ? ModeratorShell(
                  user: sessionUser,
                  moderatorName: sessionUser.displayName,
                  initialSection: switch (uri.queryParameters['section']) {
                    'careRequests' => ModeratorSection.careRequests,
                    'verifications' => ModeratorSection.verifications,
                    'reports' => ModeratorSection.reports,
                    _ => ModeratorSection.dashboard,
                  },
                  initialEntityId: uri.queryParameters['entityId'],
                )
              : HomePage(user: sessionUser),
        ),
      );
    }
    if (uri.path == '/manager') {
      return _pageRoute(
        settings,
        _SessionRoute(
          initialUser: user,
          requireUser: true,
          builder: (sessionUser) => sessionUser!.hasRole('manager')
              ? ManagerShell(
                  user: sessionUser,
                )
              : HomePage(user: sessionUser),
        ),
      );
    }
    if (uri.path == '/finance') {
      return _pageRoute(
        settings,
        _SessionRoute(
          initialUser: user,
          requireUser: true,
          builder: (sessionUser) => sessionUser!.hasRole('financestaff')
              ? FinanceShell(
                  user: sessionUser,
                  initialPageIndex: switch (uri.queryParameters['section']) {
                    'transactions' => 1,
                    'plans' => 2,
                    _ => 0,
                  },
                )
              : HomePage(user: sessionUser),
        ),
      );
    }
    if (uri.path == '/admin') {
      return _pageRoute(
        settings,
        _SessionRoute(
          initialUser: user,
          requireUser: true,
          builder: (sessionUser) => sessionUser!.hasRole('admin')
              ? AdminShell(
                  user: sessionUser,
                  initialPageIndex: switch (uri.queryParameters['section']) {
                    'accounts' => 1,
                    'master-data' => 2,
                    'system-announcements' => 3,
                    'audit-logs' => 4,
                    _ => 0,
                  },
                )
              : HomePage(user: sessionUser),
        ),
      );
    }
    return _pageRoute(settings, _SessionEntry(initialUser: user));
  }

  MaterialPageRoute<dynamic> _pageRoute(RouteSettings settings, Widget page) =>
      MaterialPageRoute<dynamic>(settings: settings, builder: (_) => page);
}

class _SessionEntry extends StatefulWidget {
  const _SessionEntry({this.initialUser});

  final AuthenticatedUser? initialUser;

  @override
  State<_SessionEntry> createState() => _SessionEntryState();
}

class _SessionEntryState extends State<_SessionEntry> {
  late final Future<AuthenticatedUser?> _user = widget.initialUser == null
      ? AuthService().restoreUser()
      : Future.value(widget.initialUser);

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<AuthenticatedUser?>(
      future: _user,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final user = snapshot.data;
        if (user?.hasRole('admin') == true) {
          return AdminShell(user: user!);
        }
        if (user?.hasRole('manager') == true) {
          return ManagerShell(user: user!);
        }
        if (user?.hasRole('financestaff') == true) {
          return FinanceShell(user: user!);
        }
        if (user?.hasRole('moderator') == true) {
          return ModeratorShell(user: user!, moderatorName: user.displayName);
        }
        if (user == null) return const HomePage();
        return const SessionGate();
      },
    );
  }
}

class _SessionRoute extends StatefulWidget {
  const _SessionRoute({
    required this.builder,
    this.initialUser,
    this.requireUser = false,
  });

  final AuthenticatedUser? initialUser;
  final bool requireUser;
  final Widget Function(AuthenticatedUser? user) builder;

  @override
  State<_SessionRoute> createState() => _SessionRouteState();
}

class _SessionRouteState extends State<_SessionRoute> {
  late final Future<AuthenticatedUser?> _user = widget.initialUser == null
      ? AuthService().restoreUser()
      : Future.value(widget.initialUser);

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<AuthenticatedUser?>(
      future: _user,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final user = snapshot.data;
        if (widget.requireUser && user == null) return const LoginScreen();
        return widget.builder(user);
      },
    );
  }
}

// Kept as an alias so existing integrations that import MyApp do not break.
class MyApp extends CareNestApp {
  const MyApp({super.key});
}
