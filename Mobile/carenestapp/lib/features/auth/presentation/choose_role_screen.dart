import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../data/auth_service.dart';
import 'caregiver_register_screen.dart';
import 'family_register_screen.dart';

class ChooseRoleScreen extends StatefulWidget {
  const ChooseRoleScreen({
    super.key,
    required this.fullName,
    required this.email,
  });

  final String fullName;
  final String email;

  @override
  State<ChooseRoleScreen> createState() => _ChooseRoleScreenState();
}

class _ChooseRoleScreenState extends State<ChooseRoleScreen> {
  final _authService = AuthService();
  String _selectedRole = 'Family'; // Mặc định chọn Gia đình
  bool _isLoading = false;
  String? _errorMessage;

  Future<void> _handleConfirmRole() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final result = await _authService.setRole(role: _selectedRole);

      if (!mounted) return;
      setState(() => _isLoading = false);

      if (result.success) {
        final roleLabel = _selectedRole == 'Family' ? 'Gia đình' : 'Hộ lý';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Chào mừng bạn đến với CareNest với vai trò $roleLabel!'),
            backgroundColor: const Color(0xFF006A4E),
          ),
        );

        if (_selectedRole == 'Family') {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (_) => FamilyRegisterScreen(
                fullName: widget.fullName,
                email: widget.email,
              ),
            ),
          );
        } else {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (_) => CaregiverRegisterScreen(
                fullName: widget.fullName,
                email: widget.email,
              ),
            ),
          );
        }
      } else {
        setState(() {
          _errorMessage = result.message;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Không thể kết nối đến máy chủ. Vui lòng thử lại sau.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    const primaryGreen = Color(0xFF006A4E);
    const lightGreenBg = Color(0xFFE8F5E9);
    const borderColor = Color(0xFFD2E3DA);
    const inkColor = Color(0xFF19332E);
    const mutedColor = Color(0xFF687B76);

    return Scaffold(
      backgroundColor: const Color(0xFFF4F8F5), // Nền trắng xanh cố định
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
                  border: Border.all(color: borderColor),
                  boxShadow: [
                    BoxShadow(
                      color: primaryGreen.withValues(alpha: 0.06),
                      blurRadius: 30,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Badge: VAI TRÒ SỬ DỤNG
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: lightGreenBg,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        'VAI TRÒ SỬ DỤNG',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.8,
                          color: primaryGreen,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Tiêu đề: Chọn đúng vai trò ngay từ đầu
                    const Text(
                      'Chọn đúng vai trò ngay từ đầu',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        color: inkColor,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Mô tả chi tiết
                    const Text(
                      'Lựa chọn này quyết định luồng nhập thông tin tiếp theo và các tính năng hệ thống mở cho bạn sau khi vào trang.',
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.5,
                        color: mutedColor,
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Vạch màu nhấn (accent line)
                    Container(
                      width: 50,
                      height: 3.5,
                      decoration: BoxDecoration(
                        color: primaryGreen,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(height: 28),

                    if (_errorMessage != null) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFDF2F2),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFF8B4B4)),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.error_outline_rounded,
                              color: CareNestColors.danger,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _errorMessage!,
                                style: const TextStyle(
                                  color: CareNestColors.danger,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],

                    // 2 Khối chọn Role: Gia đình và Hộ lý
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final isWide = constraints.maxWidth >= 540;

                        final familyCard = _RoleOptionCard(
                          roleKey: 'Family',
                          title: 'Gia đình',
                          description:
                              'Đăng bài tìm hộ lý, xem hồ sơ ứng viên, gửi yêu cầu liên hệ và quản lý toàn bộ quá trình tìm người chăm sóc.',
                          icon: Icons.family_restroom_rounded,
                          isSelected: _selectedRole == 'Family',
                          onTap: () => setState(() => _selectedRole = 'Family'),
                        );

                        final caregiverCard = _RoleOptionCard(
                          roleKey: 'Caregiver',
                          title: 'Hộ lý',
                          description:
                              'Tạo hồ sơ nghề nghiệp, cập nhật kỹ năng và lịch rảnh, nhận yêu cầu từ gia đình trên hệ thống.',
                          icon: Icons.volunteer_activism_rounded,
                          isSelected: _selectedRole == 'Caregiver',
                          onTap: () => setState(() => _selectedRole = 'Caregiver'),
                        );

                        if (isWide) {
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(child: familyCard),
                              const SizedBox(width: 18),
                              Expanded(child: caregiverCard),
                            ],
                          );
                        } else {
                          return Column(
                            children: [
                              familyCard,
                              const SizedBox(height: 14),
                              caregiverCard,
                            ],
                          );
                        }
                      },
                    ),
                    const SizedBox(height: 28),

                    // Nút Tiếp tục ở góc phải
                    Align(
                      alignment: Alignment.centerRight,
                      child: SizedBox(
                        height: 48,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _handleConfirmRole,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: primaryGreen,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 36,
                              vertical: 12,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(24),
                            ),
                            elevation: 0,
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
                                  'Tiếp Tục',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                        ),
                      ),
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
}

class _RoleOptionCard extends StatelessWidget {
  const _RoleOptionCard({
    required this.roleKey,
    required this.title,
    required this.description,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  final String roleKey;
  final String title;
  final String description;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const primaryGreen = Color(0xFF006A4E);
    const lightGreenBg = Color(0xFFE8F5E9);
    const borderColor = Color(0xFFD2E3DA);
    const inkColor = Color(0xFF19332E);
    const mutedColor = Color(0xFF687B76);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFF7FBF8) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? primaryGreen : borderColor,
            width: isSelected ? 2 : 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: isSelected
                  ? primaryGreen.withValues(alpha: 0.10)
                  : Colors.black.withValues(alpha: 0.03),
              blurRadius: isSelected ? 12 : 6,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Icon hộp vuông bo tròn màu xanh nhạt
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: lightGreenBg,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                icon,
                size: 26,
                color: primaryGreen,
              ),
            ),
            const SizedBox(height: 16),

            // Tên vai trò (Gia đình hoặc Hộ lý)
            Text(
              title,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: isSelected ? primaryGreen : inkColor,
              ),
            ),
            const SizedBox(height: 10),

            // Mô tả
            Text(
              description,
              style: const TextStyle(
                fontSize: 13,
                height: 1.5,
                color: mutedColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
