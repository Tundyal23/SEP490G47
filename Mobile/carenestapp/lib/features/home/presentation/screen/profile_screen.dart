import 'package:flutter/material.dart';

import '../../data/profile_service.dart';
import '../../../auth/presentation/family_register_screen.dart';
import '../../../auth/presentation/caregiver_register_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    required this.fullName,
    required this.email,
    required this.role,
    this.profileService,
    this.initialProfileData,
    this.initialElders = const [],
    this.readOnly = false,
    this.onMessage,
  });

  final String fullName;
  final String email;
  final String role;
  final ProfileService? profileService;
  final Map<String, dynamic>? initialProfileData;
  final List<Map<String, dynamic>> initialElders;
  final bool readOnly;
  final Future<void> Function()? onMessage;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final ProfileService _profileService;
  bool _isLoading = true;
  String? _errorMessage;

  Map<String, dynamic>? _profileData;
  List<Map<String, dynamic>> _elders = [];
  bool _openingMessage = false;

  // Màu sắc chủ đạo chuẩn CareNest (Trắng - Xanh)
  static const Color _primaryGreen = Color(0xFF006A4E);
  static const Color _lightGreenBg = Color(0xFFE8F5E9);
  static const Color _bgColor = Color(0xFFF4F8F5);
  static const Color _borderColor = Color(0xFFE3ECE6);
  static const Color _inkColor = Color(0xFF1F2937);
  static const Color _mutedColor = Color(0xFF6B7280);

  bool get _isCaregiver => widget.role.toLowerCase() == 'caregiver';

  @override
  void initState() {
    super.initState();
    _profileService = widget.profileService ?? ProfileService();
    final initialProfile = widget.initialProfileData;
    if (initialProfile != null) {
      _profileData = Map<String, dynamic>.from(initialProfile);
      _elders = widget.initialElders
          .map((elder) => Map<String, dynamic>.from(elder))
          .toList(growable: false);
      _isLoading = false;
    } else {
      _fetchProfileData();
    }
  }

  Future<void> _fetchProfileData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final profile = await _profileService.getProfile();
      List<Map<String, dynamic>> elders = [];
      if (!_isCaregiver) {
        elders = await _profileService.getElders();
      }

      if (!mounted) return;
      setState(() {
        _profileData = profile;
        _elders = elders;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Không thể tải dữ liệu hồ sơ: $e';
      });
    }
  }

  // Tính tuổi từ DateOfBirth (nếu có)
  String _calculateAge(String? dobString) {
    if (dobString == null || dobString.isEmpty) return '';
    try {
      final dob = DateTime.parse(dobString);
      final now = DateTime.now();
      var age = now.year - dob.year;
      if (now.month < dob.month ||
          (now.month == dob.month && now.day < dob.day)) {
        age--;
      }
      return age > 0 ? '$age tuổi' : '';
    } catch (_) {
      return '';
    }
  }

  void _onEditProfile() async {
    if (_isCaregiver) {
      // Điều hướng sang màn hình cập nhật hồ sơ cơ bản của Hộ lý
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => CaregiverRegisterScreen(
            fullName: widget.fullName,
            email: widget.email,
            profileService: _profileService,
          ),
        ),
      );
    } else {
      // Điều hướng sang màn hình cập nhật hồ sơ cơ bản của Gia đình
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => FamilyRegisterScreen(
            fullName: widget.fullName,
            email: widget.email,
            profileService: _profileService,
          ),
        ),
      );
    }
    // Khi quay trở lại thì tải lại dữ liệu mới nhất
    _fetchProfileData();
  }

  Future<void> _onMessage() async {
    final callback = widget.onMessage;
    if (callback == null || _openingMessage) return;
    setState(() => _openingMessage = true);
    try {
      await callback();
    } finally {
      if (mounted) setState(() => _openingMessage = false);
    }
  }

  String _getCareLevelLabel(dynamic level) {
    if (level == null) return 'Cơ bản';
    final l = level is int ? level : int.tryParse(level.toString()) ?? 0;
    switch (l) {
      case 1:
        return 'Trung bình';
      case 2:
        return 'Nâng cao';
      case 3:
        return 'Đặc biệt';
      case 0:
      default:
        return 'Cơ bản';
    }
  }

  String _getEducationLevelLabel(dynamic level) {
    if (level == null) return 'Chưa cập nhật';
    final l = level is int ? level : int.tryParse(level.toString());
    switch (l) {
      case 0:
        return 'Trung học';
      case 1:
        return 'Cao đẳng';
      case 2:
        return 'Đại học';
      case 3:
        return 'Thạc sĩ';
      case 4:
        return 'Khác';
      default:
        return 'Chưa cập nhật';
    }
  }

  String _formatCurrency(num? amount) {
    if (amount == null) return '—';
    return amount.toInt().toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]}.',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgColor,
      appBar: AppBar(
        title: Text(
          widget.readOnly
              ? (_isCaregiver ? 'Hồ sơ người chăm sóc' : 'Thông tin gia đình')
              : (_isCaregiver ? 'Hồ sơ người chăm sóc' : 'Hồ sơ của tôi'),
          style: const TextStyle(
            color: _inkColor,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: _inkColor,
            size: 20,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: _borderColor, height: 1),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: _primaryGreen))
          : _errorMessage != null
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _errorMessage!,
                    style: const TextStyle(
                      color: Color(0xFFE02424),
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: _fetchProfileData,
                    child: const Text('Thử lại'),
                  ),
                ],
              ),
            )
          : RefreshIndicator(
              color: _primaryGreen,
              onRefresh: widget.readOnly ? () async {} : _fetchProfileData,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 24,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 820),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // 1. Thẻ Header Profile (Avatar, Tên, Badge Hộ lý/Gia đình, Tuổi/Thành phố, Nút Sửa)
                        _buildProfileHeaderCard(),
                        const SizedBox(height: 20),

                        // 2. Nội dung phân nhánh: Hộ lý vs Gia đình
                        if (_isCaregiver)
                          _buildCaregiverBody()
                        else
                          _buildFamilyBody(),
                      ],
                    ),
                  ),
                ),
              ),
            ),
    );
  }

  /// Thẻ Header Thông tin hồ sơ (Avatar + Tên + Badge + Tuổi/Thành phố + Nút Chỉnh sửa hồ sơ)
  Widget _buildProfileHeaderCard() {
    final firstName = _profileData?['firstName'] as String? ?? '';
    final lastName = _profileData?['lastName'] as String? ?? '';
    final displayFullName = (firstName.isNotEmpty || lastName.isNotEmpty)
        ? '$lastName $firstName'.trim()
        : widget.fullName;

    final avatarUrl = _profileData?['avatarUrl'] as String?;
    final city = _profileData?['city'] as String? ?? 'Chưa cập nhật thành phố';
    final profileAge = _profileData?['age'];
    final ageStr = profileAge == null
        ? _calculateAge(_profileData?['dateOfBirth'] as String?)
        : '$profileAge tuổi';

    final verificationStatus =
        _profileData?['verificationStatus'] as String? ??
        ((_profileData?['verificationStatusCode'] == 2)
            ? 'Đã xác minh'
            : 'Chưa xác minh');

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Avatar xem trước
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: const Color(0xFFF0FDF4),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _borderColor),
            ),
            clipBehavior: Clip.antiAlias,
            child: (avatarUrl != null && avatarUrl.isNotEmpty)
                ? Image.network(
                    avatarUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (ctx, err, stack) => const Icon(
                      Icons.person_rounded,
                      size: 42,
                      color: _mutedColor,
                    ),
                  )
                : const Icon(
                    Icons.person_rounded,
                    size: 42,
                    color: _mutedColor,
                  ),
          ),
          const SizedBox(width: 20),

          // Tên + Badge + Địa điểm / Trạng thái
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  displayFullName,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: _inkColor,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    // Badge vai trò: HỘ LÝ / GIA ĐÌNH
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: _lightGreenBg,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        _isCaregiver ? 'NGƯỜI CHĂM SÓC' : 'GIA ĐÌNH',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: _primaryGreen,
                        ),
                      ),
                    ),
                    if (_isCaregiver)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: verificationStatus == 'Đã xác minh'
                              ? const Color(0xFFDEF7EC)
                              : const Color(0xFFF3F4F6),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          verificationStatus,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: verificationStatus == 'Đã xác minh'
                                ? const Color(0xFF03543F)
                                : _mutedColor,
                          ),
                        ),
                      ),
                    Text(
                      ageStr.isNotEmpty ? '$city · $ageStr' : city,
                      style: const TextStyle(fontSize: 13, color: _mutedColor),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (!widget.readOnly) ...[
            const SizedBox(width: 16),
            InkWell(
              onTap: _onEditProfile,
              borderRadius: BorderRadius.circular(22),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: _primaryGreen,
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: [
                    BoxShadow(
                      color: _primaryGreen.withValues(alpha: 0.25),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const Text(
                  'Chỉnh sửa hồ sơ',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
            ),
          ] else if (_isCaregiver && widget.onMessage != null) ...[
            const SizedBox(width: 12),
            if (MediaQuery.sizeOf(context).width < 600)
              IconButton.filled(
                onPressed: _openingMessage ? null : _onMessage,
                style: IconButton.styleFrom(
                  backgroundColor: _primaryGreen,
                  foregroundColor: Colors.white,
                ),
                tooltip: 'Nhắn tin',
                icon: _openingMessage
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.chat_bubble_outline_rounded),
              )
            else
              FilledButton.icon(
                onPressed: _openingMessage ? null : _onMessage,
                style: FilledButton.styleFrom(
                  backgroundColor: _primaryGreen,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 13,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(22),
                  ),
                ),
                icon: _openingMessage
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.chat_bubble_outline_rounded, size: 18),
                label: const Text(
                  'Nhắn tin',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
          ],
        ],
      ),
    );
  }

  // ========================================================
  // BỘ PHẦN BODY DÀNH CHO ROLE HỘ LÝ (CAREGIVER)
  // ========================================================
  Widget _buildCaregiverBody() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Hai cột: Trái (Giới thiệu & Kỹ năng & Lịch làm việc) - Phải (Thông tin nghề nghiệp & Liên hệ)
        LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth > 650) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 6,
                    child: Column(
                      children: [
                        _buildCaregiverBioCard(),
                        const SizedBox(height: 20),
                        _buildCaregiverSkillsCard(),
                        const SizedBox(height: 20),
                        _buildCaregiverScheduleCard(),
                      ],
                    ),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    flex: 5,
                    child: Column(
                      children: [
                        _buildCaregiverJobDetailsCard(),
                        const SizedBox(height: 20),
                        _buildContactInfoCard(),
                      ],
                    ),
                  ),
                ],
              );
            } else {
              return Column(
                children: [
                  _buildCaregiverBioCard(),
                  const SizedBox(height: 20),
                  _buildCaregiverJobDetailsCard(),
                  const SizedBox(height: 20),
                  _buildCaregiverSkillsCard(),
                  const SizedBox(height: 20),
                  _buildCaregiverScheduleCard(),
                  const SizedBox(height: 20),
                  _buildContactInfoCard(),
                ],
              );
            }
          },
        ),
      ],
    );
  }

  /// Khung Giới thiệu bản thân của Hộ lý
  Widget _buildCaregiverBioCard() {
    final bio = _profileData?['bio'] as String?;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Giới thiệu bản thân',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: _inkColor,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            (bio != null && bio.trim().isNotEmpty)
                ? bio.trim()
                : widget.readOnly
                ? 'Người chăm sóc chưa cập nhật phần giới thiệu.'
                : 'Chưa có phần giới thiệu bản thân. Bấm "Chỉnh sửa hồ sơ" để cập nhật.',
            style: TextStyle(
              fontSize: 14,
              color: (bio != null && bio.trim().isNotEmpty)
                  ? _inkColor
                  : _mutedColor,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  /// Khung Thông tin nghề nghiệp và kỳ vọng công việc (Kinh nghiệm, Lương, Trình độ, Khoảng cách)
  Widget _buildCaregiverJobDetailsCard() {
    final exp = _profileData?['yearsOfExperience'];
    final edu = _getEducationLevelLabel(_profileData?['educationLevel']);
    final rateMin =
        _profileData?['expectedSalaryMin'] as num? ??
        _profileData?['expectedRateMin'] as num?;
    final rateMax =
        _profileData?['expectedSalaryMax'] as num? ??
        _profileData?['expectedRateMax'] as num?;
    final distance = _profileData?['maxTravelDistance'];

    String salaryRangeText = 'Chưa cập nhật';
    if (rateMin != null || rateMax != null) {
      salaryRangeText =
          '${_formatCurrency(rateMin)} - ${_formatCurrency(rateMax)} VND';
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Kỳ vọng công việc & Nghề nghiệp',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: _inkColor,
            ),
          ),
          const SizedBox(height: 14),

          _buildInfoItem(
            'KINH NGHIỆM',
            exp != null ? '$exp năm kinh nghiệm' : 'Chưa cập nhật',
          ),
          const SizedBox(height: 12),
          _buildInfoItem('TRÌNH ĐỘ HỌC VẤN', edu),
          const SizedBox(height: 12),
          _buildInfoItem('MỨC LƯƠNG MONG MUỐN', salaryRangeText),
          const SizedBox(height: 12),
          _buildInfoItem(
            'KHOẢNG CÁCH DI CHUYỂN TỐI ĐA',
            distance != null ? '$distance km' : 'Chưa cập nhật',
          ),
        ],
      ),
    );
  }

  /// Khung Danh sách Kỹ năng của Hộ lý
  Widget _buildCaregiverSkillsCard() {
    final rawSkills = _profileData?['skills'] as List?;
    final skills =
        rawSkills?.map((e) => e as Map<String, dynamic>).toList() ?? [];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              const Text(
                'Kỹ năng chăm sóc',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: _inkColor,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: _lightGreenBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${skills.length} kỹ năng',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: _primaryGreen,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (skills.isEmpty)
            const Text(
              'Chưa chọn kỹ năng nào.',
              style: TextStyle(fontSize: 13.5, color: _mutedColor),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: skills.map((s) {
                final name = s['skillName'] ?? s['name'] ?? 'Kỹ năng';
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0FDF4),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFBBEFCE)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.check_circle,
                        size: 14,
                        color: _primaryGreen,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        name.toString(),
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: _primaryGreen,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }

  /// Khung Lịch làm việc của Hộ lý
  Widget _buildCaregiverScheduleCard() {
    final rawAvailabilities = _profileData?['availabilities'] as List?;
    final availabilities =
        rawAvailabilities?.map((e) => e as Map<String, dynamic>).toList() ?? [];

    final activeCount = availabilities
        .where((e) => e['isAvailable'] == true)
        .length;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              const Text(
                'Lịch làm việc trong tuần',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: _inkColor,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: _lightGreenBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  activeCount > 0 ? '$activeCount ca đã chọn' : 'Lịch tuần',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: _primaryGreen,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            activeCount > 0
                ? 'Đã cấu hình $activeCount khung giờ sẵn sàng nhận ca chăm sóc.'
                : widget.readOnly
                ? 'Người chăm sóc chưa cập nhật lịch làm việc chi tiết.'
                : 'Chưa cấu hình lịch làm việc chi tiết. Bấm "Chỉnh sửa hồ sơ" để chọn lịch.',
            style: TextStyle(
              fontSize: 13.5,
              color: activeCount > 0 ? _inkColor : _mutedColor,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  // ========================================================
  // BỘ PHẦN BODY DÀNH CHO ROLE GIA ĐÌNH (FAMILY)
  // ========================================================
  Widget _buildFamilyBody() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Hai cột: Cột trái (Mô tả gia đình, Khu vực hoạt động) - Cột phải (Thông tin liên hệ)
        LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth > 650) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 6,
                    child: Column(
                      children: [
                        _buildFamilyDescriptionCard(),
                        const SizedBox(height: 20),
                        _buildActivityAreaCard(),
                      ],
                    ),
                  ),
                  const SizedBox(width: 20),
                  Expanded(flex: 5, child: _buildContactInfoCard()),
                ],
              );
            } else {
              return Column(
                children: [
                  _buildFamilyDescriptionCard(),
                  const SizedBox(height: 20),
                  _buildContactInfoCard(),
                  const SizedBox(height: 20),
                  _buildActivityAreaCard(),
                ],
              );
            }
          },
        ),
        const SizedBox(height: 20),

        // Danh sách người già cần chăm sóc
        _buildEldersCard(),
      ],
    );
  }

  /// Khung: Mô tả gia đình
  Widget _buildFamilyDescriptionCard() {
    final desc = _profileData?['familyDescription'] as String?;
    final numElders = _profileData?['numberOfElders'];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              const Text(
                'Mô tả gia đình',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: _inkColor,
                ),
              ),
              if (numElders != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: _lightGreenBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '$numElders người cần chăm sóc',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: _primaryGreen,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            (desc != null && desc.trim().isNotEmpty)
                ? desc.trim()
                : widget.readOnly
                ? 'Gia đình chưa cập nhật thông tin mô tả.'
                : 'Chưa có thông tin mô tả gia đình. Bấm "Chỉnh sửa hồ sơ" để cập nhật.',
            style: TextStyle(
              fontSize: 14,
              color: (desc != null && desc.trim().isNotEmpty)
                  ? _inkColor
                  : _mutedColor,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  /// Khung: Khu vực hoạt động
  Widget _buildActivityAreaCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Khu vực hoạt động',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: _inkColor,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            height: 160,
            decoration: BoxDecoration(
              color: const Color(0xFFF9FBFA),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _borderColor),
            ),
            alignment: Alignment.center,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.map_outlined,
                  size: 38,
                  color: _mutedColor.withValues(alpha: 0.5),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Khu vực hoạt động',
                  style: TextStyle(
                    fontSize: 13,
                    color: _mutedColor,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Khung: Thông tin liên hệ
  Widget _buildContactInfoCard() {
    final email = _profileData?['email'] as String? ?? widget.email;
    final phone = _profileData?['phoneNumber'] as String?;
    final address = _profileData?['address'] as String?;
    final ward = _profileData?['ward'] as String? ?? '';
    final district = _profileData?['district'] as String? ?? '';
    final city = _profileData?['city'] as String? ?? '';

    final areaList = [
      ward,
      district,
      city,
    ].where((e) => e.trim().isNotEmpty).toList();
    final areaString = areaList.isNotEmpty
        ? areaList.join(', ')
        : 'Chưa cập nhật';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Thông tin liên hệ',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: _inkColor,
            ),
          ),
          const SizedBox(height: 14),

          _buildInfoItem('EMAIL', email.isNotEmpty ? email : 'Chưa cập nhật'),
          const SizedBox(height: 12),
          _buildInfoItem(
            'ĐIỆN THOẠI',
            (phone != null && phone.isNotEmpty) ? phone : 'Chưa cập nhật',
          ),
          const SizedBox(height: 12),
          _buildInfoItem(
            'ĐỊA CHỈ',
            (address != null && address.isNotEmpty) ? address : 'Chưa cập nhật',
          ),
          const SizedBox(height: 12),
          _buildInfoItem('KHU VỰC', areaString),
        ],
      ),
    );
  }

  Widget _buildInfoItem(String title, String value) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FBFA),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
              color: _mutedColor,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: _inkColor,
            ),
          ),
        ],
      ),
    );
  }

  /// Khung: Danh sách người già cần chăm sóc (Role Gia đình)
  Widget _buildEldersCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Người già cần chăm sóc',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: _inkColor,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: _lightGreenBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${_elders.length} người',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: _primaryGreen,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_elders.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: Text(
                  'Chưa có thông tin người già cần chăm sóc.',
                  style: TextStyle(fontSize: 13.5, color: _mutedColor),
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _elders.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final elder = _elders[index];
                return _buildElderItem(elder, index + 1);
              },
            ),
        ],
      ),
    );
  }

  Widget _buildElderItem(Map<String, dynamic> elder, int index) {
    final careLevel = elder['elderCareLevel'];
    final characteristic = elder['characteristic'] as String?;
    final specialNeeds = elder['specialNeeds'] as String?;
    final notes = elder['notes'] as String?;

    final careLevelLabel = _getCareLevelLabel(careLevel);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FBFA),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: const BoxDecoration(
                  color: _lightGreenBg,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  '$index',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: _primaryGreen,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'Người cao tuổi #$index',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: _inkColor,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: _primaryGreen.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _primaryGreen.withValues(alpha: 0.2),
                  ),
                ),
                child: Text(
                  'Mức chăm sóc: $careLevelLabel',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.bold,
                    color: _primaryGreen,
                  ),
                ),
              ),
            ],
          ),
          if (characteristic != null && characteristic.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Text.rich(
              TextSpan(
                text: '• Đặc điểm: ',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: _inkColor,
                ),
                children: [
                  TextSpan(
                    text: characteristic.trim(),
                    style: const TextStyle(
                      fontWeight: FontWeight.normal,
                      color: _inkColor,
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (specialNeeds != null && specialNeeds.trim().isNotEmpty) ...[
            const SizedBox(height: 6),
            Text.rich(
              TextSpan(
                text: '• Nhu cầu đặc biệt: ',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: _inkColor,
                ),
                children: [
                  TextSpan(
                    text: specialNeeds.trim(),
                    style: const TextStyle(
                      fontWeight: FontWeight.normal,
                      color: _inkColor,
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (notes != null && notes.trim().isNotEmpty) ...[
            const SizedBox(height: 6),
            Text.rich(
              TextSpan(
                text: '• Ghi chú: ',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: _mutedColor,
                ),
                children: [
                  TextSpan(
                    text: notes.trim(),
                    style: const TextStyle(
                      fontWeight: FontWeight.normal,
                      color: _mutedColor,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
