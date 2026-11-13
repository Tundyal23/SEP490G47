import 'package:flutter/material.dart';
import 'package:google_sign_in_web/web_only.dart' as web;

import '../../../../shared/widgets/auth_shell.dart';

Widget buildGooglePlatformButton({
  required String label,
  required bool loading,
  required VoidCallback? onPressed,
}) {
  if (loading) {
    return GoogleAuthButton(label: label, loading: true, onPressed: null);
  }

  return SizedBox(
    width: double.infinity,
    height: 44,
    child: Center(
      child: web.renderButton(
        configuration: web.GSIButtonConfiguration(
          type: web.GSIButtonType.standard,
          theme: web.GSIButtonTheme.outline,
          size: web.GSIButtonSize.large,
          text: label.contains('Đăng ký')
              ? web.GSIButtonText.signupWith
              : web.GSIButtonText.continueWith,
          shape: web.GSIButtonShape.rectangular,
          logoAlignment: web.GSIButtonLogoAlignment.left,
          minimumWidth: 320,
          locale: 'vi',
        ),
      ),
    ),
  );
}
