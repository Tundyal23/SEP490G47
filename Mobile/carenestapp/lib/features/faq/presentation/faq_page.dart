import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/carenest_brand.dart';
import '../../auth/data/auth_service.dart';
import '../../auth/models/authenticated_user.dart';
import '../../auth/presentation/login_screen.dart';
import '../../auth/presentation/register_screen.dart';
import '../data/public_faq_service.dart';
import '../models/public_faq.dart';

class FaqPage extends StatefulWidget {
  const FaqPage({super.key, this.user});

  final AuthenticatedUser? user;

  @override
  State<FaqPage> createState() => _FaqPageState();
}

class _FaqPageState extends State<FaqPage> {
  final _service = PublicFaqService();
  final _searchController = TextEditingController();
  late Future<List<PublicFaq>> _faqs;
  AuthenticatedUser? _user;
  String _selectedCategory = 'all';
  String? _expandedId;

  static const _categories = [
    _FaqCategory(
      keyName: 'all',
      label: 'Tất cả',
      icon: Icons.grid_view_rounded,
      color: CareNestColors.forest,
      tint: Color(0xFFE7F2ED),
    ),
    _FaqCategory(
      keyName: 'general',
      label: 'Chung',
      icon: Icons.info_outline_rounded,
      color: Color(0xFF3478C7),
      tint: Color(0xFFEAF3FF),
    ),
    _FaqCategory(
      keyName: 'family',
      label: 'Gia đình',
      icon: Icons.family_restroom_rounded,
      color: Color(0xFF7C5CBF),
      tint: Color(0xFFF1EDFB),
    ),
    _FaqCategory(
      keyName: 'caregiver',
      label: 'Người chăm sóc',
      icon: Icons.volunteer_activism_rounded,
      color: Color(0xFFD26865),
      tint: Color(0xFFFFEEEE),
    ),
    _FaqCategory(
      keyName: 'payment',
      label: 'Thanh toán',
      icon: Icons.credit_card_rounded,
      color: Color(0xFF208A70),
      tint: Color(0xFFE7F6F1),
    ),
  ];

  @override
  void initState() {
    super.initState();
    _user = widget.user;
    _faqs = _service.getFaqs();
    _searchController.addListener(_refreshSearch);
    if (_user == null) _restoreUser();
  }

  Future<void> _restoreUser() async {
    final user = await AuthService().restoreUser();
    if (mounted && user != null) setState(() => _user = user);
  }

  @override
  void dispose() {
    _service.dispose();
    _searchController
      ..removeListener(_refreshSearch)
      ..dispose();
    super.dispose();
  }

  void _refreshSearch() => setState(() => _expandedId = null);

  void _reload() {
    setState(() {
      _faqs = _service.getFaqs();
      _expandedId = null;
    });
  }

