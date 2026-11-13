import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../auth/data/auth_service.dart';
import '../../auth/models/authenticated_user.dart';
import '../../subscription/presentation/subscription_screen.dart';
import '../../reviews/presentation/family_reviews_page.dart';
import 'screen/change_password_screen.dart';
import 'screen/favorite_caregivers_screen.dart';
import 'screen/profile_screen.dart';
import 'screen/saved_posts_screen.dart';

Future<void> showAccountMenuForUser(
  BuildContext context,
  AuthenticatedUser user, {
  Future<void> Function()? onLogout,
}) async {
  void handleAction(_AccountAction action) =>
      _handleAccountAction(context, user, action, onLogout: onLogout);

  if (MediaQuery.sizeOf(context).width < 700) {
    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Đóng menu tài khoản',
      barrierColor: Colors.black.withValues(alpha: 0.58),
      transitionDuration: const Duration(milliseconds: 280),
      pageBuilder: (_, _, _) => Align(
        alignment: Alignment.centerRight,
        child: FractionallySizedBox(
          widthFactor: MediaQuery.sizeOf(context).width < 360 ? 0.9 : 0.7,
          heightFactor: 1,
          child: _AccountMenu(
            key: const ValueKey('account-menu'),
            user: user,
            sidePanel: true,
            onSelect: handleAction,
          ),
        ),
      ),
      transitionBuilder: (_, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(1, 0),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        );
      },
    );
    return;
  }

  final menu = _AccountMenu(
    key: const ValueKey('account-menu'),
    user: user,
    onSelect: handleAction,
  );

  await showDialog<void>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.18),
    builder: (_) => Align(
      alignment: Alignment.topRight,
      child: Padding(
        padding: const EdgeInsets.only(top: 76, right: 24, bottom: 24),
        child: SizedBox(width: 370, child: menu),
      ),
    ),
  );
}

Future<void> _handleAccountAction(
  BuildContext context,
  AuthenticatedUser user,
  _AccountAction action, {
  Future<void> Function()? onLogout,
}) async {
  Navigator.of(context, rootNavigator: true).pop();

  switch (action) {
    case _AccountAction.profile:
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ProfileScreen(
            fullName: user.displayName,
            email: user.email,
            role: user.hasRole('caregiver') ? 'Caregiver' : 'Family',
          ),
        ),
      );
    case _AccountAction.changePassword:
      await Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const ChangePasswordScreen()),
      );
    case _AccountAction.subscription:
      await Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const SubscriptionScreen()),
      );
    case _AccountAction.postHistory:
      await Navigator.of(context)
          .pushNamed('/jobs?view=history', arguments: user);
    case _AccountAction.applicationHistory:
      await Navigator.of(context).pushNamed('/applications', arguments: user);
    case _AccountAction.contracts:
      await Navigator.of(context).pushNamed('/contracts', arguments: user);
    case _AccountAction.hireHistory:
      await Navigator.of(context).pushNamed('/contracts', arguments: user);
    case _AccountAction.careTasks:
      await Navigator.of(context).pushNamed('/care-tasks', arguments: user);
    case _AccountAction.contactRequests:
      await Navigator.of(context)
          .pushNamed('/contact-requests', arguments: user);
    case _AccountAction.savedPosts:
      await Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => SavedPostsScreen(user: user)),
      );
    case _AccountAction.favorites:
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => FavoriteCaregiversScreen(user: user),
        ),
      );
    case _AccountAction.messages:
      await Navigator.of(context).pushNamed('/messages', arguments: user);
    case _AccountAction.verification:
      await Navigator.of(context).pushNamed('/verifications', arguments: user);
    case _AccountAction.reviews:
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => const FamilyReviewsPage(),
        ),
      );
    case _AccountAction.logout:
      if (onLogout != null) {
        await onLogout();
      } else {
        await AuthService().logout();
        if (context.mounted) {
          Navigator.of(context).pushNamedAndRemoveUntil('/', (_) => false);
        }
      }
  }
}

enum _AccountAction {
  profile,
  changePassword,
  subscription,
  postHistory,
  applicationHistory,
  contracts,
  hireHistory,
  careTasks,
  contactRequests,
  savedPosts,
  reviews,
  favorites,
  messages,
  verification,
  logout,
}

class _AccountMenu extends StatelessWidget {
  const _AccountMenu({
    super.key,
    required this.user,
    required this.onSelect,
    this.sidePanel = false,
  });

  final AuthenticatedUser user;
  final ValueChanged<_AccountAction> onSelect;
  final bool sidePanel;

