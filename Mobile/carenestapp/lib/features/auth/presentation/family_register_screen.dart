import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../home/data/profile_service.dart';
import '../../home/presentation/home_screen.dart';
import 'family_elders_register_screen.dart';

class FamilyRegisterScreen extends StatefulWidget {
  const FamilyRegisterScreen({
    super.key,
    this.fullName,
    this.email,
    this.profileService,
  });

  final String? fullName;
  final String? email;
  final ProfileService? profileService;

  @override
  State<FamilyRegisterScreen> createState() => _FamilyRegisterScreenState();
}

class _FamilyRegisterScreenState extends State<FamilyRegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  late final ProfileService _profileService;

  late final TextEditingController _fullNameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _dobController;
  late final TextEditingController _addressController;
  late final TextEditingController _cityController;
  late final TextEditingController _districtController;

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
        final combinedName = [lastName, firstName].where((s) => s.isNotEmpty).join(' ');

        if (combinedName.isNotEmpty && _fullNameController.text.trim().isEmpty) {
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

  List<Map<String, dynamic>> _locationTree = [];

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

    final districts = (province['districts'] as List?)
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
    final initial = _selectedDate ?? DateTime(now.year - 30, now.month, now.day);

    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(now) ? initial : now,
      firstDate: DateTime(1920),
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
              : (widget.fullName ?? 'Gia đình'),
          email: widget.email ?? '',
          role: 'Family',
        ),
      ),
      (route) => false,
    );
  }

  Future<void> _onSubmit() async {
    if (!_formKey.currentState!.validate()) {
      setState(() {
        _errorMessage = 'Vui lòng kiểm tra và điền đầy đủ các thông tin bắt buộc.';
      });
      return;
    }

    if (_selectedDate == null) {
      setState(() {
        _errorMessage = 'Vui lòng chọn ngày sinh.';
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

      // 4. Cập nhật hồ sơ thông qua API
      final updateRes = await _profileService.updatePersonalInfo(
        firstName: firstName,
        lastName: lastName,
        phoneNumber: _phoneController.text.trim(),
        avatarUrl: avatarUrl,
        dateOfBirth: dobStr,
        address: _addressController.text.trim(),
        city: _cityController.text.trim(),
        district: _districtController.text.trim(),
      );

      if (!mounted) return;
      setState(() => _isLoading = false);

      if (updateRes.success) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => FamilyEldersRegisterScreen(
              fullName: fullName.isNotEmpty
                  ? fullName
                  : (widget.fullName ?? 'Gia đình'),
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
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 28,
                      offset: const Offset(0, 10),
                    ),
                  ],
                  border: Border.all(color: _borderColor),
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Badge: ĐĂNG KÝ GIA ĐÌNH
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
                          'ĐĂNG KÝ GIA ĐÌNH',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.8,
                            color: _primaryGreen,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Tiêu đề: Thông tin cơ bản
                      const Text(
                        'Thông tin cơ bản',
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          color: _inkColor,
                          height: 1.25,
                        ),
                      ),
                      const SizedBox(height: 8),

                      // Mô tả
                      const Text(
                        'Đây là thông tin nền để hệ thống gợi ý hộ lý phù hợp và hiển thị khu vực của bạn chính xác hơn trong các luồng tìm kiếm.',
                        style: TextStyle(
                          fontSize: 14,
                          height: 1.5,
                          color: _mutedColor,
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Banner thông báo lỗi nếu có
                      if (_errorMessage != null) ...[
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFDE8E8),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: const Color(0xFFF8B4B4)),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.error_outline_rounded,
                                color: Color(0xFFE02424),
                                size: 20,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  _errorMessage!,
                                  style: const TextStyle(
                                    color: Color(0xFF9B1C1C),
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                      ],

                      // Khung Thông Tin Cá Nhân
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: _borderColor),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Thông Tin Cá Nhân',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: _inkColor,
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Ảnh đại diện, Họ tên và địa chỉ cơ bản sẽ được dùng cho hồ sơ gia đình sau khi nhập thông tin hồ sơ hoàn tất',
                              style: TextStyle(
                                fontSize: 13,
                                color: _mutedColor,
                              ),
                            ),
                            const SizedBox(height: 20),

                            // 1. Họ và tên *
                            _buildFieldLabel('Họ và tên', isRequired: true),
                            const SizedBox(height: 8),
                            TextFormField(
                              controller: _fullNameController,
                              style: const TextStyle(
                                fontSize: 15,
                                color: _inkColor,
                              ),
                              decoration: _inputDecoration(
                                hintText: 'Nhập họ và tên',
                              ),
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'Họ và tên là bắt buộc.';
                                }
                                if (value.trim().length > 100) {
                                  return 'Họ và tên không được vượt quá 100 ký tự.';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 18),

                            // 2 Hàng: Số điện thoại & Ngày sinh *
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      _buildFieldLabel('Số điện thoại', isRequired: false),
                                      const SizedBox(height: 8),
                                      TextFormField(
                                        controller: _phoneController,
                                        keyboardType: TextInputType.phone,
                                        style: const TextStyle(
                                          fontSize: 15,
                                          color: _inkColor,
                                        ),
                                        decoration: _inputDecoration(
                                          hintText: 'Ví dụ: 0332911683',
                                        ),
                                        validator: (value) {
                                          if (value == null || value.trim().isEmpty) {
                                            return null; // Không bắt buộc
                                          }
                                          final phone = value.trim();
                                          final regex = RegExp(r'^0\d{9}$');
                                          if (!regex.hasMatch(phone)) {
                                            return 'Số điện thoại phải đúng 10 số (bắt đầu bằng 0).';
                                          }
                                          return null;
                                        },
                                      ),
                                      const SizedBox(height: 4),
                                      const Text(
                                        'Nhập đúng 10 số.',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: _mutedColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      _buildFieldLabel('Ngày sinh', isRequired: true),
                                      const SizedBox(height: 8),
                                      TextFormField(
                                        controller: _dobController,
                                        readOnly: true,
                                        onTap: _pickDate,
                                        style: const TextStyle(
                                          fontSize: 15,
                                          color: _inkColor,
                                        ),
                                        decoration: _inputDecoration(
                                          hintText: 'mm/dd/yyyy',
                                          suffixIcon: const Icon(
                                            Icons.calendar_today_outlined,
                                            color: _mutedColor,
                                            size: 20,
                                          ),
                                        ),
                                        validator: (value) {
                                          if (value == null || value.trim().isEmpty) {
                                            return 'Ngày sinh là bắt buộc.';
                                          }
                                          return null;
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 20),

                            // 3. Ảnh đại diện
                            _buildFieldLabel('Ảnh đại diện', isRequired: false),
                            const SizedBox(height: 8),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF9FBFA),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: _borderColor),
                              ),
                              child: Row(
                                children: [
                                  // Khung Avatar Preview
                                  Container(
                                    width: 68,
                                    height: 68,
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(color: _borderColor),
                                    ),
                                    clipBehavior: Clip.antiAlias,
                                    child: _imageBytes != null
                                        ? Image.memory(
                                            _imageBytes!,
                                            fit: BoxFit.cover,
                                          )
                                        : (_existingAvatarUrl != null &&
                                                _existingAvatarUrl!.isNotEmpty)
                                            ? Image.network(
                                                _existingAvatarUrl!,
                                                fit: BoxFit.cover,
                                                errorBuilder: (ctx, err, stack) =>
                                                    const Icon(
                                                  Icons.person_rounded,
                                                  size: 36,
                                                  color: Color(0xFFB0BEC5),
                                                ),
                                              )
                                            : const Icon(
                                                Icons.person_rounded,
                                                size: 36,
                                                color: Color(0xFFB0BEC5),
                                              ),
                                  ),
                                  const SizedBox(width: 16),

                                  // Thông tin chọn ảnh
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        InkWell(
                                          onTap: _pickImage,
                                          borderRadius: BorderRadius.circular(20),
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 16,
                                              vertical: 8,
                                            ),
                                            decoration: BoxDecoration(
                                              borderRadius: BorderRadius.circular(20),
                                              border: Border.all(
                                                color: _primaryGreen,
                                                width: 1.2,
                                              ),
                                            ),
                                            child: const Text(
                                              'Chọn ảnh',
                                              style: TextStyle(
                                                color: _primaryGreen,
                                                fontWeight: FontWeight.w600,
                                                fontSize: 13,
                                              ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          _selectedImage != null
                                              ? _selectedImage!.name
                                              : 'Chưa chọn tệp',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            color: _selectedImage != null
                                                ? _inkColor
                                                : _mutedColor,
                                            fontWeight: _selectedImage != null
                                                ? FontWeight.w600
                                                : FontWeight.normal,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        const Text(
                                          'Chấp nhận .jpg, .jpeg, .png và tối đa 5MB.',
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            color: _mutedColor,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 20),

                            // 4. Địa chỉ chi tiết (có thể nhập hoặc không)
                            _buildFieldLabel(
                              'Địa chỉ chi tiết (có thể nhập hoặc không)',
                              isRequired: false,
                            ),
                            const SizedBox(height: 8),
                            TextFormField(
                              controller: _addressController,
                              style: const TextStyle(
                                fontSize: 15,
                                color: _inkColor,
                              ),
                              decoration: _inputDecoration(
                                hintText: 'Số nhà, tên đường... (có thể bỏ trống)',
                              ),
                              validator: (value) {
                                if (value != null && value.trim().length > 500) {
                                  return 'Địa chỉ không được vượt quá 500 ký tự.';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 18),

                            // 5 Hàng: Tỉnh / Thành phố * & Quận / Huyện / Phường *
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      _buildFieldLabel('Tỉnh / Thành phố', isRequired: true),
                                      const SizedBox(height: 8),
                                      TextFormField(
                                        controller: _cityController,
                                        readOnly: _locationTree.isNotEmpty,
                                        onTap: _locationTree.isNotEmpty ? _showCityPicker : null,
                                        style: const TextStyle(
                                          fontSize: 15,
                                          color: _inkColor,
                                        ),
                                        decoration: _inputDecoration(
                                          hintText: 'Nhập hoặc chọn thành phố',
                                          suffixIcon: _locationTree.isNotEmpty
                                              ? const Icon(Icons.arrow_drop_down_rounded, color: _mutedColor)
                                              : null,
                                        ),
                                        validator: (value) {
                                          if (value == null || value.trim().isEmpty) {
                                            return 'Tỉnh / Thành phố là bắt buộc.';
                                          }
                                          if (value.trim().length > 100) {
                                            return 'Tối đa 100 ký tự.';
                                          }
                                          return null;
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      _buildFieldLabel('Quận / Huyện / Phường', isRequired: true),
                                      const SizedBox(height: 8),
                                      TextFormField(
                                        controller: _districtController,
                                        readOnly: _locationTree.isNotEmpty,
                                        onTap: _locationTree.isNotEmpty ? _showDistrictPicker : null,
                                        style: const TextStyle(
                                          fontSize: 15,
                                          color: _inkColor,
                                        ),
                                        decoration: _inputDecoration(
                                          hintText: 'Nhập hoặc chọn phường/xã',
                                          suffixIcon: _locationTree.isNotEmpty
                                              ? const Icon(Icons.arrow_drop_down_rounded, color: _mutedColor)
                                              : null,
                                        ),
                                        validator: (value) {
                                          if (value == null || value.trim().isEmpty) {
                                            return 'Quận / Huyện / Phường là bắt buộc.';
                                          }
                                          if (value.trim().length > 100) {
                                            return 'Tối đa 100 ký tự.';
                                          }
                                          return null;
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 28),

                      // 2 Nút: Bỏ qua và Tiếp tục
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // Nút Bỏ qua
                          InkWell(
                            onTap: _isLoading ? null : _onSkip,
                            borderRadius: BorderRadius.circular(24),
                            child: Container(
                              height: 48,
                              alignment: Alignment.center,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 28,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(
                                  color: _borderColor,
                                  width: 1.2,
                                ),
                              ),
                              child: const Text(
                                'Bỏ qua',
                                style: TextStyle(
                                  color: _inkColor,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),

                          // Nút Tiếp tục
                          InkWell(
                            onTap: _isLoading ? null : _onSubmit,
                            borderRadius: BorderRadius.circular(24),
                            child: Container(
                              height: 48,
                              alignment: Alignment.center,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 36,
                              ),
                              decoration: BoxDecoration(
                                color: _primaryGreen,
                                borderRadius: BorderRadius.circular(24),
                              ),
                              child: _isLoading
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Text(
                                      'Tiếp tục',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 15,
                                        fontWeight: FontWeight.bold,
                                      ),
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

  Widget _buildFieldLabel(String label, {required bool isRequired}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: _inkColor,
          ),
        ),
        if (isRequired) ...[
          const SizedBox(width: 4),
          const Text(
            '*',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: Color(0xFFE53935),
            ),
          ),
        ],
      ],
    );
  }

  InputDecoration _inputDecoration({
    required String hintText,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: const TextStyle(color: Color(0xFF9EABA6), fontSize: 14),
      filled: true,
      fillColor: const Color(0xFFF9FBFA),
      suffixIcon: suffixIcon,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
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
        borderSide: const BorderSide(color: _primaryGreen, width: 1.6),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFE53935), width: 1.2),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFE53935), width: 1.6),
      ),
    );
  }
}