  void _openLogin() {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const LoginScreen()));
  }

  void _openRegister() {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const RegisterScreen()));
  }

  void _openBlog() {
    Navigator.of(context).pushReplacementNamed('/blog', arguments: _user);
  }

  void _openJobs() {
    final user = _user;
    if (user == null) {
      _openLogin();
      return;
    }
    Navigator.of(context).pushReplacementNamed('/jobs', arguments: user);
  }

  void _openCaregivers() {
    Navigator.of(context).pushReplacementNamed('/caregivers', arguments: _user);
  }

  void _goHome() {
    Navigator.of(context)
        .pushNamedAndRemoveUntil('/', (_) => false, arguments: _user);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7FAF8),
      body: SafeArea(
        child: Column(
          children: [
            _FaqHeader(
              user: _user,
              onHome: _goHome,
              onLogin: _openLogin,
              onRegister: _openRegister,
              onJobs: _openJobs,
              onCaregivers: _openCaregivers,
              onBlog: _openBlog,
            ),
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    FutureBuilder<List<PublicFaq>>(
                      future: _faqs,
                      builder: (context, snapshot) => _FaqHero(
                        totalCount: snapshot.data?.length,
                        searchController: _searchController,
                      ),
                    ),
                    FutureBuilder<List<PublicFaq>>(
                      future: _faqs,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const _FaqLoadingState();
                        }
                        if (snapshot.hasError) {
                          return _FaqErrorState(
                            message: snapshot.error.toString(),
                            onRetry: _reload,
                          );
                        }
                        return _buildContent(
                          snapshot.data ?? const <PublicFaq>[],
                        );
                      },
                    ),
                    const _FaqFooter(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(List<PublicFaq> allItems) {
    final search = _searchController.text.trim().toLowerCase();
    final filtered = allItems
        .where((item) {
          final categoryMatches =
              _selectedCategory == 'all' ||
              _categoryKey(item.category) == _selectedCategory;
          final searchMatches =
              search.isEmpty ||
              item.question.toLowerCase().contains(search) ||
              item.answer.toLowerCase().contains(search);
          return categoryMatches && searchMatches;
        })
        .toList(growable: false);

    return Container(
      width: double.infinity,
      color: const Color(0xFFF7FAF8),
      padding: const EdgeInsets.fromLTRB(22, 46, 22, 76),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1050),
          child: Column(
            children: [
              _CategorySelector(
                categories: _categories,
                selectedKey: _selectedCategory,
                countFor: (key) => key == 'all'
                    ? allItems.length
                    : allItems
                          .where((item) => _categoryKey(item.category) == key)
                          .length,
                onSelected: (key) {
                  setState(() {
                    _selectedCategory = key;
                    _expandedId = null;
                  });
                },
              ),
              const SizedBox(height: 34),
              LayoutBuilder(
                builder: (context, constraints) {
                  final desktop = constraints.maxWidth >= 850;
                  final list = _FaqList(
                    items: filtered,
                    categoryLabel: _categories
                        .firstWhere((item) => item.keyName == _selectedCategory)
                        .label,
                    expandedId: _expandedId,
                    onToggle: (id) {
                      setState(
                        () => _expandedId = _expandedId == id ? null : id,
                      );
                    },
                  );
                  if (!desktop) {
                    return Column(
                      children: [
                        list,
                        const SizedBox(height: 24),
                        const _FaqSidebar(),
                      ],
                    );
                  }
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: list),
                      const SizedBox(width: 24),
                      const SizedBox(width: 310, child: _FaqSidebar()),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _categoryKey(String raw) {
    final value = raw.trim().toLowerCase();
    if (value.contains('payment') ||
        value.contains('subscription') ||
        value.contains('thanh toán')) {
      return 'payment';
    }
    if (value.contains('caregiver') || value.contains('người chăm sóc')) {
      return 'caregiver';
    }
    if (value.contains('family') ||
        value.contains('parent') ||
        value.contains('gia đình')) {
      return 'family';
    }
    return 'general';
  }
}

class _FaqHeader extends StatelessWidget {
  const _FaqHeader({
    required this.user,
    required this.onHome,
    required this.onLogin,
    required this.onRegister,
    required this.onJobs,
    required this.onCaregivers,
    required this.onBlog,
  });

  final AuthenticatedUser? user;
  final VoidCallback onHome;
  final VoidCallback onLogin;
  final VoidCallback onRegister;
  final VoidCallback onJobs;
  final VoidCallback onCaregivers;
  final VoidCallback onBlog;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 76,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(
          bottom: BorderSide(color: CareNestColors.border, width: 0.7),
        ),
        boxShadow: [
          BoxShadow(
            color: CareNestColors.ink.withValues(alpha: 0.05),
            blurRadius: 18,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final desktop = constraints.maxWidth >= 980;
          if (!desktop) {
            return Row(
              children: [
                InkWell(
                  onTap: onHome,
                  child: const CareNestBrand(compact: true),
                ),
                const Spacer(),
                if (user != null) ...[
                  CircleAvatar(
                    radius: 17,
                    backgroundColor: CareNestColors.mist,
                    backgroundImage: user!.avatarUrl == null
                        ? null
                        : NetworkImage(user!.avatarUrl!),
                    child: user!.avatarUrl == null
                        ? Text(
                            user!.initial,
                            style: const TextStyle(
                              color: CareNestColors.forest,
                              fontWeight: FontWeight.w800,
                            ),
                          )
                        : null,
                  ),
                  const SizedBox(width: 6),
                ],
                PopupMenuButton<String>(
                  icon: const Icon(Icons.menu_rounded),
                  onSelected: (value) {
                    if (value == 'login') {
                      onLogin();
                      return;
                    }
                    if (value == 'register') {
                      onRegister();
                      return;
                    }
                    switch (value) {
                      case 'home':
                        onHome();
                      case 'jobs':
                        onJobs();
                      case 'caregiver':
                        onCaregivers();
                      case 'blog':
                        onBlog();
                    }
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem(
                      value: 'home',
                      child: Text('Trang chủ'),
                    ),
                    const PopupMenuItem(
                      value: 'jobs',
                      child: Text('Tìm công việc'),
                    ),
                    const PopupMenuItem(
                      value: 'caregiver',
                      child: Text('Tìm người chăm sóc'),
                    ),
                    const PopupMenuItem(value: 'blog', child: Text('Blog')),
                    const PopupMenuItem(value: 'faq', child: Text('Hỏi đáp')),
                    if (user == null) ...const [
                      PopupMenuDivider(),
                      PopupMenuItem(value: 'login', child: Text('Đăng nhập')),
                      PopupMenuItem(value: 'register', child: Text('Đăng ký')),
                    ],
                  ],
                ),
              ],
            );
          }

          return Stack(
            alignment: Alignment.center,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: InkWell(
                  onTap: onHome,
                  borderRadius: BorderRadius.circular(12),
                  child: const CareNestBrand(compact: true),
                ),
              ),
              Align(
                alignment: Alignment.center,
                child: Container(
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
                      _FaqNavItem(label: 'Trang chủ', onTap: onHome),
                      _FaqNavItem(label: 'Tìm công việc', onTap: onJobs),
                      _FaqNavItem(
                        label: 'Tìm người chăm sóc',
                        onTap: onCaregivers,
                      ),
                      _FaqNavItem(label: 'Blog', onTap: onBlog),
                      _FaqNavItem(label: 'Hỏi đáp', active: true, onTap: () {}),
                    ],
                  ),
                ),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: user == null
                    ? Row(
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
                              padding: const EdgeInsets.symmetric(
                                horizontal: 21,
                                vertical: 15,
                              ),
                            ),
                            child: const Text('Đăng ký'),
                          ),
                        ],
                      )
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircleAvatar(
                            radius: 18,
                            backgroundColor: CareNestColors.mist,
                            backgroundImage: user!.avatarUrl == null
                                ? null
                                : NetworkImage(user!.avatarUrl!),
                            child: user!.avatarUrl == null
                                ? Text(
                                    user!.initial,
                                    style: const TextStyle(
                                      color: CareNestColors.forest,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  )
                                : null,
                          ),
                          const SizedBox(width: 8),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 150),
                            child: Text(
                              user!.displayName,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: CareNestColors.ink,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _FaqNavItem extends StatelessWidget {
  const _FaqNavItem({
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

class _FaqHero extends StatelessWidget {
  const _FaqHero({required this.totalCount, required this.searchController});

  final int? totalCount;
  final TextEditingController searchController;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 66, 24, 62),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFF0F8F4), Color(0xFFFFF8EE), Color(0xFFF8FAF9)],
        ),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          const Positioned(
            right: -90,
            top: -120,
            child: _FaqOrb(size: 350, color: Color(0x3372A276)),
          ),
          const Positioned(
            left: -70,
            bottom: -130,
            child: _FaqOrb(size: 290, color: Color(0x33F2A66F)),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE4F1EA),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.help_outline_rounded,
                        size: 16,
                        color: CareNestColors.forest,
                      ),
                      SizedBox(width: 7),
                      Text(
                        'TRUNG TÂM HỖ TRỢ',
                        style: TextStyle(
                          color: CareNestColors.forest,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.9,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                const Text(
                  'Chúng tôi có thể',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: CareNestColors.ink,
                    fontSize: 44,
                    height: 1.08,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -1.2,
                  ),
                ),
                const Text(
                  'giúp gì cho bạn?',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: CareNestColors.forest,
                    fontSize: 44,
                    height: 1.08,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -1.2,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  totalCount == null
                      ? 'Đang tải các câu hỏi thường gặp từ CareNest...'
                      : 'Tổng hợp ${totalCount!} câu hỏi thường gặp từ gia đình, người cao tuổi và người chăm sóc.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: CareNestColors.muted,
                    fontSize: 15,
                    height: 1.6,
                  ),
                ),
                const SizedBox(height: 30),
                TextField(
                  controller: searchController,
                  decoration: InputDecoration(
                    hintText: 'Nhập từ khóa tìm kiếm...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: ValueListenableBuilder<TextEditingValue>(
                      valueListenable: searchController,
                      builder: (context, value, _) => value.text.isEmpty
                          ? const SizedBox.shrink()
                          : IconButton(
                              tooltip: 'Xóa tìm kiếm',
                              onPressed: searchController.clear,
                              icon: const Icon(Icons.close_rounded),
                            ),
                    ),
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(vertical: 18),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(17),
                      borderSide: const BorderSide(
                        color: CareNestColors.border,
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(17),
                      borderSide: const BorderSide(
                        color: CareNestColors.border,
                      ),
                    ),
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

class _CategorySelector extends StatelessWidget {
  const _CategorySelector({
    required this.categories,
    required this.selectedKey,
    required this.countFor,
    required this.onSelected,
  });

  final List<_FaqCategory> categories;
  final String selectedKey;
  final int Function(String key) countFor;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 800
            ? 5
            : constraints.maxWidth >= 520
            ? 3
            : 2;
        final width = (constraints.maxWidth - (columns - 1) * 12) / columns;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final category in categories)
              SizedBox(
                width: width,
                child: _CategoryCard(
                  category: category,
                  count: countFor(category.keyName),
                  selected: selectedKey == category.keyName,
                  onTap: () => onSelected(category.keyName),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({
    required this.category,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final _FaqCategory category;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? const Color(0xFFF0F8F4) : Colors.white,
      borderRadius: BorderRadius.circular(17),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(17),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(17),
            border: Border.all(
              color: selected ? CareNestColors.forest : CareNestColors.border,
              width: selected ? 2 : 1,
            ),
          ),
          child: Column(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: category.tint,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(category.icon, size: 19, color: category.color),
              ),
              const SizedBox(height: 9),
              Text(
                category.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: CareNestColors.ink,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 7),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: selected ? CareNestColors.forest : category.tint,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$count',
                  style: TextStyle(
                    color: selected ? Colors.white : category.color,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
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

class _FaqList extends StatelessWidget {
  const _FaqList({
    required this.items,
    required this.categoryLabel,
    required this.expandedId,
    required this.onToggle,
  });

  final List<PublicFaq> items;
  final String categoryLabel;
  final String? expandedId;
  final ValueChanged<String> onToggle;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                categoryLabel == 'Tất cả'
                    ? 'TẤT CẢ CÂU HỎI'
                    : categoryLabel.toUpperCase(),
                style: const TextStyle(
                  color: CareNestColors.muted,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.7,
                ),
              ),
            ),
            Text(
              '${items.length} câu hỏi',
              style: const TextStyle(color: CareNestColors.muted, fontSize: 12),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (items.isEmpty)
          const _FaqEmptyState()
        else
          for (final item in items)
            _FaqAccordionItem(
              item: item,
              expanded: expandedId == item.id,
              onTap: () => onToggle(item.id),
            ),
      ],
    );
  }
}

class _FaqAccordionItem extends StatelessWidget {
  const _FaqAccordionItem({
    required this.item,
    required this.expanded,
    required this.onTap,
  });

  final PublicFaq item;
  final bool expanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      margin: const EdgeInsets.only(bottom: 9),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: expanded ? CareNestColors.forest : const Color(0xFFE8EEEB),
          width: expanded ? 1.5 : 1,
        ),
        boxShadow: expanded
            ? [
                BoxShadow(
                  color: CareNestColors.forest.withValues(alpha: 0.08),
                  blurRadius: 15,
                  offset: const Offset(0, 5),
                ),
              ]
            : null,
      ),
      child: Column(
        children: [
          InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 17),
              child: Row(
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEAF3EE),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: const Icon(
                      Icons.help_outline_rounded,
                      size: 16,
                      color: CareNestColors.forest,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      item.question,
                      style: const TextStyle(
                        color: CareNestColors.ink,
                        fontSize: 14,
                        height: 1.45,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  AnimatedRotation(
                    turns: expanded ? 0.5 : 0,
                    duration: const Duration(milliseconds: 220),
                    child: const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: CareNestColors.muted,
                    ),
                  ),
                ],
              ),
            ),
          ),
          AnimatedCrossFade(
            firstChild: const SizedBox(width: double.infinity),
            secondChild: Padding(
              padding: const EdgeInsets.fromLTRB(60, 0, 22, 20),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  item.answer,
                  style: const TextStyle(
                    color: CareNestColors.muted,
                    fontSize: 13,
                    height: 1.7,
                  ),
                ),
              ),
            ),
            crossFadeState: expanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            duration: const Duration(milliseconds: 220),
          ),
        ],
      ),
    );
  }
}

