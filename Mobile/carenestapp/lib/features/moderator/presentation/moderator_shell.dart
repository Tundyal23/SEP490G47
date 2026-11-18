import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/carenest_brand.dart';
import '../../../shared/widgets/carenest_notification_button.dart';
import '../../auth/data/auth_service.dart';
import '../../auth/models/authenticated_user.dart';
import '../../auth/presentation/login_screen.dart';
import 'blog_category_management_page.dart';
import 'blog_management_page.dart';
import 'caregiver_verification_management_page.dart';
import 'care_request_moderation_page.dart';
import 'faq_management_page.dart';
import 'moderator_dashboard_page.dart';
import 'report_management_page.dart';

enum ModeratorSection {
  dashboard,
  careRequests,
  verifications,
  reports,
  blogs,
  blogCategories,
  faqs,
}

class ModeratorShell extends StatefulWidget {
  const ModeratorShell({
    super.key,
    required this.user,
    this.moderatorName = 'Kiểm duyệt viên',
    this.initialSection = ModeratorSection.dashboard,
    this.initialEntityId,
  });

  final AuthenticatedUser user;
  final String moderatorName;
  final ModeratorSection initialSection;
  final String? initialEntityId;

  @override
  State<ModeratorShell> createState() => _ModeratorShellState();
}

class _ModeratorShellState extends State<ModeratorShell> {
  final _authService = AuthService();
  late ModeratorSection _section = widget.initialSection;
  late String? _initialEntityId = widget.initialEntityId;
  bool _sidebarCollapsed = false;

  String get _pageTitle => switch (_section) {
    ModeratorSection.dashboard => 'Bảng điều khiển',
    ModeratorSection.careRequests => 'Duyệt bài đăng',
    ModeratorSection.verifications => 'Xác minh Caregiver',
    ModeratorSection.reports => 'Xử lý khiếu nại',
    ModeratorSection.blogs => 'Quản lý blog',
    ModeratorSection.blogCategories => 'Danh mục blog',
    ModeratorSection.faqs => 'Quản lý hỏi đáp',
  };

  Widget get _page => switch (_section) {
    ModeratorSection.dashboard => ModeratorDashboardPage(
      onOpenCareRequests: () => _select(ModeratorSection.careRequests),
      onOpenVerifications: () => _select(ModeratorSection.verifications),
      onOpenReports: () => _select(ModeratorSection.reports),
      onOpenBlogs: () => _select(ModeratorSection.blogs),
      onOpenCategories: () => _select(ModeratorSection.blogCategories),
      onOpenFaqs: () => _select(ModeratorSection.faqs),
    ),
    ModeratorSection.careRequests => CareRequestModerationPage(
      initialRequestId: _initialEntityId,
    ),
    ModeratorSection.verifications => CaregiverVerificationManagementPage(
      initialRequestId: _initialEntityId,
    ),
    ModeratorSection.reports => ReportManagementPage(
      initialReportId: _initialEntityId,
    ),
    ModeratorSection.blogs => const BlogManagementPage(),
    ModeratorSection.blogCategories => const BlogCategoryManagementPage(),
    ModeratorSection.faqs => const FaqManagementPage(),
  };

  void _select(ModeratorSection section, {bool closeDrawer = false}) {
    setState(() {
      _section = section;
      _initialEntityId = null;
    });
    if (closeDrawer) Navigator.pop(context);
  }

