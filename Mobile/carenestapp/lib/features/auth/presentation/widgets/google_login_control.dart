import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../data/google_auth_service.dart';
import '../../models/auth_result.dart';
import 'google_platform_button.dart';

class GoogleLoginControl extends StatefulWidget {
  const GoogleLoginControl({
    required this.service,
    required this.label,
    required this.onResult,
    this.disabled = false,
    super.key,
  });

  final GoogleAuthService service;
  final String label;
  final ValueChanged<AuthResult> onResult;
  final bool disabled;

  @override
  State<GoogleLoginControl> createState() => _GoogleLoginControlState();
}

class _GoogleLoginControlState extends State<GoogleLoginControl> {
  StreamSubscription<GoogleSignInAccount?>? _subscription;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    if (kIsWeb) {
      _subscription = widget.service.userChanges.listen((account) {
        if (account != null) unawaited(_completeWebSignIn(account));
      });
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  Future<void> _startMobileSignIn() async {
    if (_loading || widget.disabled) return;
    setState(() => _loading = true);
    final result = await widget.service.signIn();
    if (!mounted) return;
    setState(() => _loading = false);
    widget.onResult(result);
  }

  Future<void> _completeWebSignIn(GoogleSignInAccount account) async {
    if (_loading || widget.disabled) return;
    final route = ModalRoute.of(context);
    if (route != null && !route.isCurrent) return;
    setState(() => _loading = true);
    final result = await widget.service.completeSignIn(account);
    if (!mounted) return;
    setState(() => _loading = false);
    widget.onResult(result);
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      ignoring: widget.disabled || _loading,
      child: Opacity(
        opacity: widget.disabled ? 0.55 : 1,
        child: buildGooglePlatformButton(
          label: widget.label,
          loading: _loading,
          onPressed: _startMobileSignIn,
        ),
      ),
    );
  }
}
