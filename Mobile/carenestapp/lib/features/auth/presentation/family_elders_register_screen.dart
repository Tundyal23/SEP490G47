import 'package:flutter/material.dart';

import '../../home/data/profile_service.dart';
import '../../home/presentation/home_screen.dart';

/// Dữ liệu thông tin của 1 người già cần chăm sóc
class ElderInputData {
  ElderInputData({
    this.careLevel,
    String? characteristic,
    String? specialNeeds,
    String? notes,
  })  : characteristicController =
            TextEditingController(text: characteristic ?? ''),
        specialNeedsController =
            TextEditingController(text: specialNeeds ?? ''),
        notesController = TextEditingController(text: notes ?? '');

  int? careLevel; // 0: Cơ bản, 1: Trung bình, 2: Nâng cao, 3: Đặc biệt
  final TextEditingController characteristicController;
  final TextEditingController specialNeedsController;
  final TextEditingController notesController;

  void dispose() {
    characteristicController.dispose();
    specialNeedsController.dispose();
    notesController.dispose();
  }
}

/// Màn hình "Thông tin gia đình và người già cần chăm sóc"
class FamilyEldersRegisterScreen extends StatefulWidget {
  const FamilyEldersRegisterScreen({
    super.key,
    this.fullName,
    this.email,
    this.profileService,
  });

  final String? fullName;
  final String? email;
  final ProfileService? profileService;

  @override
  State<FamilyEldersRegisterScreen> createState() =>
      _FamilyEldersRegisterScreenState();
}

