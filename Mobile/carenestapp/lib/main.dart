import 'package:flutter/material.dart';

import 'core/theme/app_theme.dart';
import 'features/auth/data/auth_service.dart';
import 'features/auth/models/authenticated_user.dart';
import 'features/auth/presentation/login_screen.dart';
import 'features/auth/presentation/session_gate.dart';
import 'features/blog/presentation/blog_page.dart';
import 'features/caregivers/presentation/caregiver_discovery_page.dart';
import 'features/faq/presentation/faq_page.dart';
import 'features/home/presentation/home_page.dart';
import 'features/jobs/presentation/jobs_page.dart';
import 'features/messages/presentation/messages_page.dart';
import 'features/moderator/presentation/moderator_shell.dart';
import 'features/notifications/presentation/notifications_page.dart';
import 'features/subscription/presentation/payment_result_screen.dart';
import 'features/subscription/presentation/subscription_screen.dart';
import 'features/verification/presentation/verification_requests_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const CareNestApp());
}

class CareNestApp extends StatelessWidget {
  const CareNestApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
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
      return _pageRoute(
        settings,
        user == null ? const SessionGate() : _SessionEntry(initialUser: user),
      );
    }
    if (uri.path == '/payment-result') {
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
              ? VerificationRequestsScreen(user: sessionUser)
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
          requireUser: true,
          builder: (sessionUser) => JobsPage(
            user: sessionUser!,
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
        if (user?.hasRole('moderator') == true) {
          return ModeratorShell(user: user!, moderatorName: user.displayName);
        }
        return HomePage(user: user);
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
