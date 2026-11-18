import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../shared/widgets/app_text_field.dart';
import '../../../../shared/widgets/carenest_account_trigger.dart';
import '../../../../shared/widgets/site_chrome.dart';
import '../../../auth/data/auth_service.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _authService = AuthService();

  bool _obscureCurrent = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _handleChangePassword() async {
    FocusManager.instance.primaryFocus?.unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final result = await _authService.changePassword(
        currentPassword: _currentPasswordController.text,
        newPassword: _newPasswordController.text,
      );

      if (!mounted) return;
      setState(() => _isLoading = false);

      if (result.success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result.message),
            backgroundColor: const Color(0xFF006A4E),
          ),
        );
        Navigator.of(context).pop();
      } else {
        setState(() {
          _errorMessage = result.message;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Không thể kết nối đến máy chủ. Vui lòng kiểm tra Backend Visual Studio.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9F6F0),
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(
          CareNestSiteHeader.preferredHeight(context),
        ),
        child: CareNestSiteHeader(
          trailing: const CareNestSessionAccountTrigger(),
        ),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          child: Column(
            children: [
              ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: math.max(600, constraints.maxHeight - 300),
                ),
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 24,
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: Container(
                        padding: const EdgeInsets.all(28),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.05),
                              blurRadius: 20,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),

                        // Bọc trong Form với AutofillGroup tắt để ngăn trình duyệt tự động điền
                        child: Form(
                          key: _formKey,
                          child: AutofillGroup(
                            onDisposeAction: AutofillContextAction.cancel,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(14),
                                  decoration: const BoxDecoration(
                                    color: Color(0xFFE6F4EA),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.lock_reset_rounded,
                                    size: 32,
                                    color: Color(0xFF006A4E),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                const Text(
                                  'Đổi mật khẩu',
                                  style: TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black87,
                                  ),
                                ),
                                const SizedBox(height: 24),

                                if (_errorMessage != null) ...[
                                  Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFFF1F1),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: const Color(0xFFF2C9CD),
                                      ),
                                    ),
                                    child: Text(
                                      _errorMessage!,
                                      style: const TextStyle(
                                        color: Colors.red,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                ],

                                // Ô Mật khẩu hiện tại (Tắt Autofill)
                                AppTextField(
                                  controller: _currentPasswordController,
                                  label: 'Mật khẩu hiện tại',
                                  hint: 'Nhập mật khẩu hiện tại',
                                  obscureText: _obscureCurrent,
                                  autofillHints: const [], // Tắt gợi ý autofill
                                  onToggleObscure: () => setState(
                                    () => _obscureCurrent = !_obscureCurrent,
                                  ),
                                  validator: (v) => v == null || v.isEmpty
                                      ? 'Vui lòng nhập mật khẩu hiện tại.'
                                      : null,
                                ),
                                const SizedBox(height: 16),

                                // Ô Mật khẩu mới (Tắt Autofill)
                                AppTextField(
                                  controller: _newPasswordController,
                                  label: 'Mật khẩu mới',
                                  hint: 'Tối thiểu 8 ký tự',
                                  obscureText: _obscureNew,
                                  autofillHints: const [], // Tắt gợi ý autofill
                                  onToggleObscure: () => setState(
                                    () => _obscureNew = !_obscureNew,
                                  ),
                                  validator: (v) {
                                    if (v == null || v.isEmpty) {
                                      return 'Vui lòng nhập mật khẩu mới.';
                                    }
                                    if (v.length < 8) {
                                      return 'Mật khẩu mới phải có tối thiểu 8 ký tự.';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 16),

                                // Ô Xác nhận mật khẩu mới (Tắt Autofill)
                                AppTextField(
                                  controller: _confirmPasswordController,
                                  label: 'Xác nhận mật khẩu mới',
                                  hint: 'Nhập lại mật khẩu mới',
                                  obscureText: _obscureConfirm,
                                  autofillHints: const [], // Tắt gợi ý autofill
                                  onToggleObscure: () => setState(
                                    () => _obscureConfirm = !_obscureConfirm,
                                  ),
                                  validator: (v) {
                                    if (v == null || v.isEmpty) {
                                      return 'Vui lòng xác nhận lại mật khẩu.';
                                    }
                                    if (v != _newPasswordController.text) {
                                      return 'Mật khẩu xác nhận không khớp.';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 28),

                                // Nút đổi mật khẩu
                                SizedBox(
                                  width: double.infinity,
                                  height: 50,
                                  child: ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF006A4E),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                      elevation: 0,
                                    ),
                                    onPressed: _isLoading
                                        ? null
                                        : _handleChangePassword,
                                    child: _isLoading
                                        ? const SizedBox(
                                            width: 22,
                                            height: 22,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2.4,
                                              color: Colors.white,
                                            ),
                                          )
                                        : const Text(
                                            'Đổi mật khẩu',
                                            style: TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.white,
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
                ),
              ),
              const SizedBox(height: 48),
              const CareNestSiteFooter(),
            ],
          ),
        ),
      ),
    );
  }
}
