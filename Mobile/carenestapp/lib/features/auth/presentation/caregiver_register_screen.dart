import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../home/data/profile_service.dart';
import '../../home/presentation/home_screen.dart';
import 'caregiver_experience_register_screen.dart';

class CaregiverRegisterScreen extends StatefulWidget {
  const CaregiverRegisterScreen({
    super.key,
    this.fullName,
    this.email,
    this.profileService,
  });

  final String? fullName;
  final String? email;
  final ProfileService? profileService;

  @override
  State<CaregiverRegisterScreen> createState() =>
      _CaregiverRegisterScreenState();
}

class _CaregiverRegisterScreenState extends State<CaregiverRegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  late final ProfileService _profileService;

  late final TextEditingController _fullNameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _dobController;
  late final TextEditingController _addressController;
  late final TextEditingController _cityController;
  late final TextEditingController _districtController;

  int? _selectedGender;
  DateTime? _selectedDate;
  XFile? _selectedImage;
  Uint8List? _imageBytes;
  String? _existingAvatarUrl;

  bool _isLoading = false;
  String? _errorMessage;

  static const _primaryGreen = Color(0xFF006A4E);
  static const _lightGreenBg = Color(0xFFE8F5E9);
  static const _borderColor = Color(0xFFD2E3DA);
  static const _inkColor = Color(0xFF19332E);
  static const _mutedColor = Color(0xFF687B76);
  static const _bgColor = Color(0xFFF4F8F5);

  List<Map<String, dynamic>> _locationTree = [];

  @override
  void initState() {
    super.initState();
    _fullNameController = TextEditingController(text: widget.fullName ?? '');
    _phoneController = TextEditingController();
    _dobController = TextEditingController();
    _addressController = TextEditingController();
    _cityController = TextEditingController();
    _districtController = TextEditingController();

    _profileService = widget.profileService ?? ProfileService();
    _loadExistingProfile();
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _phoneController.dispose();
    _dobController.dispose();
    _addressController.dispose();
    _cityController.dispose();
    _districtController.dispose();
    super.dispose();
  }

  Future<void> _loadExistingProfile() async {
    try {
      final profile = await _profileService.getProfile();
      if (!mounted) return;

      if (profile != null) {
        final firstName = (profile['firstName'] as String?)?.trim() ?? '';
        final lastName = (profile['lastName'] as String?)?.trim() ?? '';
        final combinedName = [
          lastName,
          firstName,
        ].where((s) => s.isNotEmpty).join(' ');

        if (combinedName.isNotEmpty &&
            _fullNameController.text.trim().isEmpty) {
          _fullNameController.text = combinedName;
        }
        if (profile['phoneNumber'] != null && _phoneController.text.isEmpty) {
          _phoneController.text = profile['phoneNumber'].toString();
        }
        if (profile['address'] != null && _addressController.text.isEmpty) {
          _addressController.text = profile['address'].toString();
        }
        if (profile['city'] != null && _cityController.text.isEmpty) {
          _cityController.text = profile['city'].toString();
        }
        if (profile['district'] != null && _districtController.text.isEmpty) {
          _districtController.text = profile['district'].toString();
        }
        if (profile['avatarUrl'] != null) {
          _existingAvatarUrl = profile['avatarUrl'].toString();
        }
        if (profile['gender'] != null && profile['gender'] is int) {
          _selectedGender = profile['gender'] as int;
        }
        if (profile['dateOfBirth'] != null) {
          try {
            final dobStr = profile['dateOfBirth'].toString();
            final parsed = DateTime.parse(dobStr);
            _selectedDate = parsed;
            _dobController.text =
                '${parsed.month.toString().padLeft(2, '0')}/${parsed.day.toString().padLeft(2, '0')}/${parsed.year}';
          } catch (_) {}
        }
      }
      _loadLocationTree();
      if (mounted) setState(() {});
    } catch (_) {}
  }

  Future<void> _loadLocationTree() async {
    try {
      final tree = await _profileService.getLocationTree();
      if (mounted && tree.isNotEmpty) {
        setState(() {
          _locationTree = tree;
        });
      }
    } catch (_) {}
  }

  void _showCityPicker() {
    if (_locationTree.isEmpty) return;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(ctx).size.height * 0.6,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Chọn Tỉnh / Thành phố',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: _inkColor,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 20),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const Divider(color: _borderColor),
              Expanded(
                child: ListView.builder(
                  itemCount: _locationTree.length,
                  itemBuilder: (c, idx) {
                    final item = _locationTree[idx];
                    final name = item['name'] as String? ?? '';
                    return ListTile(
                      title: Text(
                        name,
                        style: const TextStyle(fontSize: 15, color: _inkColor),
                      ),
                      onTap: () {
                        setState(() {
                          _cityController.text = name;
                          _districtController.clear();
                        });
                        Navigator.pop(ctx);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showDistrictPicker() {
    if (_locationTree.isEmpty) return;
    final selectedCity = _cityController.text.trim();
    final province = _locationTree.firstWhere(
      (p) => (p['name'] as String? ?? '').trim() == selectedCity,
      orElse: () => <String, dynamic>{},
    );

    final districts =
        (province['districts'] as List?)
            ?.map((e) => e as Map<String, dynamic>)
            .toList() ??
        [];

    if (districts.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Vui lòng chọn Tỉnh / Thành phố trước.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(ctx).size.height * 0.6,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Chọn Quận / Huyện / Phường',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: _inkColor,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 20),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const Divider(color: _borderColor),
              Expanded(
                child: ListView.builder(
                  itemCount: districts.length,
                  itemBuilder: (c, idx) {
                    final item = districts[idx];
                    final name = item['name'] as String? ?? '';
                    return ListTile(
                      title: Text(
                        name,
                        style: const TextStyle(fontSize: 15, color: _inkColor),
                      ),
                      onTap: () {
                        setState(() {
                          _districtController.text = name;
                        });
                        Navigator.pop(ctx);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _pickImage() async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 85,
      );

      if (picked != null) {
        final bytes = await picked.readAsBytes();
        if (bytes.length > 5 * 1024 * 1024) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Kích thước ảnh tối đa là 5MB.'),
              backgroundColor: Colors.redAccent,
            ),
          );
          return;
        }

        setState(() {
          _selectedImage = picked;
          _imageBytes = bytes;
          _errorMessage = null;
        });
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Không thể chọn ảnh: $e'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final initial =
        _selectedDate ?? DateTime(now.year - 25, now.month, now.day);

    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(now) ? initial : now,
      firstDate: DateTime(1930),
      lastDate: now,
      helpText: 'CHỌN NGÀY SINH',
      confirmText: 'CHỌN',
      cancelText: 'HỦY',
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: _primaryGreen,
              onPrimary: Colors.white,
              onSurface: _inkColor,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _selectedDate = picked;
        _dobController.text =
            '${picked.month.toString().padLeft(2, '0')}/${picked.day.toString().padLeft(2, '0')}/${picked.year}';
      });
    }
  }

  void _onSkip() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => HomeScreen(
          fullName: _fullNameController.text.trim().isNotEmpty
              ? _fullNameController.text.trim()
              : (widget.fullName ?? 'Hộ lý'),
          email: widget.email ?? '',
          role: 'Caregiver',
        ),
      ),
      (route) => false,
    );
  }

  Future<void> _onSubmit() async {
    if (!_formKey.currentState!.validate()) {
      setState(() {
        _errorMessage =
            'Vui lòng kiểm tra và điền đầy đủ các thông tin bắt buộc.';
      });
      return;
    }

    if (_selectedDate == null) {
      setState(() {
        _errorMessage = 'Vui lòng chọn ngày sinh.';
      });
      return;
    }

    if (_selectedGender == null) {
      setState(() {
        _errorMessage = 'Vui lòng chọn giới tính.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // 1. Tải ảnh đại diện nếu có chọn ảnh mới
      String? avatarUrl = _existingAvatarUrl;
      if (_selectedImage != null) {
        final uploadRes = await _profileService.uploadAvatar(_selectedImage!);
        if (uploadRes.success && uploadRes.avatarUrl != null) {
          avatarUrl = uploadRes.avatarUrl;
        } else if (!uploadRes.success) {
          setState(() {
            _isLoading = false;
            _errorMessage = uploadRes.message;
          });
          return;
        }
      }

      // 2. Tách họ và tên
      final fullName = _fullNameController.text.trim();
      final parts = fullName.split(RegExp(r'\s+'));
      String firstName;
      String lastName;
      if (parts.length == 1) {
        lastName = parts[0];
        firstName = parts[0];
      } else {
        firstName = parts.last;
        lastName = parts.sublist(0, parts.length - 1).join(' ');
      }

      // 3. Format DateOfBirth YYYY-MM-DD
      final dobStr =
          '${_selectedDate!.year}-${_selectedDate!.month.toString().padLeft(2, '0')}-${_selectedDate!.day.toString().padLeft(2, '0')}';

      // 4. Cập nhật thông tin cá nhân qua PUT /api/Profile
      final updateRes = await _profileService.updatePersonalInfo(
        firstName: firstName,
        lastName: lastName,
        phoneNumber: _phoneController.text.trim(),
        avatarUrl: avatarUrl,
        dateOfBirth: dobStr,
        gender: _selectedGender,
        address: _addressController.text.trim(),
        city: _cityController.text.trim(),
        district: _districtController.text.trim(),
      );

      if (!mounted) return;
      setState(() => _isLoading = false);

      if (updateRes.success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Cập nhật hồ sơ cơ bản thành công!'),
            backgroundColor: _primaryGreen,
          ),
        );

        // Sau khi lưu thành công hồ sơ cơ bản, chuyển sang màn "Kinh nghiệm và kỳ vọng công việc"
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => CaregiverExperienceRegisterScreen(
              fullName: fullName.isNotEmpty
                  ? fullName
                  : (widget.fullName ?? 'Hộ lý'),
              email: widget.email ?? '',
              profileService: _profileService,
            ),
          ),
        );
      } else {
        setState(() {
          _errorMessage = updateRes.message;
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
              constraints: const BoxConstraints(maxWidth: 820),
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
                      // Tag: KHỞI TẠO HỒ SƠ HỘ LÝ
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: _lightGreenBg,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text(
                          'KHỞI TẠO HỒ SƠ HỘ LÝ',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.8,
                            color: _primaryGreen,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Tiêu đề: Hoàn thiện hồ sơ cơ bản
                      const Text(
                        'Hoàn thiện hồ sơ cơ bản',
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          color: _inkColor,
                          height: 1.25,
                        ),
                      ),
                      const SizedBox(height: 10),

                      // Dòng diễn giải (đã chuẩn hóa Bảo mẫu -> Hộ lý, Phụ huynh -> Gia đình)
                      const Text(
                        'Đây là thông tin nền để hồ sơ hộ lý hiển thị rõ trong tìm kiếm và giúp gia đình đánh giá nhanh mức độ phù hợp.',
                        style: TextStyle(
                          fontSize: 14,
                          color: _mutedColor,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Box Thẻ: Thông tin cá nhân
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
                              'Thông tin cá nhân',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: _inkColor,
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Ảnh đại diện, ngày sinh và địa chỉ sẽ được dùng để hoàn thiện hồ sơ nghề nghiệp ở các bước tiếp theo.',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: _mutedColor,
                              ),
                            ),
                            const SizedBox(height: 20),

                            // Họ và tên *
                            _buildLabel('Họ và tên *'),
                            TextFormField(
                              controller: _fullNameController,
                              style: const TextStyle(
                                color: _inkColor,
                                fontSize: 14,
                              ),
                              decoration: _inputDecoration(
                                hint: 'Nhập họ và tên',
                              ),
                              validator: (val) {
                                if (val == null || val.trim().isEmpty) {
                                  return 'Họ và tên không được để trống.';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 18),

                            // Ảnh đại diện
                            _buildLabel('Ảnh đại diện'),
                            _buildImagePickerRow(),
                            const SizedBox(height: 6),
                            const Text(
                              'Nên dùng ảnh rõ mặt, đúng định dạng jpg, jpeg, png.',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: _mutedColor,
                              ),
                            ),
                            const SizedBox(height: 18),

                            // Số điện thoại & Ngày sinh (Hàng 2 cột)
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(child: _buildPhoneField()),
                                const SizedBox(width: 16),
                                Expanded(child: _buildDobField()),
                              ],
                            ),
                            const SizedBox(height: 18),

                            // Giới tính *
                            _buildLabel('Giới tính *'),
                            _buildGenderDropdown(),
                            const SizedBox(height: 18),

                            // Địa chỉ chi tiết
                            _buildLabel(
                              'Địa chỉ chi tiết (có thể nhập hoặc không)',
                            ),
                            TextFormField(
                              controller: _addressController,
                              style: const TextStyle(
                                color: _inkColor,
                                fontSize: 14,
                              ),
                              decoration: _inputDecoration(
                                hint: 'Số nhà, tên đường... (có thể bỏ trống)',
                              ),
                            ),
                            const SizedBox(height: 18),

                            // Tỉnh / Thành phố & Quận / Huyện / Phường (Hàng 2 cột)
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(child: _buildCityField()),
                                const SizedBox(width: 16),
                                Expanded(child: _buildDistrictField()),
                              ],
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

                      // Nút hành động: Bỏ qua (trái) & Tiếp tục (phải)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          OutlinedButton(
                            onPressed: _isLoading ? null : _onSkip,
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
                              'Bỏ qua',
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
                            child: _isLoading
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

  InputDecoration _inputDecoration({required String hint, Widget? suffixIcon}) {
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

  Widget _buildPhoneField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel('Số điện thoại'),
        TextFormField(
          controller: _phoneController,
          keyboardType: TextInputType.phone,
          style: const TextStyle(color: _inkColor, fontSize: 14),
          decoration: _inputDecoration(hint: '0332911777'),
        ),
        const SizedBox(height: 4),
        const Text(
          'Nhập 10 số, có thể bắt đầu bằng dấu +.',
          style: TextStyle(fontSize: 11.5, color: _mutedColor),
        ),
      ],
    );
  }

  Widget _buildDobField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel('Ngày sinh *'),
        InkWell(
          onTap: _pickDate,
          borderRadius: BorderRadius.circular(12),
          child: IgnorePointer(
            child: TextFormField(
              controller: _dobController,
              style: const TextStyle(color: _inkColor, fontSize: 14),
              decoration: _inputDecoration(
                hint: 'mm/dd/yyyy',
                suffixIcon: const Icon(
                  Icons.calendar_today_outlined,
                  size: 18,
                  color: _mutedColor,
                ),
              ),
              validator: (val) {
                if (_selectedDate == null) {
                  return 'Vui lòng chọn ngày sinh.';
                }
                return null;
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildGenderDropdown() {
    return DropdownButtonFormField<int>(
      value: _selectedGender,
      decoration: _inputDecoration(hint: 'Chọn giới tính'),
      icon: const Icon(Icons.keyboard_arrow_down_rounded, color: _mutedColor),
      items: const [
        DropdownMenuItem(
          value: 1,
          child: Text('Nam', style: TextStyle(color: _inkColor, fontSize: 14)),
        ),
        DropdownMenuItem(
          value: 2,
          child: Text('Nữ', style: TextStyle(color: _inkColor, fontSize: 14)),
        ),
        DropdownMenuItem(
          value: 0,
          child: Text('Khác', style: TextStyle(color: _inkColor, fontSize: 14)),
        ),
      ],
      onChanged: (val) {
        setState(() {
          _selectedGender = val;
        });
      },
      validator: (val) {
        if (val == null) {
          return 'Vui lòng chọn giới tính.';
        }
        return null;
      },
    );
  }

  Widget _buildCityField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel('Tỉnh / Thành phố *'),
        InkWell(
          onTap: _showCityPicker,
          borderRadius: BorderRadius.circular(12),
          child: IgnorePointer(
            child: TextFormField(
              controller: _cityController,
              style: const TextStyle(color: _inkColor, fontSize: 14),
              decoration: _inputDecoration(
                hint: 'Nhập hoặc chọn thành phố',
                suffixIcon: const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 20,
                  color: _mutedColor,
                ),
              ),
              validator: (val) {
                if (val == null || val.trim().isEmpty) {
                  return 'Vui lòng chọn Tỉnh / Thành phố.';
                }
                return null;
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDistrictField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel('Quận / Huyện / Phường *'),
        InkWell(
          onTap: _showDistrictPicker,
          borderRadius: BorderRadius.circular(12),
          child: IgnorePointer(
            child: TextFormField(
              controller: _districtController,
              style: const TextStyle(color: _inkColor, fontSize: 14),
              decoration: _inputDecoration(
                hint: 'Nhập hoặc chọn phường/xã',
                suffixIcon: const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 20,
                  color: _mutedColor,
                ),
              ),
              validator: (val) {
                if (val == null || val.trim().isEmpty) {
                  return 'Vui lòng chọn Quận / Huyện / Phường.';
                }
                return null;
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildImagePickerRow() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FBF9),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _borderColor),
      ),
      child: Row(
        children: [
          OutlinedButton(
            onPressed: _pickImage,
            style: OutlinedButton.styleFrom(
              minimumSize: Size.zero,
              side: const BorderSide(color: _borderColor),
              backgroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text(
              'Chọn ảnh',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: _inkColor,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              _selectedImage != null
                  ? _selectedImage!.name
                  : (_existingAvatarUrl != null &&
                            _existingAvatarUrl!.isNotEmpty
                        ? 'Đã có ảnh đại diện'
                        : 'Chưa chọn tệp'),
              style: TextStyle(
                fontSize: 13,
                color: _selectedImage != null ? _primaryGreen : _mutedColor,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          if (_imageBytes != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: Image.memory(
                _imageBytes!,
                width: 34,
                height: 34,
                fit: BoxFit.cover,
              ),
            )
          else if (_existingAvatarUrl != null && _existingAvatarUrl!.isNotEmpty)
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: Image.network(
                _existingAvatarUrl!,
                width: 34,
                height: 34,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) =>
                    const Icon(Icons.person, size: 24, color: _mutedColor),
              ),
            ),
        ],
      ),
    );
  }
}
