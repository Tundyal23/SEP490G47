import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/carenest_brand.dart';
import '../../auth/models/authenticated_user.dart';
import '../../auth/presentation/login_screen.dart';
import '../../auth/presentation/register_screen.dart';
import '../data/public_blog_service.dart';
import '../models/public_blog_models.dart';

class BlogPage extends StatefulWidget {
  const BlogPage({super.key, this.user});

  final AuthenticatedUser? user;

  @override
  State<BlogPage> createState() => _BlogPageState();
}

class _BlogPageState extends State<BlogPage> {
  final _service = PublicBlogService();
  final _searchController = TextEditingController();

  PublicBlogPageResult? _result;
  List<PublicBlogCategory> _categories = const [];
  bool _loading = true;
  String? _error;
  String? _categoryId;
  String _sort = 'newest';
  int _page = 1;

  @override
  void initState() {
    super.initState();
    _load(initial: true);
  }

  @override
  void dispose() {
    _service.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load({bool initial = false}) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final values = await Future.wait<dynamic>([
        _service.getBlogs(
          search: _searchController.text.trim(),
          categoryId: _categoryId,
          sort: _sort,
          page: _page,
        ),
        if (initial || _categories.isEmpty) _service.getCategories(),
      ]);
      if (!mounted) return;
      setState(() {
        _result = values.first as PublicBlogPageResult;
        if (values.length > 1) {
          _categories = List<PublicBlogCategory>.from(values[1] as List);
        }
      });
    } on PublicBlogException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _search() {
    _page = 1;
    _load();
  }

  void _selectCategory(String? value) {
    setState(() {
      _categoryId = value;
      _page = 1;
    });
    _load();
  }

  void _changeSort(String value) {
    if (_sort == value) return;
    setState(() {
      _sort = value;
      _page = 1;
    });
    _load();
  }

  void _changePage(int value) {
    setState(() => _page = value);
    _load();
  }

  void _openJobs() {
    final user = widget.user;
    if (user == null) {
      Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => const LoginScreen()));
      return;
    }
    Navigator.of(context).pushReplacementNamed('/jobs', arguments: user);
  }

  void _openCaregivers() {
    Navigator.of(context)
        .pushReplacementNamed('/caregivers', arguments: widget.user);
  }

  void _openFaq() {
    Navigator.of(context).pushReplacementNamed('/faq', arguments: widget.user);
  }

  void _openBlog(PublicBlog blog) {
    Navigator.of(context).pushNamed(
      '/blog/${Uri.encodeComponent(blog.slug)}',
      arguments: widget.user,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9F8),
      body: SafeArea(
        child: Column(
          children: [
            _BlogHeader(
              user: widget.user,
              onHome: () => Navigator.of(context).pushNamedAndRemoveUntil(
                '/',
                (_) => false,
                arguments: widget.user,
              ),
              onJobs: _openJobs,
              onCaregivers: _openCaregivers,
              onFaq: _openFaq,
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _load,
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    SliverToBoxAdapter(
                      child: _BlogHero(
                        controller: _searchController,
                        onSearch: _search,
                      ),
                    ),
                    SliverToBoxAdapter(child: _buildContent()),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent() {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1180),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 30, 18, 60),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final desktop = constraints.maxWidth >= 850;
              final sidebar = _BlogCategories(
                categories: _categories,
                selectedId: _categoryId,
                totalCount: _result?.totalCount ?? 0,
                horizontal: !desktop,
                onSelected: _selectCategory,
              );
              final content = _buildBlogResults(constraints.maxWidth);
              if (!desktop) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [sidebar, const SizedBox(height: 22), content],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(width: 240, child: sidebar),
                  const SizedBox(width: 28),
                  Expanded(child: content),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildBlogResults(double availableWidth) {
    final result = _result;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _BlogResultBar(
          count: result?.totalCount ?? 0,
          search: _searchController.text.trim(),
          sort: _sort,
          onSort: _changeSort,
        ),
        const SizedBox(height: 20),
        if (_loading)
          const SizedBox(
            height: 320,
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_error != null)
          _BlogError(message: _error!, onRetry: _load)
        else if (result == null || result.items.isEmpty)
          const _EmptyBlog()
        else ...[
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 820
                  ? 3
                  : constraints.maxWidth >= 520
                  ? 2
                  : 1;
              final width =
                  (constraints.maxWidth - ((columns - 1) * 18)) / columns;
              return Wrap(
                spacing: 18,
                runSpacing: 18,
                children: result.items
                    .map(
                      (blog) => SizedBox(
                        width: width,
                        child: _PublicBlogCard(
                          blog: blog,
                          onTap: () => _openBlog(blog),
                        ),
                      ),
                    )
                    .toList(growable: false),
              );
            },
          ),
          if (result.totalPages > 1) ...[
            const SizedBox(height: 30),
            _BlogPagination(
              page: result.page,
              totalPages: result.totalPages,
              onChanged: _changePage,
            ),
          ],
        ],
      ],
    );
  }
}

