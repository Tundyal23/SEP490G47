import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import 'carenest_brand.dart';

void _openPublicPage(BuildContext context, String route) {
  final navigator = Navigator.of(context);
  if (route == '/') {
    navigator.pushNamedAndRemoveUntil('/', (route) => false);
    return;
  }
  navigator.pushNamed(route);
}

class AuthShell extends StatelessWidget {
  const AuthShell({
    required this.child,
    super.key,
    this.contentMaxWidth = 820,
    this.onLoginTap,
    this.onRegisterTap,
    this.activePage = '',
  });

  final Widget child;
  final double contentMaxWidth;
  final VoidCallback? onLoginTap;
  final VoidCallback? onRegisterTap;
  final String activePage;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAF9),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Column(
                  children: [
                    _AuthHeader(
                      activePage: activePage,
                      onLoginTap: onLoginTap,
                      onRegisterTap: onRegisterTap,
                    ),
                    Container(
                      width: double.infinity,
                      constraints: const BoxConstraints(minHeight: 570),
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFFF4F8F5), Color(0xFFFFF8EE)],
                        ),
                      ),
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: constraints.maxWidth < 600 ? 16 : 32,
                          vertical: contentMaxWidth <= 420 ? 68 : 26,
                        ),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth: contentMaxWidth,
                            ),
                            child: child,
                          ),
                        ),
                      ),
                    ),
                    const _AuthFooter(),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _AuthHeader extends StatelessWidget {
  const _AuthHeader({
    required this.activePage,
    this.onLoginTap,
    this.onRegisterTap,
  });

  final String activePage;
  final VoidCallback? onLoginTap;
  final VoidCallback? onRegisterTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 72,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(
          bottom: BorderSide(color: CareNestColors.border, width: 0.7),
        ),
        boxShadow: [
          BoxShadow(
            color: CareNestColors.ink.withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final showNavigation = constraints.maxWidth >= 1080;
          final compactActions = constraints.maxWidth < 520;

          return Row(
            children: [
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => _openPublicPage(context, '/'),
                  borderRadius: BorderRadius.circular(14),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 4),
                    child: CareNestBrand(compact: true),
                  ),
                ),
              ),
              if (showNavigation) ...[
                const Spacer(),
                const _NavigationPill(),
                const Spacer(),
              ] else
                const Spacer(),
              if (!compactActions || activePage != 'login')
                TextButton(
                  onPressed: onLoginTap ?? () {},
                  style: TextButton.styleFrom(
                    foregroundColor: CareNestColors.ink,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                  child: Text(
                    compactActions ? 'Đăng nhập' : 'Đăng nhập',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              if (!compactActions || activePage != 'register') ...[
                const SizedBox(width: 6),
                FilledButton(
                  onPressed: onRegisterTap ?? () {},
                  style: FilledButton.styleFrom(
                    backgroundColor: CareNestColors.forest,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(
                      horizontal: compactActions ? 14 : 20,
                      vertical: 14,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  child: const Text(
                    'Đăng ký',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _NavigationPill extends StatelessWidget {
  const _NavigationPill();

  @override
  Widget build(BuildContext context) {
    const items = {
      'Trang chủ': '/',
      'Tìm việc chăm sóc': '/jobs',
      'Tìm người chăm sóc': '/caregivers',
      'Blog': '/blog',
      'Hỏi đáp': '/faq',
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: CareNestColors.border),
        boxShadow: [
          BoxShadow(
            color: CareNestColors.ink.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final item in items.entries)
            TextButton(
              onPressed: () => _openPublicPage(context, item.value),
              style: TextButton.styleFrom(
                foregroundColor: CareNestColors.muted,
                padding: const EdgeInsets.symmetric(horizontal: 13),
                textStyle: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              child: Text(item.key),
            ),
        ],
      ),
    );
  }
}

class AuthCard extends StatelessWidget {
  const AuthCard({required this.child, super.key, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding ?? const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.98),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: CareNestColors.border.withValues(alpha: 0.8)),
        boxShadow: [
          BoxShadow(
            color: CareNestColors.ink.withValues(alpha: 0.10),
            blurRadius: 30,
            offset: const Offset(0, 16),
          ),
        ],
      ),
      child: child,
    );
  }
}

class AuthDivider extends StatelessWidget {
  const AuthDivider({super.key, this.label = 'hoặc'});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(child: Divider(color: CareNestColors.border)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            label,
            style: const TextStyle(color: CareNestColors.muted, fontSize: 12),
          ),
        ),
        const Expanded(child: Divider(color: CareNestColors.border)),
      ],
    );
  }
}

class GoogleAuthButton extends StatelessWidget {
  const GoogleAuthButton({
    required this.label,
    required this.onPressed,
    this.loading = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: loading ? null : onPressed,
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 44),
          backgroundColor: Colors.white,
          foregroundColor: const Color(0xFF3C4043),
          disabledBackgroundColor: Colors.white,
          side: const BorderSide(color: Color(0xFFDADCE0)),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
          textStyle: const TextStyle(
            fontFamily: 'Roboto',
            fontSize: 14,
            fontWeight: FontWeight.w500,
            letterSpacing: 0.1,
          ),
        ),
        icon: loading
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const _GoogleLogo(),
        label: Text(loading ? 'Đang kết nối Google...' : label),
      ),
    );
  }
}

