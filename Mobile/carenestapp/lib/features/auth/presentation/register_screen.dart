import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/auth_shell.dart';
import '../data/auth_service.dart';
import '../data/google_auth_service.dart';
import '../models/auth_result.dart';
import 'auth_navigation.dart';
import 'login_screen.dart';
import 'verification_pending_screen.dart';
import 'widgets/google_login_control.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _passwordFocusNode = FocusNode();
  final _confirmPasswordFocusNode = FocusNode();
  final _authService = AuthService();
  final _googleAuthService = GoogleAuthService();

  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    for (final controller in [
      _firstNameController,
      _lastNameController,
      _emailController,
      _phoneController,
      _passwordController,
      _confirmPasswordController,
    ]) {
      controller.dispose();
    }
    _passwordFocusNode.dispose();
    _confirmPasswordFocusNode.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusManager.instance.primaryFocus?.unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final result = await _authService.register(
      firstName: _firstNameController.text,
      lastName: _lastNameController.text,
      email: _emailController.text,
      password: _passwordController.text,
      phoneNumber: _phoneController.text,
    );

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (!result.success) {
      setState(() => _errorMessage = result.message);
      return;
    }

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => VerificationPendingScreen(
          email: _emailController.text.trim(),
          message: result.message,
        ),
      ),
    );
  }

  void _handleGoogleResult(AuthResult result) {
    if (!result.success) {
      setState(() => _errorMessage = result.message);
      return;
    }

    setState(() => _errorMessage = null);
    navigateAfterAuthentication(context, result);
  }

  void _openLogin() {
    Navigator.of(
      context,
    ).pushReplacement(MaterialPageRoute(builder: (_) => const LoginScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return AuthShell(
      contentMaxWidth: 820,
      activePage: 'register',
      onLoginTap: _openLogin,
      child: AuthCard(
        child: AutofillGroup(
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: CareNestColors.mist,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: CareNestColors.border),
                  ),
                  child: const Text(
                    'TÀI KHOẢN MỚI',
                    style: TextStyle(
                      color: CareNestColors.forest,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.1,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Tạo Tài Khoản CareNest',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 6),
                Text(
                  'Hoàn tất tài khoản trong một màn hình gọn gàng. Sau bước này hệ thống sẽ xác thực email của bạn.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                if (_errorMessage != null) ...[
                  const SizedBox(height: 18),
                  _RegisterError(message: _errorMessage!),
                ],
                const SizedBox(height: 22),
                _accountInformationSection(),
                const SizedBox(height: 20),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final stack = constraints.maxWidth < 480;
                    final loginButton = OutlinedButton(
                      onPressed: _openLogin,
                      child: const Text('Đã Có Tài Khoản'),
                    );
                    final registerButton = ElevatedButton(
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
                          : const Text('Đăng Ký'),
                    );
                    if (stack) {
                      return Column(
                        children: [
                          SizedBox(
                            width: double.infinity,
                            child: registerButton,
                          ),
                          const SizedBox(height: 12),
                          SizedBox(width: double.infinity, child: loginButton),
                        ],
                      );
                    }
                    return Row(
                      children: [
                        SizedBox(width: 180, child: loginButton),
                        const Spacer(),
                        SizedBox(width: 150, child: registerButton),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 22),
                const AuthDivider(label: 'HOẶC'),
                const SizedBox(height: 22),
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 320),
                    child: GoogleLoginControl(
                      service: _googleAuthService,
                      label: 'Đăng ký bằng Google',
                      disabled: _isLoading,
                      onResult: _handleGoogleResult,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _accountInformationSection() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: CareNestColors.cream.withValues(alpha: 0.28),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: CareNestColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Thông Tin Tài Khoản',
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontSize: 17),
          ),
          const SizedBox(height: 5),
          const Text(
            'Nhập thông tin cơ bản để tạo tài khoản. Số điện thoại có thể bổ sung sau.',
            style: TextStyle(color: CareNestColors.muted, fontSize: 12),
          ),
          const SizedBox(height: 18),
          LayoutBuilder(
            builder: (context, constraints) {
              final split = constraints.maxWidth >= 540;
              if (!split) {
                return Column(
                  children: [
                    _firstNameField(),
                    const SizedBox(height: 16),
                    _lastNameField(),
                  ],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: _firstNameField()),
                  const SizedBox(width: 14),
                  Expanded(child: _lastNameField()),
                ],
              );
            },
          ),
          const SizedBox(height: 16),
          AppTextField(
            controller: _emailController,
            label: 'Email',
            hint: 'email@example.com',
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.email],
            validator: _validateEmail,
          ),
          const SizedBox(height: 16),
          AppTextField(
            controller: _phoneController,
            label: 'Số điện thoại',
            hint: '0901234567',
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.telephoneNumber],
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(10),
            ],
            validator: _validatePhone,
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final password = _passwordField();
              final confirm = _confirmPasswordField();
              if (constraints.maxWidth < 540) {
                return Column(
                  children: [password, const SizedBox(height: 16), confirm],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: password),
                  const SizedBox(width: 14),
                  Expanded(child: confirm),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _passwordField() => AppTextField(
    key: const ValueKey('register-password'),
    controller: _passwordController,
    focusNode: _passwordFocusNode,
    label: 'Mật khẩu',
    hint: 'Tối thiểu 8 ký tự',
    obscureText: _obscurePassword,
    textInputAction: TextInputAction.next,
    autofillHints: const [AutofillHints.newPassword],
    autocorrect: false,
    enableSuggestions: false,
    onToggleObscure: () => setState(() => _obscurePassword = !_obscurePassword),
    onFieldSubmitted: (_) => _confirmPasswordFocusNode.requestFocus(),
    validator: _validatePassword,
  );

  Widget _confirmPasswordField() => AppTextField(
    key: const ValueKey('register-confirm-password'),
    controller: _confirmPasswordController,
    focusNode: _confirmPasswordFocusNode,
    label: 'Xác nhận mật khẩu',
    hint: 'Nhập lại mật khẩu',
    obscureText: _obscureConfirm,
    textInputAction: TextInputAction.done,
    autocorrect: false,
    enableSuggestions: false,
    onToggleObscure: () => setState(() => _obscureConfirm = !_obscureConfirm),
    onFieldSubmitted: (_) => _submit(),
    validator: (value) {
      if (value == null || value.isEmpty) {
        return 'Vui lòng xác nhận mật khẩu.';
      }
      if (value != _passwordController.text) {
        return 'Mật khẩu xác nhận không khớp.';
      }
      return null;
    },
  );

  Widget _firstNameField() => AppTextField(
    controller: _firstNameController,
    label: 'Họ',
    hint: 'Nguyễn',
    textInputAction: TextInputAction.next,
    autofillHints: const [AutofillHints.givenName],
    validator: (value) => _validateName(value, 'Họ'),
  );

  Widget _lastNameField() => AppTextField(
    controller: _lastNameController,
    label: 'Tên',
    hint: 'An',
    textInputAction: TextInputAction.next,
    autofillHints: const [AutofillHints.familyName],
    validator: (value) => _validateName(value, 'Tên'),
  );

  String? _validateName(String? value, String label) {
    final name = value?.trim() ?? '';
    if (name.isEmpty) return '$label là bắt buộc.';
    if (name.length > 50) return '$label không được quá 50 ký tự.';
    return null;
  }

  String? _validateEmail(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return 'Email là bắt buộc.';
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
      return 'Email không hợp lệ.';
    }
    return null;
  }

  String? _validatePhone(String? value) {
    final phone = value?.trim() ?? '';
    if (phone.isEmpty) return null;
    if (!RegExp(r'^0\d{9}$').hasMatch(phone)) {
      return 'Số điện thoại phải có 10 chữ số và bắt đầu bằng 0.';
    }
    return null;
  }

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) return 'Mật khẩu là bắt buộc.';
    if (value.length < 8) return 'Mật khẩu phải có ít nhất 8 ký tự.';
    return null;
  }
}

class _RegisterError extends StatelessWidget {
  const _RegisterError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF1F1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF2C9CD)),
      ),
      child: Text(
        message,
        style: const TextStyle(color: CareNestColors.danger, fontSize: 13),
      ),
    );
  }
}
