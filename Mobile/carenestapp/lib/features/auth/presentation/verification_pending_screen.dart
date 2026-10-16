import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/carenest_brand.dart';
import '../data/auth_service.dart';
import 'login_screen.dart';

class VerificationPendingScreen extends StatefulWidget {
  const VerificationPendingScreen({
    super.key,
    required this.email,
    required this.message,
  });

  final String email;
  final String message;

  @override
  State<VerificationPendingScreen> createState() =>
      _VerificationPendingScreenState();
}

class _VerificationPendingScreenState extends State<VerificationPendingScreen> {
  final _authService = AuthService();
  final _controllers = List.generate(6, (_) => TextEditingController());
  final _focusNodes = List.generate(6, (_) => FocusNode());

  Timer? _timer;
  int _resendSeconds = 60;
  bool _isVerifying = false;
  bool _isResending = false;
  String? _errorMessage;

  String get _otp => _controllers.map((controller) => controller.text).join();

  @override
  void initState() {
    super.initState();
    _startResendCountdown();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNodes.first.requestFocus();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (final controller in _controllers) {
      controller.dispose();
    }
    for (final focusNode in _focusNodes) {
      focusNode.dispose();
    }
    super.dispose();
  }

  void _startResendCountdown() {
    _timer?.cancel();
    setState(() => _resendSeconds = 60);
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

  void _handleOtpChanged(int index, String value) {
    final digits = value.replaceAll(RegExp(r'\D'), '');

    if (digits.length > 1) {
      _fillPastedCode(digits);
      return;
    }

    if (digits.isNotEmpty) {
      _controllers[index].value = TextEditingValue(
        text: digits,
        selection: const TextSelection.collapsed(offset: 1),
      );
      if (index < 5) {
        _focusNodes[index + 1].requestFocus();
      } else {
        _focusNodes[index].unfocus();
        if (_otp.length == 6) _verifyOtp();
      }
    } else if (index > 0) {
      _focusNodes[index - 1].requestFocus();
    }

    if (_errorMessage != null) setState(() => _errorMessage = null);
  }

  void _fillPastedCode(String value) {
    final digits = value.replaceAll(RegExp(r'\D'), '');
    for (var index = 0; index < _controllers.length; index++) {
      _controllers[index].text = index < digits.length ? digits[index] : '';
    }
    if (digits.length >= 6) {
      _focusNodes.last.unfocus();
      _verifyOtp();
    } else {
      _focusNodes[digits.length.clamp(0, 5).toInt()].requestFocus();
    }
    setState(() => _errorMessage = null);
  }

  Future<void> _verifyOtp() async {
    if (_isVerifying) return;
    FocusManager.instance.primaryFocus?.unfocus();
    if (_otp.length != 6) {
      setState(() => _errorMessage = 'Vui lòng nhập đầy đủ mã OTP gồm 6 số.');
      return;
    }

    setState(() {
      _isVerifying = true;
      _errorMessage = null;
    });

    final result = await _authService.verifyEmail(
      email: widget.email,
      otpCode: _otp,
    );

    if (!mounted) return;
    setState(() => _isVerifying = false);

    if (!result.success) {
      setState(() => _errorMessage = result.message);
      _selectOtpForRetry();
      return;
    }

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => LoginScreen(successMessage: result.message),
      ),
      (_) => false,
    );
  }

  Future<void> _resendOtp() async {
    if (_resendSeconds > 0 || _isResending || _isVerifying) return;

    setState(() {
      _isResending = true;
      _errorMessage = null;
    });

    final result = await _authService.resendVerification(email: widget.email);

    if (!mounted) return;
    setState(() => _isResending = false);

    if (!result.success) {
      setState(() => _errorMessage = result.message);
      return;
    }

    for (final controller in _controllers) {
      controller.clear();
    }
    _focusNodes.first.requestFocus();
    _startResendCountdown();
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(result.message)));
  }

  void _selectOtpForRetry() {
    for (final controller in _controllers) {
      controller.clear();
    }
    _focusNodes.first.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: CareNestColors.mist,
      body: SafeArea(
        child: Stack(
          children: [
            const Positioned(
              top: -80,
              right: -60,
              child: _OtpAmbientCircle(size: 220, color: Color(0x2EF2A66F)),
            ),
            const Positioned(
              bottom: -100,
              left: -70,
              child: _OtpAmbientCircle(size: 260, color: Color(0x21176B5B)),
            ),
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(30, 28, 30, 30),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.97),
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(color: Colors.white),
                      boxShadow: [
                        BoxShadow(
                          color: CareNestColors.forestDark.withValues(
                            alpha: 0.1,
                          ),
                          blurRadius: 42,
                          offset: const Offset(0, 20),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        const CareNestBrand(),
                        const SizedBox(height: 30),
                        Container(
                          width: 80,
                          height: 80,
                          decoration: const BoxDecoration(
                            color: CareNestColors.cream,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.mark_email_read_rounded,
                            size: 39,
                            color: CareNestColors.forest,
                          ),
                        ),
                        const SizedBox(height: 22),
                        Text(
                          'Xác thực email',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'CareNest đã gửi mã OTP gồm 6 số đến',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          widget.email,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: CareNestColors.forestDark,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (widget.message.isNotEmpty) ...[
                          const SizedBox(height: 9),
                          Text(
                            widget.message,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ],
                        const SizedBox(height: 26),
                        _buildOtpFields(),
                        if (_errorMessage != null) ...[
                          const SizedBox(height: 16),
                          _OtpError(message: _errorMessage!),
                        ],
                        const SizedBox(height: 24),
                        ElevatedButton(
                          onPressed: _isVerifying ? null : _verifyOtp,
                          child: _isVerifying
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.4,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text('Xác nhận mã OTP'),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          'Bạn chưa nhận được mã?',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 4),
                        TextButton.icon(
                          onPressed: _resendSeconds == 0 && !_isResending
                              ? _resendOtp
                              : null,
                          icon: _isResending
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.refresh_rounded, size: 19),
                          label: Text(
                            _resendSeconds > 0
                                ? 'Gửi lại sau ${_formatSeconds(_resendSeconds)}'
                                : 'Gửi lại mã OTP',
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextButton(
                          onPressed: () => Navigator.of(context)
                              .pushAndRemoveUntil(
                                MaterialPageRoute(
                                  builder: (_) => const LoginScreen(),
                                ),
                                (_) => false,
                              ),
                          child: const Text('Quay lại đăng nhập'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOtpFields() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final gap = constraints.maxWidth < 390 ? 6.0 : 10.0;
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var index = 0; index < 6; index++) ...[
              Flexible(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 58),
                  child: SizedBox(
                    height: 62,
                    child: TextField(
                      controller: _controllers[index],
                      focusNode: _focusNodes[index],
                      keyboardType: TextInputType.number,
                      textInputAction: index == 5
                          ? TextInputAction.done
                          : TextInputAction.next,
                      textAlign: TextAlign.center,
                      autofillHints: index == 0
                          ? const [AutofillHints.oneTimeCode]
                          : null,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(index == 0 ? 6 : 1),
                      ],
                      style: const TextStyle(
                        color: CareNestColors.ink,
                        fontSize: 23,
                        fontWeight: FontWeight.w700,
                      ),
                      decoration: const InputDecoration(
                        counterText: '',
                        contentPadding: EdgeInsets.zero,
                      ),
                      onChanged: (value) => _handleOtpChanged(index, value),
                      onSubmitted: (_) {
                        if (index == 5) _verifyOtp();
                      },
                    ),
                  ),
                ),
              ),
              if (index < 5) SizedBox(width: gap),
            ],
          ],
        );
      },
    );
  }

  String _formatSeconds(int seconds) {
    return '00:${seconds.toString().padLeft(2, '0')}';
  }
}

class _OtpError extends StatelessWidget {
  const _OtpError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF1F1),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFFF2C9CD)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.error_outline_rounded,
            size: 20,
            color: CareNestColors.danger,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: CareNestColors.danger,
                fontSize: 13,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OtpAmbientCircle extends StatelessWidget {
  const _OtpAmbientCircle({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}
