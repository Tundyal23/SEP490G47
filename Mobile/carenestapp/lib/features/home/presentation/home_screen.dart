import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/site_chrome.dart';
import 'account_screens.dart';
import 'screen/change_password_screen.dart';
import 'screen/favorite_caregivers_screen.dart';
import 'screen/my_packages_screen.dart';
import 'screen/profile_screen.dart';
import '../../reviews/presentation/family_reviews_page.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    this.fullName = 'Người dùng',
    this.email = 'user@example.com',
    this.role = 'Family',
  });

  final String fullName;
  final String email;
  final String role;

  String get roleDisplayName =>
      role.toLowerCase() == 'caregiver' ? 'Hộ lý' : 'Gia đình';

  String get _avatarInitial {
    final trimmed = fullName.trim();
    if (trimmed.isEmpty) return 'U';
    return trimmed[0].toUpperCase();
  }

  // Hàm public để hỗ trợ mở Account Menu từ các màn hình khác
  void showAccountMenuFromAnywhere(BuildContext context) {
    _showAccountMenu(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9F6F0),
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(
          CareNestSiteHeader.preferredHeight(context),
        ),
        child: CareNestSiteHeader(
          onBack: () => Navigator.of(context).maybePop(),
          trailing: InkWell(
            key: const ValueKey('legacy-account-trigger'),
            onTap: () => _showAccountMenu(context),
            borderRadius: BorderRadius.circular(999),
            child: CircleAvatar(
              radius: 20,
              backgroundColor: CareNestColors.mist,
              child: Text(
                _avatarInitial,
                style: const TextStyle(
                  color: CareNestColors.forest,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Đăng nhập thành công!\nXin chào $fullName',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 18,
                height: 1.5,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFF006A4E).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: const Color(0xFF006A4E).withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    role.toLowerCase() == 'caregiver'
                        ? Icons.volunteer_activism_rounded
                        : Icons.family_restroom_rounded,
                    size: 16,
                    color: const Color(0xFF006A4E),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Vai trò: $roleDisplayName',
                    style: const TextStyle(
                      color: Color(0xFF006A4E),
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _navigateToPage(BuildContext context, String title) {
    Navigator.pop(context); // Đóng Account Menu trước

    if (title == 'Đánh giá của tôi') {
      Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => const FamilyReviewsPage(),
      ));
      return;
    }

    if (title == 'Yêu cầu xác minh') {
      Navigator.of(context).pushNamed('/verifications');
      return;
    }

    if (title == 'Xem hồ sơ') {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) =>
              ProfileScreen(fullName: fullName, email: email, role: role),
        ),
      );
      return;
    }

    if (title == 'Gói của tôi') {
      Navigator.of(context)
          .push(MaterialPageRoute(builder: (_) => const MyPackagesScreen()));
      return;
    }

    if (title == 'Hộ lý yêu thích' || title == 'Người chăm sóc yêu thích') {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const FavoriteCaregiversScreen()),
      );
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ProfileDetailScreen(
          title: title,
          fullName: fullName,
          email: email,
          role: role,
        ),
      ),
    );
  }

  void _showAccountMenu(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (BuildContext context) {
        return Align(
          alignment: Alignment.topRight,
          child: Padding(
            padding: const EdgeInsets.only(top: 50, right: 16, bottom: 20),
            child: Material(
              color: Colors.transparent,
              child: Container(
                width: 360,
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.85,
                ),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xFFFAF7F2),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Nút Đóng (X)
                    Align(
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
                    const SizedBox(height: 8),

                    // Header Thông tin User động
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE6F4EA),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 22,
                            backgroundColor: const Color(0xFF006A4E),
                            child: Text(
                              _avatarInitial,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                              ),
                            ),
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
                                    fontSize: 16,
                                    color: Colors.black87,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  email,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Colors.black54,
                                  ),
                                  maxLines: 1,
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
                    const SizedBox(height: 20),

                    // Tiêu đề TÀI KHOẢN
                    const Text(
                      'TÀI KHOẢN',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.black45,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Danh sách Menu theo vai trò (Gia đình hoặc Hộ lý)
                    Flexible(
                      child: SingleChildScrollView(
                        child: Column(children: _buildRoleMenuItems(context)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _navigateToChangePassword(BuildContext context) {
    Navigator.pop(context); // Đóng Account Menu
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const ChangePasswordScreen()));
  }

  void _handleLogout(BuildContext context) {
    Navigator.pop(context);
    Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
  }

  List<Widget> _buildRoleMenuItems(BuildContext context) {
    final isFamily = role.toLowerCase() == 'family';

    if (isFamily) {
      // Menu cho vai trò "Gia đình" (Ảnh 1 & Ảnh 2)
      return [
        AccountMenuItemHover(
          icon: Icons.person_outline_rounded,
          title: 'Xem hồ sơ',
          onTap: () => _navigateToPage(context, 'Xem hồ sơ'),
        ),
        AccountMenuItemHover(
          icon: Icons.password_rounded,
          title: 'Đổi mật khẩu',
          onTap: () => _navigateToChangePassword(context),
        ),
        AccountMenuItemHover(
          icon: Icons.workspace_premium_outlined,
          title: 'Gói của tôi',
          onTap: () => _navigateToPage(context, 'Gói của tôi'),
        ),
        AccountMenuItemHover(
          icon: Icons.history_rounded,
          title: 'Lịch sử bài đăng',
          onTap: () => _navigateToPage(context, 'Lịch sử bài đăng'),
        ),
        AccountMenuItemHover(
          icon: Icons.schedule_rounded,
          title: 'Lịch sử thuê hộ lý',
          onTap: () => _navigateToPage(context, 'Lịch sử thuê hộ lý'),
        ),
        AccountMenuItemHover(
          icon: Icons.folder_open_rounded,
          title: 'Quản lí hợp đồng',
          onTap: () => _navigateToPage(context, 'Quản lí hợp đồng'),
        ),
        AccountMenuItemHover(
          icon: Icons.star_outline_rounded,
          title: 'Đánh giá của tôi',
          onTap: () => _navigateToPage(context, 'Đánh giá của tôi'),
        ),
        AccountMenuItemHover(
          icon: Icons.favorite_border_rounded,
          title: 'Người chăm sóc yêu thích',
          onTap: () => _navigateToPage(context, 'Người chăm sóc yêu thích'),
        ),
        AccountMenuItemHover(
          icon: Icons.badge_outlined,
          title: 'Lịch sử yêu cầu liên hệ',
          onTap: () => _navigateToPage(context, 'Lịch sử yêu cầu liên hệ'),
        ),
        const SizedBox(height: 12),
        _buildLogoutItem(context, onTap: () => _handleLogout(context)),
      ];
    } else {
      // Menu cho vai trò "Hộ lý" (Ảnh 3)
      return [
        AccountMenuItemHover(
          icon: Icons.person_outline_rounded,
          title: 'Xem hồ sơ',
          onTap: () => _navigateToPage(context, 'Xem hồ sơ'),
        ),
        AccountMenuItemHover(
          icon: Icons.password_rounded,
          title: 'Đổi mật khẩu',
          onTap: () => _navigateToChangePassword(context),
        ),
        AccountMenuItemHover(
          icon: Icons.workspace_premium_outlined,
          title: 'Gói của tôi',
          onTap: () => _navigateToPage(context, 'Gói của tôi'),
        ),
        AccountMenuItemHover(
          icon: Icons.schedule_rounded,
          title: 'Lịch sử được thuê',
          onTap: () => _navigateToPage(context, 'Lịch sử được thuê'),
        ),
        AccountMenuItemHover(
          icon: Icons.folder_open_rounded,
          title: 'Quản lí hợp đồng',
          onTap: () => _navigateToPage(context, 'Quản lí hợp đồng'),
        ),
        AccountMenuItemHover(
          icon: Icons.bookmark_border_rounded,
          title: 'Bài đăng đã lưu',
          onTap: () => _navigateToPage(context, 'Bài đăng đã lưu'),
        ),
        AccountMenuItemHover(
          icon: Icons.work_outline_rounded,
          title: 'Lịch sử ứng tuyển',
          onTap: () => _navigateToPage(context, 'Lịch sử ứng tuyển'),
        ),
        AccountMenuItemHover(
          icon: Icons.mark_as_unread_outlined,
          title: 'Yêu cầu liên hệ đã nhận',
          onTap: () => _navigateToPage(context, 'Yêu cầu liên hệ đã nhận'),
        ),
        if (role.toLowerCase() == 'caregiver')
          AccountMenuItemHover(
            icon: Icons.verified_user_outlined,
            title: 'Yêu cầu xác minh',
            onTap: () => _navigateToPage(context, 'Yêu cầu xác minh'),
          ),
        const SizedBox(height: 12),
        _buildLogoutItem(context, onTap: () => _handleLogout(context)),
      ];
    }
  }

  Widget _buildLogoutItem(BuildContext context, {required VoidCallback onTap}) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFFFF0F0),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFFD6D6)),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 0,
          ),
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
          onTap: onTap,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    );
  }
}

