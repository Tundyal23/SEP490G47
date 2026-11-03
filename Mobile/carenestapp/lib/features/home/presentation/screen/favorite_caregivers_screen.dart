import 'package:flutter/material.dart';

import '../../data/profile_service.dart';

class FavoriteCaregiversScreen extends StatefulWidget {
  final ProfileService? profileService;

  const FavoriteCaregiversScreen({
    super.key,
    this.profileService,
  });

  @override
  State<FavoriteCaregiversScreen> createState() => _FavoriteCaregiversScreenState();
}

class _FavoriteCaregiversScreenState extends State<FavoriteCaregiversScreen> {
  late final ProfileService _profileService;

  bool _isLoading = true;
  List<Map<String, dynamic>> _favorites = [];
  int _totalCount = 0;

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

    final name = caregiver['fullName']?.toString() ?? 'Hộ lý';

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
            content: Text('Đã bỏ yêu thích hộ lý $name.'),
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
        title: const Text(
          'Hộ lý yêu thích',
          style: TextStyle(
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
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Banner header: "Danh sách hộ lý yêu thích"
                    _buildHeaderBanner(),
                    const SizedBox(height: 16),

                    // Khối thống kê: "TỔNG HỘ LÝ YÊU THÍCH"
                    _buildCountCard(),
                    const SizedBox(height: 16),

                    // Nội dung danh sách: Trống (Empty) hoặc Thẻ danh sách Hộ lý
                    if (_favorites.isEmpty)
                      _buildEmptyState()
                    else
                      ..._favorites.map(_buildCaregiverCard),

                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
    );
  }

  /// Banner giới thiệu chuẩn tông trắng - xanh CareNest
  Widget _buildHeaderBanner() {
    return Container(
      padding: const EdgeInsets.all(20),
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
      child: Column(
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
          const Text(
            'Danh sách hộ lý yêu thích',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1F2937),
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 8),

          // Subtitle
          const Text(
            'Quản lý các hồ sơ hộ lý bạn đã tìm và bỏ lưu để liên hệ nhanh hơn khi cần.',
            style: TextStyle(
              fontSize: 13.5,
              height: 1.45,
              color: Color(0xFF6B7280),
            ),
          ),
        ],
      ),
    );
  }

  /// Khối đếm "TỔNG HỘ LÝ YÊU THÍCH" theo tông trắng - xanh
  Widget _buildCountCard() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE3ECE6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'TỔNG HỘ LÝ YÊU THÍCH',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.8,
              color: Color(0xFF006A4E),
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

  /// Khung rỗng khi chưa có Hộ lý yêu thích nào (theo tông trắng - xanh)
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
        children: const [
          // Biểu tượng trái tim viền xanh lá chuẩn CareNest
          Icon(
            Icons.favorite_border_rounded,
            size: 44,
            color: Color(0xFF006A4E),
          ),
          SizedBox(height: 16),
          Text(
            'Bạn chưa yêu thích hộ lý nào',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1F2937),
            ),
          ),
          SizedBox(height: 6),
          Text(
            'Khi bạn tìm hộ lý, danh sách yêu thích sẽ hiển thị tại đây.',
            textAlign: TextAlign.center,
            style: TextStyle(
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
                tooltip: 'Bỏ lưu hộ lý',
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