class _GoogleLogo extends StatelessWidget {
  const _GoogleLogo();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: 18,
      height: 18,
      child: CustomPaint(painter: _GoogleLogoPainter()),
    );
  }
}

class _GoogleLogoPainter extends CustomPainter {
  const _GoogleLogoPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(2, 2, size.width - 4, size.height - 4);
    const strokeWidth = 3.2;

    void arc(Color color, double start, double sweep) {
      canvas.drawArc(
        rect,
        start,
        sweep,
        false,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth
          ..strokeCap = StrokeCap.butt,
      );
    }

    arc(const Color(0xFF4285F4), -0.25, 1.55);
    arc(const Color(0xFF34A853), 1.30, 1.30);
    arc(const Color(0xFFFBBC05), 2.60, 0.82);
    arc(const Color(0xFFEA4335), 3.42, 2.61);

    final blue = Paint()
      ..color = const Color(0xFF4285F4)
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.square;
    canvas.drawLine(
      Offset(size.width * 0.52, size.height * 0.5),
      Offset(size.width - 1.8, size.height * 0.5),
      blue,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _AuthFooter extends StatelessWidget {
  const _AuthFooter();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(24, 52, 24, 22),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 980),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final desktop = constraints.maxWidth >= 760;
              final brand = const _FooterBrand();
              final links = const _FooterLinks();

              return Column(
                children: [
                  if (desktop)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 4, child: brand),
                        const SizedBox(width: 56),
                        Expanded(flex: 6, child: links),
                      ],
                    )
                  else ...[
                    Align(alignment: Alignment.centerLeft, child: brand),
                    const SizedBox(height: 34),
                    links,
                  ],
                  const SizedBox(height: 42),
                  const Divider(color: CareNestColors.border),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          '© 2026 CareNest. Mọi quyền được bảo lưu.',
                          style: TextStyle(
                            color: CareNestColors.muted,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      for (final icon in [
                        Icons.facebook_rounded,
                        Icons.camera_alt_outlined,
                        Icons.public_rounded,
                      ]) ...[
                        const SizedBox(width: 10),
                        Icon(icon, size: 18, color: CareNestColors.muted),
                      ],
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

class _FooterBrand extends StatelessWidget {
  const _FooterBrand();

  @override
  Widget build(BuildContext context) {
    return const Column(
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
}

class _FooterLinks extends StatelessWidget {
  const _FooterLinks();

  @override
  Widget build(BuildContext context) {
    const groups = <String, List<String>>{
      'CARENEST': ['Cách thức hoạt động', 'Về chúng tôi', 'Trợ giúp & Hỗ trợ'],
      'KHÁM PHÁ': ['Người chăm sóc', 'Việc làm trông trẻ', 'Blog & Bài viết'],
      'PHÁP LÝ': [
        'Điều khoản sử dụng',
        'Chính sách bảo mật',
        'Thông tin công ty',
      ],
    };

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final entry in groups.entries)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(right: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.key,
                    style: const TextStyle(
                      color: CareNestColors.ink,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 14),
                  for (final item in entry.value) ...[
                    Text(
                      item,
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
