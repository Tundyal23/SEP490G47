import 'package:flutter/material.dart';

import '../../auth/data/auth_service.dart';
import '../../auth/models/authenticated_user.dart';
import '../../subscription/presentation/subscription_screen.dart';
import 'screen/change_password_screen.dart';
import 'screen/favorite_caregivers_screen.dart';
import 'screen/profile_screen.dart';

class ProfileDetailScreen extends StatelessWidget {
  const ProfileDetailScreen({
    super.key,
    required this.title,
    required this.fullName,
    required this.email,
    this.role = 'Family',
  });

  final String title;
  final String fullName;
  final String email;
  final String role;

  String get roleDisplayName =>
      role.toLowerCase() == 'caregiver' ? 'Người chăm sóc' : 'Gia đình';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9F6F0),
      appBar: AppBar(
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        actions: [
          IconButton(
            icon: const Icon(Icons.account_circle, size: 32),
            tooltip: 'Tài khoản',
            onPressed: () {
              showAccountMenuModal(
                context,
                fullName: fullName,
                email: email,
                role: role,
              );
            },
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.construction_rounded,
                size: 64,
                color: Color(0xFF006A4E),
              ),
              const SizedBox(height: 16),
              Text(
                'Màn hình $title',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Đang đăng nhập với: $fullName ($email)',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.black54),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF006A4E).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Vai trò: $roleDisplayName',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF006A4E),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Hàm hỗ trợ mở Menu Popup Tài khoản từ bất kỳ màn hình nào
Future<void> showAccountMenuForUser(
  BuildContext context,
  AuthenticatedUser user, {
  Future<void> Function()? onLogout,
}) {
  final role = user.hasRole('caregiver') ? 'Caregiver' : 'Family';
  return showAccountMenuModal(
    context,
    fullName: user.displayName,
    email: user.email,
    role: role,
    avatarUrl: user.avatarUrl,
    isGoogleAccount: user.isGoogleAccount,
    onLogout: onLogout,
  );
}

Future<void> showAccountMenuModal(
  BuildContext context, {
  required String fullName,
  required String email,
  String role = 'Family',
  String? avatarUrl,
  bool isGoogleAccount = false,
  Future<void> Function()? onLogout,
}) {
  final mobile = MediaQuery.sizeOf(context).width < 760;
  if (mobile) {
    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Đóng menu tài khoản',
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 280),
      pageBuilder: (dialogContext, _, _) => Align(
        alignment: Alignment.centerRight,
        child: Material(
          color: Colors.transparent,
          child: AccountMenuDropdown(
            fullName: fullName,
            email: email,
            role: role,
            avatarUrl: avatarUrl,
            isGoogleAccount: isGoogleAccount,
            onLogout: onLogout,
            mobile: true,
          ),
        ),
      ),
      transitionBuilder: (context, animation, secondaryAnimation, child) {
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
  }
  return showDialog<void>(
    context: context,
    barrierColor: Colors.black26,
    builder: (dialogContext) {
      return Stack(
        children: [
          Positioned(
            top: 60,
            right: 20,
            child: Material(
              color: Colors.transparent,
              child: AccountMenuDropdown(
                fullName: fullName,
                email: email,
                role: role,
                avatarUrl: avatarUrl,
                isGoogleAccount: isGoogleAccount,
                onLogout: onLogout,
              ),
            ),
          ),
        ],
      );
    },
  );
}

// Widget Dialog Account Menu
class AccountMenuDropdown extends StatelessWidget {
  final String fullName;
  final String email;
  final String role;
  final String? avatarUrl;
  final bool isGoogleAccount;
  final Future<void> Function()? onLogout;
  final bool mobile;

  const AccountMenuDropdown({
    super.key,
    required this.fullName,
    required this.email,
    this.role = 'Family',
    this.avatarUrl,
    this.isGoogleAccount = false,
    this.onLogout,
    this.mobile = false,
  });

  String get roleDisplayName =>
      role.toLowerCase() == 'caregiver' ? 'Người chăm sóc' : 'Gia đình';

  void _navigateTo(BuildContext context, String title) {
    if (title == 'Thông báo') {
      final navigator = Navigator.of(context);
      navigator.pop();
      navigator.pushNamed('/notifications');
      return;
    }
    if (title == 'Tin nhắn') {
      final navigator = Navigator.of(context);
      navigator.pop();
      navigator.pushNamed('/messages');
      return;
    }
    final page = switch (title) {
      'Xem hồ sơ' => ProfileScreen(
        fullName: fullName,
        email: email,
        role: role,
      ),
      'Gói của tôi' => const SubscriptionScreen(),
      'Người chăm sóc yêu thích' => const FavoriteCaregiversScreen(),
      _ => ProfileDetailScreen(
        title: title,
        fullName: fullName,
        email: email,
        role: role,
      ),
    };
    final navigator = Navigator.of(context);
    navigator.pop();
    navigator.push(MaterialPageRoute<void>(builder: (_) => page));
  }

  void _openChangePassword(BuildContext context) {
    Navigator.of(context).pop();
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const ChangePasswordScreen()));
  }

  Future<void> _logout(BuildContext context) async {
    final navigator = Navigator.of(context, rootNavigator: true);
    navigator.pop();
    if (onLogout != null) {
      await onLogout!();
      return;
    }
    await AuthService().logout();
    navigator.pushNamedAndRemoveUntil('/', (route) => false);
  }

  List<Widget> _buildMenuItems(BuildContext context) {
    final isFamily = role.toLowerCase() == 'family';

    if (isFamily) {
      // Menu cho vai trò "Gia đình" (Ảnh 1 & Ảnh 2)
      return [
        AccountMenuItem(
          icon: Icons.notifications_none_rounded,
          title: 'Thông báo',
          onTap: () => _navigateTo(context, 'Thông báo'),
        ),
        AccountMenuItem(
          icon: Icons.chat_bubble_outline_rounded,
          title: 'Tin nhắn',
          onTap: () => _navigateTo(context, 'Tin nhắn'),
        ),
        AccountMenuItem(
          icon: Icons.person_outline_rounded,
          title: 'Xem hồ sơ',
          onTap: () => _navigateTo(context, 'Xem hồ sơ'),
        ),
        if (!isGoogleAccount)
          AccountMenuItem(
            icon: Icons.password_rounded,
            title: 'Đổi mật khẩu',
            onTap: () => _openChangePassword(context),
          ),
        AccountMenuItem(
          icon: Icons.workspace_premium_outlined,
          title: 'Gói của tôi',
          onTap: () => _navigateTo(context, 'Gói của tôi'),
        ),
        AccountMenuItem(
          icon: Icons.history_rounded,
          title: 'Lịch sử bài đăng',
          onTap: () => _navigateTo(context, 'Lịch sử bài đăng'),
        ),
        AccountMenuItem(
          icon: Icons.schedule_rounded,
          title: 'Lịch sử thuê người chăm sóc',
          onTap: () => _navigateTo(context, 'Lịch sử thuê người chăm sóc'),
        ),
        AccountMenuItem(
          icon: Icons.folder_open_rounded,
          title: 'Quản lí hợp đồng',
          onTap: () => _navigateTo(context, 'Quản lí hợp đồng'),
        ),
        AccountMenuItem(
          icon: Icons.star_outline_rounded,
          title: 'Đánh giá của tôi',
          onTap: () => _navigateTo(context, 'Đánh giá của tôi'),
        ),
        AccountMenuItem(
          icon: Icons.favorite_border_rounded,
          title: 'Người chăm sóc yêu thích',
          onTap: () => _navigateTo(context, 'Người chăm sóc yêu thích'),
        ),
        AccountMenuItem(
          icon: Icons.badge_outlined,
          title: 'Lịch sử yêu cầu liên hệ',
          onTap: () => _navigateTo(context, 'Lịch sử yêu cầu liên hệ'),
        ),
        const SizedBox(height: 10),
        _buildLogoutItem(context),
      ];
    } else {
      // Menu cho vai trò "Người chăm sóc" (Ảnh 3)
      return [
        AccountMenuItem(
          icon: Icons.notifications_none_rounded,
          title: 'Thông báo',
          onTap: () => _navigateTo(context, 'Thông báo'),
        ),
        AccountMenuItem(
          icon: Icons.chat_bubble_outline_rounded,
          title: 'Tin nhắn',
          onTap: () => _navigateTo(context, 'Tin nhắn'),
        ),
        AccountMenuItem(
          icon: Icons.person_outline_rounded,
          title: 'Xem hồ sơ',
          onTap: () => _navigateTo(context, 'Xem hồ sơ'),
        ),
        if (!isGoogleAccount)
          AccountMenuItem(
            icon: Icons.password_rounded,
            title: 'Đổi mật khẩu',
            onTap: () => _openChangePassword(context),
          ),
        AccountMenuItem(
          icon: Icons.workspace_premium_outlined,
          title: 'Gói của tôi',
          onTap: () => _navigateTo(context, 'Gói của tôi'),
        ),
        AccountMenuItem(
          icon: Icons.schedule_rounded,
          title: 'Lịch sử được thuê',
          onTap: () => _navigateTo(context, 'Lịch sử được thuê'),
        ),
        AccountMenuItem(
          icon: Icons.folder_open_rounded,
          title: 'Quản lí hợp đồng',
          onTap: () => _navigateTo(context, 'Quản lí hợp đồng'),
        ),
        AccountMenuItem(
          icon: Icons.bookmark_border_rounded,
          title: 'Bài đăng đã lưu',
          onTap: () => _navigateTo(context, 'Bài đăng đã lưu'),
        ),
        AccountMenuItem(
          icon: Icons.work_outline_rounded,
          title: 'Lịch sử ứng tuyển',
          onTap: () => _navigateTo(context, 'Lịch sử ứng tuyển'),
        ),
        AccountMenuItem(
          icon: Icons.mark_as_unread_outlined,
          title: 'Yêu cầu liên hệ đã nhận',
          onTap: () => _navigateTo(context, 'Yêu cầu liên hệ đã nhận'),
        ),
        AccountMenuItem(
          icon: Icons.verified_user_outlined,
          title: 'Yêu cầu xác minh',
          onTap: () => _navigateTo(context, 'Yêu cầu xác minh'),
        ),
        const SizedBox(height: 10),
        _buildLogoutItem(context),
      ];
    }
  }

  Widget _buildLogoutItem(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFFFF0F0),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFFD6D6)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 0),
        dense: true,
        leading: Container(
          padding: const EdgeInsets.all(6),
          decoration: const BoxDecoration(
            color: Color(0xFFFFE0E0),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.logout_rounded,
            size: 18,
            color: Color(0xFFD93838),
          ),
        ),
        title: const Text(
          'Đăng xuất',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Color(0xFFD93838),
          ),
        ),
        trailing: const Icon(
          Icons.chevron_right_rounded,
          size: 20,
          color: Color(0xFFD93838),
        ),
        onTap: () => _logout(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final firstLetter = fullName.trim().isNotEmpty
        ? fullName.trim()[0].toUpperCase()
        : 'U';

    final screenSize = MediaQuery.sizeOf(context);
    return Container(
      width: mobile ? screenSize.width * 0.7 : 350,
      height: mobile ? screenSize.height : null,
      constraints: mobile
          ? null
          : BoxConstraints(maxHeight: screenSize.height * 0.85),
      padding: EdgeInsets.fromLTRB(20, mobile ? 18 : 20, 20, 20),
      decoration: BoxDecoration(
        color: mobile ? Colors.white : const Color(0xFFFAF7F2),
        borderRadius: mobile
            ? const BorderRadius.only(
                topLeft: Radius.circular(26),
                bottomLeft: Radius.circular(26),
              )
            : BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Nút Đóng (X)
          SafeArea(
            bottom: false,
            child: Align(
              alignment: Alignment.topRight,
              child: InkWell(
                onTap: () => Navigator.of(context).pop(),
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.black12),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.close,
                    size: 18,
                    color: Colors.black54,
                  ),
                ),
              ),
            ),
          ),
          SizedBox(height: mobile ? 16 : 8),

          // Thẻ Thông tin người dùng
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFE6F4EA),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: mobile ? 27 : 20,
                  backgroundColor: const Color(0xFF006A4E),
                  backgroundImage: avatarUrl == null || avatarUrl!.isEmpty
                      ? null
                      : NetworkImage(avatarUrl!),
                  child: avatarUrl == null || avatarUrl!.isEmpty
                      ? Text(
                          firstLetter,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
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
                        fullName,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: Colors.black87,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        email,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.black54,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF006A4E)
                              .withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          roleDisplayName,
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF006A4E),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          const Padding(
            padding: EdgeInsets.only(left: 4, bottom: 8),
            child: Text(
              'TÀI KHOẢN',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: Colors.grey,
                letterSpacing: 0.8,
              ),
            ),
          ),

          // Danh sách các mục theo vai trò
          Flexible(
            child: SingleChildScrollView(
              padding: EdgeInsets.only(
                bottom: mobile ? MediaQuery.paddingOf(context).bottom : 0,
              ),
              child: Column(children: _buildMenuItems(context)),
            ),
          ),
        ],
      ),
    );
  }
}

// Widget Item lắng nghe sự kiện di chuột (MouseRegion) để chuyển đổi màu sắc
class AccountMenuItem extends StatefulWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  const AccountMenuItem({
    super.key,
    required this.icon,
    required this.title,
    required this.onTap,
  });

  @override
  State<AccountMenuItem> createState() => _AccountMenuItemState();
}

class _AccountMenuItemState extends State<AccountMenuItem> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFF006A4E);
    const hoverBgColor = Color(0xFFE6F4EA);
    const hoverBorderColor = Color(0xFFA8E0C4);

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 100),
          margin: const EdgeInsets.only(bottom: 6),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: _isHovered ? hoverBgColor : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: _isHovered ? hoverBorderColor : Colors.transparent,
              width: 1.2,
            ),
          ),
          child: Row(
            children: [
              Icon(
                widget.icon,
                size: 20,
                color: _isHovered ? primaryColor : Colors.black87,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  widget.title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: _isHovered ? FontWeight.bold : FontWeight.w500,
                    color: _isHovered ? primaryColor : Colors.black87,
                  ),
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: _isHovered ? primaryColor : Colors.grey[400],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
