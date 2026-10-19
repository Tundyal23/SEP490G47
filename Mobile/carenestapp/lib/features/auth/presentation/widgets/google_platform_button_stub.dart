import 'package:flutter/material.dart';

import '../../../../shared/widgets/auth_shell.dart';

Widget buildGooglePlatformButton({
  required String label,
  required bool loading,
  required VoidCallback? onPressed,
}) {
  return GoogleAuthButton(
    label: label,
    loading: loading,
    onPressed: onPressed,
  );
}
