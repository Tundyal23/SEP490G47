import 'package:carenestapp/features/auth/models/authenticated_user.dart';
import 'package:carenestapp/features/admin/presentation/admin_shell.dart';
import 'package:carenestapp/features/auth/presentation/login_screen.dart';
import 'package:carenestapp/features/auth/presentation/register_screen.dart';
import 'package:carenestapp/features/blog/presentation/blog_page.dart';
import 'package:carenestapp/features/caregivers/presentation/caregiver_discovery_page.dart';
import 'package:carenestapp/features/care_tasks/presentation/care_tasks_page.dart';
import 'package:carenestapp/features/contact_requests/presentation/contact_requests_page.dart';
import 'package:carenestapp/features/contracts/presentation/care_agreements_page.dart';
import 'package:carenestapp/features/faq/presentation/faq_page.dart';
import 'package:carenestapp/features/finance/presentation/finance_shell.dart';
import 'package:carenestapp/features/home/presentation/home_page.dart';
import 'package:carenestapp/features/home/presentation/screen/change_password_screen.dart';
import 'package:carenestapp/features/home/presentation/screen/favorite_caregivers_screen.dart';
import 'package:carenestapp/features/home/presentation/screen/my_packages_screen.dart';
import 'package:carenestapp/features/home/presentation/screen/profile_screen.dart';
import 'package:carenestapp/features/home/presentation/screen/saved_posts_screen.dart';
import 'package:carenestapp/features/jobs/presentation/caregiver_application_history_page.dart';
import 'package:carenestapp/features/jobs/presentation/jobs_page.dart';
import 'package:carenestapp/features/messages/presentation/messages_page.dart';
import 'package:carenestapp/features/manager/presentation/manager_shell.dart';
import 'package:carenestapp/features/moderator/presentation/moderator_shell.dart';
import 'package:carenestapp/features/notifications/presentation/notifications_page.dart';
import 'package:carenestapp/features/reviews/presentation/family_reviews_page.dart';
import 'package:carenestapp/features/subscription/presentation/subscription_screen.dart';
import 'package:carenestapp/features/verification/presentation/verification_requests_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const family = AuthenticatedUser(
    id: 'family-1',
    email: 'family@example.test',
    firstName: 'Family',
    lastName: 'Test',
    roles: {'family'},
  );
  const caregiver = AuthenticatedUser(
    id: 'caregiver-1',
    email: 'caregiver@example.test',
    firstName: 'Caregiver',
    lastName: 'Test',
    roles: {'caregiver'},
  );
  const moderator = AuthenticatedUser(
    id: 'moderator-1',
    email: 'moderator@example.test',
    firstName: 'Moderator',
    lastName: 'Test',
    roles: {'moderator'},
  );
  const admin = AuthenticatedUser(
    id: 'admin-1',
    email: 'admin@example.test',
    firstName: 'Admin',
    lastName: 'Test',
    roles: {'admin'},
  );
  const manager = AuthenticatedUser(
    id: 'manager-1',
    email: 'manager@example.test',
    firstName: 'Manager',
    lastName: 'Test',
    roles: {'manager'},
  );
  const finance = AuthenticatedUser(
    id: 'finance-1',
    email: 'finance@example.test',
    firstName: 'Finance',
    lastName: 'Test',
    roles: {'financestaff'},
  );

  for (final width in [320.0, 393.0, 470.0]) {
    testWidgets('main app pages fit phone width $width', (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = Size(width, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final pages = <Widget>[
        const LoginScreen(),
        const RegisterScreen(),
        const HomePage(),
        const JobsPage(user: family),
        const CaregiverDiscoveryPage(user: family),
        const FaqPage(user: family),
        const BlogPage(user: family),
        const SavedPostsScreen(user: caregiver),
        const CareAgreementsPage(user: family),
        const CareTasksPage(user: family),
        const ContactRequestsPage(user: family),
        const CaregiverApplicationHistoryPage(user: caregiver),
        const MessagesPage(user: family),
        const NotificationsPage(user: family),
        const SubscriptionScreen(),
        const VerificationRequestsScreen(user: caregiver),
        const ProfileScreen(
          fullName: 'Family Test',
          email: 'family@example.test',
          role: 'Family',
          initialProfileData: {},
        ),
        const ChangePasswordScreen(),
        const FavoriteCaregiversScreen(user: family),
        const MyPackagesScreen(),
        const FamilyReviewsPage(),
        const AdminShell(user: admin),
        const ManagerShell(user: manager),
        const FinanceShell(user: finance),
        const ModeratorShell(user: moderator),
      ];
      final failures = <String>[];
      for (final page in pages) {
        await tester.pumpWidget(MaterialApp(home: page));
        await tester.pump();
        final initialError = tester.takeException();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)),
        );
        await tester.pump();
        final layoutError = initialError ?? tester.takeException();
        if (layoutError != null) {
          failures.add('${page.runtimeType}: $layoutError');
          for (final render
              in tester.allRenderObjects.whereType<RenderFlex>()) {
            var childrenExtent = 0.0;
            render.visitChildren((child) {
              if (child is RenderBox) {
                childrenExtent += render.direction == Axis.horizontal
                    ? child.size.width
                    : child.size.height;
              }
            });
            final available = render.direction == Axis.horizontal
                ? render.size.width
                : render.size.height;
            if (childrenExtent > available + 1) {
              // ignore: avoid_print
              print(
                'Overflow ${page.runtimeType}: $childrenExtent > $available ${render.toStringShallow()}',
              );
            }
          }
        }
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(milliseconds: 1));
      }
      expect(failures, isEmpty, reason: 'Overflows at $width px');
    });
  }
}
