import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/auth_shell.dart';
import '../data/auth_service.dart';
import 'choose_role_screen.dart';
import 'forgot_password_screen.dart';
import 'register_screen.dart';
import 'verification_pending_screen.dart';
import '../../home/presentation/home_screen.dart';
import 'session_gate.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.successMessage});

  final String? successMessage;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _authService = AuthService();

  bool _obscurePassword = true;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    if (widget.successMessage != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(widget.successMessage!)));
      });
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusManager.instance.primaryFocus?.unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final result = await _authService.login(
      email: _emailController.text,
      password: _passwordController.text,
      rememberSession: true,
    );

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (result.needsVerification) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => VerificationPendingScreen(
            email: _emailController.text.trim(),
            message: result.message,
          ),
        ),
      );
      return;
    }

    if (!result.success) {
      setState(() => _errorMessage = result.message);
      return;
    }

    // Lấy Tên và Email thực tế từ dữ liệu trả về của API
    final user = result.data?['user'];
    final fullName = user is Map<String, dynamic>
        ? (user['fullName'] as String? ?? user['email'] as String? ?? 'Người dùng')
        : 'Người dùng';
    final userEmail = user is Map<String, dynamic>
        ? (user['email'] as String? ?? _emailController.text.trim())
        : _emailController.text.trim();

    // Kiểm tra danh sách vai trò của người dùng
    final roles = user is Map<String, dynamic> && user['roles'] is List
        ? (user['roles'] as List).map((e) => e.toString()).toList()
        : <String>[];

    final hasRole = roles.any((r) =>
        r.toLowerCase() == 'family' || r.toLowerCase() == 'caregiver');

    if (!hasRole) {
      // Người dùng mới hoặc chưa chọn vai trò -> Điều hướng tới màn hình Chọn vai trò
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => ChooseRoleScreen(
            fullName: fullName,
            email: userEmail,
          ),
        ),
        (route) => false,
      );
    } else {
      // Đã có vai trò -> Điều hướng vào HomeScreen với vai trò tương ứng
      final role = roles.firstWhere(
        (r) => r.toLowerCase() == 'family' || r.toLowerCase() == 'caregiver',
        orElse: () => 'Family',
      );
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => HomeScreen(
            fullName: fullName,
            email: userEmail,
            role: role,
          ),
        ),
        (route) => false,
      );
    }
    Navigator.of(
      context,
    ).pushReplacement(MaterialPageRoute(builder: (_) => const SessionGate()));
  }

  void _showComingSoon(String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$feature đang được cấu hình cho ứng dụng CareNest.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AuthShell(
      contentMaxWidth: 390,
      activePage: 'login',
      onRegisterTap: () =>
          Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => const RegisterScreen())),
      child: AuthCard(
        child: AutofillGroup(
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Text(
                    'Đăng nhập',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                const SizedBox(height: 8),
                Center(
                  child: Text(
                    'Chào mừng bạn quay lại CareNest',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
                if (_errorMessage != null) ...[
                  const SizedBox(height: 20),
                  _ErrorBanner(message: _errorMessage!),
                ],
                const SizedBox(height: 26),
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
                  controller: _passwordController,
                  label: 'Mật khẩu',
                  hint: 'Nhập mật khẩu',
                  obscureText: _obscurePassword,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.password],
                  onToggleObscure: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
                  onFieldSubmitted: (_) => _submit(),
                  validator: (value) => value == null || value.isEmpty
                      ? 'Vui lòng nhập mật khẩu.'
                      : null,
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const ForgotPasswordScreen(),
                      ),
                    ),
                    child: const Text('Quên mật khẩu?'),
                  ),
                ),
                const SizedBox(height: 4),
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
                      : const Text('Đăng nhập'),
                ),
                const SizedBox(height: 20),
                const AuthDivider(),
                const SizedBox(height: 20),
                GoogleAuthButton(
                  label: 'Tiếp tục với Google',
                  onPressed: () => _showComingSoon('Đăng nhập Google'),
                ),
                const SizedBox(height: 20),
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'Chưa có tài khoản? ',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    TextButton(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const RegisterScreen(),
                        ),
                      ),
                      child: const Text('Đăng ký ngay'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String? _validateEmail(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return 'Vui lòng nhập email.';
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
      return 'Email không hợp lệ.';
    }
    return null;
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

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
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.error_outline_rounded, color: CareNestColors.danger),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: CareNestColors.danger,
                fontSize: 13,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
