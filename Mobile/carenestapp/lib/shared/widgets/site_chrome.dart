import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../features/auth/data/auth_service.dart';
import '../../features/auth/models/authenticated_user.dart';
import 'carenest_account_trigger.dart';
import 'carenest_brand.dart';
import 'carenest_notification_button.dart';

class CareNestSiteHeader extends StatelessWidget {
  const CareNestSiteHeader({
    super.key,
    this.onBack,
    this.trailing,
    this.mobileTrailing,
  });

  final VoidCallback? onBack;
  final Widget? trailing;
  final Widget? mobileTrailing;

  static double preferredHeight(BuildContext context) =>
      76 + MediaQuery.paddingOf(context).top;

  void _navigate(BuildContext context, String route) {
    if (route == '/') {
      Navigator.of(context).pushNamedAndRemoveUntil('/', (_) => false);
      return;
    }
    Navigator.of(context).pushNamed(route);
  }

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    child: SafeArea(
      bottom: false,
      child: Container(
        height: 76,
        decoration: BoxDecoration(
          border: const Border(
            bottom: BorderSide(color: CareNestColors.border, width: 0.7),
          ),
          boxShadow: [
            BoxShadow(
              color: CareNestColors.ink.withValues(alpha: .06),
              blurRadius: 18,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final desktop = constraints.maxWidth >= 1200;
            final effectiveOnBack =
                onBack ??
                (Navigator.of(context).canPop()
                    ? () => Navigator.of(context).maybePop()
                    : null);
            final effectiveMobileTrailing = mobileTrailing ?? trailing;
            if (!desktop) {
              return Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: constraints.maxWidth < 360 ? 8 : 12,
                ),
                child: Row(
                  children: [
                    if (effectiveOnBack != null)
                      IconButton(
                        onPressed: effectiveOnBack,
                        tooltip: 'Quay lại',
                        icon: const Icon(Icons.arrow_back_rounded),
                      ),
                    CareNestBrand(
                      compact: true,
                      showName: constraints.maxWidth >= 640,
                    ),
                    const Spacer(),
                    PopupMenuButton<String>(
                      tooltip: 'Mở menu',
                      icon: const Icon(Icons.menu_rounded),
                      onSelected: (route) => _navigate(context, route),
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: '/', child: Text('Trang chủ')),
                        PopupMenuItem(
                          value: '/jobs',
                          child: Text('Tìm công việc'),
                        ),
                        PopupMenuItem(
                          value: '/caregivers',
                          child: Text('Tìm người chăm sóc'),
                        ),
                        PopupMenuItem(value: '/blog', child: Text('Blog')),
                        PopupMenuItem(value: '/faq', child: Text('Hỏi đáp')),
                      ],
                    ),
                    _HeaderSessionShortcuts(
                      showNotification:
                          effectiveMobileTrailing is! CareNestAccountTrigger,
                    ),
                    if (effectiveMobileTrailing != null) ...[
                      const SizedBox(width: 6),
                      effectiveMobileTrailing,
                    ],
                  ],
                ),
              );
            }

            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: CareNestBrand(compact: true),
                  ),
                  Align(
                    alignment: Alignment.center,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        border: Border.all(color: CareNestColors.border),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _HeaderLink(
                            label: 'Trang chủ',
                            onTap: () => _navigate(context, '/'),
                          ),
                          _HeaderLink(
                            label: 'Tìm công việc',
                            onTap: () => _navigate(context, '/jobs'),
                          ),
                          _HeaderLink(
                            label: 'Tìm người chăm sóc',
                            onTap: () => _navigate(context, '/caregivers'),
                          ),
                          _HeaderLink(
                            label: 'Blog',
                            onTap: () => _navigate(context, '/blog'),
                          ),
                          _HeaderLink(
                            label: 'Hỏi đáp',
                            onTap: () => _navigate(context, '/faq'),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _HeaderSessionShortcuts(
                          showNotification: trailing is! CareNestAccountTrigger,
                        ),
                        if (trailing != null) const SizedBox(width: 9),
                        ?trailing,
                        if (trailing != null && effectiveOnBack != null)
                          const SizedBox(width: 10),
                        if (effectiveOnBack != null)
                          BackButton(onPressed: effectiveOnBack),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    ),
  );
}

class _HeaderSessionShortcuts extends StatefulWidget {
  const _HeaderSessionShortcuts({this.showNotification = true});

  final bool showNotification;

  @override
  State<_HeaderSessionShortcuts> createState() =>
      _HeaderSessionShortcutsState();
}

class _HeaderSessionShortcutsState extends State<_HeaderSessionShortcuts> {
  late final Future<AuthenticatedUser?> _user = AuthService().restoreUser();

  @override
  Widget build(BuildContext context) => FutureBuilder<AuthenticatedUser?>(
    future: _user,
    builder: (context, snapshot) {
      final user = snapshot.data;
      if (user == null) return const SizedBox.shrink();
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: 'Tin nhắn',
            constraints: const BoxConstraints(minWidth: 38, minHeight: 38),
            padding: const EdgeInsets.all(7),
            style: IconButton.styleFrom(
              backgroundColor: Colors.white,
              side: const BorderSide(color: CareNestColors.border),
            ),
            onPressed: () =>
                Navigator.of(context).pushNamed('/messages', arguments: user),
            icon: const Icon(Icons.chat_bubble_outline_rounded, size: 21),
          ),
          if (widget.showNotification) ...[
            const SizedBox(width: 6),
            CareNestNotificationButton(user: user, compact: true),
          ],
        ],
      );
    },
  );
}

