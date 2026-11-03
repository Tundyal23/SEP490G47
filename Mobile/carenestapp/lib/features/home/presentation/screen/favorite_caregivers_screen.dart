import 'package:flutter/material.dart';

import '../../../caregivers/presentation/caregiver_discovery_page.dart';
import '../../data/profile_service.dart';

class FavoriteCaregiversScreen extends StatefulWidget {
  final ProfileService? profileService;
  final String title;

  const FavoriteCaregiversScreen({
    super.key,
    this.profileService,
    this.title = 'Người chăm sóc yêu thích',
  });

  @override
  State<FavoriteCaregiversScreen> createState() => _FavoriteCaregiversScreenState();
}

class _FavoriteCaregiversScreenState extends State<FavoriteCaregiversScreen> {
  late final ProfileService _profileService;

  bool _isLoading = true;
  List<Map<String, dynamic>> _favorites = [];
  int _totalCount = 0;

  bool get _isHoLy => widget.title.contains('Hộ lý');
  String get _roleTerm => _isHoLy ? 'hộ lý' : 'người chăm sóc';
  String get _bannerTitle =>
      _isHoLy ? 'Danh sách hộ lý yêu thích' : 'Danh sách người chăm sóc yêu thích';
  String get _countTitle =>
      _isHoLy ? 'TỔNG HỘ LÝ YÊU THÍCH' : 'TỔNG NGƯỜI CHĂM SÓC YÊU THÍCH';

  void _navigateToFindCaregivers() {
    bool foundCaregiversRoute = false;
    Navigator.of(context).popUntil((route) {
      final name = route.settings.name;
      if (name != null && name.startsWith('/caregivers')) {
        foundCaregiversRoute = true;
        return true;
      }
      return route.isFirst;
    });

    if (!foundCaregiversRoute) {
      try {
        Navigator.of(context).pushNamed('/caregivers');
      } catch (_) {
        Navigator.of(context).push(
          MaterialPageRoute(
            settings: const RouteSettings(name: '/caregivers'),
            builder: (_) => const CaregiverDiscoveryPage(),
          ),
        );
      }
    }
  }

