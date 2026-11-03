import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../../../core/network/api_config.dart';
import '../../../../core/network/session_store.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/carenest_account_trigger.dart';
import '../../../../shared/widgets/carenest_brand.dart';
import '../../../auth/data/auth_service.dart';
import '../../../auth/models/authenticated_user.dart';
import '../../../jobs/data/care_request_service.dart';
import '../../../jobs/models/care_request_models.dart';

class SavedPostsScreen extends StatefulWidget {
  const SavedPostsScreen({
    super.key,
    this.user,
    this.fullName = 'Người chăm sóc',
    this.email = '',
    this.role = 'Caregiver',
  });

  final AuthenticatedUser? user;
  final String fullName;
  final String email;
  final String role;

  @override
  State<SavedPostsScreen> createState() => _SavedPostsScreenState();
}

class _SavedPostsScreenState extends State<SavedPostsScreen> {
  final _careRequestService = CareRequestService();
  final _httpClient = http.Client();

  AuthenticatedUser? _user;
  List<CareRequestItem> _savedItems = const [];
  int _totalCount = 0;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _user = widget.user;
    _initAndLoad();
  }

  @override
  void dispose() {
    _careRequestService.dispose();
    _httpClient.close();
    super.dispose();
  }

  Future<void> _initAndLoad() async {
    if (_user == null) {
      final restored = await AuthService().restoreUser();
      if (mounted) {
        setState(() {
          _user = restored ??
              AuthenticatedUser(
                id: '',
                email: widget.email,
                firstName: widget.fullName,
                lastName: '',
                roles: {widget.role.toLowerCase()},
              );
        });
      }
    }
    await _loadSavedPosts();
  }

  Future<void> _loadSavedPosts() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final session = await SessionStore.read();
      final token = session?['accessToken'] as String?;

      final uri = Uri.parse(
        '${ApiConfig.baseUrl}/caregiver/care-requests/favorites?page=1&pageSize=50',
      );
      final response = await _httpClient
          .get(
            uri,
            headers: {
              'Accept': 'application/json',
              if (token != null && token.isNotEmpty)
                'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 18));

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic> &&
            decoded['success'] == true &&
            decoded['data'] is Map) {
          final pageResult = CareRequestPageResult.fromJson(
            Map<String, dynamic>.from(decoded['data'] as Map),
          );
          if (!mounted) return;
          setState(() {
            _savedItems = pageResult.items;
            _totalCount = pageResult.totalCount > 0
                ? pageResult.totalCount
                : pageResult.items.length;
            _loading = false;
          });
          return;
        }
      }

      // Fallback sang discover nếu endpoint favorites chưa trả về dữ liệu
      final discoverResult = await _careRequestService.discover(
        sortBy: 'newest',
        pageSize: 50,
      );
      if (!mounted) return;
      final favorites = discoverResult.items
          .where((item) => item.isFavorite)
          .toList(growable: false);
      setState(() {
        _savedItems = favorites;
        _totalCount = favorites.length;
        _loading = false;
      });
    } on CareRequestApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Không thể tải danh sách bài đăng đã lưu. Vui lòng thử lại.';
        _loading = false;
      });
    }
  }

  Future<void> _handleUnfavorite(CareRequestItem item) async {
    final index = _savedItems.indexWhere((element) => element.id == item.id);
    if (index < 0) return;

    final previousItems = _savedItems;
    final previousTotal = _totalCount;

    setState(() {
      final updated = [..._savedItems]..removeAt(index);
      _savedItems = updated;
      _totalCount = updated.length;
    });

    final result = await _careRequestService.toggleFavorite(item.id);
    if (!mounted) return;

    if (!result.success) {
      setState(() {
        _savedItems = previousItems;
        _totalCount = previousTotal;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.message),
          backgroundColor: CareNestColors.danger,
        ),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result.message.isNotEmpty
              ? result.message
              : 'Đã bỏ lưu yêu cầu chăm sóc.',
        ),
        backgroundColor: CareNestColors.forest,
      ),
    );
  }

  void _backToFindJobs() {
    Navigator.of(context).pushReplacementNamed('/jobs', arguments: _user);
  }

  @override
  Widget build(BuildContext context) {
    final effectiveUser = _user ??
        AuthenticatedUser(
          id: '',
          email: widget.email,
          firstName: widget.fullName,
          lastName: '',
          roles: {widget.role.toLowerCase()},
        );

    return Scaffold(
      backgroundColor: const Color(0xFFF5F8F6),
      body: SafeArea(
        child: Column(
          children: [
            _SavedPostsTopBar(
              user: effectiveUser,
              onHome: () => Navigator.of(context).pushNamedAndRemoveUntil(
                '/',
                (_) => false,
                arguments: effectiveUser,
              ),
              onJobs: _backToFindJobs,
              onCaregivers: () => Navigator.of(context).pushReplacementNamed(
                '/caregivers',
                arguments: effectiveUser,
              ),
              onBlog: () => Navigator.of(context).pushReplacementNamed(
                '/blog',
                arguments: effectiveUser,
              ),
              onFaq: () => Navigator.of(context).pushReplacementNamed(
                '/faq',
                arguments: effectiveUser,
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: CareNestColors.forest,
                      ),
                    )
                  : _error != null
                  ? _SavedErrorView(
                      message: _error!,
                      onRetry: _loadSavedPosts,
                    )
                  : RefreshIndicator(
                      color: CareNestColors.forest,
                      onRefresh: _loadSavedPosts,
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 30, 16, 60),
                        children: [
                          Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 920),
                              child: Container(
                                clipBehavior: Clip.antiAlias,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(24),
                                  border: Border.all(
                                    color: CareNestColors.forest.withValues(
                                      alpha: .22,
                                    ),
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: CareNestColors.ink.withValues(
                                        alpha: .06,
                                      ),
                                      blurRadius: 34,
                                      offset: const Offset(0, 14),
                                    ),
                                  ],
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    _buildBannerHeader(),
                                    Padding(
                                      padding: const EdgeInsets.all(26),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          _buildTotalCountBox(),
                                          const SizedBox(height: 18),
                                          if (_savedItems.isEmpty)
                                            _SavedEmptyView(
                                              onBackToFindJobs: _backToFindJobs,
                                            )
                                          else
                                            for (
                                              var index = 0;
                                              index < _savedItems.length;
                                              index++
                                            ) ...[
                                              _SavedPostCard(
                                                item: _savedItems[index],
                                                onUnfavorite: () =>
                                                    _handleUnfavorite(
                                                      _savedItems[index],
                                                    ),
                                              ),
                                              if (index <
                                                  _savedItems.length - 1)
                                                const SizedBox(height: 16),
                                            ],
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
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

  Widget _buildBannerHeader() {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFF2F9F5), Color(0xFFE6F4EC)],
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final titleSection = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              Text(
                'KHU VỰC NGƯỜI CHĂM SÓC',
                style: TextStyle(
                  color: CareNestColors.forest,
                  fontSize: 11,
                  letterSpacing: 2,
                  fontWeight: FontWeight.w900,
                ),
              ),
              SizedBox(height: 8),
              Text(
                'Danh sách bài đăng đã lưu',
                style: TextStyle(
                  color: CareNestColors.ink,
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                ),
              ),
              SizedBox(height: 6),
              Text(
                'Tất cả các bài đăng bạn đã lưu để theo dõi và ứng tuyển khi cần.',
                style: TextStyle(
                  color: CareNestColors.muted,
                  fontSize: 14,
                  height: 1.5,
                ),
              ),
            ],
          );

          final backButton = OutlinedButton(
            onPressed: _backToFindJobs,
            style: OutlinedButton.styleFrom(
              foregroundColor: CareNestColors.ink,
              backgroundColor: Colors.white,
              side: const BorderSide(color: Color(0xFFD6E6DD)),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            child: const Text(
              'Quay lại tìm bài đăng',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          );

          if (constraints.maxWidth < 620) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [titleSection, const SizedBox(height: 18), backButton],
            );
          }

          return Row(
            children: [
              Expanded(child: titleSection),
              const SizedBox(width: 20),
              backButton,
            ],
          );
        },
      ),
    );
  }

  Widget _buildTotalCountBox() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
      decoration: BoxDecoration(
        color: const Color(0xFFF7FBF8),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: CareNestColors.forest.withValues(alpha: .16),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'TỔNG BÀI ĐĂNG ĐÃ LƯU',
            style: TextStyle(
              color: CareNestColors.muted,
              fontSize: 11,
              letterSpacing: 1.5,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '$_totalCount',
            style: const TextStyle(
              color: CareNestColors.ink,
              fontSize: 28,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _SavedPostsTopBar extends StatelessWidget {
  const _SavedPostsTopBar({
    required this.user,
    required this.onHome,
    required this.onJobs,
    required this.onCaregivers,
    required this.onBlog,
    required this.onFaq,
  });

  final AuthenticatedUser user;
  final VoidCallback onHome;
  final VoidCallback onJobs;
  final VoidCallback onCaregivers;
  final VoidCallback onBlog;
  final VoidCallback onFaq;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 74,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .96),
        border: const Border(
          bottom: BorderSide(color: CareNestColors.border, width: .8),
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < 880) {
            return Row(
              children: [
                const CareNestBrand(compact: true),
                const Spacer(),
                PopupMenuButton<String>(
                  tooltip: 'Mở menu',
                  icon: const Icon(Icons.menu_rounded),
                  onSelected: (value) {
                    switch (value) {
                      case 'home':
                        onHome();
                      case 'jobs':
                        onJobs();
                      case 'caregivers':
                        onCaregivers();
                      case 'blog':
                        onBlog();
                      case 'faq':
                        onFaq();
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'home', child: Text('Trang chủ')),
                    PopupMenuItem(value: 'jobs', child: Text('Tìm công việc')),
                    PopupMenuItem(
                      value: 'caregivers',
                      child: Text('Tìm người chăm sóc'),
                    ),
                    PopupMenuItem(value: 'blog', child: Text('Blog')),
                    PopupMenuItem(value: 'faq', child: Text('Hỏi đáp')),
                  ],
                ),
                const SizedBox(width: 8),
                CareNestAccountTrigger(user: user, compact: true),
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
                      color: CareNestColors.ink.withValues(alpha: .06),
                      blurRadius: 16,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _TopNavButton(label: 'Trang chủ', onTap: onHome),
                    _TopNavButton(
                      label: 'Tìm công việc',
                      active: true,
                      onTap: onJobs,
                    ),
                    _TopNavButton(
                      label: 'Tìm người chăm sóc',
                      onTap: onCaregivers,
                    ),
                    _TopNavButton(label: 'Blog', onTap: onBlog),
                    _TopNavButton(label: 'Hỏi đáp', onTap: onFaq),
                  ],
                ),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: CareNestAccountTrigger(user: user),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _TopNavButton extends StatelessWidget {
  const _TopNavButton({
    required this.label,
    this.onTap,
    this.active = false,
  });

  final String label;
  final VoidCallback? onTap;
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
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _SavedPostCard extends StatelessWidget {
  const _SavedPostCard({
    required this.item,
    required this.onUnfavorite,
  });

  final CareRequestItem item;
  final VoidCallback onUnfavorite;

  String get _fullAddress {
    final parts = [
      item.location,
      item.district,
      item.city,
    ].whereType<String>().where((v) => v.trim().isNotEmpty).toList();
    return parts.isEmpty ? 'Khu vực chưa cập nhật' : parts.join(', ');
  }

  @override
  Widget build(BuildContext context) {
    final posterName = item.posterName?.trim().isNotEmpty == true
        ? item.posterName!.trim()
        : 'Gia đình CareNest';
    final approved =
        item.moderationStatus == null || item.moderationStatus == 2;
    final moderationLabel = approved
        ? 'Đã duyệt'
        : (item.moderationStatus == 1 ? 'Bị từ chối' : 'Chờ duyệt');

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFDCECE2)),
        boxShadow: [
          BoxShadow(
            color: CareNestColors.ink.withValues(alpha: .04),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            item.title,
            style: const TextStyle(
              color: CareNestColors.ink,
              fontSize: 18,
              fontWeight: FontWeight.w900,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            posterName,
            style: const TextStyle(
              color: CareNestColors.muted,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _fullAddress,
            style: const TextStyle(
              color: CareNestColors.forest,
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _SavedBadge(
                label: _priceLabel(item),
                color: CareNestColors.forest,
                background: CareNestColors.mist,
              ),
              InkWell(
                onTap: onUnfavorite,
                borderRadius: BorderRadius.circular(999),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: const Color(0xFFD6E6DD)),
                  ),
                  child: const Text(
                    'Bỏ lưu',
                    style: TextStyle(
                      color: CareNestColors.ink,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            item.description,
            style: const TextStyle(
              color: CareNestColors.muted,
              fontSize: 14,
              height: 1.55,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _SavedBadge(
                label: moderationLabel,
                color: approved ? CareNestColors.forest : CareNestColors.peach,
                background: approved
                    ? CareNestColors.mist
                    : CareNestColors.cream,
              ),
              _SavedBadge(
                label: '${item.numberOfElders} người cao tuổi',
                color: CareNestColors.ink,
                background: const Color(0xFFF3F6F4),
              ),
              _SavedBadge(
                label: _careTypeLabel(item.careType),
                color: CareNestColors.ink,
                background: const Color(0xFFF3F6F4),
              ),
              for (final skill in item.requirements)
                _SavedBadge(
                  label: skill.name,
                  color: CareNestColors.ink,
                  background: const Color(0xFFF3F6F4),
                ),
              if (item.applicationStatusLabel != null)
                _SavedBadge(
                  label: item.applicationStatusLabel!,
                  color: const Color(0xFF23815E),
                  background: const Color(0xFFEAF8F1),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SavedBadge extends StatelessWidget {
  const _SavedBadge({
    required this.label,
    required this.color,
    required this.background,
  });

  final String label;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _SavedEmptyView extends StatelessWidget {
  const _SavedEmptyView({required this.onBackToFindJobs});

  final VoidCallback onBackToFindJobs;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FCFA),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFDCECE2)),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.bookmark_border_rounded,
            size: 46,
            color: CareNestColors.forest,
          ),
          const SizedBox(height: 14),
          const Text(
            'Chưa có bài đăng nào được lưu',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: CareNestColors.ink,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Khi bạn lưu bài đăng ở trang Tìm công việc, danh sách sẽ hiển thị tại đây.',
            textAlign: TextAlign.center,
            style: TextStyle(color: CareNestColors.muted, height: 1.5),
          ),
          const SizedBox(height: 18),
          FilledButton(
            onPressed: onBackToFindJobs,
            style: FilledButton.styleFrom(
              backgroundColor: CareNestColors.forest,
              foregroundColor: Colors.white,
            ),
            child: const Text('Quay lại tìm bài đăng'),
          ),
        ],
      ),
    );
  }
}

class _SavedErrorView extends StatelessWidget {
  const _SavedErrorView({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              size: 48,
              color: CareNestColors.danger,
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: CareNestColors.muted),
            ),
            const SizedBox(height: 16),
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

String _careTypeLabel(int type) => switch (type) {
  1 => 'Chăm sóc tại nhà',
  2 => 'Chăm sóc ban ngày',
  3 => 'Chăm sóc ban đêm',
  4 => 'Chăm sóc theo giờ',
  5 => 'Đồng hành bệnh viện',
  6 => 'Phục hồi chức năng',
  7 => 'Hỗ trợ sinh hoạt',
  8 => 'Chăm sóc sa sút trí tuệ',
  9 => 'Chăm sóc sau điều trị',
  10 => 'Khác',
  _ => 'Chăm sóc người cao tuổi',
};

String _rateTypeLabel(int type) => switch (type) {
  0 => 'Theo giờ',
  1 => 'Theo ngày',
  2 => 'Theo tuần',
  3 => 'Theo tháng',
  4 => 'Theo ca',
  5 => 'Thỏa thuận',
  _ => 'Theo ngày',
};

String _priceLabel(CareRequestItem item) {
  if (item.rateNegotiable && item.rateMin == null && item.rateMax == null) {
    return 'Thỏa thuận';
  }
  final suffix = item.rateType == null
      ? ''
      : '/${_rateTypeLabel(item.rateType!).replaceFirst('Theo ', '').toLowerCase()}';
  if (item.rateMin != null && item.rateMax != null) {
    return '${_money(item.rateMin!)} – ${_money(item.rateMax!)}$suffix';
  }
  if (item.rateMin != null) return 'Từ ${_money(item.rateMin!)}$suffix';
  if (item.rateMax != null) return 'Đến ${_money(item.rateMax!)}$suffix';
  return 'Thỏa thuận';
}

String _money(double value) {
  final digits = value.round().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('.');
    buffer.write(digits[i]);
  }
  return '${buffer.toString()} đ';
}