  @override
  Widget build(BuildContext context) {
    final caregiver = user.hasRole('caregiver');
    return Material(
      color: const Color(0xFFFFFCF8),
      borderRadius: sidePanel
          ? const BorderRadius.only(
              topLeft: Radius.circular(24),
              bottomLeft: Radius.circular(24),
            )
          : BorderRadius.circular(26),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        top: sidePanel,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 12, 12),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 25,
                    backgroundColor: CareNestColors.mist,
                    backgroundImage: user.avatarUrl == null
                        ? null
                        : NetworkImage(user.avatarUrl!),
                    child: user.avatarUrl == null
                        ? Text(
                            user.initial,
                            style: const TextStyle(
                              color: CareNestColors.forest,
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                            ),
                          )
                        : null,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user.displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: CareNestColors.ink,
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${user.roleLabel} · ${user.email}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: CareNestColors.muted,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: CareNestColors.border),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 18),
                children: [
                  AccountMenuItemHover(
                    icon: Icons.person_outline_rounded,
                    title: 'Xem hồ sơ',
                    onTap: () => onSelect(_AccountAction.profile),
                  ),
                  if (!user.isGoogleAccount)
                    AccountMenuItemHover(
                      icon: Icons.password_rounded,
                      title: 'Đổi mật khẩu',
                      onTap: () => onSelect(_AccountAction.changePassword),
                    ),
                  AccountMenuItemHover(
                    icon: Icons.workspace_premium_outlined,
                    title: 'Gói của tôi',
                    onTap: () => onSelect(_AccountAction.subscription),
                  ),
                  if (!caregiver)
                    AccountMenuItemHover(
                      icon: Icons.history_rounded,
                      title: 'Lịch sử bài đăng',
                      onTap: () => onSelect(_AccountAction.postHistory),
                    ),
                  if (caregiver)
                    AccountMenuItemHover(
                      icon: Icons.work_outline_rounded,
                      title: 'Lịch sử ứng tuyển',
                      onTap: () => onSelect(_AccountAction.applicationHistory),
                    ),
                  AccountMenuItemHover(
                    icon: Icons.schedule_rounded,
                    title: caregiver
                        ? 'Lịch sử được thuê'
                        : 'Lịch sử thuê người chăm sóc',
                    onTap: () => onSelect(_AccountAction.hireHistory),
                  ),
                  AccountMenuItemHover(
                    icon: Icons.folder_open_rounded,
                    title: 'Quản lí hợp đồng',
                    onTap: () => onSelect(_AccountAction.contracts),
                  ),
                  AccountMenuItemHover(
                    icon: Icons.task_alt_outlined,
                    title: 'Nhiệm vụ chăm sóc',
                    onTap: () => onSelect(_AccountAction.careTasks),
                  ),
                  if (caregiver)
                    AccountMenuItemHover(
                      icon: Icons.bookmark_border_rounded,
                      title: 'Bài đăng đã lưu',
                      onTap: () => onSelect(_AccountAction.savedPosts),
                    ),
                  if (!caregiver)
                    AccountMenuItemHover(
                      icon: Icons.favorite_border_rounded,
                      title: 'Người chăm sóc yêu thích',
                      onTap: () => onSelect(_AccountAction.favorites),
                    ),
                  if (!caregiver)
                    AccountMenuItemHover(
                      icon: Icons.star_outline_rounded,
                      title: 'Đánh giá của tôi',
                      onTap: () => onSelect(_AccountAction.reviews),
                    ),
                  AccountMenuItemHover(
                    icon: Icons.chat_bubble_outline_rounded,
                    title: 'Tin nhắn',
                    onTap: () => onSelect(_AccountAction.messages),
                  ),
                  AccountMenuItemHover(
                    icon: caregiver
                        ? Icons.mark_as_unread_outlined
                        : Icons.badge_outlined,
                    title: caregiver
                        ? 'Yêu cầu liên hệ đã nhận'
                        : 'Lịch sử yêu cầu liên hệ',
                    onTap: () => onSelect(_AccountAction.contactRequests),
                  ),
                  if (caregiver)
                    AccountMenuItemHover(
                      icon: Icons.verified_user_outlined,
                      title: 'Yêu cầu xác minh',
                      onTap: () => onSelect(_AccountAction.verification),
                    ),
                  const Divider(height: 24, color: CareNestColors.border),
                  AccountMenuItemHover(
                    icon: Icons.logout_rounded,
                    title: 'Đăng xuất',
                    danger: true,
                    onTap: () => onSelect(_AccountAction.logout),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AccountMenuItemHover extends StatelessWidget {
  const AccountMenuItemHover({
    super.key,
    required this.icon,
    required this.title,
    required this.onTap,
    this.danger = false,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) => ListTile(
    onTap: onTap,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    leading: Icon(
      icon,
      color: danger ? CareNestColors.danger : CareNestColors.forest,
    ),
    title: Text(
      title,
      style: TextStyle(
        color: danger ? CareNestColors.danger : CareNestColors.ink,
        fontWeight: FontWeight.w700,
      ),
    ),
    trailing: const Icon(Icons.chevron_right_rounded, size: 19),
  );
}

class ProfileDetailScreen extends StatelessWidget {
  const ProfileDetailScreen({
    super.key,
    required this.title,
    required this.fullName,
    required this.email,
    required this.role,
  });

  final String title;
  final String fullName;
  final String email;
  final String role;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.construction_rounded,
              size: 54,
              color: CareNestColors.forest,
            ),
            const SizedBox(height: 14),
            Text(
              title,
              style: const TextStyle(
                color: CareNestColors.ink,
                fontSize: 20,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Tính năng đang được hoàn thiện.',
              style: TextStyle(color: CareNestColors.muted),
            ),
          ],
        ),
      ),
    ),
  );
}
