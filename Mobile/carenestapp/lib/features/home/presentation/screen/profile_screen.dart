import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/maps/carto_basemap_config.dart';
import '../../../../core/network/session_store.dart';
import '../../data/profile_service.dart';
import '../../../auth/models/authenticated_user.dart';
import '../../../profile/data/profile_service.dart' as profile_data;
import '../../../profile/models/caregiver_onboarding.dart';
import '../../../profile/presentation/profile_edit_screen.dart';
import '../../../profile/presentation/elder_management_dialog.dart';
import '../../../reports/data/profile_report_service.dart';
import '../../../reports/presentation/profile_report_dialog.dart';
import '../../../../shared/widgets/carenest_account_trigger.dart';
import '../../../../shared/widgets/site_chrome.dart';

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
    this.showSiteChrome = true,
    this.onContact,
    this.onMessage,
    this.headerAction,
    this.reportService,
  });

  final String fullName;
  final String email;
  final String role;
  final ProfileService? profileService;
  final Map<String, dynamic>? initialProfileData;
  final List<Map<String, dynamic>> initialElders;
  final bool readOnly;
  final bool showSiteChrome;
  final Future<void> Function()? onContact;
  final Future<void> Function()? onMessage;
  final Widget? headerAction;
  final ProfileReportService? reportService;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final ProfileService _profileService;
  bool _isLoading = true;
  String? _errorMessage;

  Map<String, dynamic>? _profileData;
  List<Map<String, dynamic>> _elders = [];
  List<Map<String, dynamic>> _reviews = [];
  int _reviewPage = 0;
  int _reviewTotal = 0;
  bool _loadingMoreReviews = false;
  AuthenticatedUser? _viewer;

  // Màu sắc chủ đạo chuẩn CareNest (Trắng - Xanh)
  static const Color _primaryGreen = Color(0xFF006A4E);
  static const Color _lightGreenBg = Color(0xFFE8F5E9);
  static const Color _bgColor = Color(0xFFF4F8F5);
  static const Color _borderColor = Color(0xFFE3ECE6);
  static const Color _inkColor = Color(0xFF1F2937);
  static const Color _mutedColor = Color(0xFF6B7280);

  bool get _isCaregiver => widget.role.toLowerCase() == 'caregiver';

  String get _targetUserId =>
      (widget.initialProfileData?['userId'] ?? _profileData?['userId'])
          ?.toString()
          .trim() ??
      '';

  @override
  void initState() {
    super.initState();
    _profileService = widget.profileService ?? ProfileService();
    if (widget.readOnly) _restoreViewer();
    final initialProfile = widget.initialProfileData;
    if (initialProfile != null) {
      _profileData = Map<String, dynamic>.from(initialProfile);
      _elders =
          (widget.readOnly
                  ? const <Map<String, dynamic>>[]
                  : widget.initialElders)
              .map((elder) => Map<String, dynamic>.from(elder))
              .toList(growable: false);
      _isLoading = false;
      if (widget.readOnly) {
        _loadInitialPublicProfileDetails();
      }
    } else {
      _fetchProfileData();
    }
  }

  Future<void> _restoreViewer() async {
    final session = await SessionStore.read();
    final rawUser = session?['user'];
    if (rawUser is! Map || !mounted) return;
    setState(
      () => _viewer = AuthenticatedUser.fromJson(
        Map<String, dynamic>.from(rawUser),
      ),
    );
  }

  Future<void> _openProfileReport() async {
    final submitted = await showDialog<bool>(
      context: context,
      builder: (_) => ProfileReportDialog(
        targetUserId: _targetUserId,
        profileName: widget.fullName,
        service: widget.reportService ?? ProfileReportService(),
      ),
    );
    if (submitted == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Báo cáo hồ sơ đã được gửi thành công.')),
      );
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
      final reviews = _isCaregiver
          ? await _getCaregiverReviews(profile)
          : const <Map<String, dynamic>>[];

      if (!mounted) return;
      setState(() {
        _profileData = profile;
        _elders = elders;
        _reviews = reviews;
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

  Future<void> _loadInitialPublicProfileDetails() async {
    final initialProfile = _profileData;
    if (initialProfile == null) return;

    final userId = initialProfile['userId']?.toString() ?? '';
    if (userId.isEmpty) return;

    final publicProfile = await _profileService.getPublicProfile(userId);
    final profile = publicProfile ?? initialProfile;
    final reviews = _isCaregiver
        ? await _getCaregiverReviews(profile)
        : const <Map<String, dynamic>>[];

    if (!mounted) return;
    setState(() {
      _profileData = profile;
      _elders = publicProfile == null
          ? const []
          : (publicProfile['elders'] as List? ?? const [])
                .whereType<Map>()
                .map((elder) => Map<String, dynamic>.from(elder))
                .toList(growable: false);
      _reviews = reviews;
    });
  }

  Future<List<Map<String, dynamic>>> _getCaregiverReviews(
    Map<String, dynamic>? profile,
  ) async {
    final caregiverProfileId = profile?['caregiverProfileId']?.toString() ?? '';
    if (caregiverProfileId.isEmpty) return const [];

    final data = await _profileService.getCaregiverReviews(caregiverProfileId);
    if (data == null) return const [];

    _reviewPage = 1;
    _reviewTotal = (data['total'] as num?)?.toInt() ?? 0;

    final items = data['items'];
    return items is List
        ? items
              .whereType<Map>()
              .map((item) => Map<String, dynamic>.from(item))
              .toList(growable: false)
        : const [];
  }

  Future<void> _loadMoreCaregiverReviews() async {
    if (_loadingMoreReviews || _reviews.length >= _reviewTotal) return;
    final id = _profileData?['caregiverProfileId']?.toString() ?? '';
    if (id.isEmpty) return;
    setState(() => _loadingMoreReviews = true);
    try {
      final data = await _profileService.getCaregiverReviews(
        id,
        page: _reviewPage + 1,
      );
      if (!mounted || data == null) return;
      final items = (data['items'] as List? ?? const [])
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
      setState(() {
        _reviews.addAll(items);
        _reviewPage++;
        _reviewTotal = (data['total'] as num?)?.toInt() ?? _reviewTotal;
      });
    } finally {
      if (mounted) setState(() => _loadingMoreReviews = false);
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
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ProfileEditScreen(
          role: _isCaregiver ? 'Caregiver' : 'Family',
          singlePageEdit: true,
        ),
      ),
    );
    // Khi quay trở lại thì tải lại dữ liệu mới nhất
    _fetchProfileData();
  }

  Future<void> _openElderManager() => showElderManagementDialog(
    context,
    service: profile_data.ProfileService(),
    elders: _elders,
    familyDescription: () =>
        (_profileData?['familyDescription'] as String?)?.trim() ?? '',
    onChanged: (elders) {
      if (!mounted) return;
      setState(() {
        _elders = elders;
        _profileData?['numberOfElders'] = elders.length;
      });
    },
  );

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

  int _intValue(dynamic value) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  double? _doubleValue(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '');
  }

  String _verificationLabel(int status) => switch (status) {
    2 => 'Đã xác minh',
    1 => 'Đang chờ duyệt',
    3 => 'Cần bổ sung',
    _ => 'Chưa xác minh',
  };

  Color _verificationColor(int status) => switch (status) {
    2 => _primaryGreen,
    1 => const Color(0xFFB45309),
    3 => const Color(0xFFB91C1C),
    _ => _mutedColor,
  };

  String _formatReviewDate(dynamic value) {
    final parsed = DateTime.tryParse(value?.toString() ?? '');
    if (parsed == null) return '';
    return '${parsed.day.toString().padLeft(2, '0')}/${parsed.month.toString().padLeft(2, '0')}/${parsed.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgColor,
      appBar: widget.showSiteChrome
          ? PreferredSize(
              preferredSize: Size.fromHeight(
                CareNestSiteHeader.preferredHeight(context),
              ),
              child: CareNestSiteHeader(
                onBack: () => Navigator.of(context).pop(),
                trailing: const CareNestSessionAccountTrigger(),
              ),
            )
          : AppBar(
              backgroundColor: _bgColor,
              surfaceTintColor: _bgColor,
              title: const Text('Hồ sơ bị báo cáo'),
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 24, 20, 48),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1200),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildProfileHeaderCard(),
                              const SizedBox(height: 20),
                              if (_isCaregiver)
                                _buildCaregiverBody()
                              else
                                _buildFamilyBody(),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (widget.showSiteChrome) const CareNestSiteFooter(),
                  ],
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

    final verificationStatusCode = _intValue(
      _profileData?['verificationStatusCode'],
    );
    final verificationStatus = _verificationLabel(verificationStatusCode);
    final averageRating = _doubleValue(_profileData?['averageRating']);
    final totalReviews = _intValue(_profileData?['totalReviews']);

    final avatar = Container(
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
          : const Icon(Icons.person_rounded, size: 42, color: _mutedColor),
    );

    final profileDetails = Column(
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
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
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
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: verificationStatusCode == 2
                      ? const Color(0xFFDEF7EC)
                      : const Color(0xFFF3F4F6),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  verificationStatus,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: verificationStatusCode == 2
                        ? const Color(0xFF03543F)
                        : _mutedColor,
                  ),
                ),
              ),
            if (_isCaregiver && totalReviews > 0 && averageRating != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF7E8),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.star_rounded,
                      size: 14,
                      color: Color(0xFFF59E0B),
                    ),
                    const SizedBox(width: 3),
                    Text(
                      '${averageRating.toStringAsFixed(1)} ($totalReviews)',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF92400E),
                      ),
                    ),
                  ],
                ),
              ),
            Text(
              ageStr.isNotEmpty ? '$city · $ageStr' : city,
              style: const TextStyle(fontSize: 13, color: _mutedColor),
            ),
          ],
        ),
      ],
    );

    final editButton = FilledButton(
      onPressed: _onEditProfile,
      child: const Text('Chỉnh sửa hồ sơ'),
    );
    final contactButton = FilledButton.icon(
      onPressed: widget.onContact,
      icon: const Icon(Icons.send_rounded, size: 18),
      label: const Text('Gửi yêu cầu liên hệ'),
    );
    final messageButton = FilledButton.icon(
      onPressed: widget.onMessage,
      icon: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
      label: const Text('Nhắn tin'),
    );
    final actionButton =
        widget.headerAction ??
        (widget.readOnly
            ? (widget.onMessage != null ? messageButton : contactButton)
            : editButton);
    final showAction =
        !widget.readOnly ||
        widget.onContact != null ||
        widget.onMessage != null ||
        widget.headerAction != null;
    final viewer = _viewer;
    final showReportAction =
        widget.readOnly &&
        _targetUserId.isNotEmpty &&
        viewer != null &&
        viewer.id.isNotEmpty &&
        viewer.id != _targetUserId &&
        (viewer.hasRole('family') || viewer.hasRole('caregiver'));

    Widget actionArea({required bool compact}) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: compact
          ? CrossAxisAlignment.stretch
          : CrossAxisAlignment.end,
      children: [
        if (showAction) actionButton,
        if (showReportAction) ...[
          if (showAction) const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _openProfileReport,
            icon: const Icon(Icons.flag_outlined, size: 18),
            label: const Text('Báo cáo hồ sơ'),
          ),
        ],
      ],
    );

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
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isCompact = constraints.maxWidth < 600;
          if (isCompact) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    avatar,
                    const SizedBox(width: 16),
                    Expanded(child: profileDetails),
                  ],
                ),
                if (showAction || showReportAction) ...[
                  const SizedBox(height: 20),
                  actionArea(compact: true),
                ],
              ],
            );
          }

          return Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              avatar,
              const SizedBox(width: 20),
              Expanded(child: profileDetails),
              if (showAction || showReportAction) ...[
                const SizedBox(width: 16),
                actionArea(compact: false),
              ],
            ],
          );
        },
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
                        _buildCaregiverVerificationCard(),
                        const SizedBox(height: 20),
                        _buildCaregiverJobDetailsCard(),
                        const SizedBox(height: 20),
                        _buildCaregiverCertificatesCard(),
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
                  _buildCaregiverVerificationCard(),
                  const SizedBox(height: 20),
                  _buildCaregiverJobDetailsCard(),
                  const SizedBox(height: 20),
                  _buildCaregiverCertificatesCard(),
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
        const SizedBox(height: 20),
        _buildCaregiverReviewsCard(),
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

  Widget _buildCaregiverVerificationCard() {
    final identityStatus = _intValue(_profileData?['verificationStatusCode']);
    final hasHealthCertificate = _profileData?['hasHealthCertificate'] == true;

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
            'Xác minh & an toàn',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: _inkColor,
            ),
          ),
          const SizedBox(height: 14),
          _buildVerificationRow(
            icon: Icons.verified_user_outlined,
            title: 'Danh tính',
            status: identityStatus,
          ),
          const SizedBox(height: 10),
          _buildVerificationRow(
            icon: Icons.health_and_safety_outlined,
            title: 'Giấy khám sức khỏe',
            status: hasHealthCertificate ? 2 : 0,
          ),
        ],
      ),
    );
  }

  Widget _buildVerificationRow({
    required IconData icon,
    required String title,
    required int status,
  }) {
    final color = _verificationColor(status);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: _inkColor,
              ),
            ),
          ),
          Text(
            _verificationLabel(status),
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCaregiverCertificatesCard() {
    final rawCertificates = _profileData?['certificates'];
    final certificates = rawCertificates is List
        ? rawCertificates
              .whereType<Map>()
              .map((item) => Map<String, dynamic>.from(item))
              .toList(growable: false)
        : const <Map<String, dynamic>>[];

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
                'Chứng chỉ & bằng cấp',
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
                  '${certificates.length} chứng chỉ',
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
          if (certificates.isEmpty)
            const Text(
              'Chưa có chứng chỉ hoặc bằng cấp được cập nhật.',
              style: TextStyle(fontSize: 13.5, color: _mutedColor, height: 1.4),
            )
          else
            ...certificates.map(_buildCertificateItem),
        ],
      ),
    );
  }

  Widget _buildCertificateItem(Map<String, dynamic> certificate) {
    final status = _intValue(certificate['verificationStatus']);
    final organization = certificate['issuingOrganization']?.toString().trim();
    final color = _verificationColor(status);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FBFA),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _borderColor),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.workspace_premium_outlined, color: color, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  certificate['name']?.toString().trim().isNotEmpty == true
                      ? certificate['name'].toString().trim()
                      : 'Chứng chỉ chuyên môn',
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: _inkColor,
                  ),
                ),
                if (organization != null && organization.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    'Cấp bởi: $organization',
                    style: const TextStyle(fontSize: 12, color: _mutedColor),
                  ),
                ],
                const SizedBox(height: 6),
                Text(
                  _verificationLabel(status),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCaregiverReviewsCard() {
    final averageRating = _doubleValue(_profileData?['averageRating']);
    final totalReviews = _intValue(_profileData?['totalReviews']);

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
            spacing: 12,
            runSpacing: 8,
            children: [
              const Text(
                'Đánh giá từ gia đình',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: _inkColor,
                ),
              ),
              if (totalReviews > 0 && averageRating != null)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.star_rounded,
                      size: 19,
                      color: Color(0xFFF59E0B),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${averageRating.toStringAsFixed(1)} · $totalReviews đánh giá',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: _inkColor,
                      ),
                    ),
                  ],
                )
              else
                const Text(
                  'Chưa có đánh giá',
                  style: TextStyle(fontSize: 12.5, color: _mutedColor),
                ),
            ],
          ),
          const SizedBox(height: 14),
          if (_reviews.isEmpty)
            const Text(
              'Người chăm sóc chưa nhận được đánh giá nào từ gia đình.',
              style: TextStyle(fontSize: 13.5, color: _mutedColor),
            )
          else
            ..._reviews.map(_buildReviewItem),
          if (_reviews.length < _reviewTotal)
            Center(
              child: TextButton(
                onPressed: _loadingMoreReviews
                    ? null
                    : _loadMoreCaregiverReviews,
                child: Text(
                  _loadingMoreReviews ? 'Đang tải...' : 'Xem thêm nhận xét',
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildReviewItem(Map<String, dynamic> review) {
    final rating = _intValue(review['rating']).clamp(0, 5);
    final comment = review['comment']?.toString().trim() ?? '';
    final createdAt = _formatReviewDate(review['createdAt']);
    final reviewerName = review['reviewerName']?.toString().trim();

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FBFA),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: _lightGreenBg,
                child: Text(
                  reviewerName != null && reviewerName.isNotEmpty
                      ? reviewerName.substring(0, 1).toUpperCase()
                      : 'G',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: _primaryGreen,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  reviewerName?.isNotEmpty == true ? reviewerName! : 'Gia đình',
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: _inkColor,
                  ),
                ),
              ),
              for (var index = 1; index <= 5; index++)
                Icon(
                  Icons.star_rounded,
                  size: 16,
                  color: index <= rating
                      ? const Color(0xFFF59E0B)
                      : const Color(0xFFE5E7EB),
                ),
            ],
          ),
          if (comment.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              comment,
              style: const TextStyle(
                fontSize: 13.5,
                color: _inkColor,
                height: 1.45,
              ),
            ),
          ],
          if (createdAt.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              createdAt,
              style: const TextStyle(fontSize: 11, color: _mutedColor),
            ),
          ],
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
    final selectedSlots = <(int, int)>{};
    for (final availability in availabilities) {
      final day = availability['dayOfWeek'];
      final slot = availability['timeSlot'];
      if (availability['isAvailable'] == true &&
          day is num &&
          slot is num &&
          day >= 0 &&
          day <= 6 &&
          slot >= 0 &&
          slot <= 3) {
        selectedSlots.add((day.toInt(), slot.toInt()));
      }
    }
    final activeCount = selectedSlots.length;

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
          if (activeCount > 0) ...[
            const SizedBox(height: 18),
            _buildCaregiverAvailabilityGrid(selectedSlots),
          ],
        ],
      ),
    );
  }

  Widget _buildCaregiverAvailabilityGrid(Set<(int, int)> selectedSlots) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 520;
        final labelWidth = compact ? 46.0 : 88.0;
        final dayWidth =
            ((constraints.maxWidth - labelWidth) /
                    WeeklyAvailability.days.length)
                .clamp(compact ? 32.0 : 40.0, compact ? 46.0 : 58.0)
                .toDouble();
        final cellHeight = compact ? 34.0 : 42.0;

        Widget headerCell(String label) => SizedBox(
          width: dayWidth,
          height: 32,
          child: Center(
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: _mutedColor,
              ),
            ),
          ),
        );

        Widget scheduleCell(int day, int slot) {
          final isSelected = selectedSlots.contains((day, slot));
          return Semantics(
            label:
                '${WeeklyAvailability.dayLabels[WeeklyAvailability.days.indexOf(day)]}, ${WeeklyAvailability.slotLabels[slot]}',
            selected: isSelected,
            child: Tooltip(
              message: isSelected ? 'Sẵn sàng nhận việc' : 'Chưa chọn',
              child: Container(
                width: dayWidth - 4,
                height: cellHeight - 4,
                margin: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: isSelected ? _primaryGreen : const Color(0xFFF7FAF8),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isSelected ? _primaryGreen : _borderColor,
                  ),
                ),
                child: isSelected
                    ? const Icon(
                        Icons.check_rounded,
                        size: 17,
                        color: Colors.white,
                      )
                    : null,
              ),
            ),
          );
        }

        return Column(
          children: [
            Row(
              children: [
                SizedBox(width: labelWidth),
                for (final label in WeeklyAvailability.dayLabels)
                  headerCell(label),
              ],
            ),
            for (
              var slot = 0;
              slot < WeeklyAvailability.slotLabels.length;
              slot++
            )
              Row(
                children: [
                  SizedBox(
                    width: labelWidth,
                    height: cellHeight,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        WeeklyAvailability.slotLabels[slot],
                        style: TextStyle(
                          fontSize: compact ? 10 : 11,
                          fontWeight: FontWeight.w600,
                          color: _inkColor,
                        ),
                      ),
                    ),
                  ),
                  for (final day in WeeklyAvailability.days)
                    SizedBox(
                      width: dayWidth,
                      height: cellHeight,
                      child: Center(child: scheduleCell(day, slot)),
                    ),
                ],
              ),
          ],
        );
      },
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

  /// Khung: Vị trí gia đình
  Widget _buildActivityAreaCard() {
    final latitude = (_profileData?['latitude'] as num?)?.toDouble();
    final longitude = (_profileData?['longitude'] as num?)?.toDouble();
    final hasLocation =
        latitude != null &&
        longitude != null &&
        latitude >= -90 &&
        latitude <= 90 &&
        longitude >= -180 &&
        longitude <= 180 &&
        (latitude != 0 || longitude != 0);
    final address = [
      _profileData?['address'],
      _profileData?['ward'],
      _profileData?['district'],
      _profileData?['city'],
    ].whereType<String>().where((part) => part.trim().isNotEmpty).join(', ');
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
            'Vị trí gia đình',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: _inkColor,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            height: 210,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: const Color(0xFFF9FBFA),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _borderColor),
            ),
            alignment: Alignment.center,
            child: hasLocation
                ? FlutterMap(
                    key: ValueKey('${_targetUserId}_${latitude}_$longitude'),
                    options: MapOptions(
                      initialCenter: LatLng(latitude, longitude),
                      initialZoom: 14,
                      interactionOptions: const InteractionOptions(
                        flags: InteractiveFlag.pinchZoom | InteractiveFlag.drag,
                      ),
                    ),
                    children: [
                      TileLayer(
                        urlTemplate: CartoBasemapConfig.positronTileUrl,
                        userAgentPackageName: 'vn.carenest.app',
                        maxNativeZoom: 20,
                      ),
                      MarkerLayer(
                        markers: [
                          Marker(
                            point: LatLng(latitude, longitude),
                            width: 44,
                            height: 44,
                            child: const Icon(
                              Icons.location_pin,
                              color: _primaryGreen,
                              size: 42,
                            ),
                          ),
                        ],
                      ),
                    ],
                  )
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.map_outlined,
                        size: 38,
                        color: _mutedColor.withValues(alpha: 0.5),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Gia đình chưa cập nhật vị trí trên bản đồ',
                        style: TextStyle(
                          fontSize: 13,
                          color: _mutedColor,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
          ),
          if (address.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              address,
              style: const TextStyle(fontSize: 13, color: _inkColor),
            ),
          ],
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
    final declaredElderCount = _intValue(_profileData?['numberOfElders']);
    final displayElderCount = _elders.isNotEmpty
        ? _elders.length
        : declaredElderCount;
    final hideElderDetails =
        widget.readOnly && _elders.isEmpty && declaredElderCount > 0;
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
          LayoutBuilder(
            builder: (context, constraints) {
              final title = const Text(
                'Người già cần chăm sóc',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: _inkColor,
                ),
              );
              final actions = Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (!widget.readOnly)
                    OutlinedButton.icon(
                      onPressed: _openElderManager,
                      icon: const Icon(
                        Icons.manage_accounts_outlined,
                        size: 18,
                      ),
                      label: const Text('Quản lý người cao tuổi'),
                    ),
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
                      '$displayElderCount người',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: _primaryGreen,
                      ),
                    ),
                  ),
                ],
              );

              if (constraints.maxWidth < 520) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [title, const SizedBox(height: 12), actions],
                );
              }

              return Row(
                children: [
                  Expanded(child: title),
                  const SizedBox(width: 12),
                  actions,
                ],
              );
            },
          ),
          const SizedBox(height: 16),
          if (_elders.isEmpty)
            Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: Text(
                  hideElderDetails
                      ? 'Gia đình có $declaredElderCount người cao tuổi cần chăm sóc. Chi tiết được ẩn để bảo vệ riêng tư.'
                      : 'Chưa có thông tin người già cần chăm sóc.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 13.5, color: _mutedColor),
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
          LayoutBuilder(
            builder: (context, constraints) {
              final indexBadge = Container(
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
              );
              final title = Text(
                'Người cao tuổi #$index',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: _inkColor,
                ),
              );
              final careLevelBadge = Container(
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
              );

              if (constraints.maxWidth < 460) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        indexBadge,
                        const SizedBox(width: 10),
                        Expanded(child: title),
                      ],
                    ),
                    const SizedBox(height: 10),
                    careLevelBadge,
                  ],
                );
              }

              return Row(
                children: [
                  indexBadge,
                  const SizedBox(width: 10),
                  Expanded(child: title),
                  const SizedBox(width: 10),
                  careLevelBadge,
                ],
              );
            },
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
