import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/carenest_account_trigger.dart';
import '../../../shared/widgets/carenest_brand.dart';
import '../../../shared/widgets/carenest_notification_button.dart';
import '../../auth/data/auth_service.dart';
import '../../auth/models/authenticated_user.dart';
import '../../auth/presentation/login_screen.dart';
import '../../auth/presentation/register_screen.dart';
import '../../blog/presentation/blog_page.dart';
import '../../caregivers/presentation/caregiver_discovery_page.dart';
import '../../faq/presentation/faq_page.dart';
import '../../jobs/presentation/jobs_page.dart';
import 'account_screens.dart';
import '../data/home_caregiver_service.dart';
import '../models/home_caregiver.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key, this.user});

  final AuthenticatedUser? user;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _authService = AuthService();
  final _caregiverService = HomeCaregiverService();
  final _scrollController = ScrollController();
  final _heroKey = GlobalKey();
  final _caregiverKey = GlobalKey();
  final _processKey = GlobalKey();
  final _blogKey = GlobalKey();
  final _faqKey = GlobalKey();
  final _locationController = TextEditingController();
  late Future<List<HomeCaregiver>> _featuredCaregivers;
  _HomeSection _activeSection = _HomeSection.home;

  @override
  void initState() {
    super.initState();
    _featuredCaregivers = _caregiverService.getFeaturedCaregivers();
  }

  @override
  void dispose() {
    _caregiverService.dispose();
    _scrollController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  void _reloadCaregivers() {
    setState(() {
      _featuredCaregivers = _caregiverService.getFeaturedCaregivers();
    });
  }

  void _openLogin() {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const LoginScreen()));
  }

  void _openRegister() {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const RegisterScreen()));
  }

  void _openFaq() {
    Navigator.of(context).pushNamed('/faq', arguments: widget.user);
  }

  void _openBlog() {
    Navigator.of(context).pushNamed('/blog', arguments: widget.user);
  }

  void _openCaregivers({String? keyword}) {
    final query = keyword == null || keyword.isEmpty
        ? ''
        : '?q=${Uri.encodeQueryComponent(keyword)}';
    Navigator.of(context)
        .pushNamed('/caregivers$query', arguments: widget.user);
  }

  void _openJobs() {
    final user = widget.user;
    if (user == null) {
      _openLogin();
      return;
    }
    if (!user.hasRole('family') && !user.hasRole('caregiver')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Trang tìm công việc chỉ dành cho gia đình và người chăm sóc.',
          ),
        ),
      );
      return;
    }
    Navigator.of(context).pushNamed('/jobs', arguments: user);
  }

  void _showComingSoon(String feature) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('$feature đang được hoàn thiện.')));
  }

  void _handleAccountAction(String feature) {
    if (feature == 'Tin nhắn') {
      Navigator.of(context).pushNamed('/messages', arguments: widget.user);
      return;
    }
    _showComingSoon(feature);
  }

  Future<void> _logout() async {
    await _authService.logout();
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil('/', (_) => false);
  }

  Future<void> _scrollTo(GlobalKey key) async {
    final sectionContext = key.currentContext;
    if (sectionContext == null) return;
    await Scrollable.ensureVisible(
      sectionContext,
      duration: const Duration(milliseconds: 650),
      curve: Curves.easeOutCubic,
      alignment: 0.02,
    );
  }

  void _searchCaregivers() {
    final location = _locationController.text.trim();
    _openCaregivers(keyword: location.isEmpty ? null : location);
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.sizeOf(context).width < 700) {
      final user = widget.user;
      return _MobileHomePage(
        user: user,
        caregivers: _featuredCaregivers,
        onRetryCaregivers: _reloadCaregivers,
        onLogin: _openLogin,
        onRegister: _openRegister,
        onFindJobs: _openJobs,
        onFindCaregivers: _openCaregivers,
        onOpenBlog: _openBlog,
        onOpenFaq: _openFaq,
        onOpenMessages: () {
          if (user == null) {
            _openLogin();
          } else {
            Navigator.of(context).pushNamed('/messages', arguments: user);
          }
        },
        onOpenAccount: () {
          if (user == null) {
            _openLogin();
          } else {
            showAccountMenuForUser(context, user, onLogout: _logout);
          }
        },
      );
    }
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            _HomeHeader(
              user: widget.user,
              activeSection: _activeSection,
              onLogin: _openLogin,
              onRegister: _openRegister,
              onFindJobs: widget.user == null ? _openLogin : _openJobs,
              onOpenFaq: _openFaq,
              onLogout: _logout,
              onAccountAction: _handleAccountAction,
              onNavigate: (section) {
                if (section == _HomeSection.caregivers) {
                  _openCaregivers();
                  return;
                }
                if (section == _HomeSection.blog) {
                  _openBlog();
                  return;
                }
                setState(() => _activeSection = section);
                final key = switch (section) {
                  _HomeSection.home => _heroKey,
                  _HomeSection.caregivers => _heroKey,
                  _HomeSection.process => _processKey,
                  _HomeSection.blog => _blogKey,
                  _HomeSection.faq => _faqKey,
                };
                _scrollTo(key);
              },
            ),
            Expanded(
              child: SingleChildScrollView(
                controller: _scrollController,
                child: Column(
                  children: [
                    _HeroSection(
                      key: _heroKey,
                      locationController: _locationController,
                      onSearch: _searchCaregivers,
                      onRegister: _openRegister,
                    ),
                    const _TrustStrip(),
                    const _CareOptionsSection(),
                    _FeaturedCaregiversSection(
                      key: _caregiverKey,
                      caregivers: _featuredCaregivers,
                      onRetry: _reloadCaregivers,
                      onViewAll: _openCaregivers,
                    ),
                    _ProcessSection(key: _processKey),
                    const _SafetySection(),
                    _BlogSection(key: _blogKey, onOpen: _openBlog),
                    const _TestimonialsSection(),
                    _FaqSection(key: _faqKey, onViewAll: _openFaq),
                    _ClosingCta(onRegister: _openRegister),
                    _HomeFooter(
                      onLogin: _openLogin,
                      onRegister: _openRegister,
                      onFaq: _openFaq,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum _HomeSection { home, caregivers, process, blog, faq }

class _MobileHomePage extends StatelessWidget {
  const _MobileHomePage({
    required this.user,
    required this.caregivers,
    required this.onRetryCaregivers,
    required this.onLogin,
    required this.onRegister,
    required this.onFindJobs,
    required this.onFindCaregivers,
    required this.onOpenBlog,
    required this.onOpenFaq,
    required this.onOpenMessages,
    required this.onOpenAccount,
  });

  final AuthenticatedUser? user;
  final Future<List<HomeCaregiver>> caregivers;
  final VoidCallback onRetryCaregivers;
  final VoidCallback onLogin;
  final VoidCallback onRegister;
  final VoidCallback onFindJobs;
  final VoidCallback onFindCaregivers;
  final VoidCallback onOpenBlog;
  final VoidCallback onOpenFaq;
  final VoidCallback onOpenMessages;
  final VoidCallback onOpenAccount;

  @override
  Widget build(BuildContext context) {
    final isCaregiver = user?.hasRole('caregiver') == true;
    final primaryAction = isCaregiver ? onFindJobs : onFindCaregivers;

    return Scaffold(
      backgroundColor: const Color(0xFFF7FAF8),
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 112),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _MobileHomeHeader(
                      user: user,
                      onLogin: onLogin,
                      onAccount: onOpenAccount,
                    ),
                    const SizedBox(height: 20),
                    _MobileHeroBanner(
                      isCaregiver: isCaregiver,
                      isGuest: user == null,
                      onPressed: user == null ? onRegister : primaryAction,
                    ),
                    const SizedBox(height: 24),
                    _MobileSectionHeading(
                      eyebrow: 'CHĂM SÓC TOÀN DIỆN',
                      title: 'Dịch vụ dành cho bạn',
                      showAction: false,
                      onAction: primaryAction,
                    ),
                    const SizedBox(height: 12),
                    _MobileServiceGrid(
                      onFindJobs: onFindJobs,
                      onFindCaregivers: onFindCaregivers,
                      onBlog: onOpenBlog,
                      onFaq: onOpenFaq,
                    ),
                    const SizedBox(height: 28),
                    _MobileSectionHeading(
                      title: isCaregiver
                          ? 'Công việc phù hợp'
                          : 'Người chăm sóc nổi bật',
                      actionLabel: 'Xem thêm',
                      onAction: primaryAction,
                    ),
                    const SizedBox(height: 12),
                    _MobileCaregiverPreview(
                      caregivers: caregivers,
                      onRetry: onRetryCaregivers,
                      onOpen: onFindCaregivers,
                      isCaregiver: isCaregiver,
                      onFindJobs: onFindJobs,
                    ),
                    const SizedBox(height: 28),
                    _MobileSectionHeading(
                      title: 'Hoạt động tiếp theo',
                      onAction: primaryAction,
                    ),
                    const SizedBox(height: 12),
                    _MobileNextActionCard(
                      user: user,
                      onPrimary: user == null ? onLogin : primaryAction,
                      onMessages: onOpenMessages,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _MobileHomeBottomBar(
        onMessages: onOpenMessages,
      ),
    );
  }
}

class _MobileHomeHeader extends StatelessWidget {
  const _MobileHomeHeader({
    required this.user,
    required this.onLogin,
    required this.onAccount,
  });

  final AuthenticatedUser? user;
  final VoidCallback onLogin;
  final VoidCallback onAccount;

  @override
  Widget build(BuildContext context) {
    final currentUser = user;
    return SizedBox(
      height: 48,
      child: Stack(
        alignment: Alignment.center,
        children: [
          const Center(child: CareNestBrand(compact: true)),
          Align(
            alignment: Alignment.centerLeft,
            child: currentUser == null
                ? Container(
                    width: 42,
                    height: 42,
                    decoration: const BoxDecoration(
                      color: Color(0xFFE3F3EC),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.notifications_none_rounded,
                      color: CareNestColors.forest,
                    ),
                  )
                : CareNestNotificationButton(user: currentUser, compact: true),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: currentUser == null
                ? IconButton(
                    onPressed: onLogin,
                    tooltip: 'Đăng nhập',
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.white,
                      side: const BorderSide(color: CareNestColors.border),
                    ),
                    icon: const Icon(
                      Icons.login_rounded,
                      color: CareNestColors.forest,
                    ),
                  )
                : InkWell(
                    onTap: onAccount,
                    borderRadius: BorderRadius.circular(999),
                    child: Container(
                      width: 42,
                      height: 42,
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(color: CareNestColors.border),
                      ),
                      child: CircleAvatar(
                        backgroundColor: CareNestColors.mist,
                        backgroundImage: currentUser.avatarUrl == null
                            ? null
                            : NetworkImage(currentUser.avatarUrl!),
                        child: currentUser.avatarUrl == null
                            ? Text(
                                currentUser.initial,
                                style: const TextStyle(
                                  color: CareNestColors.forest,
                                  fontWeight: FontWeight.w900,
                                ),
                              )
                            : null,
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _MobileHeroBanner extends StatelessWidget {
  const _MobileHeroBanner({
    required this.isCaregiver,
    required this.isGuest,
    required this.onPressed,
  });

  final bool isCaregiver;
  final bool isGuest;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final title = isGuest
        ? 'Chăm sóc tận tâm, an tâm tại nhà'
        : isCaregiver
        ? 'Công việc ý nghĩa, gần bạn hơn'
        : 'Người chăm sóc phù hợp cho gia đình';
    final button = isGuest
        ? 'Bắt đầu ngay'
        : isCaregiver
        ? 'Tìm công việc'
        : 'Khám phá ngay';

    return SizedBox(
      height: 214,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: Stack(
          children: [
            Positioned.fill(child: ColoredBox(color: CareNestColors.forest)),
            Positioned(
              right: 0,
              top: 0,
              bottom: 0,
              width: 148,
              child: Image.network(
                'https://images.unsplash.com/photo-1576765608866-5b51046452be?auto=format&fit=crop&w=700&q=85',
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const ColoredBox(
                  color: Color(0xFFB7D0C3),
                  child: Icon(
                    Icons.elderly_rounded,
                    size: 74,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      CareNestColors.forest,
                      CareNestColors.forest.withValues(alpha: 0.98),
                      CareNestColors.forest.withValues(alpha: 0.2),
                    ],
                    stops: const [0, 0.55, 1],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 18, 16, 18),
              child: SizedBox(
                width: 205,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.verified_user_outlined,
                            color: Colors.white,
                            size: 14,
                          ),
                          SizedBox(width: 5),
                          Text(
                            'AN TÂM MỖI NGÀY',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        height: 1.08,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const Spacer(),
                    FilledButton.icon(
                      onPressed: onPressed,
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFFFCB7B),
                        foregroundColor: CareNestColors.ink,
                        minimumSize: const Size(0, 43),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                      ),
                      iconAlignment: IconAlignment.end,
                      icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                      label: Text(
                        button,
                        style: const TextStyle(fontWeight: FontWeight.w900),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MobileSectionHeading extends StatelessWidget {
  const _MobileSectionHeading({
    required this.title,
    required this.onAction,
    this.eyebrow,
    this.actionLabel,
    this.showAction = true,
  });

  final String title;
  final String? eyebrow;
  final String? actionLabel;
  final bool showAction;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (eyebrow != null) ...[
        Text(
          eyebrow!,
          style: const TextStyle(
            color: CareNestColors.forest,
            fontSize: 10,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.5,
          ),
        ),
        const SizedBox(height: 5),
      ],
      Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                color: CareNestColors.ink,
                fontSize: 20,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          if (showAction)
            TextButton(
              onPressed: onAction,
              child: Text(actionLabel ?? 'Xem tất cả'),
            ),
        ],
      ),
    ],
  );
}

class _MobileServiceGrid extends StatelessWidget {
  const _MobileServiceGrid({
    required this.onFindJobs,
    required this.onFindCaregivers,
    required this.onBlog,
    required this.onFaq,
  });

  final VoidCallback onFindJobs;
  final VoidCallback onFindCaregivers;
  final VoidCallback onBlog;
  final VoidCallback onFaq;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        child: _MobileServiceTile(
          icon: Icons.person_search_outlined,
          label: 'Tìm người\nchăm sóc',
          color: const Color(0xFFE1F3ED),
          iconColor: CareNestColors.forest,
          onTap: onFindCaregivers,
        ),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: _MobileServiceTile(
          icon: Icons.work_outline_rounded,
          label: 'Tìm công\nviệc',
          color: const Color(0xFFFFE9DE),
          iconColor: const Color(0xFFE16D43),
          onTap: onFindJobs,
        ),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: _MobileServiceTile(
          icon: Icons.article_outlined,
          label: 'Blog\nchăm sóc',
          color: const Color(0xFFEDE8FF),
          iconColor: const Color(0xFF7158BD),
          onTap: onBlog,
        ),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: _MobileServiceTile(
          icon: Icons.help_outline_rounded,
          label: 'Hỏi đáp',
          color: const Color(0xFFE3F0FF),
          iconColor: const Color(0xFF397BB9),
          onTap: onFaq,
        ),
      ),
    ],
  );
}

class _MobileServiceTile extends StatelessWidget {
  const _MobileServiceTile({
    required this.icon,
    required this.label,
    required this.color,
    required this.iconColor,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final Color iconColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    borderRadius: BorderRadius.circular(20),
    elevation: 0,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        height: 110,
        padding: const EdgeInsets.fromLTRB(7, 12, 7, 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFEDF1EE)),
        ),
        child: Column(
          children: [
            Container(
              width: 43,
              height: 43,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: iconColor, size: 23),
            ),
            const SizedBox(height: 9),
            SizedBox(
              height: 27,
              child: Center(
                child: Text(
                  label,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: CareNestColors.ink,
                    fontSize: 10.5,
                    height: 1.25,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _MobileCaregiverPreview extends StatelessWidget {
  const _MobileCaregiverPreview({
    required this.caregivers,
    required this.onRetry,
    required this.onOpen,
    required this.isCaregiver,
    required this.onFindJobs,
  });

  final Future<List<HomeCaregiver>> caregivers;
  final VoidCallback onRetry;
  final VoidCallback onOpen;
  final bool isCaregiver;
  final VoidCallback onFindJobs;

  @override
  Widget build(BuildContext context) {
    if (isCaregiver) {
      return _MobileInfoCard(
        icon: Icons.location_on_outlined,
        title: 'Khám phá yêu cầu chăm sóc gần bạn',
        subtitle: 'Lọc công việc theo khu vực, lịch chăm sóc và mức lương.',
        buttonLabel: 'Tìm công việc',
        onPressed: onFindJobs,
      );
    }
    return FutureBuilder<List<HomeCaregiver>>(
      future: caregivers,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const SizedBox(
            height: 142,
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError) {
          return _MobileInfoCard(
            icon: Icons.refresh_rounded,
            title: 'Chưa tải được danh sách',
            subtitle: 'Kiểm tra kết nối và thử lại sau ít phút.',
            buttonLabel: 'Thử lại',
            onPressed: onRetry,
          );
        }
        final items = snapshot.data ?? const <HomeCaregiver>[];
        if (items.isEmpty) {
          return _MobileInfoCard(
            icon: Icons.person_search_outlined,
            title: 'Tìm người chăm sóc phù hợp',
            subtitle: 'Khám phá hồ sơ đã xác minh trong khu vực của bạn.',
            buttonLabel: 'Khám phá',
            onPressed: onOpen,
          );
        }
        final caregiver = items.first;
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: CareNestColors.border),
            boxShadow: [
              BoxShadow(
                color: CareNestColors.ink.withValues(alpha: 0.05),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(17),
                child: SizedBox(
                  width: 76,
                  height: 92,
                  child: caregiver.avatarUrl == null
                      ? const ColoredBox(
                          color: CareNestColors.mist,
                          child: Icon(
                            Icons.person_rounded,
                            size: 42,
                            color: CareNestColors.forest,
                          ),
                        )
                      : Image.network(
                          caregiver.avatarUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const ColoredBox(
                            color: CareNestColors.mist,
                            child: Icon(
                              Icons.person_rounded,
                              size: 42,
                              color: CareNestColors.forest,
                            ),
                          ),
                        ),
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            caregiver.fullName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: CareNestColors.ink,
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.verified_rounded,
                          size: 18,
                          color: CareNestColors.forest,
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '${caregiver.experienceLabel} • ${caregiver.location}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: CareNestColors.muted,
                        fontSize: 11.5,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(
                          Icons.star_rounded,
                          size: 17,
                          color: Color(0xFFF1A93B),
                        ),
                        const SizedBox(width: 3),
                        Text(
                          caregiver.ratingLabel,
                          style: const TextStyle(fontWeight: FontWeight.w900),
                        ),
                        const Spacer(),
                        TextButton(
                          onPressed: onOpen,
                          child: const Text('Xem hồ sơ'),
                        ),
                      ],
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

class _MobileNextActionCard extends StatelessWidget {
  const _MobileNextActionCard({
    required this.user,
    required this.onPrimary,
    required this.onMessages,
  });

  final AuthenticatedUser? user;
  final VoidCallback onPrimary;
  final VoidCallback onMessages;

  @override
  Widget build(BuildContext context) {
    final caregiver = user?.hasRole('caregiver') == true;
    final title = user == null
        ? 'Bắt đầu hành trình cùng CareNest'
        : caregiver
        ? 'Sẵn sàng nhận công việc mới'
        : 'Tìm người đồng hành cho gia đình';
    final subtitle = user == null
        ? 'Đăng nhập để lưu hồ sơ, nhận thông báo và quản lý chăm sóc.'
        : caregiver
        ? 'Cập nhật hồ sơ để gia đình dễ dàng tìm thấy bạn hơn.'
        : 'Hồ sơ xác minh rõ ràng giúp bạn lựa chọn an tâm hơn.';

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: CareNestColors.border),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 62,
                height: 68,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFEBDD),
                  borderRadius: BorderRadius.circular(17),
                ),
                child: const Icon(
                  Icons.volunteer_activism_rounded,
                  color: Color(0xFFE07142),
                  size: 30,
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: CareNestColors.ink,
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: CareNestColors.muted,
                        fontSize: 11.5,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  onPressed: onPrimary,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFE2F2EC),
                    foregroundColor: CareNestColors.forest,
                  ),
                  child: const Text('Xem chi tiết'),
                ),
              ),
              const SizedBox(width: 10),
              IconButton.filled(
                onPressed: onMessages,
                style: IconButton.styleFrom(
                  backgroundColor: CareNestColors.forest,
                  foregroundColor: Colors.white,
                ),
                icon: const Icon(Icons.chat_bubble_outline_rounded),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MobileInfoCard extends StatelessWidget {
  const _MobileInfoCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.buttonLabel,
    required this.onPressed,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String buttonLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: CareNestColors.border),
    ),
    child: Row(
      children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            color: CareNestColors.mist,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Icon(icon, color: CareNestColors.forest),
        ),
        const SizedBox(width: 13),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: CareNestColors.ink,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: const TextStyle(
                  color: CareNestColors.muted,
                  fontSize: 11.5,
                ),
              ),
              TextButton(onPressed: onPressed, child: Text(buttonLabel)),
            ],
          ),
        ),
      ],
    ),
  );
}

class _MobileWideLink extends StatelessWidget {
  const _MobileWideLink({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    borderRadius: BorderRadius.circular(18),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: CareNestColors.border),
        ),
        child: Row(
          children: [
            Icon(icon, color: CareNestColors.forest, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  color: CareNestColors.ink,
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                ),
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: CareNestColors.muted,
              size: 18,
            ),
          ],
        ),
      ),
    ),
  );
}

class _MobileHomeBottomBar extends StatelessWidget {
  const _MobileHomeBottomBar({
    required this.onMessages,
  });

  final VoidCallback onMessages;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.fromLTRB(
      10,
      8,
      10,
      8 + MediaQuery.paddingOf(context).bottom,
    ),
    decoration: BoxDecoration(
      color: Colors.white,
      border: const Border(top: BorderSide(color: CareNestColors.border)),
      boxShadow: [
        BoxShadow(
          color: CareNestColors.ink.withValues(alpha: 0.08),
          blurRadius: 18,
          offset: const Offset(0, -6),
        ),
      ],
    ),
    child: Row(
      children: [
        const Expanded(
          child: _MobileNavItem(
            icon: Icons.home_rounded,
            label: 'Trang chủ',
            active: true,
          ),
        ),
        Expanded(
          child: _MobileNavItem(
            icon: Icons.chat_bubble_outline_rounded,
            label: 'Tin nhắn',
            onTap: onMessages,
          ),
        ),
      ],
    ),
  );
}

class _MobileNavItem extends StatelessWidget {
  const _MobileNavItem({
    required this.icon,
    required this.label,
    this.active = false,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(16),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 42,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: active ? const Color(0xFFDDF1E9) : Colors.transparent,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Icon(
              icon,
              size: 21,
              color: active ? CareNestColors.forest : const Color(0xFF9AACA6),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: TextStyle(
              color: active ? CareNestColors.forest : const Color(0xFF8B9D97),
              fontSize: 9.5,
              fontWeight: active ? FontWeight.w900 : FontWeight.w700,
            ),
          ),
        ],
      ),
    ),
  );
}

class _HomeHeader extends StatelessWidget {
  const _HomeHeader({
    required this.user,
    required this.activeSection,
    required this.onLogin,
    required this.onRegister,
    required this.onFindJobs,
    required this.onNavigate,
    required this.onOpenFaq,
    required this.onLogout,
    required this.onAccountAction,
  });

  final AuthenticatedUser? user;
  final _HomeSection activeSection;
  final VoidCallback onLogin;
  final VoidCallback onRegister;
  final VoidCallback onFindJobs;
  final ValueChanged<_HomeSection> onNavigate;
  final VoidCallback onOpenFaq;
  final Future<void> Function() onLogout;
  final ValueChanged<String> onAccountAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 76,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.97),
        border: const Border(
          bottom: BorderSide(color: CareNestColors.border, width: 0.7),
        ),
        boxShadow: [
          BoxShadow(
            color: CareNestColors.ink.withValues(alpha: 0.06),
            blurRadius: 22,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final desktop = constraints.maxWidth >= 980;
          final compact = constraints.maxWidth < 520;

          if (desktop) {
            return Stack(
              alignment: Alignment.center,
              children: [
                const Align(
                  alignment: Alignment.centerLeft,
                  child: CareNestBrand(compact: true),
                ),
                Align(
                  alignment: Alignment.center,
                  child: _DesktopNavigationBar(
                    activeSection: activeSection,
                    onNavigate: onNavigate,
                    onFindJobs: onFindJobs,
                    onOpenFaq: onOpenFaq,
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: _HeaderActions(
                    user: user,
                    onLogin: onLogin,
                    onRegister: onRegister,
                    onLogout: onLogout,
                    onAccountAction: onAccountAction,
                  ),
                ),
              ],
            );
          }

          return Row(
            children: [
              const CareNestBrand(compact: true),
              const Spacer(),
              PopupMenuButton<_HomeSection>(
                tooltip: 'Mở menu',
                icon: const Icon(Icons.menu_rounded),
                onSelected: (section) {
                  if (section == _HomeSection.faq) {
                    onOpenFaq();
                  } else if (section == _HomeSection.process) {
                    onFindJobs();
                  } else {
                    onNavigate(section);
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: _HomeSection.home,
                    child: Text('Trang chủ'),
                  ),
                  PopupMenuItem(
                    value: _HomeSection.process,
                    child: Text('Tìm công việc'),
                  ),
                  PopupMenuItem(
                    value: _HomeSection.caregivers,
                    child: Text('Tìm người chăm sóc'),
                  ),
                  PopupMenuItem(value: _HomeSection.blog, child: Text('Blog')),
                  PopupMenuItem(
                    value: _HomeSection.faq,
                    child: Text('Hỏi đáp'),
                  ),
                ],
              ),
              if (user == null && !compact)
                TextButton(
                  onPressed: onLogin,
                  child: const Text(
                    'Đăng nhập',
                    style: TextStyle(
                      color: CareNestColors.ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              const SizedBox(width: 6),
              if (user == null)
                FilledButton(
                  onPressed: compact ? onLogin : onRegister,
                  style: FilledButton.styleFrom(
                    backgroundColor: CareNestColors.forest,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(
                      horizontal: compact ? 15 : 21,
                      vertical: 15,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  child: Text(compact ? 'Bắt đầu' : 'Đăng ký'),
                )
              else
                _AuthenticatedHeaderActions(
                  user: user!,
                  compact: true,
                  onLogout: onLogout,
                  onAccountAction: onAccountAction,
                ),
            ],
          );
        },
      ),
    );
  }
}

class _DesktopNavigationBar extends StatelessWidget {
  const _DesktopNavigationBar({
    required this.activeSection,
    required this.onNavigate,
    required this.onFindJobs,
    required this.onOpenFaq,
  });

  final _HomeSection activeSection;
  final ValueChanged<_HomeSection> onNavigate;
  final VoidCallback onFindJobs;
  final VoidCallback onOpenFaq;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: CareNestColors.border),
        boxShadow: [
          BoxShadow(
            color: CareNestColors.ink.withValues(alpha: 0.08),
            blurRadius: 18,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _HeaderLink(
            label: 'Trang chủ',
            active: activeSection == _HomeSection.home,
            onTap: () => onNavigate(_HomeSection.home),
          ),
          _HeaderLink(label: 'Tìm công việc', onTap: onFindJobs),
          _HeaderLink(
            label: 'Tìm người chăm sóc',
            active: activeSection == _HomeSection.caregivers,
            onTap: () => onNavigate(_HomeSection.caregivers),
          ),
          _HeaderLink(
            label: 'Blog',
            active: activeSection == _HomeSection.blog,
            onTap: () => onNavigate(_HomeSection.blog),
          ),
          _HeaderLink(label: 'Hỏi đáp', onTap: onOpenFaq),
        ],
      ),
    );
  }
}

class _HeaderActions extends StatelessWidget {
  const _HeaderActions({
    required this.user,
    required this.onLogin,
    required this.onRegister,
    required this.onLogout,
    required this.onAccountAction,
  });

  final AuthenticatedUser? user;
  final VoidCallback onLogin;
  final VoidCallback onRegister;
  final Future<void> Function() onLogout;
  final ValueChanged<String> onAccountAction;

  @override
  Widget build(BuildContext context) {
    if (user != null) {
      return _AuthenticatedHeaderActions(
        user: user!,
        onLogout: onLogout,
        onAccountAction: onAccountAction,
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextButton(
          onPressed: onLogin,
          child: const Text(
            'Đăng nhập',
            style: TextStyle(
              color: CareNestColors.ink,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: 6),
        FilledButton(
          onPressed: onRegister,
          style: FilledButton.styleFrom(
            backgroundColor: CareNestColors.forest,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 21, vertical: 15),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(999),
            ),
          ),
          child: const Text('Đăng ký'),
        ),
      ],
    );
  }
}

enum _AccountAction {
  messages,
  notifications,
  profile,
  changePassword,
  subscription,
  careRequests,
  bookings,
  contracts,
  reviews,
  favorites,
  applications,
  verification,
  chooseRole,
  logout,
}

class _AuthenticatedHeaderActions extends StatelessWidget {
  const _AuthenticatedHeaderActions({
    required this.user,
    required this.onLogout,
    required this.onAccountAction,
    this.compact = false,
  });

  final AuthenticatedUser user;
  final Future<void> Function() onLogout;
  final ValueChanged<String> onAccountAction;
  final bool compact;

  void _handle(_AccountAction action) {
    if (action == _AccountAction.logout) {
      onLogout();
      return;
    }
    onAccountAction(_actionLabel(action));
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!compact) ...[
          _AccountIconButton(
            icon: Icons.chat_bubble_outline_rounded,
            tooltip: 'Tin nhắn',
            onPressed: () => _handle(_AccountAction.messages),
          ),
          const SizedBox(width: 9),
        ],
        CareNestAccountTrigger(
          user: user,
          compact: compact,
          onLogout: onLogout,
        ),
      ],
    );
  }
}

