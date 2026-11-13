import 'package:flutter/material.dart';

import '../../home/data/profile_service.dart';
import '../../home/presentation/home_screen.dart';

/// Màn hình "Chọn lịch làm việc" (Bước 4) dành cho Role Hộ lý
class CaregiverScheduleRegisterScreen extends StatefulWidget {
  const CaregiverScheduleRegisterScreen({
    super.key,
    this.fullName,
    this.email,
    this.profileService,
  });

  final String? fullName;
  final String? email;
  final ProfileService? profileService;

  @override
  State<CaregiverScheduleRegisterScreen> createState() =>
      _CaregiverScheduleRegisterScreenState();
}

class _CaregiverScheduleRegisterScreenState
    extends State<CaregiverScheduleRegisterScreen> {
  late final ProfileService _profileService;

  // Thứ 2 đến Chủ nhật: mapping sang dayOfWeek chuẩn Backend (0: CN, 1: T2, 2: T3, 3: T4, 4: T5, 5: T6, 6: T7)
  // Ma trận 7 ngày x 4 ca: [dayOfWeek][timeSlotIndex]
  // timeSlot: 0=Morning, 1=Afternoon, 2=Evening, 3=Night
  late List<List<bool>> _matrix;

  String? _selectedQuickTemplate;
  bool _isSubmitting = false;
  String? _errorMessage;

  static const _primaryGreen = Color(0xFF006A4E);
  static const _lightGreenBg = Color(0xFFE8F5E9);
  static const _borderColor = Color(0xFFD2E3DA);
  static const _inkColor = Color(0xFF19332E);
  static const _mutedColor = Color(0xFF687B76);
  static const _bgColor = Color(0xFFF4F8F5);

  /// Thứ tự cột hiển thị giống hệt ảnh mẫu: Thứ 2 -> Thứ 3 -> Thứ 4 -> Thứ 5 -> Thứ 6 -> Thứ 7 -> Chủ nhật
  static const List<({int dayOfWeek, String label})> _days = [
    (dayOfWeek: 1, label: 'Thứ 2'),
    (dayOfWeek: 2, label: 'Thứ 3'),
    (dayOfWeek: 3, label: 'Thứ 4'),
    (dayOfWeek: 4, label: 'Thứ 5'),
    (dayOfWeek: 5, label: 'Thứ 6'),
    (dayOfWeek: 6, label: 'Thứ 7'),
    (dayOfWeek: 0, label: 'Chủ nhật'),
  ];

  static const List<String> _slots = [
    'Buổi sáng',
    'Buổi chiều',
    'Buổi tối',
    'Ban đêm',
  ];

  @override
  void initState() {
    super.initState();
    _profileService = widget.profileService ?? ProfileService();
    // Khởi tạo ma trận 7 ngày (0..6) x 4 ca (0..3) đều false
    _matrix = List.generate(7, (_) => List.filled(4, false));
  }

  void _applyQuickTemplate(String? template) {
    setState(() {
      _selectedQuickTemplate = template;
      _errorMessage = null;

      // Reset tất cả về false trước khi áp dụng mẫu
      for (var d = 0; d < 7; d++) {
        for (var s = 0; s < 4; s++) {
          _matrix[d][s] = false;
        }
      }

      if (template == 'all_week') {
        // Cả tuần toàn thời gian (Thứ 2 - CN, cả 4 ca)
        for (var d = 0; d < 7; d++) {
          for (var s = 0; s < 4; s++) {
            _matrix[d][s] = true;
          }
        }
      } else if (template == 'weekdays_daytime') {
        // Thứ 2 - Thứ 6 (Cả sáng cả chiều)
        for (var d = 1; d <= 5; d++) {
          _matrix[d][0] = true; // Sáng
          _matrix[d][1] = true; // Chiều
        }
      } else if (template == 'weekdays_morning') {
        // Thứ 2 - Thứ 6 (Chỉ sáng)
        for (var d = 1; d <= 5; d++) {
          _matrix[d][0] = true; // Sáng
        }
      } else if (template == 'weekdays_afternoon') {
        // Thứ 2 - Thứ 6 (Chỉ chiều)
        for (var d = 1; d <= 5; d++) {
          _matrix[d][1] = true; // Chiều
        }
      } else if (template == 'weekend_only') {
        // Cuối tuần (Thứ 7, CN cả ngày)
        for (final d in [6, 0]) {
          for (var s = 0; s < 4; s++) {
            _matrix[d][s] = true;
          }
        }
      } else if (template == 'night_only') {
        // Ca đêm cả tuần
        for (var d = 0; d < 7; d++) {
          _matrix[d][3] = true; // Ban đêm
        }
      }
    });
  }

  void _toggleCell(int dayOfWeek, int slotIndex) {
    setState(() {
      _matrix[dayOfWeek][slotIndex] = !_matrix[dayOfWeek][slotIndex];
      _selectedQuickTemplate = null; // Chuyển sang chỉnh thủ công
      _errorMessage = null;
    });
  }

  void _onBack() {
    Navigator.of(context).pop();
  }

  Future<void> _onSubmit() async {
    // Kiểm tra có ít nhất 1 ca được chọn hay không
    var hasAnySlot = false;
    for (var d = 0; d < 7; d++) {
      for (var s = 0; s < 4; s++) {
        if (_matrix[d][s]) {
          hasAnySlot = true;
          break;
        }
      }
      if (hasAnySlot) break;
    }

    if (!hasAnySlot) {
      setState(() {
        _errorMessage =
            'Vui lòng chọn ít nhất 1 khung giờ bạn có thể nhận việc.';
      });
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      // Đóng gói payload theo chuẩn Backend DayAvailabilityDto
      final availabilityPayload = <Map<String, dynamic>>[];
      for (var d = 0; d < 7; d++) {
        final morning = _matrix[d][0];
        final afternoon = _matrix[d][1];
        final evening = _matrix[d][2];
        final night = _matrix[d][3];

        if (morning || afternoon || evening || night) {
          availabilityPayload.add({
            'dayOfWeek': d,
            'morning': morning,
            'afternoon': afternoon,
            'evening': evening,
            'night': night,
          });
        }
      }

      final res = await _profileService.updateCaregiverAvailability(
        availability: availabilityPayload,
      );

      if (!mounted) return;
      setState(() => _isSubmitting = false);

      if (res.success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Lưu hồ sơ và lịch làm việc hộ lý thành công!'),
            backgroundColor: _primaryGreen,
          ),
        );

        // Hoàn tất toàn bộ quy trình Onboarding Hộ lý -> chuyển vào HomeScreen (Caregiver)
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (_) => HomeScreen(
              fullName: widget.fullName ?? 'Hộ lý',
              email: widget.email ?? '',
              role: 'Caregiver',
            ),
          ),
          (route) => false,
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
                    // Badge: ĐĂNG KÝ HỘ LÝ (thay cho ĐĂNG KÝ BẢO MẪU)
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
                        'ĐĂNG KÝ HỘ LÝ',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.8,
                          color: _primaryGreen,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Tiêu đề: Chọn lịch làm việc
                    const Text(
                      'Chọn lịch làm việc',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        color: _inkColor,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 6),

                    // Dòng mô tả
                    const Text(
                      'Giao diện đồng bộ với lịch trên danh sách bài đăng.',
                      style: TextStyle(fontSize: 14, color: _mutedColor),
                    ),
                    const SizedBox(height: 24),

                    // Khối thẻ "Lịch tuần"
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
                            'Lịch tuần',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: _inkColor,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Chọn các khung giờ bạn có thể nhận việc.',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: _mutedColor,
                            ),
                          ),
                          const SizedBox(height: 20),

                          // Mẫu lịch nhanh
                          const Text(
                            'Mẫu lịch nhanh',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: _inkColor,
                            ),
                          ),
                          const SizedBox(height: 8),

                          DropdownButtonFormField<String>(
                            value: _selectedQuickTemplate,
                            isExpanded: true,
                            decoration: InputDecoration(
                              hintText: '-- Chọn mẫu lịch nhanh --',
                              hintStyle: const TextStyle(
                                color: Color(0xFF9EABA7),
                                fontSize: 13,
                              ),
                              filled: true,
                              fillColor: Colors.white,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: _borderColor,
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: _borderColor,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: _primaryGreen,
                                  width: 1.5,
                                ),
                              ),
                            ),
                            icon: const Icon(
                              Icons.keyboard_arrow_down_rounded,
                              color: _mutedColor,
                            ),
                            items: const [
                              DropdownMenuItem(
                                value: 'weekdays_daytime',
                                child: Text(
                                  'Thứ 2 - Thứ 6: Cả sáng & chiều (Giờ hành chính)',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    color: _inkColor,
                                  ),
                                ),
                              ),
                              DropdownMenuItem(
                                value: 'weekdays_morning',
                                child: Text(
                                  'Thứ 2 - Thứ 6: Buổi sáng',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    color: _inkColor,
                                  ),
                                ),
                              ),
                              DropdownMenuItem(
                                value: 'weekdays_afternoon',
                                child: Text(
                                  'Thứ 2 - Thứ 6: Buổi chiều',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    color: _inkColor,
                                  ),
                                ),
                              ),
                              DropdownMenuItem(
                                value: 'weekend_only',
                                child: Text(
                                  'Cuối tuần: Thứ 7 & Chủ nhật (Cả ngày)',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    color: _inkColor,
                                  ),
                                ),
                              ),
                              DropdownMenuItem(
                                value: 'night_only',
                                child: Text(
                                  'Ca đêm: Tất cả các ngày trong tuần',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    color: _inkColor,
                                  ),
                                ),
                              ),
                              DropdownMenuItem(
                                value: 'all_week',
                                child: Text(
                                  'Tất cả các ca (Toàn thời gian cả tuần)',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    color: _inkColor,
                                  ),
                                ),
                              ),
                            ],
                            onChanged: _applyQuickTemplate,
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Chọn mẫu để tự động tích lịch, sau đó bạn vẫn có thể chỉnh tay bên dưới.',
                            style: TextStyle(fontSize: 12, color: _mutedColor),
                          ),
                          const SizedBox(height: 20),

                          // Bảng chọn ma trận lịch tuần
                          _buildScheduleTable(),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Hiển thị lỗi nếu có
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

                    // 2 nút hành động: Quay lại (trái) & Hoàn tất (phải)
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
                                  'Hoàn tất',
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

  Widget _buildScheduleTable() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _borderColor),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 520;
          final labelWidth = compact ? 58.0 : 96.0;
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            child: Table(
              columnWidths: {
                0: FixedColumnWidth(labelWidth),
                for (var index = 1; index <= _days.length; index++)
                  index: const FlexColumnWidth(),
              },
              defaultVerticalAlignment: TableCellVerticalAlignment.middle,
              children: [
                // Hàng tiêu đề: Thứ 2 -> Chủ nhật
                TableRow(
                  children: [
                    const SizedBox.shrink(),
                    ..._days.map(
                      (d) => Center(
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: Text(
                            d.label,
                            style: TextStyle(
                              fontSize: compact ? 10 : 12.5,
                              fontWeight: FontWeight.bold,
                              color: _inkColor,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                // 4 Hàng ca làm việc: Buổi sáng, Buổi chiều, Buổi tối, Ban đêm
                ...List.generate(4, (slotIndex) {
                  return TableRow(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Text(
                          _slots[slotIndex],
                          style: TextStyle(
                            fontSize: compact ? 10 : 13,
                            fontWeight: FontWeight.w600,
                            color: _inkColor,
                          ),
                        ),
                      ),
                      ..._days.map((d) {
                        final isSelected = _matrix[d.dayOfWeek][slotIndex];
                        return Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: InkWell(
                              onTap: () => _toggleCell(d.dayOfWeek, slotIndex),
                              borderRadius: BorderRadius.circular(18),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 180),
                                width: compact ? 28 : 34,
                                height: compact ? 28 : 34,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: isSelected
                                      ? _primaryGreen
                                      : const Color(0xFFF9FBF9),
                                  border: Border.all(
                                    color: isSelected
                                        ? _primaryGreen
                                        : const Color(0xFFD2E3DA),
                                    width: 1.5,
                                  ),
                                  boxShadow: isSelected
                                      ? [
                                          BoxShadow(
                                            color: _primaryGreen.withValues(
                                              alpha: 0.25,
                                            ),
                                            blurRadius: 6,
                                            offset: const Offset(0, 2),
                                          ),
                                        ]
                                      : null,
                                ),
                                child: isSelected
                                    ? Icon(
                                        Icons.check_rounded,
                                        size: compact ? 16 : 18,
                                        color: Colors.white,
                                      )
                                    : null,
                              ),
                            ),
                          ),
                        );
                      }),
                    ],
                  );
                }),
              ],
            ),
          );
        },
      ),
    );
  }
}