  String _formatCurrency(num value) {
    final intVal = value.round();
    final str = intVal.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(str[i]);
    }
    return buffer.toString();
  }

  @override
  void initState() {
    super.initState();
    _profileService = widget.profileService ?? ProfileService();
    _loadFavorites();
  }

  Future<void> _loadFavorites() async {
    setState(() => _isLoading = true);

    try {
      final res = await _profileService.getFavoriteCaregivers(page: 1, pageSize: 50);
      if (mounted) {
        setState(() {
          _favorites = res.items;
          _totalCount = res.totalCount;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _handleToggleFavorite(Map<String, dynamic> caregiver) async {
    final caregiverId = caregiver['id']?.toString();
    if (caregiverId == null || caregiverId.isEmpty) return;

    final name = caregiver['fullName']?.toString() ?? (_isHoLy ? 'Hộ lý' : 'Người chăm sóc');

    // Xóa tạm thời trên UI trước để tương tác nhanh nhạy
    setState(() {
      _favorites.removeWhere((item) => item['id']?.toString() == caregiverId);
      _totalCount = _favorites.length;
    });

    final success = await _profileService.toggleFavoriteCaregiver(caregiverId);
    if (!success) {
      // Nếu API trả về không thành công hoặc lỗi, tải lại danh sách
      _loadFavorites();
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Đã bỏ yêu thích $_roleTerm $name.'),
            duration: const Duration(seconds: 2),
            backgroundColor: const Color(0xFF006A4E),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    const primaryGreen = Color(0xFF006A4E);

    return Scaffold(
      backgroundColor: const Color(0xFFF4F8F5), // Nền trắng xanh CareNest mist
      appBar: AppBar(
        title: Text(
          widget.title,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 18,
            color: Color(0xFF1F2937),
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0.5,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF1F2937), size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: primaryGreen),
            tooltip: 'Tải lại',
            onPressed: _loadFavorites,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(primaryGreen),
              ),
            )
          : RefreshIndicator(
              color: primaryGreen,
              onRefresh: _loadFavorites,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 860),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Banner header: "Danh sách người chăm sóc yêu thích" + nút "Quay lại tìm người chăm sóc"
                          _buildHeaderBanner(),
                          const SizedBox(height: 16),

                          // Khối thống kê: "TỔNG NGƯỜI CHĂM SÓC YÊU THÍCH"
                          _buildCountCard(),
                          const SizedBox(height: 16),

                          // Nội dung danh sách: Trống (Empty) hoặc Thẻ danh sách Người chăm sóc
                          if (_favorites.isEmpty)
                            _buildEmptyState()
                          else
                            ..._favorites.map(_buildCaregiverCard),

                          const SizedBox(height: 32),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
    );
  }

  /// Banner giới thiệu chuẩn tông trắng - xanh CareNest kèm nút "Quay lại tìm người chăm sóc"
  Widget _buildHeaderBanner() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE3ECE6), width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A006A4E),
            blurRadius: 12,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth > 480;

          final textSection = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Eyebrow tag
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F5E9),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'KHU VỰC GIA ĐÌNH',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.8,
                    color: Color(0xFF006A4E),
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // Title
              Text(
                _bannerTitle,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1F2937),
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 8),

              // Subtitle
              Text(
                'Quản lý các hồ sơ $_roleTerm bạn đã tìm và bỏ lưu để liên hệ nhanh hơn khi cần.',
                style: const TextStyle(
                  fontSize: 13.5,
                  height: 1.45,
                  color: Color(0xFF6B7280),
                ),
              ),
            ],
          );

          final backButton = _PillBackButton(
            label: 'Quay lại tìm người chăm sóc',
            onTap: _navigateToFindCaregivers,
          );

          if (isWide) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(child: textSection),
                const SizedBox(width: 20),
                backButton,
              ],
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              textSection,
              const SizedBox(height: 16),
              backButton,
            ],
          );
        },
      ),
    );
  }

  /// Khối đếm "TỔNG NGƯỜI CHĂM SÓC YÊU THÍCH" theo tông trắng - xám nhẹ chuẩn mẫu
  Widget _buildCountCard() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAF9),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE3ECE6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _countTitle,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.8,
              color: Color(0xFF6B7280),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '$_totalCount',
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1F2937),
            ),
          ),
        ],
      ),
    );
  }

  /// Khung rỗng khi chưa có Người chăm sóc yêu thích nào (theo tông trắng - xanh)
  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE3ECE6)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Biểu tượng trái tim viền xanh lá chuẩn CareNest
          const Icon(
            Icons.favorite_border_rounded,
            size: 44,
            color: Color(0xFF006A4E),
          ),
          const SizedBox(height: 16),
          Text(
            'Bạn chưa yêu thích $_roleTerm nào',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1F2937),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Khi bạn tìm $_roleTerm, danh sách yêu thích sẽ hiển thị tại đây.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13,
              color: Color(0xFF6B7280),
            ),
          ),
        ],
      ),
    );
  }

  /// Thẻ thông tin Hộ lý khi có dữ liệu từ Database & Backend
  Widget _buildCaregiverCard(Map<String, dynamic> item) {
    final name = item['fullName']?.toString() ?? 'Hộ lý';
    final avatarUrl = item['avatarUrl']?.toString();
    final bio = item['bio']?.toString() ?? '';
    final city = item['city']?.toString() ?? '';
    final district = item['district']?.toString() ?? '';
    final yearsOfExperience = item['yearsOfExperience'];
    final averageRating = item['averageRating'];
    final verificationStatus = item['verificationStatus'];
    final isVerified = verificationStatus == 2;
    final salaryMin = (item['expectedSalaryMin'] is num) ? (item['expectedSalaryMin'] as num).toDouble() : null;
    final salaryMax = (item['expectedSalaryMax'] is num) ? (item['expectedSalaryMax'] as num).toDouble() : null;

    final locationParts = [district, city].where((s) => s.trim().isNotEmpty).join(', ');

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE3ECE6)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A006A4E),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header thẻ: Avatar, Tên, Địa chỉ và Nút Bỏ yêu thích
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Avatar
              CircleAvatar(
                radius: 26,
                backgroundColor: const Color(0xFFE8F5E9),
                backgroundImage: avatarUrl != null && avatarUrl.isNotEmpty
                    ? NetworkImage(avatarUrl)
                    : null,
                child: (avatarUrl == null || avatarUrl.isEmpty)
                    ? Text(
                        name.isNotEmpty ? name[0].toUpperCase() : 'C',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF006A4E),
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: 14),

              // Tên & Vị trí
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1F2937),
                      ),
                    ),
                    if (locationParts.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          const Icon(Icons.location_on_outlined, size: 14, color: Color(0xFF006A4E)),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              locationParts,
                              style: const TextStyle(fontSize: 12.5, color: Color(0xFF6B7280)),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),

              // Nút Trái tim đỏ (Bỏ yêu thích)
              IconButton(
                icon: const Icon(Icons.favorite_rounded, color: Color(0xFFE11D48), size: 24),
                tooltip: 'Bỏ lưu $_roleTerm',
                onPressed: () => _handleToggleFavorite(item),
              ),
            ],
          ),

          // Giới thiệu / Bio
          if (bio.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              bio,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                height: 1.4,
                color: Color(0xFF4B5563),
              ),
            ),
          ],
          const SizedBox(height: 14),

          // Metadata Chips: Kinh nghiệm, Đánh giá, Xác minh
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              if (yearsOfExperience != null && yearsOfExperience > 0)
                _buildTagChip(Icons.work_outline_rounded, '$yearsOfExperience năm KN'),
              if (averageRating != null && averageRating > 0)
                _buildTagChip(Icons.star_rounded, '$averageRating ⭐', iconColor: const Color(0xFFD97706)),
              if (isVerified)
                _buildTagChip(Icons.verified_rounded, 'Đã xác minh', textColor: const Color(0xFF006A4E), iconColor: const Color(0xFF006A4E), bgColor: const Color(0xFFE8F5E9)),
              if (salaryMin != null || salaryMax != null)
                _buildTagChip(
                  Icons.payments_outlined,
                  (salaryMin != null && salaryMax != null)
                      ? '${_formatCurrency(salaryMin)} - ${_formatCurrency(salaryMax)} đ/giờ'
                      : '${_formatCurrency(salaryMin ?? salaryMax!)} đ/giờ',
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTagChip(
    IconData icon,
    String label, {
    Color textColor = const Color(0xFF4B5563),
    Color iconColor = const Color(0xFF006A4E),
    Color bgColor = const Color(0xFFF4F8F5),
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE3ECE6), width: 0.8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: iconColor),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _PillBackButton extends StatefulWidget {
  final VoidCallback onTap;
  final String label;

  const _PillBackButton({
    required this.onTap,
    required this.label,
  });

  @override
  State<_PillBackButton> createState() => _PillBackButtonState();
}

class _PillBackButtonState extends State<_PillBackButton> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      cursor: SystemMouseCursors.click,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          color: _isHovered ? const Color(0xFFF9FAFB) : Colors.white,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: _isHovered ? const Color(0xFF006A4E) : const Color(0xFFD1D5DB),
            width: 1.2,
          ),
          boxShadow: _isHovered
              ? const [
                  BoxShadow(
                    color: Color(0x0F006A4E),
                    blurRadius: 8,
                    offset: Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: widget.onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 11),
              child: Text(
                widget.label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: _isHovered ? const Color(0xFF006A4E) : const Color(0xFF374151),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