class BlogDetailPage extends StatefulWidget {
  const BlogDetailPage({
    super.key,
    required this.slug,
    this.user,
    this.service,
  });

  final String slug;
  final AuthenticatedUser? user;
  final PublicBlogService? service;

  @override
  State<BlogDetailPage> createState() => _BlogDetailPageState();
}

class _BlogDetailPageState extends State<BlogDetailPage> {
  late final PublicBlogService _service;
  late Future<_BlogDetailData> _data;

  @override
  void initState() {
    super.initState();
    _service = widget.service ?? PublicBlogService();
    _data = _loadDetail();
  }

  Future<_BlogDetailData> _loadDetail() async {
    final blog = await _service.getBySlug(widget.slug);
    final result = await _service.getBlogs(
      categoryId: blog.categoryId,
      pageSize: 4,
    );
    return _BlogDetailData(
      blog: blog,
      related: result.items
          .where((item) => item.id != blog.id)
          .take(3)
          .toList(growable: false),
    );
  }

  @override
  void dispose() {
    if (widget.service == null) _service.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9F8),
      body: SafeArea(
        child: Column(
          children: [
            _BlogHeader(
              user: widget.user,
              onHome: () => Navigator.of(context).pushNamedAndRemoveUntil(
                '/',
                (_) => false,
                arguments: widget.user,
              ),
              onJobs: () {
                final user = widget.user;
                if (user == null) {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const LoginScreen(),
                    ),
                  );
                  return;
                }
                Navigator.of(context)
                    .pushReplacementNamed('/jobs', arguments: user);
              },
              onCaregivers: () => Navigator.of(context)
                  .pushReplacementNamed('/caregivers', arguments: widget.user),
              onFaq: () =>
                  Navigator.of(context)
                      .pushReplacementNamed('/faq', arguments: widget.user),
            ),
            Expanded(
              child: FutureBuilder<_BlogDetailData>(
                future: _data,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError || snapshot.data == null) {
                    return _BlogError(
                      message: snapshot.error is PublicBlogException
                          ? (snapshot.error! as PublicBlogException).message
                          : 'Không thể tải bài viết.',
                      onRetry: () => setState(() => _data = _loadDetail()),
                    );
                  }
                  return _BlogArticle(
                    blog: snapshot.data!.blog,
                    related: snapshot.data!.related,
                    onOpenRelated: (blog) => Navigator.of(context).pushNamed(
                      '/blog/${Uri.encodeComponent(blog.slug)}',
                      arguments: widget.user,
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BlogDetailData {
  const _BlogDetailData({required this.blog, required this.related});

  final PublicBlog blog;
  final List<PublicBlog> related;
}

class _BlogHeader extends StatelessWidget {
  const _BlogHeader({
    required this.user,
    required this.onHome,
    required this.onJobs,
    required this.onCaregivers,
    required this.onFaq,
  });

  final AuthenticatedUser? user;
  final VoidCallback onHome;
  final VoidCallback onJobs;
  final VoidCallback onCaregivers;
  final VoidCallback onFaq;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 76,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(bottom: BorderSide(color: CareNestColors.border)),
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
                IconButton(
                  onPressed: onHome,
                  icon: const Icon(Icons.arrow_back_rounded),
                  tooltip: 'Quay lại',
                ),
                const SizedBox(width: 5),
                const CareNestBrand(compact: true),
                const Spacer(),
                if (user == null)
                  IconButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const LoginScreen(),
                      ),
                    ),
                    icon: const Icon(Icons.login_rounded),
                    tooltip: 'Đăng nhập',
                  )
                else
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
              ],
            );
          }
          return Stack(
            alignment: Alignment.center,
            children: [
              const Align(
                alignment: Alignment.centerLeft,
                child: CareNestBrand(compact: true),
              ),
              Container(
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
                    _BlogNavButton(label: 'Trang chủ', onTap: onHome),
                    _BlogNavButton(label: 'Tìm công việc', onTap: onJobs),
                    _BlogNavButton(
                      label: 'Tìm người chăm sóc',
                      onTap: onCaregivers,
                    ),
                    const _BlogNavButton(label: 'Blog', active: true),
                    _BlogNavButton(label: 'Hỏi đáp', onTap: onFaq),
                  ],
                ),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: user == null
                    ? Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          TextButton(
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => const LoginScreen(),
                              ),
                            ),
                            child: const Text('Đăng nhập'),
                          ),
                          const SizedBox(width: 8),
                          FilledButton(
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => const RegisterScreen(),
                              ),
                            ),
                            style: FilledButton.styleFrom(
                              backgroundColor: CareNestColors.forest,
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
                            child: Text(
                              user!.initial,
                              style: const TextStyle(
                                color: CareNestColors.forest,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            user!.displayName,
                            style: const TextStyle(
                              color: CareNestColors.ink,
                              fontWeight: FontWeight.w800,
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

class _BlogNavButton extends StatelessWidget {
  const _BlogNavButton({required this.label, this.onTap, this.active = false});

  final String label;
  final VoidCallback? onTap;
  final bool active;

  @override
  Widget build(BuildContext context) => TextButton(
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

class _BlogHero extends StatelessWidget {
  const _BlogHero({required this.controller, required this.onSearch});

  final TextEditingController controller;
  final VoidCallback onSearch;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 38, 20, 36),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFF4E8), Color(0xFFFFFFFF), Color(0xFFEAF5EF)],
        ),
        border: Border(bottom: BorderSide(color: Color(0xFFF2E2D3))),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: CareNestColors.mist,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.article_rounded,
                      size: 17,
                      color: CareNestColors.forest,
                    ),
                    SizedBox(width: 6),
                    Text(
                      'Blog CareNest',
                      style: TextStyle(
                        color: CareNestColors.forest,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 17),
              const Text(
                'Kiến thức chăm sóc người cao tuổi',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: CareNestColors.ink,
                  fontSize: 32,
                  height: 1.2,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Những bài viết hữu ích về sức khỏe, chăm sóc hằng ngày và lựa chọn người chăm sóc phù hợp.',
                textAlign: TextAlign.center,
                style: TextStyle(color: CareNestColors.muted, height: 1.5),
              ),
              const SizedBox(height: 25),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: controller,
                      onSubmitted: (_) => onSearch(),
                      decoration: const InputDecoration(
                        hintText: 'Tìm bài viết...',
                        prefixIcon: Icon(Icons.search_rounded),
                        fillColor: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 9),
                  FilledButton(
                    onPressed: onSearch,
                    style: FilledButton.styleFrom(
                      backgroundColor: CareNestColors.forest,
                      minimumSize: const Size(70, 52),
                    ),
                    child: const Text('Tìm'),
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

class _BlogCategories extends StatelessWidget {
  const _BlogCategories({
    required this.categories,
    required this.selectedId,
    required this.totalCount,
    required this.horizontal,
    required this.onSelected,
  });

  final List<PublicBlogCategory> categories;
  final String? selectedId;
  final int totalCount;
  final bool horizontal;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context) {
    final items = <Widget>[
      _CategoryButton(
        label: 'Tất cả bài viết',
        count: totalCount,
        active: selectedId == null,
        showIcon: false,
        fillWidth: !horizontal,
        onTap: () => onSelected(null),
      ),
      ...categories.map(
        (category) => _CategoryButton(
          label: category.name,
          active: selectedId == category.id,
          fillWidth: !horizontal,
          onTap: () => onSelected(category.id),
        ),
      ),
    ];
    if (horizontal) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'DANH MỤC',
            style: TextStyle(
              color: CareNestColors.muted,
              fontSize: 11,
              fontWeight: FontWeight.w900,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: items),
          ),
        ],
      );
    }
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: CareNestColors.border),
        boxShadow: [
          BoxShadow(
            color: CareNestColors.ink.withValues(alpha: 0.04),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'DANH MỤC',
            style: TextStyle(
              color: CareNestColors.muted,
              fontSize: 11,
              fontWeight: FontWeight.w900,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 12),
          ...items,
        ],
      ),
    );
  }
}