// Widget Item có khả năng tự thay đổi màu sắc khi di chuột (Hover) qua
class AccountMenuItemHover extends StatefulWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  const AccountMenuItemHover({
    super.key,
    required this.icon,
    required this.title,
    required this.onTap,
  });

  @override
  State<AccountMenuItemHover> createState() => _AccountMenuItemHoverState();
}

class _AccountMenuItemHoverState extends State<AccountMenuItemHover> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    const primaryGreen = Color(0xFF006A4E);
    const highlightBg = Color(0xFFE8F5E9);
    const highlightBorder = Color(0xFFA5D6A7);

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      cursor: SystemMouseCursors.click,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: _isHovered ? highlightBg : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: _isHovered ? highlightBorder : Colors.transparent,
          ),
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 0,
            ),
            dense: true,
            leading: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: _isHovered
                    ? highlightBorder.withValues(alpha: 0.4)
                    : const Color(0xFFF5F5F5),
                shape: BoxShape.circle,
              ),
              child: Icon(
                widget.icon,
                size: 18,
                color: _isHovered ? primaryGreen : Colors.black87,
              ),
            ),
            title: Text(
              widget.title,
              style: TextStyle(
                fontSize: 14,
                fontWeight: _isHovered ? FontWeight.bold : FontWeight.w500,
                color: _isHovered ? primaryGreen : Colors.black87,
              ),
            ),
            trailing: Icon(
              Icons.chevron_right_rounded,
              size: 20,
              color: _isHovered ? primaryGreen : Colors.black45,
            ),
            onTap: widget.onTap,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ),
      ),
    );
  }
}