class _FaqSidebar extends StatelessWidget {
  const _FaqSidebar();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [CareNestColors.forest, CareNestColors.forestDark],
            ),
            borderRadius: BorderRadius.circular(21),
          ),
          child: Column(
            children: [
              const Icon(
                Icons.support_agent_rounded,
                color: Colors.white,
                size: 38,
              ),
              const SizedBox(height: 13),
              const Text(
                'Bạn vẫn cần trợ giúp?',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Đội ngũ CareNest luôn sẵn sàng đồng hành cùng bạn.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.75),
                  fontSize: 13,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Tính năng liên hệ hỗ trợ đang được hoàn thiện.',
                        ),
                      ),
                    );
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: CareNestColors.forest,
                  ),
                  icon: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
                  label: const Text('Liên hệ hỗ trợ'),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(21),
            border: Border.all(color: CareNestColors.border),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Tìm câu trả lời nhanh hơn',
                style: TextStyle(
                  color: CareNestColors.ink,
                  fontWeight: FontWeight.w800,
                ),
              ),
              SizedBox(height: 15),
              _FaqTip(
                icon: Icons.search_rounded,
                text: 'Nhập từ khóa ngắn và cụ thể.',
              ),
              _FaqTip(
                icon: Icons.category_outlined,
                text: 'Chọn đúng nhóm câu hỏi.',
              ),
              _FaqTip(
                icon: Icons.touch_app_outlined,
                text: 'Chạm vào câu hỏi để xem đáp án.',
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF8EE),
            borderRadius: BorderRadius.circular(21),
            border: Border.all(color: const Color(0xFFF5DFC8)),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.verified_user_outlined,
                    color: CareNestColors.peach,
                  ),
                  SizedBox(width: 9),
                  Text(
                    'An tâm cùng CareNest',
                    style: TextStyle(
                      color: CareNestColors.ink,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 14),
              Text(
                'Hồ sơ minh bạch',
                style: TextStyle(color: CareNestColors.muted, fontSize: 12),
              ),
              SizedBox(height: 5),
              LinearProgressIndicator(
                value: 0.92,
                minHeight: 6,
                color: CareNestColors.forest,
                backgroundColor: Color(0xFFE7ECE9),
                borderRadius: BorderRadius.all(Radius.circular(99)),
              ),
              SizedBox(height: 15),
              Text(
                'Quy trình chăm sóc rõ ràng',
                style: TextStyle(color: CareNestColors.muted, fontSize: 12),
              ),
              SizedBox(height: 5),
              LinearProgressIndicator(
                value: 0.96,
                minHeight: 6,
                color: CareNestColors.peach,
                backgroundColor: Color(0xFFE7ECE9),
                borderRadius: BorderRadius.all(Radius.circular(99)),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FaqTip extends StatelessWidget {
  const _FaqTip({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 17, color: CareNestColors.forest),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: CareNestColors.muted,
                fontSize: 12,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FaqEmptyState extends StatelessWidget {
  const _FaqEmptyState();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 52),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: CareNestColors.border),
      ),
      child: const Column(
        children: [
          Icon(
            Icons.search_off_rounded,
            size: 44,
            color: CareNestColors.forest,
          ),
          SizedBox(height: 12),
          Text(
            'Không tìm thấy câu hỏi phù hợp',
            style: TextStyle(
              color: CareNestColors.ink,
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
          SizedBox(height: 6),
          Text(
            'Hãy thử từ khóa khác hoặc chọn một danh mục khác.',
            textAlign: TextAlign.center,
            style: TextStyle(color: CareNestColors.muted),
          ),
        ],
      ),
    );
  }
}

class _FaqLoadingState extends StatelessWidget {
  const _FaqLoadingState();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      height: 430,
      child: Center(
        child: CircularProgressIndicator(color: CareNestColors.forest),
      ),
    );
  }
}