class _FamilyEldersRegisterScreenState
    extends State<FamilyEldersRegisterScreen> {
  late final ProfileService _profileService;
  final _formKey = GlobalKey<FormState>();

  final _descriptionController = TextEditingController();
  final _elderCountController = TextEditingController(text: '1');

  final List<ElderInputData> _elders = [];
  bool _isLoading = false;
  String? _errorMessage;

  // Bảng màu chuẩn phong cách CareNest
  static const Color _primaryGreen = Color(0xFF006A4E);
  static const Color _lightGreenBg = Color(0xFFE8F5E9);
  static const Color _bgColor = Color(0xFFF4F8F5);
  static const Color _borderColor = Color(0xFFE3ECE6);
  static const Color _inkColor = Color(0xFF1F2937);
  static const Color _mutedColor = Color(0xFF6B7280);

  // Danh sách các mức độ chăm sóc người già theo DB/BE CareNest
  static const List<Map<String, dynamic>> _careLevelOptions = [
    {'value': 0, 'label': 'Cơ bản (Tự sinh hoạt, cần hỗ trợ nhẹ)'},
    {'value': 1, 'label': 'Trung bình (Cần hỗ trợ ăn uống, đi lại)'},
    {'value': 2, 'label': 'Nâng cao (Cần chăm sóc sức khỏe, theo dõi y tế)'},
    {'value': 3, 'label': 'Đặc biệt (Liệt giường, chăm sóc 24/7)'},
  ];

  @override
  void initState() {
    super.initState();
    _profileService = widget.profileService ?? ProfileService();
    _syncElderList(1);
    _loadExistingProfile();
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    _elderCountController.dispose();
    for (final elder in _elders) {
      elder.dispose();
    }
    super.dispose();
  }

  Future<void> _loadExistingProfile() async {
    final profile = await _profileService.getProfile();
    if (!mounted || profile == null) return;

    final familyDesc = profile['familyDescription'] as String?;
    final numberOfElders = profile['numberOfElders'] as int?;

    if (familyDesc != null && familyDesc.isNotEmpty) {
      _descriptionController.text = familyDesc;
    }

    if (numberOfElders != null && numberOfElders >= 1 && numberOfElders <= 20) {
      _elderCountController.text = numberOfElders.toString();
      _syncElderList(numberOfElders);
    }
  }

  void _syncElderList(int count) {
    final target = count.clamp(1, 20);
    setState(() {
      while (_elders.length < target) {
        _elders.add(ElderInputData());
      }
      while (_elders.length > target) {
        _elders.removeLast().dispose();
      }
    });
  }

  void _onElderCountChanged(String val) {
    final count = int.tryParse(val.trim());
    if (count != null && count >= 1 && count <= 20) {
      _syncElderList(count);
    }
  }

  Future<void> _onComplete() async {
    setState(() => _errorMessage = null);

    // 1. Validate Form
    if (!_formKey.currentState!.validate()) {
      return;
    }

    // Kiểm tra từng người già đã chọn mức độ chăm sóc chưa
    for (var i = 0; i < _elders.length; i++) {
      if (_elders[i].careLevel == null) {
        setState(() {
          _errorMessage =
              'Vui lòng chọn mức độ chăm sóc cho Người già thứ ${i + 1}.';
        });
        return;
      }
    }

    setState(() => _isLoading = true);

    try {
      final elderCount = _elders.length;
      final desc = _descriptionController.text.trim().isNotEmpty
          ? _descriptionController.text.trim()
          : 'Gia đình có $elderCount người cao tuổi cần chăm sóc.';

      // Bước 1: Lưu thông tin gia đình (PUT /api/onboarding/family/profile)
      final famRes = await _profileService.updateFamilyProfile(
        familyDescription: desc,
        numberOfElders: elderCount,
      );

      if (!famRes.success) {
        if (!mounted) return;
        setState(() {
          _isLoading = false;
          _errorMessage = famRes.message;
        });
        return;
      }

      // Bước 2: Lưu thông tin từng người già (POST /api/onboarding/family/elder)
      for (var i = 0; i < _elders.length; i++) {
        final elder = _elders[i];
        final elderRes = await _profileService.createElder(
          elderCareLevel: elder.careLevel ?? 0,
          characteristic: elder.characteristicController.text.trim(),
          specialNeeds: elder.specialNeedsController.text.trim(),
          notes: elder.notesController.text.trim(),
        );

        if (!elderRes.success) {
          if (!mounted) return;
          setState(() {
            _isLoading = false;
            _errorMessage =
                'Lỗi lưu người già thứ ${i + 1}: ${elderRes.message}';
          });
          return;
        }
      }

      if (!mounted) return;
      setState(() => _isLoading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Hoàn tất đăng ký thông tin gia đình thành công!'),
          backgroundColor: _primaryGreen,
        ),
      );

      // Chuyển thẳng về HomeScreen (role: Family)
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => HomeScreen(
            fullName: widget.fullName ?? 'Gia đình',
            email: widget.email ?? '',
            role: 'Family',
          ),
        ),
        (route) => false,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Đã xảy ra lỗi: $e';
      });
    }
  }

  void _onBack() {
    Navigator.of(context).pop();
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

                      // Tiêu đề chính
                      const Text(
                        'Thông tin gia đình và người già cần chăm sóc',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: _inkColor,
                          height: 1.25,
                        ),
                      ),
                      const SizedBox(height: 8),

                      // Mô tả phụ
                      const Text(
                        'Cung cấp thông tin chi tiết về số lượng và tình trạng của người già cần chăm sóc để hệ thống kết nối với người chăm sóc phù hợp nhất.',
                        style: TextStyle(
                          fontSize: 14,
                          color: _mutedColor,
                          height: 1.5,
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

                      // Phần: Mô tả gia đình (tuỳ chọn)
                      _buildFieldLabel('Mô tả gia đình (tuỳ chọn)', isRequired: false),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _descriptionController,
                        maxLines: 3,
                        style: const TextStyle(fontSize: 15, color: _inkColor),
                        decoration: _inputDecoration(
                          hintText: 'Nhập vài nét về gia đình, không gian sinh hoạt hoặc thói quen gia đình...',
                        ),
                        validator: (value) {
                          if (value != null && value.trim().length > 1000) {
                            return 'Mô tả gia đình tối đa 1000 ký tự.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 20),

                      // Phần: Số lượng người già cần chăm sóc *
                      _buildFieldLabel(
                        'Số lượng người già cần chăm sóc',
                        isRequired: true,
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _elderCountController,
                        keyboardType: TextInputType.number,
                        style: const TextStyle(fontSize: 15, color: _inkColor),
                        decoration: _inputDecoration(
                          hintText: '1',
                        ),
                        onChanged: _onElderCountChanged,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Số lượng người già là bắt buộc.';
                          }
                          final num = int.tryParse(value.trim());
                          if (num == null || num < 1 || num > 20) {
                            return 'Số lượng phải từ 1 đến 20.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Chọn từ 1 đến 20 người già. Form bên dưới sẽ tự tăng/giảm theo số bạn chọn.',
                        style: TextStyle(fontSize: 12, color: _mutedColor),
                      ),
                      const SizedBox(height: 24),

                      // Khung: Thông tin từng người già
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
                              'Thông tin từng người già',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: _inkColor,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Bạn đã chọn ${_elders.length} người già.',
                              style: const TextStyle(
                                fontSize: 13,
                                color: _mutedColor,
                              ),
                            ),
                            const SizedBox(height: 20),

                            // Danh sách form cho từng người già
                            for (var i = 0; i < _elders.length; i++) ...[
                              _buildElderCard(i + 1, _elders[i]),
                              if (i < _elders.length - 1)
                                const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 20),
                                  child: Divider(
                                    height: 1,
                                    color: _borderColor,
                                  ),
                                ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 28),

                      // 2 Nút: Quay lại & Hoàn thành
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // Nút Quay lại
                          InkWell(
                            onTap: _isLoading ? null : _onBack,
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
                                'Quay lại',
                                style: TextStyle(
                                  color: _inkColor,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),

                          // Nút Hoàn thành
                          InkWell(
                            onTap: _isLoading ? null : _onComplete,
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
                                      'Hoàn thành',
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

  /// Card nhập liệu cho 1 người già
  Widget _buildElderCard(int index, ElderInputData elder) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Tiêu đề Người già thứ i
        Text(
          'Người già thứ $index',
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: _inkColor,
          ),
        ),
        const SizedBox(height: 14),

        // Hàng 1: Mức chăm sóc * & Đặc điểm
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Mức chăm sóc *
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildFieldLabel('Mức chăm sóc', isRequired: true),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<int>(
                    initialValue: elder.careLevel,
                    isExpanded: true,
                    decoration: _inputDecoration(
                      hintText: 'Chọn mức chăm sóc',
                    ),
                    items: _careLevelOptions.map((opt) {
                      return DropdownMenuItem<int>(
                        value: opt['value'] as int,
                        child: Text(
                          opt['label'] as String,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 14, color: _inkColor),
                        ),
                      );
                    }).toList(),
                    onChanged: (val) {
                      setState(() {
                        elder.careLevel = val;
                      });
                    },
                    validator: (val) {
                      if (val == null) {
                        return 'Vui lòng chọn mức chăm sóc.';
                      }
                      return null;
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),

            // Đặc điểm
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildFieldLabel('Đặc điểm', isRequired: false),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: elder.characteristicController,
                    style: const TextStyle(fontSize: 15, color: _inkColor),
                    decoration: _inputDecoration(
                      hintText: 'Ví dụ: hiền lành, thích đi dạo...',
                    ),
                    validator: (val) {
                      if (val != null && val.trim().length > 1000) {
                        return 'Tối đa 1000 ký tự.';
                      }
                      return null;
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),

        // Hàng 2: Nhu cầu đặc biệt
        _buildFieldLabel('Nhu cầu đặc biệt', isRequired: false),
        const SizedBox(height: 8),
        TextFormField(
          controller: elder.specialNeedsController,
          style: const TextStyle(fontSize: 15, color: _inkColor),
          decoration: _inputDecoration(
            hintText: 'Ví dụ: huyết áp cao, tiểu đường, cần nhắc uống thuốc đúng giờ...',
          ),
          validator: (val) {
            if (val != null && val.trim().length > 1000) {
              return 'Tối đa 1000 ký tự.';
            }
            return null;
          },
        ),
        const SizedBox(height: 18),

        // Hàng 3: Ghi chú
        _buildFieldLabel('Ghi chú', isRequired: false),
        const SizedBox(height: 8),
        TextFormField(
          controller: elder.notesController,
          maxLines: 3,
          style: const TextStyle(fontSize: 15, color: _inkColor),
          decoration: _inputDecoration(
            hintText: 'Thông tin bổ sung...',
          ),
          validator: (val) {
            if (val != null && val.trim().length > 1000) {
              return 'Tối đa 1000 ký tự.';
            }
            return null;
          },
        ),
      ],
    );
  }

  /// Tiêu đề trường nhập kèm dấu sao đỏ nếu bắt buộc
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
              color: Color(0xFFE02424),
            ),
          ),
        ],
      ],
    );
  }

  InputDecoration _inputDecoration({required String hintText}) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: const TextStyle(
        fontSize: 14,
        color: Color(0xFF9CA3AF),
      ),
      filled: true,
      fillColor: const Color(0xFFF9FBFA),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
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
        borderSide: const BorderSide(color: Color(0xFFE02424)),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFE02424), width: 1.5),
      ),
      errorMaxLines: 2,
    );
  }
}
