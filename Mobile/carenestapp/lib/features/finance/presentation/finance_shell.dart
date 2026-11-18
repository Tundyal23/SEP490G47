import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/carenest_brand.dart';
import '../../../shared/widgets/carenest_notification_button.dart';
import '../../auth/data/auth_service.dart';
import '../../auth/models/authenticated_user.dart';
import '../../auth/presentation/login_screen.dart';
import 'finance_dashboard_page.dart';
import 'finance_plans_page.dart';
import 'finance_transactions_page.dart';

class FinanceShell extends StatefulWidget {
  const FinanceShell({
    super.key,
    required this.user,
    this.initialPageIndex = 0,
  });

  final AuthenticatedUser user;
  final int initialPageIndex;

  @override
  State<FinanceShell> createState() => _FinanceShellState();
}

class _FinanceShellState extends State<FinanceShell> {
  final _authService = AuthService();
  var _sidebarCollapsed = false;
  late var _selectedIndex = widget.initialPageIndex;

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
      final pageTitle = switch (_selectedIndex) {
        0 => 'Bảng tài chính',
        1 => 'Giao dịch & báo cáo',
        _ => 'Gói đăng ký',
      };
      void selectPage(int index) {
        setState(() => _selectedIndex = index);
        if (!desktop) Navigator.of(context).pop();
      }

      final sidebar = _FinanceSidebar(
        name: widget.user.displayName,
        collapsed: desktop && _sidebarCollapsed,
        selectedIndex: _selectedIndex,
        onSelect: selectPage,
        onLogout: _logout,
      );

      return Scaffold(
        backgroundColor: CareNestColors.mist,
        drawer: desktop
            ? null
            : Drawer(
                width: 284,
                backgroundColor: Colors.transparent,
                child: sidebar,
              ),
        body: Row(
          children: [
            if (desktop) SizedBox(width: sidebarWidth, child: sidebar),
            Expanded(
              child: Column(
                children: [
                  _FinanceTopBar(
                    name: widget.user.displayName,
                    user: widget.user,
                    pageTitle: pageTitle,
                    onMenu: desktop
                        ? () => setState(
                            () => _sidebarCollapsed = !_sidebarCollapsed,
                          )
                        : null,
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(18),
                      child: switch (_selectedIndex) {
                        0 => const FinanceDashboardPage(),
                        1 => const FinanceTransactionsPage(),
                        _ => const FinancePlansPage(),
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

class _FinanceSidebar extends StatelessWidget {
  const _FinanceSidebar({
    required this.name,
    required this.onLogout,
    required this.selectedIndex,
    required this.onSelect,
    this.collapsed = false,
  });

  final String name;
  final VoidCallback onLogout;
  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final bool collapsed;

  @override
  Widget build(BuildContext context) => Container(
    color: const Color(0xFF0D453D),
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
          Divider(color: Colors.white.withValues(alpha: .12), height: 1),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 18),
              children: [
                if (!collapsed)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
                    child: Text(
                      'TÀI CHÍNH VÀ GÓI DỊCH VỤ',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: .48),
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.1,
                      ),
                    ),
                  ),
                _FinanceNavItem(
                  label: 'Bảng tài chính',
                  icon: Icons.account_balance_wallet_outlined,
                  active: selectedIndex == 0,
                  collapsed: collapsed,
                  onTap: () => onSelect(0),
                ),
                const SizedBox(height: 6),
                _FinanceNavItem(
                  label: 'Giao dịch & báo cáo',
                  icon: Icons.receipt_long_outlined,
                  active: selectedIndex == 1,
                  collapsed: collapsed,
                  onTap: () => onSelect(1),
                ),
                const SizedBox(height: 6),
                _FinanceNavItem(
                  label: 'Gói đăng ký',
                  icon: Icons.workspace_premium_outlined,
                  active: selectedIndex == 2,
                  collapsed: collapsed,
                  onTap: () => onSelect(2),
                ),
              ],
            ),
          ),
          Divider(color: Colors.white.withValues(alpha: .12), height: 1),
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
                      _FinanceAvatar(name: name),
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
                              'Nhân viên tài chính',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: .58),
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

class _FinanceNavItem extends StatelessWidget {
  const _FinanceNavItem({
    required this.label,
    required this.icon,
    required this.active,
    required this.collapsed,
    required this.onTap,
  });
  final String label;
  final IconData icon;
  final bool active;
  final bool collapsed;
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

class _FinanceTopBar extends StatelessWidget {
  const _FinanceTopBar({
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
          _FinanceAvatar(name: name, dark: false),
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

class _FinanceAvatar extends StatelessWidget {
  const _FinanceAvatar({required this.name, this.dark = true});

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
      name.trim().isEmpty ? 'F' : name.trim().substring(0, 1).toUpperCase(),
      style: TextStyle(
        color: dark ? Colors.white : CareNestColors.ink,
        fontWeight: FontWeight.w800,
      ),
    ),
  );
}