class _CategoryButton extends StatelessWidget {
  const _CategoryButton({
    required this.label,
    required this.active,
    required this.onTap,
    this.count,
    this.showIcon = true,
    this.fillWidth = false,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;
  final int? count;
  final bool showIcon;
  final bool fillWidth;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(right: fillWidth ? 0 : 7, bottom: 6),
    child: Material(
      color: active ? CareNestColors.forest : Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            mainAxisSize: fillWidth ? MainAxisSize.max : MainAxisSize.min,
            children: [
              if (showIcon) ...[
                Icon(
                  Icons.folder_open_rounded,
                  size: 17,
                  color: active ? Colors.white : CareNestColors.peach,
                ),
                const SizedBox(width: 7),
              ],
              if (fillWidth)
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: active ? Colors.white : CareNestColors.ink,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                )
              else
                Text(
                  label,
                  style: TextStyle(
                    color: active ? Colors.white : CareNestColors.ink,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              if (count != null) ...[
                const SizedBox(width: 12),
                Text(
                  '$count',
                  style: TextStyle(
                    color: active
                        ? Colors.white.withValues(alpha: 0.8)
                        : CareNestColors.muted,
                    fontSize: 12,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}

class _BlogResultBar extends StatelessWidget {
  const _BlogResultBar({
    required this.count,
    required this.search,
    required this.sort,
    required this.onSort,
  });

  final int count;
  final String search;
  final String sort;
  final ValueChanged<String> onSort;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 16,
      runSpacing: 12,
      children: [
        Text(
          search.isEmpty
              ? '$count bài viết'
              : 'Kết quả cho “$search” — $count bài viết',
          style: const TextStyle(
            color: CareNestColors.ink,
            fontWeight: FontWeight.w800,
          ),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Sắp xếp: ',
              style: TextStyle(color: CareNestColors.muted),
            ),
            _SortButton(
              label: 'Mới nhất',
              active: sort == 'newest',
              onTap: () => onSort('newest'),
            ),
            _SortButton(
              label: 'Xem nhiều nhất',
              active: sort == 'popular',
              onTap: () => onSort('popular'),
            ),
            _SortButton(
              label: 'Cũ nhất',
              active: sort == 'oldest',
              onTap: () => onSort('oldest'),
            ),
          ],
        ),
      ],
    );
  }
}

class _SortButton extends StatelessWidget {
  const _SortButton({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: active ? CareNestColors.forest : Colors.white,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
        child: Text(
          label,
          style: TextStyle(
            color: active ? Colors.white : CareNestColors.muted,
            fontSize: 12,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    ),
  );
}

class _PublicBlogCard extends StatelessWidget {
  const _PublicBlogCard({required this.blog, required this.onTap});

  final PublicBlog blog;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 350),
          decoration: BoxDecoration(
            border: Border.all(color: CareNestColors.border),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  _BlogCover(url: blog.thumbnailUrl, height: 165),
                  if (blog.categoryName != null)
                    Positioned(
                      top: 12,
                      left: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: CareNestColors.forest,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          blog.categoryName!,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.all(17),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      blog.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: CareNestColors.ink,
                        fontSize: 17,
                        height: 1.35,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 9),
                    Text(
                      blog.summary ?? _plainText(blog.content),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: CareNestColors.muted,
                        fontSize: 13,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 15),
                    Row(
                      children: [
                        const Icon(
                          Icons.person_outline_rounded,
                          size: 16,
                          color: CareNestColors.muted,
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            blog.authorName ?? 'CareNest',
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: CareNestColors.muted,
                              fontSize: 11,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          _date(blog.displayDate),
                          style: const TextStyle(
                            color: CareNestColors.muted,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BlogCover extends StatelessWidget {
  const _BlogCover({required this.url, required this.height});

  final String? url;
  final double height;

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      height: height,
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFFE4F1E9), Color(0xFFFFEDDC)],
        ),
      ),
      alignment: Alignment.center,
      child: const Icon(
        Icons.article_outlined,
        color: CareNestColors.forest,
        size: 55,
      ),
    );
    if (url == null) return fallback;
    return Image.network(
      url!,
      width: double.infinity,
      height: height,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => fallback,
    );
  }
}

class _BlogPagination extends StatelessWidget {
  const _BlogPagination({
    required this.page,
    required this.totalPages,
    required this.onChanged,
  });

  final int page;
  final int totalPages;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      IconButton.outlined(
        onPressed: page > 1 ? () => onChanged(page - 1) : null,
        icon: const Icon(Icons.chevron_left_rounded),
      ),
      const SizedBox(width: 12),
      Text(
        'Trang $page / $totalPages',
        style: const TextStyle(fontWeight: FontWeight.w800),
      ),
      const SizedBox(width: 12),
      IconButton.outlined(
        onPressed: page < totalPages ? () => onChanged(page + 1) : null,
        icon: const Icon(Icons.chevron_right_rounded),
      ),
    ],
  );
}

class _BlogArticle extends StatelessWidget {
  const _BlogArticle({
    required this.blog,
    required this.related,
    required this.onOpenRelated,
  });

  final PublicBlog blog;
  final List<PublicBlog> related;
  final ValueChanged<PublicBlog> onOpenRelated;

  @override
  Widget build(BuildContext context) {
    final images = _imageUrls(blog.content);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 30, 18, 70),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1180),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _BreadcrumbLink(
                      label: 'Trang chủ',
                      onTap: () =>
                          Navigator.of(context)
                              .pushNamedAndRemoveUntil('/', (_) => false),
                    ),
                    const _BreadcrumbArrow(),
                    _BreadcrumbLink(
                      label: 'Blog',
                      onTap: () =>
                          Navigator.of(context).pushReplacementNamed('/blog'),
                    ),
                    if (blog.categoryName != null) ...[
                      const _BreadcrumbArrow(),
                      Text(
                        blog.categoryName!,
                        style: const TextStyle(
                          color: CareNestColors.muted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                    const _BreadcrumbArrow(),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 300),
                      child: Text(
                        blog.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: CareNestColors.ink,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              LayoutBuilder(
                builder: (context, constraints) {
                  final desktop = constraints.maxWidth >= 900;
                  final article = _BlogArticleCard(blog: blog, images: images);
                  final relatedPanel = _RelatedBlogs(
                    blogs: related,
                    onOpen: onOpenRelated,
                  );
                  if (!desktop) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        article,
                        const SizedBox(height: 20),
                        TextButton.icon(
                          onPressed: () =>
                              Navigator.of(context)
                                  .pushReplacementNamed('/blog'),
                          icon: const Icon(Icons.arrow_back_rounded),
                          label: const Text('Quay lại danh sách bài viết'),
                          style: TextButton.styleFrom(
                            alignment: Alignment.centerLeft,
                          ),
                        ),
                        if (related.isNotEmpty) ...[
                          const SizedBox(height: 24),
                          relatedPanel,
                        ],
                      ],
                    );
                  }
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            article,
                            const SizedBox(height: 14),
                            TextButton.icon(
                              onPressed: () =>
                                  Navigator.of(context)
                                      .pushReplacementNamed('/blog'),
                              icon: const Icon(Icons.arrow_back_rounded),
                              label: const Text('Quay lại danh sách bài viết'),
                              style: TextButton.styleFrom(
                                alignment: Alignment.centerLeft,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 38),
                      SizedBox(width: 300, child: relatedPanel),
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
}

class _BlogArticleCard extends StatelessWidget {
  const _BlogArticleCard({required this.blog, required this.images});

  final PublicBlog blog;
  final List<String> images;

  @override
  Widget build(BuildContext context) => Container(
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: CareNestColors.border),
      boxShadow: [
        BoxShadow(
          color: CareNestColors.ink.withValues(alpha: 0.04),
          blurRadius: 16,
          offset: const Offset(0, 5),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (blog.thumbnailUrl != null)
          _BlogCover(url: blog.thumbnailUrl, height: 260),
        Padding(
          padding: const EdgeInsets.fromLTRB(30, 28, 30, 30),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 8,
                children: [
                  if (blog.categoryName != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: CareNestColors.mist,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        blog.categoryName!,
                        style: const TextStyle(
                          color: CareNestColors.forest,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  _ArticleMeta(
                    icon: Icons.calendar_today_outlined,
                    text: _date(blog.displayDate),
                  ),
                ],
              ),
              const SizedBox(height: 19),
              Text(
                blog.title,
                style: const TextStyle(
                  color: CareNestColors.ink,
                  fontSize: 28,
                  height: 1.2,
                  fontWeight: FontWeight.w900,
                ),
              ),
              if (blog.summary != null) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.only(left: 14),
                  decoration: const BoxDecoration(
                    border: Border(
                      left: BorderSide(color: CareNestColors.peach, width: 3),
                    ),
                  ),
                  child: Text(
                    blog.summary!,
                    style: const TextStyle(
                      color: CareNestColors.muted,
                      fontSize: 15,
                      height: 1.55,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 27),
              Text(
                _plainText(blog.content),
                style: const TextStyle(
                  color: CareNestColors.ink,
                  fontSize: 15,
                  height: 1.75,
                ),
              ),
              for (final image in images) ...[
                const SizedBox(height: 20),
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Image.network(
                    image,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
                ),
              ],
              const SizedBox(height: 30),
              const Divider(color: CareNestColors.border),
              const SizedBox(height: 20),
              Row(
                children: [
                  const CircleAvatar(
                    radius: 22,
                    backgroundColor: CareNestColors.mist,
                    child: Icon(
                      Icons.person_rounded,
                      color: CareNestColors.forest,
                    ),
                  ),
                  const SizedBox(width: 13),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        blog.authorName ?? 'CareNest',
                        style: const TextStyle(
                          color: CareNestColors.ink,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const Text(
                        'Tác giả',
                        style: TextStyle(
                          color: CareNestColors.muted,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 10,
                runSpacing: 8,
                children: [
                  const Text(
                    'Chia sẻ:',
                    style: TextStyle(
                      color: CareNestColors.muted,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: () async {
                      await Clipboard.setData(
                        ClipboardData(text: Uri.base.toString()),
                      );
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Đã sao chép liên kết.')),
                      );
                    },
                    icon: const Icon(Icons.link_rounded, size: 17),
                    label: const Text('Sao chép link'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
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

class _RelatedBlogs extends StatelessWidget {
  const _RelatedBlogs({required this.blogs, required this.onOpen});

  final List<PublicBlog> blogs;
  final ValueChanged<PublicBlog> onOpen;

  @override
  Widget build(BuildContext context) {
    if (blogs.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: CareNestColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            children: [
              Icon(
                Icons.library_books_rounded,
                size: 20,
                color: CareNestColors.forest,
              ),
              SizedBox(width: 8),
              Text(
                'Bài viết liên quan',
                style: TextStyle(
                  color: CareNestColors.ink,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          for (var index = 0; index < blogs.length; index++) ...[
            _RelatedBlogTile(
              blog: blogs[index],
              onTap: () => onOpen(blogs[index]),
            ),
            if (index < blogs.length - 1)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Divider(height: 1, color: CareNestColors.border),
              ),
          ],
        ],
      ),
    );
  }
}

class _RelatedBlogTile extends StatelessWidget {
  const _RelatedBlogTile({required this.blog, required this.onTap});

  final PublicBlog blog;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(12),
    child: Padding(
      padding: const EdgeInsets.all(4),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              width: 76,
              child: _BlogCover(url: blog.thumbnailUrl, height: 62),
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  blog.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: CareNestColors.ink,
                    fontSize: 13,
                    height: 1.3,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _date(blog.displayDate),
                  style: const TextStyle(
                    color: CareNestColors.muted,
                    fontSize: 11,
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

class _BreadcrumbLink extends StatelessWidget {
  const _BreadcrumbLink({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Text(
        label,
        style: const TextStyle(color: CareNestColors.muted, fontSize: 12),
      ),
    ),
  );
}

class _BreadcrumbArrow extends StatelessWidget {
  const _BreadcrumbArrow();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(horizontal: 8),
    child: Icon(
      Icons.chevron_right_rounded,
      size: 17,
      color: CareNestColors.muted,
    ),
  );
}

class _ArticleMeta extends StatelessWidget {
  const _ArticleMeta({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 17, color: CareNestColors.muted),
      const SizedBox(width: 6),
      Text(text, style: const TextStyle(color: CareNestColors.muted)),
    ],
  );
}

class _EmptyBlog extends StatelessWidget {
  const _EmptyBlog();

  @override
  Widget build(BuildContext context) => const SizedBox(
    height: 300,
    child: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.article_outlined, size: 55, color: CareNestColors.muted),
          SizedBox(height: 12),
          Text(
            'Chưa có bài viết nào',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    ),
  );
}

class _BlogError extends StatelessWidget {
  const _BlogError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(30),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.cloud_off_rounded,
            size: 52,
            color: CareNestColors.muted,
          ),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Thử lại'),
          ),
        ],
      ),
    ),
  );
}

String _date(DateTime value) {
  final local = value.toLocal();
  return '${local.day.toString().padLeft(2, '0')}/${local.month.toString().padLeft(2, '0')}/${local.year}';
}

String _plainText(String html) {
  var text = html
      .replaceAll(RegExp(r'<\s*br\s*/?\s*>', caseSensitive: false), '\n')
      .replaceAll(
        RegExp(r'</\s*(p|div|h[1-6]|li|blockquote)\s*>', caseSensitive: false),
        '\n\n',
      )
      .replaceAll(RegExp(r'<[^>]+>'), ' ');
  const entities = {
    '&nbsp;': ' ',
    '&amp;': '&',
    '&lt;': '<',
    '&gt;': '>',
    '&quot;': '"',
    '&#39;': "'",
  };
  for (final entry in entities.entries) {
    text = text.replaceAll(entry.key, entry.value);
  }
  return text
      .replaceAll(RegExp(r'[ \t]+'), ' ')
      .replaceAll(RegExp(r'\n\s*\n\s*\n+'), '\n\n')
      .trim();
}

List<String> _imageUrls(String html) {
  final expression = RegExp(
    r'''<img[^>]+src\s*=\s*["']([^"']+)["']''',
    caseSensitive: false,
  );
  return expression
      .allMatches(html)
      .map((match) => match.group(1))
      .whereType<String>()
      .toSet()
      .toList(growable: false);
}