class _AccountIconButton extends StatelessWidget {
  const _AccountIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onPressed,
      tooltip: tooltip,
      icon: Icon(icon, size: 21),
      color: CareNestColors.ink,
      style: IconButton.styleFrom(
        backgroundColor: Colors.white,
        side: const BorderSide(color: CareNestColors.border),
      ),
    );
  }
}

class _UserAvatar extends StatelessWidget {
  const _UserAvatar({required this.user, required this.size});

  final AuthenticatedUser user;
  final double size;

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [CareNestColors.forest, Color(0xFF79A981)],
        ),
      ),
      child: Text(
        user.initial,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w800,
        ),
      ),
    );

    final avatarUrl = user.avatarUrl;
    if (avatarUrl == null) return fallback;
    return ClipOval(
      child: Image.network(
        avatarUrl,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => fallback,
      ),
    );
  }
}

List<PopupMenuEntry<_AccountAction>> _accountMenuItems(AuthenticatedUser user) {
  final items = <PopupMenuEntry<_AccountAction>>[
    _accountMenuItem(_AccountAction.profile, Icons.person_outline_rounded),
    if (!user.isGoogleAccount)
      _accountMenuItem(_AccountAction.changePassword, Icons.password_rounded),
    _accountMenuItem(
      _AccountAction.subscription,
      Icons.workspace_premium_outlined,
    ),
  ];

  if (user.hasRole('family')) {
    items.addAll([
      _accountMenuItem(_AccountAction.careRequests, Icons.assignment_outlined),
      _accountMenuItem(_AccountAction.bookings, Icons.event_note_outlined),
      _accountMenuItem(_AccountAction.contracts, Icons.folder_outlined),
      _accountMenuItem(_AccountAction.reviews, Icons.star_outline_rounded),
      _accountMenuItem(_AccountAction.favorites, Icons.favorite_border_rounded),
    ]);
  } else if (user.hasRole('caregiver')) {
    items.addAll([
      _accountMenuItem(
        _AccountAction.applications,
        Icons.work_history_outlined,
      ),
      _accountMenuItem(_AccountAction.bookings, Icons.event_note_outlined),
      _accountMenuItem(_AccountAction.contracts, Icons.folder_outlined),
      _accountMenuItem(
        _AccountAction.verification,
        Icons.verified_user_outlined,
      ),
    ]);
  } else if (user.roles.isEmpty) {
    items.add(
      _accountMenuItem(_AccountAction.chooseRole, Icons.switch_account_rounded),
    );
  }

  items.add(const PopupMenuDivider());
  items.add(
    _accountMenuItem(
      _AccountAction.logout,
      Icons.logout_rounded,
      destructive: true,
    ),
  );
  return items;
}

