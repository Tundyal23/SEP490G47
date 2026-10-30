import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../home/data/profile_service.dart';
import 'caregiver_skills_register_screen.dart';

/// Màn hình "Bước 2: Kinh nghiệm và kỳ vọng công việc" dành cho Role Hộ lý
class CaregiverExperienceRegisterScreen extends StatefulWidget {
  const CaregiverExperienceRegisterScreen({
    super.key,
    this.fullName,
    this.email,
    this.profileService,
  });

  final String? fullName;
  final String? email;
  final ProfileService? profileService;

  @override
  State<CaregiverExperienceRegisterScreen> createState() =>
      _CaregiverExperienceRegisterScreenState();
}

class _CaregiverExperienceRegisterScreenState
    extends State<CaregiverExperienceRegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  late final ProfileService _profileService;

  final TextEditingController _bioController = TextEditingController();
  final TextEditingController _experienceController =
      TextEditingController(text: '0');
  final TextEditingController _salaryMinController = TextEditingController();
  final TextEditingController _salaryMaxController = TextEditingController();
  final TextEditingController _maxDistanceController =
      TextEditingController(text: '10');

  int? _selectedEducationLevel;
  bool _isLoading = false;
  String? _errorMessage;

  static const _primaryGreen = Color(0xFF006A4E);
  static const _lightGreenBg = Color(0xFFE8F5E9);
  static const _borderColor = Color(0xFFD2E3DA);
  static const _inkColor = Color(0xFF19332E);
  static const _mutedColor = Color(0xFF687B76);
  static const _bgColor = Color(0xFFF4F8F5);

  /// Trình độ học vấn theo Enum EducationLevel trong Backend & Database
  /// 0: Trung học (HighSchool), 1: Cao đẳng (College), 2: Đại học (Bachelor), 3: Thạc sĩ (Master), 4: Khác (Other)
  static const List<Map<String, dynamic>> _educationOptions = [
    {'value': 0, 'label': 'Trung học'},
    {'value': 1, 'label': 'Cao đẳng'},
    {'value': 2, 'label': 'Đại học'},
    {'value': 3, 'label': 'Thạc sĩ'},
    {'value': 4, 'label': 'Khác'},
  ];

  @override
  void initState() {
    super.initState();
    _profileService = widget.profileService ?? ProfileService();
    _loadExistingProfile();
  }

  @override
  void dispose() {
    _bioController.dispose();
    _experienceController.dispose();
    _salaryMinController.dispose();
    _salaryMaxController.dispose();
    _maxDistanceController.dispose();
    super.dispose();
  }

  Future<void> _loadExistingProfile() async {
    final profile = await _profileService.getProfile();
    if (profile != null && mounted) {
      setState(() {
        if (profile['bio'] != null &&
            (profile['bio'] as String).trim().isNotEmpty) {
          _bioController.text = profile['bio'] as String;
        }
        if (profile['yearsOfExperience'] != null) {
          _experienceController.text =
              profile['yearsOfExperience'].toString();
        }
        if (profile['educationLevel'] != null) {
          _selectedEducationLevel = profile['educationLevel'] as int?;
        }
        if (profile['expectedRateMin'] != null) {
          _salaryMinController.text = _formatCurrencyNumber(
            (profile['expectedRateMin'] as num).toDouble(),
          );
        }
        if (profile['expectedRateMax'] != null) {
          _salaryMaxController.text = _formatCurrencyNumber(
            (profile['expectedRateMax'] as num).toDouble(),
          );
        }
        if (profile['maxTravelDistance'] != null) {
          _maxDistanceController.text =
              profile['maxTravelDistance'].toString();
        }
      });
    }
  }

  String _formatCurrencyNumber(double val) {
    return val.toInt().toString().replaceAllMapped(
          RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (Match m) => '${m[1]}.',
        );
  }

  double? _parseCurrency(String text) {
    final clean = text.replaceAll('.', '').replaceAll(',', '').trim();
    return double.tryParse(clean);
  }

  void _formatCurrencyInput(TextEditingController controller) {
    final text = controller.text.replaceAll('.', '').replaceAll(',', '').trim();
    if (text.isEmpty) return;
    final val = double.tryParse(text);
    if (val != null) {
      final formatted = _formatCurrencyNumber(val);
      controller.value = TextEditingValue(
        text: formatted,
        selection: TextSelection.collapsed(offset: formatted.length),
      );
    }
  }

  void _stepExperience(int delta) {
    final cur = int.tryParse(_experienceController.text.trim()) ?? 0;
    final next = (cur + delta).clamp(0, 80);
    setState(() {
      _experienceController.text = next.toString();
    });
  }

  void _stepDistance(int delta) {
    final cur = int.tryParse(_maxDistanceController.text.trim()) ?? 0;
    final next = (cur + delta).clamp(0, 1000);
    setState(() {
      _maxDistanceController.text = next.toString();
    });
  }

  void _onBack() {
    Navigator.of(context).pop();
  }

  Future<void> _onSubmit() async {
    if (!_formKey.currentState!.validate()) {
      setState(() {
        _errorMessage = 'Vui lòng kiểm tra và hoàn thành các trường hợp lệ.';
      });
      return;
    }

    final minSalary = _parseCurrency(_salaryMinController.text);
    final maxSalary = _parseCurrency(_salaryMaxController.text);

    // Validate mức lương theo chuẩn Backend RateValidationRules: 8.000.000 - 50.000.000 VND
    if (minSalary != null && (minSalary < 8000000 || minSalary > 50000000)) {
      setState(() {
        _errorMessage = 'Lương từ phải trong khoảng 8.000.000 đến 50.000.000 VND.';
      });
      return;
    }

    if (maxSalary != null && (maxSalary < 8000000 || maxSalary > 50000000)) {
      setState(() {
        _errorMessage = 'Lương đến phải trong khoảng 8.000.000 đến 50.000.000 VND.';
      });
      return;
    }

    if (minSalary != null && maxSalary != null && minSalary > maxSalary) {
      setState(() {
        _errorMessage = 'Lương từ không được lớn hơn Lương đến.';
      });
      return;
    }

    final yearsExp = int.tryParse(_experienceController.text.trim());
    if (yearsExp != null && (yearsExp < 0 || yearsExp > 80)) {
      setState(() {
        _errorMessage = 'Số năm kinh nghiệm phải trong khoảng 0-80 năm.';
      });
      return;
    }

    final distance = int.tryParse(_maxDistanceController.text.trim());
    if (distance != null && (distance < 0 || distance > 1000)) {
      setState(() {
        _errorMessage = 'Khoảng cách di chuyển tối đa phải trong khoảng 0-1000 km.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final res = await _profileService.updateCaregiverProfile(
        bio: _bioController.text.trim(),
        yearsOfExperience: yearsExp,
        educationLevel: _selectedEducationLevel,
        expectedRateMin: minSalary,
        expectedRateMax: maxSalary,
        maxTravelDistance: distance,
      );

      if (!mounted) return;
      setState(() => _isLoading = false);

      if (res.success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Lưu thông tin kinh nghiệm và kỳ vọng thành công!'),
            backgroundColor: _primaryGreen,
          ),
        );

        // Sau khi hoàn thành bước 2, chuyển tiếp sang màn "Tạo hồ sơ của bạn" (chọn kỹ năng)
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => CaregiverSkillsRegisterScreen(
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
        _isLoading = false;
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
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Badge: HỒ SƠ HỘ LÝ (thay cho HỒ SƠ BẢO MẪU)
                      Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: _lightGreenBg,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Text(
                            'HỒ SƠ HỘ LÝ',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.8,
                              color: _primaryGreen,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Tiêu đề: Bước 2: Kinh nghiệm và kỳ vọng công việc
                      const Center(
                        child: Text(
                          'Bước 2: Kinh nghiệm và kỳ vọng công việc',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: _inkColor,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                      const SizedBox(height: 8),

                      // Dấu gạch chân cách điệu tone CareNest
                      Center(
                        child: Container(
                          width: 44,
                          height: 3,
                          decoration: BoxDecoration(
                            color: _primaryGreen,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Khối Form bao quanh các trường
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
                            // Giới thiệu bản thân
                            _buildLabel('Giới thiệu bản thân'),
                            TextFormField(
                              controller: _bioController,
                              maxLines: 4,
                              maxLength: 2000,
                              style: const TextStyle(
                                color: _inkColor,
                                fontSize: 14,
                              ),
                              decoration: _inputDecoration(
                                hint: 'Chia sẻ ngắn gọn về bạn...',
                              ),
                            ),
                            const SizedBox(height: 18),

                            // Hàng: Số năm kinh nghiệm (có +/-) & Trình độ học vấn (Dropdown)
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: _buildStepperField(
                                    label: 'Số năm kinh nghiệm',
                                    controller: _experienceController,
                                    onDecrease: () => _stepExperience(-1),
                                    onIncrease: () => _stepExperience(1),
                                    hint: '0',
                                    validator: (val) {
                                      if (val == null || val.trim().isEmpty) {
                                        return 'Nhập số năm kinh nghiệm';
                                      }
                                      final n = int.tryParse(val.trim());
                                      if (n == null || n < 0 || n > 80) {
                                        return 'Từ 0 - 80 năm';
                                      }
                                      return null;
                                    },
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: _buildEducationDropdown(),
                                ),
                              ],
                            ),
                            const SizedBox(height: 18),

                            // Hàng: Lương từ & Đến (kèm đơn vị VND)
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: _buildSalaryField(
                                    label: 'Lương từ',
                                    controller: _salaryMinController,
                                    hint: '8.000.000',
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: _buildSalaryField(
                                    label: 'Đến',
                                    controller: _salaryMaxController,
                                    hint: '50.000.000',
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Lương hợp lệ từ 8.000.000 đến 50.000.000 VND.',
                              style: TextStyle(
                                fontSize: 12,
                                color: _mutedColor,
                              ),
                            ),
                            const SizedBox(height: 18),

                            // Khoảng cách di chuyển tối đa (km) (có +/-)
                            _buildStepperField(
                              label: 'Khoảng cách di chuyển tối đa (km)',
                              controller: _maxDistanceController,
                              onDecrease: () => _stepDistance(-5),
                              onIncrease: () => _stepDistance(5),
                              hint: '10',
                              validator: (val) {
                                if (val == null || val.trim().isEmpty) {
                                  return 'Nhập khoảng cách di chuyển';
                                }
                                final n = int.tryParse(val.trim());
                                if (n == null || n < 0 || n > 1000) {
                                  return 'Từ 0 - 1000 km';
                                }
                                return null;
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Thông báo lỗi nếu có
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

                      // Nút hành động: Quay lại (trái) & Tiếp tục (phải)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          OutlinedButton(
                            onPressed: _isLoading ? null : _onBack,
                            style: OutlinedButton.styleFrom(
                              minimumSize: Size.zero,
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
                            onPressed: _isLoading ? null : _onSubmit,
                            style: ElevatedButton.styleFrom(
                              minimumSize: Size.zero,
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
                            child: _isLoading
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      valueColor:
                                          AlwaysStoppedAnimation<Color>(Colors.white),
                                    ),
                                  )
                                : const Text(
                                    'Tiếp tục',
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
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: _inkColor,
        ),
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String hint,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Color(0xFF9EABA7), fontSize: 13),
      filled: true,
      fillColor: Colors.white,
      suffixIcon: suffixIcon,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _borderColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _borderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _primaryGreen, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.redAccent),
      ),
    );
  }

  Widget _buildStepperField({
    required String label,
    required TextEditingController controller,
    required VoidCallback onDecrease,
    required VoidCallback onIncrease,
    required String hint,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel(label),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _borderColor),
          ),
          child: Row(
            children: [
              IconButton(
                onPressed: onDecrease,
                icon: const Icon(Icons.remove, size: 18, color: _inkColor),
                splashRadius: 20,
              ),
              Expanded(
                child: TextFormField(
                  controller: controller,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: _inkColor,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(vertical: 10),
                  ),
                  validator: validator,
                ),
              ),
              IconButton(
                onPressed: onIncrease,
                icon: const Icon(Icons.add, size: 18, color: _inkColor),
                splashRadius: 20,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildEducationDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel('Trình độ học vấn'),
        DropdownButtonFormField<int>(
          initialValue: _selectedEducationLevel,
          isExpanded: true,
          decoration: _inputDecoration(hint: '-- Chọn trình độ học vấn --'),
          icon: const Icon(
            Icons.keyboard_arrow_down_rounded,
            color: _mutedColor,
          ),
          items: _educationOptions.map((opt) {
            return DropdownMenuItem<int>(
              value: opt['value'] as int,
              child: Text(
                opt['label'] as String,
                style: const TextStyle(color: _inkColor, fontSize: 14),
              ),
            );
          }).toList(),
          onChanged: (val) {
            setState(() {
              _selectedEducationLevel = val;
            });
          },
        ),
      ],
    );
  }

  Widget _buildSalaryField({
    required String label,
    required TextEditingController controller,
    required String hint,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel(label),
        TextFormField(
          controller: controller,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
          ],
          style: const TextStyle(
            color: _inkColor,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
          onChanged: (_) => _formatCurrencyInput(controller),
          decoration: _inputDecoration(
            hint: hint,
            suffixIcon: const Padding(
              padding: EdgeInsets.only(right: 14, top: 12),
              child: Text(
                'VND',
                style: TextStyle(
                  color: _mutedColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