class _FaqErrorState extends StatelessWidget {
  const _FaqErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 70),
      child: Container(
        width: 680,
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: CareNestColors.border),
        ),
        child: Column(
          children: [
            const Icon(
              Icons.cloud_off_outlined,
              size: 44,
              color: CareNestColors.forest,
            ),
            const SizedBox(height: 12),
            const Text(
              'Chưa tải được câu hỏi thường gặp',
              style: TextStyle(
                color: CareNestColors.ink,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 7),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 18),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Thử lại'),
            ),
          ],
        ),
      ),
    );
  }
}

class _FaqFooter extends StatelessWidget {
  const _FaqFooter();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: const Color(0xFFF0F5F2),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 30),
      child: const Column(
        children: [
          CareNestBrand(compact: true),
          SizedBox(height: 12),
          Text(
            'Đồng hành an tâm trong từng ngày chăm sóc.',
            textAlign: TextAlign.center,
            style: TextStyle(color: CareNestColors.muted, fontSize: 13),
          ),
          SizedBox(height: 17),
          Text(
            '© 2026 CareNest. Mọi quyền được bảo lưu.',
            style: TextStyle(color: CareNestColors.muted, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _FaqOrb extends StatelessWidget {
  const _FaqOrb({required this.size, required this.color});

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

class _FaqCategory {
  const _FaqCategory({
    required this.keyName,
    required this.label,
    required this.icon,
    required this.color,
    required this.tint,
  });

  final String keyName;
  final String label;
  final IconData icon;
  final Color color;
  final Color tint;
}