PopupMenuItem<_AccountAction> _accountMenuItem(
  _AccountAction action,
  IconData icon, {
  bool destructive = false,
}) {
  final color = destructive ? Colors.red.shade600 : CareNestColors.ink;
  return PopupMenuItem(
    value: action,
    child: Row(
      children: [
        Icon(icon, size: 19, color: color),
        const SizedBox(width: 11),
        Text(
          _actionLabel(action),
          style: TextStyle(color: color, fontWeight: FontWeight.w600),
        ),
      ],
    ),
  );
}

String _actionLabel(_AccountAction action) => switch (action) {
  _AccountAction.messages => 'Tin nhắn',
  _AccountAction.notifications => 'Thông báo',
  _AccountAction.profile => 'Hồ sơ cá nhân',
  _AccountAction.changePassword => 'Đổi mật khẩu',
  _AccountAction.subscription => 'Gói của tôi',
  _AccountAction.careRequests => 'Yêu cầu chăm sóc',
  _AccountAction.bookings => 'Lịch sử đặt lịch',
  _AccountAction.contracts => 'Quản lý hợp đồng',
  _AccountAction.reviews => 'Đánh giá của tôi',
  _AccountAction.favorites => 'Người chăm sóc yêu thích',
  _AccountAction.applications => 'Lịch sử ứng tuyển',
  _AccountAction.verification => 'Xác minh hồ sơ',
  _AccountAction.chooseRole => 'Chọn vai trò',
  _AccountAction.logout => 'Đăng xuất',
};

