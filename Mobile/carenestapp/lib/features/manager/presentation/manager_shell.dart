import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/carenest_brand.dart';
import '../../../shared/widgets/carenest_notification_button.dart';
import '../../auth/data/auth_service.dart';
import '../../auth/models/authenticated_user.dart';
import '../../auth/presentation/login_screen.dart';
import '../../admin/presentation/admin_account_management_page.dart';
import '../../admin/presentation/admin_audit_log_page.dart';
import '../../admin/presentation/admin_master_data_management_page.dart';
import '../../admin/presentation/admin_system_announcement_page.dart';
import '../../finance/presentation/finance_dashboard_page.dart';
import '../../finance/presentation/finance_plans_page.dart';
import '../../finance/presentation/finance_transactions_page.dart';
import 'manager_dashboard_page.dart';
import 'manager_business_reports_page.dart';
import 'manager_operations_page.dart';
import 'manager_reports_page.dart';

class ManagerShell extends StatefulWidget {
  const ManagerShell({
    super.key,
    required this.user,
    this.initialPageIndex = 0,
    this.initialReportId,
  });

  final AuthenticatedUser user;
  final int initialPageIndex;
  final String? initialReportId;

  @override
  State<ManagerShell> createState() => _ManagerShellState();
}

class _ManagerShellState extends State<ManagerShell> {
  final _authService = AuthService();
  var _sidebarCollapsed = false;
  late var _selectedIndex = widget.initialPageIndex;
  late String? _initialReportId = widget.initialReportId;

  static const _pages = <(String, IconData)>[
    ('Bảng điều hành', Icons.dashboard_rounded),
    ('Quản lý tài khoản', Icons.manage_accounts_outlined),
    ('Dữ liệu nền', Icons.dataset_outlined),
    ('Thông báo hệ thống', Icons.campaign_outlined),
    ('Nhật ký quản trị', Icons.history_rounded),
    ('Gói đăng ký', Icons.workspace_premium_outlined),
    ('Bảng tài chính', Icons.account_balance_wallet_outlined),
    ('Giao dịch tài chính', Icons.receipt_long_outlined),
    ('Báo cáo kinh doanh', Icons.bar_chart_rounded),
    ('Đơn ứng tuyển', Icons.assignment_outlined),
    ('Lịch chăm sóc', Icons.event_available_outlined),
    ('Hợp đồng', Icons.description_outlined),
    ('Báo cáo vi phạm', Icons.flag_outlined),
  ];