  Future<void> _logout() async {
    await _authService.logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final desktop = constraints.maxWidth >= 920;
        final sidebarWidth = _sidebarCollapsed ? 82.0 : 264.0;
        return Scaffold(
          backgroundColor: _section == ModeratorSection.dashboard
              ? Colors.white
              : CareNestColors.mist,
          drawer: desktop
              ? null
              : Drawer(
                  width: 284,
                  backgroundColor: Colors.transparent,
                  child: _ModeratorSidebar(
                    selected: _section,
                    name: widget.moderatorName,
                    onSelected: (section) =>
                        _select(section, closeDrawer: true),
                    onLogout: _logout,
                  ),
                ),
          body: Row(
            children: [
              if (desktop)
                SizedBox(
                  width: sidebarWidth,
                  child: _ModeratorSidebar(
                    selected: _section,
                    name: widget.moderatorName,
                    collapsed: _sidebarCollapsed,
                    onSelected: _select,
                    onLogout: _logout,
                  ),
                ),
              Expanded(
                child: Column(
                  children: [
                    _ModeratorTopBar(
                      title: _pageTitle,
                      name: widget.moderatorName,
                      user: widget.user,
                      onMenu: desktop
                          ? () => setState(
                              () => _sidebarCollapsed = !_sidebarCollapsed,
                            )
                          : null,
                    ),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: EdgeInsets.all(
                          constraints.maxWidth < 600 ? 14 : 18,
                        ),
                        child: _page,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ModeratorSidebar extends StatelessWidget {
  const _ModeratorSidebar({
    required this.selected,
    required this.name,
    required this.onSelected,
    required this.onLogout,
    this.collapsed = false,
  });

  final ModeratorSection selected;
  final String name;
  final ValueChanged<ModeratorSection> onSelected;
  final VoidCallback onLogout;
  final bool collapsed;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF123F37), Color(0xFF092B27)],
        ),
      ),
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(collapsed ? 16 : 20, 20, 16, 22),
              child: collapsed
                  ? const CareNestMark(size: 48)
                  : const Align(
                      alignment: Alignment.centerLeft,
                      child: CareNestBrand(light: true, compact: true),
                    ),
            ),
            Divider(color: Colors.white.withValues(alpha: 0.1), height: 1),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 18,
                ),
                children: [
                  if (!collapsed)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
                      child: Text(
                        'KHÔNG GIAN KIỂM DUYỆT',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.42),
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                  _SidebarItem(
                    label: 'Bảng điều khiển',
                    icon: Icons.dashboard_rounded,
                    selected: selected == ModeratorSection.dashboard,
                    collapsed: collapsed,
                    onTap: () => onSelected(ModeratorSection.dashboard),
                  ),
                  _SidebarItem(
                    label: 'Duyệt bài đăng',
                    icon: Icons.assignment_turned_in_outlined,
                    selected: selected == ModeratorSection.careRequests,
                    collapsed: collapsed,
                    onTap: () => onSelected(ModeratorSection.careRequests),
                  ),
                  _SidebarItem(
                    label: 'Xác minh Caregiver',
                    icon: Icons.verified_user_outlined,
                    selected: selected == ModeratorSection.verifications,
                    collapsed: collapsed,
                    onTap: () => onSelected(ModeratorSection.verifications),
                  ),
                  _SidebarItem(
                    label: 'Xử lý khiếu nại',
                    icon: Icons.flag_outlined,
                    selected: selected == ModeratorSection.reports,
                    collapsed: collapsed,
                    onTap: () => onSelected(ModeratorSection.reports),
                  ),
                  _SidebarItem(
                    label: 'Quản lý blog',
                    icon: Icons.article_rounded,
                    selected: selected == ModeratorSection.blogs,
                    collapsed: collapsed,
                    onTap: () => onSelected(ModeratorSection.blogs),
                  ),
                  _SidebarItem(
                    label: 'Danh mục blog',
                    icon: Icons.category_rounded,
                    selected: selected == ModeratorSection.blogCategories,
                    collapsed: collapsed,
                    onTap: () => onSelected(ModeratorSection.blogCategories),
                  ),
                  _SidebarItem(
                    label: 'Quản lý hỏi đáp',
                    icon: Icons.help_rounded,
                    selected: selected == ModeratorSection.faqs,
                    collapsed: collapsed,
                    onTap: () => onSelected(ModeratorSection.faqs),
                  ),
                ],
              ),
            ),
            Divider(color: Colors.white.withValues(alpha: 0.1), height: 1),
            Padding(
              padding: const EdgeInsets.all(14),
              child: collapsed
                  ? IconButton(
                      tooltip: 'Đăng xuất',
                      onPressed: onLogout,
                      color: const Color(0xFFFFB6A8),
                      icon: const Icon(Icons.logout_rounded),
                    )
                  : Row(
                      children: [
                        _Avatar(name: name, size: 40),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                              Text(
                                'Kiểm duyệt viên',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.54),
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Đăng xuất',
                          onPressed: onLogout,
                          color: const Color(0xFFFFB6A8),
                          icon: const Icon(Icons.logout_rounded, size: 20),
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

class _SidebarItem extends StatelessWidget {
  const _SidebarItem({
    required this.label,
    required this.icon,
    required this.selected,
    required this.collapsed,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final bool collapsed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final foreground = selected ? Colors.white : const Color(0xFFB9CAC5);
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Tooltip(
        message: collapsed ? label : '',
        child: Material(
          color: selected ? CareNestColors.forest : Colors.transparent,
          borderRadius: BorderRadius.circular(13),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(13),
            child: Container(
              height: 48,
              padding: EdgeInsets.symmetric(horizontal: collapsed ? 16 : 14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(13),
                border: selected
                    ? Border.all(color: Colors.white.withValues(alpha: 0.12))
                    : null,
              ),
              child: Row(
                mainAxisAlignment: collapsed
                    ? MainAxisAlignment.center
                    : MainAxisAlignment.start,
                children: [
                  Icon(icon, color: foreground, size: 21),
                  if (!collapsed) ...[
                    const SizedBox(width: 13),
                    Expanded(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: foreground,
                          fontSize: 13,
                          fontWeight: selected
                              ? FontWeight.w700
                              : FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ModeratorTopBar extends StatelessWidget {
  const _ModeratorTopBar({
    required this.title,
    required this.name,
    required this.user,
    this.onMenu,
  });

  final String title;
  final String name;
  final AuthenticatedUser user;
  final VoidCallback? onMenu;

  @override
  Widget build(BuildContext context) {
    final desktop = MediaQuery.sizeOf(context).width >= 920;
    return Material(
      color: Colors.white,
      elevation: 0,
      child: Container(
        height: 66,
        padding: EdgeInsets.symmetric(horizontal: desktop ? 22 : 12),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: CareNestColors.border)),
        ),
        child: Row(
          children: [
            Builder(
              builder: (context) => IconButton(
                tooltip: 'Mở menu',
                onPressed: onMenu ?? () => Scaffold.of(context).openDrawer(),
                icon: const Icon(Icons.menu_rounded),
              ),
            ),
            const SizedBox(width: 9),
            Text(
              'CareNest',
              style: TextStyle(
                color: CareNestColors.muted,
                fontSize: desktop ? 14 : 12,
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 7),
              child: Icon(
                Icons.chevron_right_rounded,
                size: 17,
                color: CareNestColors.border,
              ),
            ),
            Flexible(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: CareNestColors.forest,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const Spacer(),
            CareNestNotificationButton(user: user),
            const SizedBox(width: 6),
            _Avatar(name: name, size: 34),
            if (desktop) ...[
              const SizedBox(width: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 150),
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.name, required this.size});

  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    final initial = name.trim().isEmpty ? 'M' : name.trim()[0].toUpperCase();
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [CareNestColors.peach, Color(0xFFE18452)],
        ),
        borderRadius: BorderRadius.circular(size * 0.34),
      ),
      child: Text(
        initial,
        style: TextStyle(
          color: Colors.white,
          fontSize: size * 0.4,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
