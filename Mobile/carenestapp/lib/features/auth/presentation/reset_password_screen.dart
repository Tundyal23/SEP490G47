import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/auth_shell.dart';
import '../data/auth_service.dart';
import 'login_screen.dart';
import 'register_screen.dart';

class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({
    required this.email,
    super.key,
    this.initialMessage,
  });

  final String email;
  final String? initialMessage;

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _otpController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _authService = AuthService();

  Timer? _timer;
  int _resendSeconds = 180;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _isLoading = false;
  bool _isResending = false;
  String? _message;
  bool _messageIsError = false;

  @override
  void initState() {
    super.initState();
    _message = widget.initialMessage;
    _startCountdown();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _otpController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _startCountdown() {
    _timer?.cancel();
    _resendSeconds = 180;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      if (_resendSeconds <= 1) {
        timer.cancel();
        setState(() => _resendSeconds = 0);
      } else {
        setState(() => _resendSeconds--);
      }
    });
  }

  Future<void> _submit() async {
    FocusManager.instance.primaryFocus?.unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _message = null;
    });

    final result = await _authService.resetPassword(
      email: widget.email,
      otpCode: _otpController.text,
      newPassword: _passwordController.text,
    );

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (!result.success) {
      setState(() {
        _message = result.message;
        _messageIsError = true;
      });
      return;
    }

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => LoginScreen(
          successMessage: 'Đặt lại mật khẩu thành công. Vui lòng đăng nhập.',
        ),
      ),
      (_) => false,
    );
  }

  Future<void> _resendOtp() async {
    if (_resendSeconds > 0 || _isResending || _isLoading) return;

    setState(() {
      _isResending = true;
      _message = null;
    });

    final result = await _authService.forgotPassword(email: widget.email);

    if (!mounted) return;
    setState(() {
      _isResending = false;
      _message = result.success
          ? 'Đã gửi lại mã OTP. Vui lòng kiểm tra email và hộp thư spam.'
          : result.message;
      _messageIsError = !result.success;
    });

    if (result.success) {
      _otpController.clear();
      _startCountdown();
    }
  }

  void _goToLogin() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return AuthShell(
      contentMaxWidth: 450,
      activePage: 'reset-password',
      onLoginTap: _goToLogin,
      onRegisterTap: () =>
          Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => const RegisterScreen())),
      child: AuthCard(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 68,
                  height: 68,
                  decoration: const BoxDecoration(
                    color: CareNestColors.cream,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.vpn_key_rounded,
                    size: 34,
                    color: CareNestColors.forest,
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Center(
                child: Text(
                  'Đặt lại mật khẩu',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              const SizedBox(height: 8),
              Center(
                child: Text(
                  'Nhập mã OTP và mật khẩu mới',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
              const SizedBox(height: 6),
              Center(
                child: Text(
                  widget.email,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: CareNestColors.forest,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (_message != null && _message!.isNotEmpty) ...[
                const SizedBox(height: 18),
                _ResetMessageBanner(
                  message: _message!,
                  isError: _messageIsError,
                ),
              ],
              const SizedBox(height: 24),
              Text(
                'Mã OTP',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: CareNestColors.ink,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 7),
              TextFormField(
                controller: _otpController,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                textAlign: TextAlign.center,
                autofillHints: const [AutofillHints.oneTimeCode],
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(6),
                ],
                style: const TextStyle(
                  color: CareNestColors.ink,
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 12,
                ),
                decoration: const InputDecoration(hintText: '000000'),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Mã OTP là bắt buộc.';
                  }
                  if (!RegExp(r'^\d{6}$').hasMatch(value)) {
                    return 'OTP phải có đúng 6 chữ số.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              AppTextField(
                controller: _passwordController,
                label: 'Mật khẩu mới',
                hint: 'Tối thiểu 8 ký tự',
                obscureText: _obscurePassword,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.newPassword],
                onToggleObscure: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Mật khẩu mới là bắt buộc.';
                  }
                  if (value.length < 8) {
                    return 'Mật khẩu phải có ít nhất 8 ký tự.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              AppTextField(
                controller: _confirmPasswordController,
                label: 'Xác nhận mật khẩu',
                hint: 'Nhập lại mật khẩu',
                obscureText: _obscureConfirm,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.newPassword],
                onToggleObscure: () =>
                    setState(() => _obscureConfirm = !_obscureConfirm),
                onFieldSubmitted: (_) => _submit(),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Xác nhận mật khẩu là bắt buộc.';
                  }
                  if (value != _passwordController.text) {
                    return 'Mật khẩu xác nhận không khớp.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 22),
              ElevatedButton(
                onPressed: _isLoading ? null : _submit,
                child: _isLoading
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Đặt lại mật khẩu'),
              ),
              const SizedBox(height: 14),
              Center(
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  alignment: WrapAlignment.center,
                  children: [
                    Text(
                      'Không nhận được mã?',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    TextButton(
                      onPressed: _resendSeconds == 0 && !_isResending
                          ? _resendOtp
                          : null,
                      child: _isResending
                          ? const SizedBox(
                              width: 17,
                              height: 17,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(
                              _resendSeconds > 0
                                  ? 'Gửi lại sau ${_formatSeconds(_resendSeconds)}'
                                  : 'Gửi lại mã OTP',
                            ),
                    ),
                  ],
                ),
              ),
              Center(
                child: TextButton.icon(
                  onPressed: _goToLogin,
                  icon: const Icon(Icons.arrow_back_rounded, size: 18),
                  label: const Text('Quay lại đăng nhập'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatSeconds(int seconds) {
    final minutes = seconds ~/ 60;
    final remaining = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${remaining.toString().padLeft(2, '0')}';
  }
}

class _ResetMessageBanner extends StatelessWidget {
  const _ResetMessageBanner({required this.message, required this.isError});

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final color = isError ? CareNestColors.danger : CareNestColors.forest;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: isError ? const Color(0xFFFFF1F1) : const Color(0xFFEDF8F2),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isError ? const Color(0xFFF2C9CD) : const Color(0xFFCBE4D7),
        ),
      ),
      child: Text(
        message,
        style: TextStyle(color: color, fontSize: 13, height: 1.4),
      ),
    );
  }
}