  Future<void> _logout() async {
    await _authService.logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final desktop = constraints.maxWidth >= 920;
      final sidebarWidth = _sidebarCollapsed ? 82.0 : 264.0;
      void selectPage(int index) {
        setState(() {
          _selectedIndex = index;
          _initialReportId = null;
        });
        if (!desktop) Navigator.of(context).pop();
      }

      return Scaffold(
        backgroundColor: CareNestColors.mist,
        drawer: desktop
            ? null
            : Drawer(
                width: 284,
                backgroundColor: Colors.transparent,
                child: _ManagerSidebar(
                  name: widget.user.displayName,
                  selectedIndex: _selectedIndex,
                  onSelect: selectPage,
                  onLogout: _logout,
                ),
              ),
        body: Row(
          children: [
            if (desktop)
              SizedBox(
                width: sidebarWidth,
                child: _ManagerSidebar(
                  name: widget.user.displayName,
                  collapsed: _sidebarCollapsed,
                  selectedIndex: _selectedIndex,
                  onSelect: selectPage,
                  onLogout: _logout,
                ),
              ),
            Expanded(
              child: Column(
                children: [
                  _ManagerTopBar(
                    name: widget.user.displayName,
                    user: widget.user,
                    pageTitle: _pages[_selectedIndex].$1,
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
                      child: switch (_selectedIndex) {
                        0 => ManagerDashboardPage(
                          onOpenPage: (index) =>
                              setState(() => _selectedIndex = index),
                        ),
                        1 => const AdminAccountManagementPage(),
                        2 => const AdminMasterDataManagementPage(),
                        3 => const AdminSystemAnnouncementPage(),
                        4 => const AdminAuditLogPage(),
                        5 => const FinancePlansPage(),
                        6 => const FinanceDashboardPage(),
                        7 => const FinanceTransactionsPage(),
                        8 => const ManagerBusinessReportsPage(),
                        9 => const ManagerOperationsPage(
                          kind: ManagerOperationKind.applications,
                        ),
                        10 => const ManagerOperationsPage(
                          kind: ManagerOperationKind.bookings,
                        ),
                        11 => const ManagerOperationsPage(
                          kind: ManagerOperationKind.contracts,
                        ),
                        _ => ManagerReportsPage(
                          initialReportId: _initialReportId,
                        ),
                      },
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

class _ManagerSidebar extends StatelessWidget {
  const _ManagerSidebar({
    required this.name,
    required this.selectedIndex,
    required this.onSelect,
    required this.onLogout,
    this.collapsed = false,
  });

  final String name;
  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final VoidCallback onLogout;
  final bool collapsed;

  @override
  Widget build(BuildContext context) => Container(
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
          Divider(color: Colors.white.withValues(alpha: .1), height: 1),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 18),
              children: [
                if (!collapsed)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
                    child: Text(
                      'ĐIỀU HÀNH DỊCH VỤ',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: .42),
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                for (
                  var index = 0;
                  index < _ManagerShellState._pages.length;
                  index++
                ) ...[
                  _ManagerNavItem(
                    label: _ManagerShellState._pages[index].$1,
                    icon: _ManagerShellState._pages[index].$2,
                    collapsed: collapsed,
                    active: selectedIndex == index,
                    onTap: () => onSelect(index),
                  ),
                  const SizedBox(height: 6),
                ],
              ],
            ),
          ),
          Divider(color: Colors.white.withValues(alpha: .1), height: 1),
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
                      _ManagerAvatar(name: name),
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
                              'Quản lý',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: .54),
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

class _ManagerNavItem extends StatelessWidget {
  const _ManagerNavItem({
    required this.label,
    required this.icon,
    required this.collapsed,
    required this.active,
    required this.onTap,
  });
  final String label;
  final IconData icon;
  final bool collapsed;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: collapsed ? label : '',
    child: Material(
      color: active ? CareNestColors.forest : Colors.transparent,
      borderRadius: BorderRadius.circular(13),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(13),
        child: SizedBox(
          height: 48,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: collapsed ? 16 : 14),
            child: Row(
              mainAxisAlignment: collapsed
                  ? MainAxisAlignment.center
                  : MainAxisAlignment.start,
              children: [
                Icon(icon, color: Colors.white, size: 21),
                if (!collapsed) ...[
                  const SizedBox(width: 13),
                  Expanded(
                    child: Text(
                      label,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: active ? FontWeight.w700 : FontWeight.w500,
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

class _ManagerTopBar extends StatelessWidget {
  const _ManagerTopBar({
    required this.name,
    required this.user,
    required this.pageTitle,
    required this.onMenu,
  });
  final String name;
  final AuthenticatedUser user;
  final String pageTitle;
  final VoidCallback? onMenu;

  @override
  Widget build(BuildContext context) => Container(
    height: 72,
    decoration: const BoxDecoration(
      color: Colors.white,
      border: Border(bottom: BorderSide(color: CareNestColors.border)),
    ),
    child: LayoutBuilder(
      builder: (context, constraints) => Row(
        children: [
          IconButton(
            tooltip: onMenu == null ? 'Mở menu' : 'Thu gọn menu',
            onPressed: onMenu ?? () => Scaffold.of(context).openDrawer(),
            icon: const Icon(Icons.menu_rounded),
          ),
          if (constraints.maxWidth >= 600) ...[
            const SizedBox(width: 8),
            const Text(
              'CareNest',
              style: TextStyle(color: CareNestColors.muted),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 10),
              child: Icon(
                Icons.chevron_right_rounded,
                color: CareNestColors.muted,
              ),
            ),
          ],
          Flexible(
            child: Text(
              pageTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: CareNestColors.forest,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          if (constraints.maxWidth >= 600) const Spacer(),
          CareNestNotificationButton(user: user, compact: true),
          SizedBox(width: constraints.maxWidth < 600 ? 8 : 18),
          _ManagerAvatar(name: name, dark: false),
          if (constraints.maxWidth >= 600) ...[
            const SizedBox(width: 9),
            Padding(
              padding: const EdgeInsets.only(right: 20),
              child: Text(
                name,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
          if (constraints.maxWidth < 600) const SizedBox(width: 12),
        ],
      ),
    ),
  );
}

class _ManagerAvatar extends StatelessWidget {
  const _ManagerAvatar({required this.name, this.dark = true});
  final String name;
  final bool dark;

  @override
  Widget build(BuildContext context) => Container(
    width: 38,
    height: 38,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: dark ? const Color(0xFFE77B43) : CareNestColors.peach,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Text(
      name.trim().isEmpty ? 'M' : name.trim().substring(0, 1).toUpperCase(),
      style: TextStyle(
        color: dark ? Colors.white : CareNestColors.ink,
        fontWeight: FontWeight.w800,
      ),
    ),
  );
}