class CareNestSiteFooter extends StatelessWidget {
  const CareNestSiteFooter({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (compact) {
      return Container(
        width: double.infinity,
        color: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        child: const Text(
          '© 2026 CareNest. Mọi quyền được bảo lưu.',
          textAlign: TextAlign.center,
          style: TextStyle(color: CareNestColors.muted, fontSize: 12),
        ),
      );
    }
    return Container(
      width: double.infinity,
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(24, 52, 24, 22),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1180),
          child: LayoutBuilder(
            builder: (_, constraints) {
              final desktop = constraints.maxWidth >= 760;
              const brand = _FooterBrand();
              const links = _FooterLinks();
              return Column(
                children: [
                  if (desktop)
                    const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 4, child: brand),
                        SizedBox(width: 56),
                        Expanded(flex: 6, child: links),
                      ],
                    )
                  else ...[
                    const Align(alignment: Alignment.centerLeft, child: brand),
                    const SizedBox(height: 34),
                    links,
                  ],
                  const SizedBox(height: 42),
                  const Divider(color: CareNestColors.border),
                  const SizedBox(height: 16),
                  const Row(
                    children: [
                      Expanded(
                        child: Text(
                          '© 2026 CareNest. Mọi quyền được bảo lưu.',
                          style: TextStyle(
                            color: CareNestColors.muted,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      Icon(
                        Icons.facebook_rounded,
                        size: 18,
                        color: CareNestColors.muted,
                      ),
                      SizedBox(width: 12),
                      Icon(
                        Icons.public_rounded,
                        size: 18,
                        color: CareNestColors.muted,
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class CareNestSiteFooterSliver extends StatelessWidget {
  const CareNestSiteFooterSliver({super.key});

  @override
  Widget build(BuildContext context) => SliverLayoutBuilder(
    builder: (context, constraints) {
      final remainingHeight =
          constraints.viewportMainAxisExtent - constraints.precedingScrollExtent;
      return SliverToBoxAdapter(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: remainingHeight > 0 ? remainingHeight : 0,
          ),
          child: const Align(
            alignment: Alignment.bottomCenter,
            child: CareNestSiteFooter(),
          ),
        ),
      );
    },
  );
}

class CareNestSiteFrame extends StatelessWidget {
  const CareNestSiteFrame({
    super.key,
    required this.body,
    this.trailing,
    this.onBack,
    this.backgroundColor = CareNestColors.mist,
    this.showFooter = false,
  });

  final Widget body;
  final Widget? trailing;
  final VoidCallback? onBack;
  final Color backgroundColor;
  final bool showFooter;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: backgroundColor,
    body: SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) => Column(
          children: [
            CareNestSiteHeader(onBack: onBack, trailing: trailing),
            Expanded(child: body),
            if (showFooter && constraints.maxHeight >= 720)
              CareNestSiteFooter(
                compact:
                    constraints.maxWidth < 760 || constraints.maxHeight < 820,
              ),
          ],
        ),
      ),
    ),
  );
}

class _HeaderLink extends StatelessWidget {
  const _HeaderLink({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: onTap,
    style: TextButton.styleFrom(
      foregroundColor: CareNestColors.muted,
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 11),
      shape: const StadiumBorder(),
      textStyle: const TextStyle(
        fontFamily: 'Lato',
        fontFamilyFallback: ['Arial'],
        fontSize: 12,
        fontWeight: FontWeight.w700,
      ),
    ),
    child: Text(label),
  );
}

class _FooterBrand extends StatelessWidget {
  const _FooterBrand();

  @override
  Widget build(BuildContext context) => const Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      CareNestBrand(compact: true),
      SizedBox(height: 18),
      SizedBox(
        width: 330,
        child: Text(
          'CareNest kết nối gia đình, người cao tuổi và người chăm sóc đáng tin cậy trong một hành trình chăm sóc an tâm.',
          style: TextStyle(
            color: CareNestColors.muted,
            fontSize: 13,
            height: 1.65,
          ),
        ),
      ),
    ],
  );
}

class _FooterLinks extends StatelessWidget {
  const _FooterLinks();

  @override
  Widget build(BuildContext context) {
    const groups = <String, List<String>>{
      'CARENEST': ['Đăng nhập', 'Tạo tài khoản', 'Về chúng tôi'],
      'KHÁM PHÁ': ['Người chăm sóc', 'Việc làm chăm sóc', 'Blog & bài viết'],
      'PHÁP LÝ': [
        'Điều khoản sử dụng',
        'Chính sách bảo mật',
        'Trợ giúp & hỗ trợ',
      ],
    };
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final group in groups.entries)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(right: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    group.key,
                    style: const TextStyle(
                      color: CareNestColors.ink,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 14),
                  for (final label in group.value) ...[
                    Text(
                      label,
                      style: const TextStyle(
                        color: CareNestColors.muted,
                        fontSize: 12,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 11),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}
