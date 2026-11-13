import 'package:flutter/material.dart';

import '../../home/data/profile_service.dart';
import 'caregiver_schedule_register_screen.dart';

/// Màn hình "Tạo hồ sơ của bạn" (Bước 3: Chọn kỹ năng) dành cho Role Hộ lý
class CaregiverSkillsRegisterScreen extends StatefulWidget {
  const CaregiverSkillsRegisterScreen({
    super.key,
    this.fullName,
    this.email,
    this.profileService,
  });

  final String? fullName;
  final String? email;
  final ProfileService? profileService;

  @override
  State<CaregiverSkillsRegisterScreen> createState() =>
      _CaregiverSkillsRegisterScreenState();
}

class _CaregiverSkillsRegisterScreenState
    extends State<CaregiverSkillsRegisterScreen> {
  late final ProfileService _profileService;

  List<Map<String, dynamic>> _skills = [];
  final Set<String> _selectedSkillIds = {};
  bool _isLoading = true;
  bool _isSubmitting = false;
  String? _errorMessage;

  static const _primaryGreen = Color(0xFF006A4E);
  static const _lightGreenBg = Color(0xFFE8F5E9);
  static const _borderColor = Color(0xFFD2E3DA);
  static const _inkColor = Color(0xFF19332E);
  static const _mutedColor = Color(0xFF687B76);
  static const _bgColor = Color(0xFFF4F8F5);

  /// Danh sách kỹ năng dự phòng chuẩn từ DB Seed CareNestDB nếu kết nối chưa có
  static const List<Map<String, dynamic>> _fallbackSkills = [
    {
      'skillId': '30000000-0000-0000-0000-000000000001',
      'skillName': 'Chăm sóc người cao tuổi',
      'category': 'ElderCare',
    },
    {
      'skillId': '30000000-0000-0000-0000-000000000002',
      'skillName': 'Hỗ trợ sinh hoạt hàng ngày',
      'category': 'ElderCare',
    },
    {
      'skillId': '30000000-0000-0000-0000-000000000003',
      'skillName': 'Nấu ăn dinh dưỡng',
      'category': 'Household',
    },
    {
      'skillId': '30000000-0000-0000-0000-000000000004',
      'skillName': 'Sơ cấp cứu cơ bản',
      'category': 'Safety',
    },
    {
      'skillId': '30000000-0000-0000-0000-000000000005',
      'skillName': 'Giao tiếp nhẹ nhàng',
      'category': 'Communication',
    },
    {
      'skillId': '30000000-0000-0000-0000-000000000006',
      'skillName': 'Hỗ trợ việc nhà nhẹ',
      'category': 'Household',
    },
  ];

  @override
  void initState() {
    super.initState();
    _profileService = widget.profileService ?? ProfileService();
    _loadSkills();
  }

  Future<void> _loadSkills() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final fetched = await _profileService.getSkills();
      if (!mounted) return;

      if (fetched.isNotEmpty) {
        setState(() {
          _skills = fetched;
          _isLoading = false;
        });
      } else {
        setState(() {
          _skills = _fallbackSkills;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _skills = _fallbackSkills;
        _isLoading = false;
      });
    }
  }

  void _toggleSkill(String skillId) {
    setState(() {
      if (_selectedSkillIds.contains(skillId)) {
        _selectedSkillIds.remove(skillId);
      } else {
        _selectedSkillIds.add(skillId);
      }
      _errorMessage = null;
    });
  }

  void _onBack() {
    Navigator.of(context).pop();
  }

  Future<void> _onSubmit() async {
    // Validate: Bắt buộc chọn ít nhất 1 kỹ năng theo yêu cầu
    if (_selectedSkillIds.isEmpty) {
      setState(() {
        _errorMessage = 'Vui lòng chọn ít nhất 1 kỹ năng.';
      });
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      final payload = _selectedSkillIds.map((id) {
        return {
          'skillId': id,
          'proficiencyLevel':
              2, // Mức mặc định: Trung bình (ProficiencyLevel.Intermediate)
        };
      }).toList();

      final res = await _profileService.updateCaregiverSkills(skills: payload);

      if (!mounted) return;
      setState(() => _isSubmitting = false);

      if (res.success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Cập nhật kỹ năng hộ lý thành công!'),
            backgroundColor: _primaryGreen,
          ),
        );

        // Sau khi lưu thành công kỹ năng, chuyển tiếp sang màn "Chọn lịch làm việc"
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => CaregiverScheduleRegisterScreen(
              fullName: widget.fullName,
              email: widget.email,
              profileService: _profileService,
            ),
          ),
        );
      } else {
        setState(() {
          _errorMessage = res.message;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _errorMessage = 'Đã xảy ra lỗi: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgColor,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 860),
              child: Container(
                padding: const EdgeInsets.all(32),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: _borderColor),
                  boxShadow: [
                    BoxShadow(
                      color: _primaryGreen.withValues(alpha: 0.06),
                      blurRadius: 30,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header: Tiêu đề + icon đóng
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Tạo hồ sơ của bạn',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: _inkColor,
                          ),
                        ),
                        IconButton(
                          onPressed: _onBack,
                          icon: const Icon(
                            Icons.close,
                            size: 20,
                            color: _mutedColor,
                          ),
                          splashRadius: 20,
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Icon minh họa nổi bật hình tròn CareNest
                    Center(
                      child: Container(
                        width: 72,
                        height: 72,
                        decoration: const BoxDecoration(
                          color: _lightGreenBg,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.auto_awesome,
                          color: _primaryGreen,
                          size: 36,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Badge pill: Bạn có những kỹ năng gì?
                    Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: _lightGreenBg,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text(
                          'Bạn có những kỹ năng gì?',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: _primaryGreen,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Dòng phụ đề: Chọn kỹ năng chính của bạn.
                    const Text(
                      'Chọn kỹ năng chính của bạn.',
                      style: TextStyle(fontSize: 14, color: _mutedColor),
                    ),
                    const SizedBox(height: 14),

                    // Khối Kỹ năng
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFAFCFA),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: _borderColor),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Kỹ năng',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: _inkColor,
                            ),
                          ),
                          const SizedBox(height: 16),

                          if (_isLoading)
                            const Center(
                              child: Padding(
                                padding: EdgeInsets.all(24.0),
                                child: CircularProgressIndicator(
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    _primaryGreen,
                                  ),
                                ),
                              ),
                            )
                          else if (_skills.isEmpty)
                            const Center(
                              child: Text(
                                'Không có danh sách kỹ năng.',
                                style: TextStyle(color: _mutedColor),
                              ),
                            )
                          else
                            _buildSkillsGrid(),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Thông báo lỗi nếu chưa chọn kỹ năng hoặc lỗi server
                    if (_errorMessage != null) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFDE8E8),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFF8B4B4)),
                        ),
                        child: Text(
                          _errorMessage!,
                          style: const TextStyle(
                            color: Color(0xFF9B1C1C),
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],

                    // 2 nút hành động: Quay lại (trái) & Tiếp theo (phải)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        OutlinedButton(
                          onPressed: _isSubmitting ? null : _onBack,
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 48),
                            side: const BorderSide(color: _borderColor),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 28,
                              vertical: 14,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            backgroundColor: Colors.white,
                          ),
                          child: const Text(
                            'Quay lại',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: _inkColor,
                            ),
                          ),
                        ),
                        ElevatedButton(
                          onPressed: _isSubmitting ? null : _onSubmit,
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size(0, 48),
                            backgroundColor: _primaryGreen,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 36,
                              vertical: 14,
                            ),
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: _isSubmitting
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      Colors.white,
                                    ),
                                  ),
                                )
                              : const Text(
                                  'Tiếp theo',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSkillsGrid() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 500;
        final count = _skills.length;

        if (isWide) {
          // Chia làm 2 cột cân đối như hình mẫu
          final half = (count / 2).ceil();
          final leftCol = _skills.sublist(0, half);
          final rightCol = _skills.sublist(half);

          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(children: leftCol.map(_buildSkillItem).toList()),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(children: rightCol.map(_buildSkillItem).toList()),
              ),
            ],
          );
        } else {
          return Column(children: _skills.map(_buildSkillItem).toList());
        }
      },
    );
  }

  Widget _buildSkillItem(Map<String, dynamic> item) {
    final skillId = (item['skillId'] ?? item['id'] ?? '').toString();
    final skillName = (item['skillName'] ?? item['name'] ?? '').toString();
    final isSelected = _selectedSkillIds.contains(skillId);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () => _toggleSkill(skillId),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? _lightGreenBg : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? _primaryGreen : _borderColor,
              width: isSelected ? 1.5 : 1.0,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isSelected ? _primaryGreen : Colors.white,
                  border: Border.all(
                    color: isSelected ? _primaryGreen : const Color(0xFFC4D5CD),
                    width: 1.5,
                  ),
                ),
                child: isSelected
                    ? const Icon(Icons.check, size: 14, color: Colors.white)
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  skillName,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: isSelected
                        ? FontWeight.w600
                        : FontWeight.normal,
                    color: isSelected ? _primaryGreen : _inkColor,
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