class _HeaderLink extends StatelessWidget {
  const _HeaderLink({
    required this.label,
    required this.onTap,
    this.active = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onTap,
      style: TextButton.styleFrom(
        foregroundColor: active ? CareNestColors.forest : CareNestColors.muted,
        backgroundColor: active ? const Color(0xFFEAF3EE) : Colors.transparent,
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 11),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _HeroSection extends StatelessWidget {
  const _HeroSection({
    required this.locationController,
    required this.onSearch,
    required this.onRegister,
    super.key,
  });

  final TextEditingController locationController;
  final VoidCallback onSearch;
  final VoidCallback onRegister;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFF2F8F4), Color(0xFFFFF7EB)],
        ),
      ),
      child: Stack(
        children: [
          const Positioned(
            left: -90,
            top: 70,
            child: _SoftOrb(size: 260, color: Color(0x3372A276)),
          ),
          const Positioned(
            right: -80,
            bottom: -70,
            child: _SoftOrb(size: 290, color: Color(0x38F2A66F)),
          ),
          _SectionFrame(
            verticalPadding: 76,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final desktop = constraints.maxWidth >= 880;
                final copy = _HeroCopy(
                  locationController: locationController,
                  onSearch: onSearch,
                  onRegister: onRegister,
                  centered: !desktop,
                );
                const visual = _HeroVisual();
                if (!desktop) {
                  return Column(
                    children: [
                      copy,
                      const SizedBox(height: 48),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 560),
                        child: visual,
                      ),
                    ],
                  );
                }
                return Row(
                  children: [
                    Expanded(flex: 11, child: copy),
                    const SizedBox(width: 58),
                    Expanded(flex: 9, child: visual),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroCopy extends StatelessWidget {
  const _HeroCopy({
    required this.locationController,
    required this.onSearch,
    required this.onRegister,
    required this.centered,
  });

  final TextEditingController locationController;
  final VoidCallback onSearch;
  final VoidCallback onRegister;
  final bool centered;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: centered
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        const _Eyebrow(
          icon: Icons.volunteer_activism_rounded,
          label: 'CHĂM SÓC TẬN TÂM, KẾT NỐI AN TOÀN',
        ),
        const SizedBox(height: 22),
        Text.rich(
          TextSpan(
            children: [
              const TextSpan(text: 'Người chăm sóc phù hợp,\n'),
              TextSpan(
                text: 'an tâm ngay tại nhà',
                style: TextStyle(
                  color: CareNestColors.forest,
                  shadows: [
                    Shadow(
                      color: CareNestColors.peach.withValues(alpha: 0.28),
                      offset: const Offset(0, 7),
                      blurRadius: 16,
                    ),
                  ],
                ),
              ),
            ],
          ),
          textAlign: centered ? TextAlign.center : TextAlign.left,
          style: TextStyle(
            color: CareNestColors.ink,
            fontSize: MediaQuery.sizeOf(context).width < 600 ? 40 : 57,
            height: 1.05,
            fontWeight: FontWeight.w700,
            letterSpacing: -1.8,
          ),
        ),
        const SizedBox(height: 22),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 590),
          child: Text(
            'CareNest kết nối gia đình và người cao tuổi với người chăm sóc đã được xác minh, đồng hành từ tìm kiếm, ký hợp đồng đến theo dõi chăm sóc mỗi ngày.',
            textAlign: centered ? TextAlign.center : TextAlign.left,
            style: const TextStyle(
              color: CareNestColors.muted,
              fontSize: 17,
              height: 1.65,
            ),
          ),
        ),
        const SizedBox(height: 30),
        Container(
          constraints: const BoxConstraints(maxWidth: 590),
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white),
            boxShadow: [
              BoxShadow(
                color: CareNestColors.forestDark.withValues(alpha: 0.12),
                blurRadius: 30,
                offset: const Offset(0, 14),
              ),
            ],
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final stack = constraints.maxWidth < 470;
              final field = TextField(
                controller: locationController,
                onSubmitted: (_) => onSearch(),
                decoration: const InputDecoration(
                  hintText: 'Nhập quận, thành phố...',
                  prefixIcon: Icon(Icons.location_on_outlined),
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                ),
              );
              final button = FilledButton.icon(
                onPressed: onSearch,
                style: FilledButton.styleFrom(
                  backgroundColor: CareNestColors.forest,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 17,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                  ),
                ),
                icon: const Icon(Icons.search_rounded, size: 20),
                label: const Text(
                  'Tìm người chăm sóc',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              );
              if (stack) {
                return Column(
                  children: [
                    field,
                    const SizedBox(height: 6),
                    SizedBox(width: double.infinity, child: button),
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(child: field),
                  const SizedBox(width: 8),
                  button,
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 24),
        Wrap(
          alignment: centered ? WrapAlignment.center : WrapAlignment.start,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 14,
          runSpacing: 10,
          children: [
            const _AvatarStack(),
            const Text(
              'Được tin tưởng bởi các gia đình và người chăm sóc',
              style: TextStyle(
                color: CareNestColors.ink,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
            TextButton(
              onPressed: onRegister,
              child: const Text('Tham gia miễn phí →'),
            ),
          ],
        ),
      ],
    );
  }
}

class _HeroVisual extends StatelessWidget {
  const _HeroVisual();

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 0.98,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: Container(
              margin: const EdgeInsets.fromLTRB(22, 4, 10, 22),
              decoration: BoxDecoration(
                color: CareNestColors.forest,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(110),
                  topRight: Radius.circular(30),
                  bottomLeft: Radius.circular(30),
                  bottomRight: Radius.circular(110),
                ),
                boxShadow: [
                  BoxShadow(
                    color: CareNestColors.forestDark.withValues(alpha: 0.22),
                    blurRadius: 35,
                    offset: const Offset(0, 18),
                  ),
                ],
              ),
              clipBehavior: Clip.antiAlias,
              child: Image.network(
                'https://images.unsplash.com/photo-1576765608866-5b51046452be?auto=format&fit=crop&w=1000&q=85',
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const _HeroFallback(),
              ),
            ),
          ),
          const Positioned(
            left: -8,
            top: 60,
            child: _FloatingInfoCard(
              icon: Icons.verified_user_rounded,
              title: 'Đã xác minh',
              subtitle: 'Hồ sơ người chăm sóc',
              color: CareNestColors.forest,
            ),
          ),
          const Positioned(
            right: -8,
            bottom: 54,
            child: _FloatingInfoCard(
              icon: Icons.monitor_heart_rounded,
              title: 'Theo dõi mỗi ngày',
              subtitle: 'Cập nhật cho gia đình',
              color: CareNestColors.peach,
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroFallback extends StatelessWidget {
  const _HeroFallback();

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: Color(0xFFDAE9DF),
      child: Center(
        child: Icon(
          Icons.elderly_rounded,
          size: 150,
          color: CareNestColors.forest,
        ),
      ),
    );
  }
}

class _FloatingInfoCard extends StatelessWidget {
  const _FloatingInfoCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: CareNestColors.ink.withValues(alpha: 0.14),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 43,
            height: 43,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, color: color),
          ),
          const SizedBox(width: 11),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: CareNestColors.ink,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                subtitle,
                style: const TextStyle(
                  color: CareNestColors.muted,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AvatarStack extends StatelessWidget {
  const _AvatarStack();

  @override
  Widget build(BuildContext context) {
    const colors = [Color(0xFF72A276), Color(0xFFF2A66F), Color(0xFF8DAFA4)];
    return SizedBox(
      width: 82,
      height: 36,
      child: Stack(
        children: [
          for (var index = 0; index < colors.length; index++)
            Positioned(
              left: index * 23,
              child: CircleAvatar(
                radius: 18,
                backgroundColor: Colors.white,
                child: CircleAvatar(
                  radius: 16,
                  backgroundColor: colors[index],
                  child: const Icon(
                    Icons.person_rounded,
                    size: 19,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _TrustStrip extends StatelessWidget {
  const _TrustStrip();

  @override
  Widget build(BuildContext context) {
    const items = [
      (Icons.verified_user_rounded, 'Hồ sơ được xác minh'),
      (Icons.support_agent_rounded, 'Hỗ trợ khi cần'),
      (Icons.description_rounded, 'Hợp đồng minh bạch'),
      (Icons.shield_rounded, 'Thanh toán an toàn'),
    ];
    return Container(
      width: double.infinity,
      color: CareNestColors.forestDark,
      padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 20),
      child: _SectionFrame(
        verticalPadding: 0,
        child: Wrap(
          alignment: WrapAlignment.spaceAround,
          spacing: 28,
          runSpacing: 20,
          children: [
            for (final item in items)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(item.$1, color: CareNestColors.peach, size: 22),
                  const SizedBox(width: 10),
                  Text(
                    item.$2,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _CareOptionsSection extends StatelessWidget {
  const _CareOptionsSection();

  @override
  Widget build(BuildContext context) {
    const options = [
      (
        Icons.home_work_outlined,
        'Chăm sóc tại nhà',
        'Đồng hành sinh hoạt, dinh dưỡng và an toàn ngay trong không gian quen thuộc.',
        Color(0xFFE3F0E6),
      ),
      (
        Icons.medication_liquid_rounded,
        'Hỗ trợ sức khỏe',
        'Nhắc thuốc, ghi nhận chỉ số và cập nhật tình trạng hằng ngày cho gia đình.',
        Color(0xFFFFE9D7),
      ),
      (
        Icons.event_available_rounded,
        'Lịch chăm sóc linh hoạt',
        'Tìm người chăm sóc theo giờ, theo ca hoặc đồng hành dài hạn theo đúng nhu cầu.',
        Color(0xFFE2EEEC),
      ),
    ];
    return _SectionFrame(
      child: Column(
        children: [
          const _SectionHeading(
            eyebrow: 'DỊCH VỤ CỦA CARENEST',
            title: 'Một hệ sinh thái chăm sóc\n',
            accent: 'trọn vẹn và gần gũi',
            description: 'Không chỉ tìm người phù hợp, CareNest còn giúp gia đình theo dõi toàn bộ hành trình chăm sóc.',
          ),
          const SizedBox(height: 44),
          LayoutBuilder(
            builder: (context, constraints) {
              final cardWidth = constraints.maxWidth >= 920
                  ? (constraints.maxWidth - 40) / 3
                  : constraints.maxWidth >= 580
                  ? (constraints.maxWidth - 20) / 2
                  : constraints.maxWidth;
              return Wrap(
                spacing: 20,
                runSpacing: 20,
                children: [
                  for (final option in options)
                    SizedBox(
                      width: cardWidth,
                      child: _FeatureCard(
                        icon: option.$1,
                        title: option.$2,
                        description: option.$3,
                        color: option.$4,
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _FeatureCard extends StatelessWidget {
  const _FeatureCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.color,
  });

  final IconData icon;
  final String title;
  final String description;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 235),
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: CareNestColors.border.withValues(alpha: 0.8)),
        boxShadow: [
          BoxShadow(
            color: CareNestColors.ink.withValues(alpha: 0.055),
            blurRadius: 25,
            offset: const Offset(0, 13),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Icon(icon, color: CareNestColors.forest, size: 29),
          ),
          const SizedBox(height: 24),
          Text(
            title,
            style: const TextStyle(
              color: CareNestColors.ink,
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 11),
          Text(
            description,
            style: const TextStyle(
              color: CareNestColors.muted,
              fontSize: 14,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }
}

class _FeaturedCaregiversSection extends StatelessWidget {
  const _FeaturedCaregiversSection({
    required this.caregivers,
    required this.onRetry,
    required this.onViewAll,
    super.key,
  });

  final Future<List<HomeCaregiver>> caregivers;
  final VoidCallback onRetry;
  final VoidCallback onViewAll;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.white, Color(0xFFF5F8F6)],
        ),
      ),
      child: _SectionFrame(
        child: Column(
          children: [
            const _SectionHeading(
              eyebrow: 'NGƯỜI CHĂM SÓC TRÊN NỀN TẢNG',
              title: 'Tìm người chăm sóc mà\n',
              accent: 'gia đình bạn sẽ tin tưởng',
              description: 'Hồ sơ minh bạch, được xác minh và đánh giá bởi cộng đồng CareNest.',
            ),
            const SizedBox(height: 44),
            FutureBuilder<List<HomeCaregiver>>(
              future: caregivers,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const _CaregiversLoadingState();
                }
                if (snapshot.hasError) {
                  return _CaregiversMessageState(
                    icon: Icons.cloud_off_outlined,
                    title: 'Chưa tải được danh sách người chăm sóc',
                    message: snapshot.error.toString(),
                    actionLabel: 'Thử lại',
                    onAction: onRetry,
                  );
                }

                final items = snapshot.data ?? const <HomeCaregiver>[];
                if (items.isEmpty) {
                  return _CaregiversMessageState(
                    icon: Icons.person_search_outlined,
                    title: 'Chưa có người chăm sóc phù hợp',
                    message: 'Các hồ sơ người chăm sóc đã xác minh sẽ xuất hiện tại đây.',
                    actionLabel: 'Tải lại',
                    onAction: onRetry,
                  );
                }
                return _CaregiverCarousel(caregivers: items);
              },
            ),
            const SizedBox(height: 38),
            OutlinedButton.icon(
              onPressed: onViewAll,
              style: OutlinedButton.styleFrom(
                foregroundColor: CareNestColors.forest,
                side: const BorderSide(color: CareNestColors.forest, width: 2),
                padding: const EdgeInsets.symmetric(
                  horizontal: 30,
                  vertical: 17,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.arrow_forward_rounded),
              label: const Text('Xem tất cả người chăm sóc'),
            ),
          ],
        ),
      ),
    );
  }
}

class _CaregiverCarousel extends StatelessWidget {
  const _CaregiverCarousel({required this.caregivers});

  final List<HomeCaregiver> caregivers;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final cardWidth = constraints.maxWidth < 480 ? 272.0 : 292.0;
        final contentWidth =
            caregivers.length * cardWidth +
            (caregivers.length - 1).clamp(0, caregivers.length) * 20;
        final centerCards = contentWidth <= constraints.maxWidth;

        return ShaderMask(
          shaderCallback: (bounds) => const LinearGradient(
            colors: [
              Colors.transparent,
              Colors.black,
              Colors.black,
              Colors.transparent,
            ],
            stops: [0, 0.035, 0.965, 1],
          ).createShader(bounds),
          blendMode: BlendMode.dstIn,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
            child: SizedBox(
              width: centerCards ? constraints.maxWidth - 36 : null,
              child: Row(
                mainAxisAlignment: centerCards
                    ? MainAxisAlignment.center
                    : MainAxisAlignment.start,
                children: [
                  for (var index = 0; index < caregivers.length; index++) ...[
                    SizedBox(
                      width: cardWidth,
                      child: _CaregiverCard(caregiver: caregivers[index]),
                    ),
                    if (index != caregivers.length - 1)
                      const SizedBox(width: 20),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _CaregiversLoadingState extends StatelessWidget {
  const _CaregiversLoadingState();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      height: 240,
      child: Center(
        child: CircularProgressIndicator(color: CareNestColors.forest),
      ),
    );
  }
}

class _CaregiversMessageState extends StatelessWidget {
  const _CaregiversMessageState({
    required this.icon,
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 38),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: CareNestColors.border),
      ),
      child: Column(
        children: [
          Icon(icon, size: 42, color: CareNestColors.forest),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: CareNestColors.ink,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: CareNestColors.muted),
          ),
          const SizedBox(height: 18),
          OutlinedButton.icon(
            onPressed: onAction,
            icon: const Icon(Icons.refresh_rounded),
            label: Text(actionLabel),
          ),
        ],
      ),
    );
  }
}

class _CaregiverCard extends StatelessWidget {
  const _CaregiverCard({required this.caregiver});

  final HomeCaregiver caregiver;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE8ECE9)),
        boxShadow: [
          BoxShadow(
            color: CareNestColors.ink.withValues(alpha: 0.09),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(15),
            child: AspectRatio(
              aspectRatio: 1,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _CaregiverAvatar(caregiver: caregiver),
                  if (caregiver.planBadge != null)
                    Positioned(
                      top: 10,
                      left: 10,
                      child: _CaregiverBadge(
                        label: caregiver.planBadge!,
                        dark: caregiver.searchPriority,
                      ),
                    ),
                  Positioned(
                    top: 10,
                    right: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.94),
                        borderRadius: BorderRadius.circular(9),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.08),
                            blurRadius: 8,
                          ),
                        ],
                      ),
                      child: Text(
                        caregiver.salaryLabel,
                        style: const TextStyle(
                          color: CareNestColors.ink,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  if (caregiver.isVerified)
                    const Positioned(
                      bottom: 10,
                      right: 10,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                        child: Padding(
                          padding: EdgeInsets.all(5),
                          child: Icon(
                            Icons.verified_rounded,
                            color: CareNestColors.forest,
                            size: 20,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 17, 8, 7),
            child: Column(
              children: [
                Text(
                  caregiver.fullName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: CareNestColors.ink,
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  caregiver.location,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: CareNestColors.muted,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ...List.generate(5, (index) {
                      final value = caregiver.averageRating;
                      final icon = value >= index + 1
                          ? Icons.star_rounded
                          : value >= index + 0.5
                          ? Icons.star_half_rounded
                          : Icons.star_border_rounded;
                      return Icon(
                        icon,
                        size: 18,
                        color: const Color(0xFFF0B33D),
                      );
                    }),
                    const SizedBox(width: 5),
                    Text(
                      '(${caregiver.totalReviews})',
                      style: const TextStyle(
                        color: CareNestColors.muted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CaregiverBadge extends StatelessWidget {
  const _CaregiverBadge({required this.label, required this.dark});

  final String label;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: dark
            ? CareNestColors.ink.withValues(alpha: 0.9)
            : CareNestColors.forest.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

class _CaregiverAvatar extends StatelessWidget {
  const _CaregiverAvatar({required this.caregiver});

  final HomeCaregiver caregiver;

  @override
  Widget build(BuildContext context) {
    final avatarUrl = caregiver.avatarUrl;
    if (avatarUrl == null) return _fallback();

    return Image.network(
      avatarUrl,
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      errorBuilder: (_, _, _) => _fallback(),
    );
  }

  Widget _fallback() {
    final initial = caregiver.fullName.trim().isEmpty
        ? 'C'
        : caregiver.fullName.trim().substring(0, 1).toUpperCase();
    return ColoredBox(
      color: const Color(0xFFDDEAE1),
      child: Center(
        child: Text(
          initial,
          style: const TextStyle(
            color: CareNestColors.forest,
            fontSize: 64,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _ProcessSection extends StatelessWidget {
  const _ProcessSection({super.key});

  @override
  Widget build(BuildContext context) {
    const steps = [
      (
        Icons.person_add_alt_1_rounded,
        'Tạo nhu cầu chăm sóc',
        'Gia đình hoặc người cao tuổi mô tả lịch, tình trạng và mong muốn chăm sóc.',
      ),
      (
        Icons.manage_search_rounded,
        'Tìm và chọn người chăm sóc',
        'So sánh hồ sơ, kinh nghiệm, kỹ năng và đánh giá để tìm người phù hợp.',
      ),
      (
        Icons.handshake_outlined,
        'Thống nhất & ký hợp đồng',
        'Hai bên xác nhận lịch, chi phí, trách nhiệm và điều khoản minh bạch.',
      ),
      (
        Icons.fact_check_outlined,
        'Theo dõi chăm sóc',
        'Nhận nhật ký, ghi chú, trạng thái công việc và lịch sử chăm sóc mỗi ngày.',
      ),
    ];
    return _SectionFrame(
      child: Column(
        children: [
          const _SectionHeading(
            eyebrow: 'CÁCH CARENEST HOẠT ĐỘNG',
            title: 'Bắt đầu hành trình chăm sóc\n',
            accent: 'chỉ với 4 bước',
            description: 'Quy trình rõ ràng từ nhu cầu ban đầu đến quản lý chăm sóc hằng ngày.',
          ),
          const SizedBox(height: 48),
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth >= 1000
                  ? (constraints.maxWidth - 54) / 4
                  : constraints.maxWidth >= 620
                  ? (constraints.maxWidth - 18) / 2
                  : constraints.maxWidth;
              return Wrap(
                spacing: 18,
                runSpacing: 25,
                children: [
                  for (var index = 0; index < steps.length; index++)
                    SizedBox(
                      width: width,
                      child: _ProcessCard(
                        number: index + 1,
                        icon: steps[index].$1,
                        title: steps[index].$2,
                        description: steps[index].$3,
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ProcessCard extends StatelessWidget {
  const _ProcessCard({
    required this.number,
    required this.icon,
    required this.title,
    required this.description,
  });

  final int number;
  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 275),
      padding: const EdgeInsets.all(25),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: CareNestColors.border),
      ),
      child: Column(
        children: [
          Align(
            alignment: Alignment.topLeft,
            child: Container(
              width: 36,
              height: 36,
              decoration: const BoxDecoration(
                color: CareNestColors.forest,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Text(
                '$number',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Container(
            width: 70,
            height: 70,
            decoration: BoxDecoration(
              color: CareNestColors.mist,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Icon(icon, color: CareNestColors.forest, size: 34),
          ),
          const SizedBox(height: 20),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: CareNestColors.ink,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            description,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: CareNestColors.muted,
              fontSize: 13,
              height: 1.55,
            ),
          ),
        ],
      ),
    );
  }
}

class _SafetySection extends StatelessWidget {
  const _SafetySection();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: CareNestColors.forestDark,
      child: _SectionFrame(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final desktop = constraints.maxWidth >= 820;
            final visual = Container(
              height: desktop ? 430 : 330,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(28),
                image: const DecorationImage(
                  image: NetworkImage(
                    'https://images.unsplash.com/photo-1559234938-b60fff04894d?auto=format&fit=crop&w=1000&q=85',
                  ),
                  fit: BoxFit.cover,
                ),
              ),
              child: Align(
                alignment: Alignment.bottomLeft,
                child: Container(
                  margin: const EdgeInsets.all(20),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.94),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.health_and_safety_rounded,
                        color: CareNestColors.forest,
                      ),
                      SizedBox(width: 10),
                      Text(
                        'An toàn là ưu tiên số 1',
                        style: TextStyle(
                          color: CareNestColors.ink,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
            const copy = _SafetyCopy();
            if (!desktop) {
              return Column(
                children: [visual, const SizedBox(height: 42), copy],
              );
            }
            return Row(
              children: [
                Expanded(child: visual),
                const SizedBox(width: 70),
                Expanded(child: copy),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _SafetyCopy extends StatelessWidget {
  const _SafetyCopy();

  @override
  Widget build(BuildContext context) {
    const items = [
      (
        Icons.badge_outlined,
        'Xác minh danh tính & chuyên môn',
        'Giấy tờ, chứng chỉ và hồ sơ sức khỏe được kiểm tra trước khi phê duyệt.',
      ),
      (
        Icons.history_rounded,
        'Lịch sử chăm sóc minh bạch',
        'Gia đình theo dõi nhật ký, ghi chú và trạng thái từng công việc.',
      ),
      (
        Icons.support_agent_rounded,
        'Hỗ trợ & xử lý phản ánh',
        'Đội ngũ CareNest hỗ trợ khi có vấn đề trong quá trình hợp tác.',
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _Eyebrow(
          icon: Icons.lock_outline_rounded,
          label: 'AN TOÀN & MINH BẠCH',
          dark: true,
        ),
        const SizedBox(height: 20),
        const Text(
          'Sự an tâm được xây dựng\ntừ những điều có thể kiểm chứng',
          style: TextStyle(
            color: Colors.white,
            fontSize: 36,
            height: 1.15,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.7,
          ),
        ),
        const SizedBox(height: 28),
        for (final item in items) ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.11),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Icon(item.$1, color: CareNestColors.peach),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.$2,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      item.$3,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.68),
                        fontSize: 13,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 23),
        ],
      ],
    );
  }
}

class _BlogSection extends StatelessWidget {
  const _BlogSection({super.key, required this.onOpen});

  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    const posts = [
      (
        'Sức khỏe người cao tuổi',
        '7 dấu hiệu cần lưu ý khi chăm sóc người cao tuổi tại nhà',
        'Những thay đổi nhỏ trong sinh hoạt có thể là tín hiệu quan trọng mà gia đình không nên bỏ qua.',
        Icons.monitor_heart_outlined,
        Color(0xFFE3F0E6),
      ),
      (
        'Kinh nghiệm gia đình',
        'Làm sao chọn người chăm sóc phù hợp với người thân?',
        'Một checklist ngắn giúp bạn đánh giá kinh nghiệm, kỹ năng và sự tương thích trước khi bắt đầu.',
        Icons.family_restroom_rounded,
        Color(0xFFFFE9D7),
      ),
      (
        'Chăm sóc hằng ngày',
        'Xây dựng lịch sinh hoạt an toàn và dễ duy trì',
        'Cách phối hợp giữa gia đình và người chăm sóc để người cao tuổi luôn cảm thấy chủ động, được tôn trọng.',
        Icons.calendar_month_outlined,
        Color(0xFFE2EEEC),
      ),
    ];
    return _SectionFrame(
      child: Column(
        children: [
          const _SectionHeading(
            eyebrow: 'KIẾN THỨC CHĂM SÓC',
            title: 'Thông tin hữu ích cho\n',
            accent: 'mỗi ngày an tâm hơn',
            description: 'Góc chia sẻ dành cho gia đình, người cao tuổi và người chăm sóc.',
          ),
          const SizedBox(height: 44),
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth >= 900
                  ? (constraints.maxWidth - 40) / 3
                  : constraints.maxWidth >= 580
                  ? (constraints.maxWidth - 20) / 2
                  : constraints.maxWidth;
              return Wrap(
                spacing: 20,
                runSpacing: 20,
                children: [
                  for (final post in posts)
                    SizedBox(
                      width: width,
                      child: GestureDetector(
                        onTap: onOpen,
                        child: _BlogCard(
                          category: post.$1,
                          title: post.$2,
                          description: post.$3,
                          icon: post.$4,
                          color: post.$5,
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _BlogCard extends StatelessWidget {
  const _BlogCard({
    required this.category,
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
  });

  final String category;
  final String title;
  final String description;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 300),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: CareNestColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 105,
            width: double.infinity,
            color: color,
            alignment: Alignment.center,
            child: Icon(icon, size: 50, color: CareNestColors.forest),
          ),
          Padding(
            padding: const EdgeInsets.all(21),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  category.toUpperCase(),
                  style: const TextStyle(
                    color: CareNestColors.forest,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.7,
                  ),
                ),
                const SizedBox(height: 9),
                Text(
                  title,
                  style: const TextStyle(
                    color: CareNestColors.ink,
                    fontSize: 17,
                    height: 1.35,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  description,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: CareNestColors.muted,
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TestimonialsSection extends StatelessWidget {
  const _TestimonialsSection();

  @override
  Widget build(BuildContext context) {
    const testimonials = [
      (
        '“Nhờ CareNest, gia đình tôi không chỉ tìm được người phù hợp mà còn theo dõi được công việc hằng ngày của mẹ.”',
        'Chị Thu Hà',
        'Thành viên gia đình',
      ),
      (
        '“Lịch làm, nhiệm vụ và ghi chú đều rõ ràng. Tôi cảm thấy được tôn trọng hơn khi làm việc với gia đình.”',
        'Nguyễn Minh',
        'Người chăm sóc',
      ),
    ];
    return Container(
      width: double.infinity,
      color: const Color(0xFFFFF8EE),
      child: _SectionFrame(
        child: Column(
          children: [
            const _SectionHeading(
              eyebrow: 'CÂU CHUYỆN TỪ CỘNG ĐỒNG',
              title: 'Sự tin tưởng được tạo nên\n',
              accent: 'qua từng ngày chăm sóc',
              description:
                  'Những trải nghiệm chân thật từ các thành viên CareNest.',
            ),
            const SizedBox(height: 42),
            LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth >= 720
                    ? (constraints.maxWidth - 20) / 2
                    : constraints.maxWidth;
                return Wrap(
                  spacing: 20,
                  runSpacing: 20,
                  children: [
                    for (final item in testimonials)
                      SizedBox(
                        width: width,
                        child: Container(
                          padding: const EdgeInsets.all(30),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: CareNestColors.border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.format_quote_rounded,
                                color: CareNestColors.peach,
                                size: 38,
                              ),
                              const SizedBox(height: 15),
                              Text(
                                item.$1,
                                style: const TextStyle(
                                  color: CareNestColors.ink,
                                  fontSize: 17,
                                  height: 1.65,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 24),
                              Text(
                                item.$2,
                                style: const TextStyle(
                                  color: CareNestColors.forest,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                item.$3,
                                style: const TextStyle(
                                  color: CareNestColors.muted,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _FaqSection extends StatelessWidget {
  const _FaqSection({required this.onViewAll, super.key});

  final VoidCallback onViewAll;

  @override
  Widget build(BuildContext context) {
    const questions = [
      (
        'CareNest hoạt động như thế nào?',
        'Bạn tạo nhu cầu chăm sóc, tìm người chăm sóc phù hợp, trao đổi trực tiếp và xác nhận hợp đồng. Sau khi bắt đầu, hệ thống hỗ trợ theo dõi công việc và nhật ký chăm sóc.',
      ),
      (
        'Người chăm sóc có được xác minh không?',
        'Có. Hồ sơ người chăm sóc được kiểm tra thông tin cá nhân, giấy tờ chuyên môn, giấy khám sức khỏe và các tài liệu liên quan trước khi được duyệt.',
      ),
      (
        'Người cao tuổi có thể tự đăng ký không?',
        'Có. Người cao tuổi có thể tạo tài khoản và tự sử dụng CareNest mà không bắt buộc phải thông qua tài khoản gia đình.',
      ),
      (
        'Gia đình theo dõi quá trình chăm sóc bằng cách nào?',
        'Người chăm sóc cập nhật nhiệm vụ, ghi chú, trạng thái hoàn thành và bằng chứng khi cần. Gia đình có thể xem lại lịch sử chăm sóc trong hệ thống.',
      ),
      (
        'Thanh toán trên CareNest có an toàn không?',
        'Các khoản thanh toán và lịch sử giao dịch được ghi nhận rõ ràng. Chi phí chỉ được thực hiện theo gói dịch vụ hoặc thỏa thuận đã xác nhận.',
      ),
    ];
    return _SectionFrame(
      child: Column(
        children: [
          const _SectionHeading(
            eyebrow: 'CÂU HỎI THƯỜNG GẶP',
            title: 'Bạn đang thắc mắc\n',
            accent: 'điều gì về CareNest?',
            description: 'Một vài thông tin quan trọng trước khi bạn bắt đầu.',
          ),
          const SizedBox(height: 38),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 850),
            child: Column(
              children: [
                for (final question in questions)
                  _FaqTile(question: question.$1, answer: question.$2),
              ],
            ),
          ),
          const SizedBox(height: 24),
          TextButton.icon(
            onPressed: onViewAll,
            icon: const Icon(Icons.support_agent_rounded),
            label: const Text('Xem đầy đủ tại trang Hỏi đáp'),
            style: TextButton.styleFrom(
              foregroundColor: CareNestColors.forest,
              textStyle: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}

class _FaqTile extends StatelessWidget {
  const _FaqTile({required this.question, required this.answer});

  final String question;
  final String answer;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAF9),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: CareNestColors.border),
      ),
      child: ExpansionTile(
        shape: const Border(),
        collapsedShape: const Border(),
        iconColor: CareNestColors.forest,
        collapsedIconColor: CareNestColors.forest,
        tilePadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 5),
        childrenPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        title: Text(
          question,
          style: const TextStyle(
            color: CareNestColors.ink,
            fontWeight: FontWeight.w700,
          ),
        ),
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              answer,
              style: const TextStyle(color: CareNestColors.muted, height: 1.6),
            ),
          ),
        ],
      ),
    );
  }
}

class _ClosingCta extends StatelessWidget {
  const _ClosingCta({required this.onRegister});

  final VoidCallback onRegister;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 15, 20, 85),
      child: Container(
        width: 1180,
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 54),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [CareNestColors.forest, CareNestColors.forestDark],
          ),
          borderRadius: BorderRadius.circular(30),
          boxShadow: [
            BoxShadow(
              color: CareNestColors.forest.withValues(alpha: 0.25),
              blurRadius: 35,
              offset: const Offset(0, 18),
            ),
          ],
        ),
        child: Column(
          children: [
            const Icon(
              Icons.favorite_rounded,
              color: CareNestColors.peach,
              size: 42,
            ),
            const SizedBox(height: 16),
            const Text(
              'Sẵn sàng bắt đầu hành trình chăm sóc?',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 31,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Tạo tài khoản miễn phí và tìm người đồng hành phù hợp cho gia đình bạn.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.74),
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 27),
            FilledButton.icon(
              onPressed: onRegister,
              style: FilledButton.styleFrom(
                backgroundColor: CareNestColors.peach,
                foregroundColor: CareNestColors.forestDark,
                padding: const EdgeInsets.symmetric(
                  horizontal: 28,
                  vertical: 18,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              icon: const Icon(Icons.arrow_forward_rounded),
              label: const Text(
                'Bắt đầu ngay hôm nay',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HomeFooter extends StatelessWidget {
  const _HomeFooter({
    required this.onLogin,
    required this.onRegister,
    required this.onFaq,
  });

  final VoidCallback onLogin;
  final VoidCallback onRegister;
  final VoidCallback onFaq;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: const Color(0xFFF4F7F5),
      padding: const EdgeInsets.fromLTRB(24, 58, 24, 24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1180),
          child: Column(
            children: [
              LayoutBuilder(
                builder: (context, constraints) {
                  final desktop = constraints.maxWidth >= 760;
                  final brand = const _FooterBrand();
                  final links = _FooterLinks(
                    onLogin: onLogin,
                    onRegister: onRegister,
                    onFaq: onFaq,
                  );
                  if (!desktop) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [brand, const SizedBox(height: 38), links],
                    );
                  }
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 4, child: brand),
                      const SizedBox(width: 60),
                      Expanded(flex: 6, child: links),
                    ],
                  );
                },
              ),
              const SizedBox(height: 42),
              const Divider(color: CareNestColors.border),
              const SizedBox(height: 17),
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
                  SizedBox(width: 13),
                  Icon(
                    Icons.public_rounded,
                    size: 18,
                    color: CareNestColors.muted,
                  ),
                ],
              ),
            ],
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
          width: 360,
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
  const _FooterLinks({
    required this.onLogin,
    required this.onRegister,
    required this.onFaq,
  });

  final VoidCallback onLogin;
  final VoidCallback onRegister;
  final VoidCallback onFaq;

  @override
  Widget build(BuildContext context) {
    final groups = <String, List<(String, VoidCallback)>>{
      'CARENEST': [
        ('Đăng nhập', onLogin),
        ('Tạo tài khoản', onRegister),
        ('Về chúng tôi', () {}),
      ],
      'KHÁM PHÁ': [
        ('Người chăm sóc', onRegister),
        ('Việc làm chăm sóc', onRegister),
        ('Blog & bài viết', () {}),
      ],
      'PHÁP LÝ': [
        ('Điều khoản sử dụng', () {}),
        ('Chính sách bảo mật', () {}),
        ('Trợ giúp & hỗ trợ', onFaq),
      ],
    };
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final entry in groups.entries)
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.key,
                  style: const TextStyle(
                    color: CareNestColors.ink,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                for (final item in entry.value)
                  TextButton(
                    onPressed: item.$2,
                    style: TextButton.styleFrom(
                      foregroundColor: CareNestColors.muted,
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(item.$1, style: const TextStyle(fontSize: 12)),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _SectionFrame extends StatelessWidget {
  const _SectionFrame({required this.child, this.verticalPadding = 84});

  final Widget child;
  final double verticalPadding;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1240),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: MediaQuery.sizeOf(context).width < 600 ? 20 : 34,
            vertical: verticalPadding,
          ),
          child: child,
        ),
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({
    required this.eyebrow,
    required this.title,
    required this.accent,
    required this.description,
  });

  final String eyebrow;
  final String title;
  final String accent;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _Eyebrow(icon: Icons.auto_awesome_rounded, label: eyebrow),
        const SizedBox(height: 16),
        Text.rich(
          TextSpan(
            children: [
              TextSpan(text: title),
              TextSpan(
                text: accent,
                style: const TextStyle(color: CareNestColors.forest),
              ),
            ],
          ),
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: CareNestColors.ink,
            fontSize: 36,
            height: 1.14,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.8,
          ),
        ),
        const SizedBox(height: 15),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Text(
            description,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: CareNestColors.muted,
              fontSize: 15,
              height: 1.6,
            ),
          ),
        ),
      ],
    );
  }
}

class _Eyebrow extends StatelessWidget {
  const _Eyebrow({required this.icon, required this.label, this.dark = false});

  final IconData icon;
  final String label;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
      decoration: BoxDecoration(
        color: dark
            ? Colors.white.withValues(alpha: 0.10)
            : CareNestColors.mist,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: dark
              ? Colors.white.withValues(alpha: 0.14)
              : CareNestColors.border,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 15,
            color: dark ? CareNestColors.peach : CareNestColors.forest,
          ),
          const SizedBox(width: 7),
          Text(
            label,
            style: TextStyle(
              color: dark ? Colors.white : CareNestColors.forest,
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.75,
            ),
          ),
        ],
      ),
    );
  }
}

class _SoftOrb extends StatelessWidget {
  const _SoftOrb({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}
