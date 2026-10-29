import 'package:flutter/material.dart';

import '../models/authenticated_user.dart';
import '../models/auth_result.dart';

void navigateAfterAuthentication(BuildContext context, AuthResult result) {
  final user = result.data?['user'];
  final userData = user is Map<String, dynamic> ? user : null;
  if (userData == null) return;
  final authenticatedUser = AuthenticatedUser.fromJson(userData);

  if (authenticatedUser.hasRole('moderator')) {
    Navigator.of(context).pushNamedAndRemoveUntil(
      '/moderator',
      (_) => false,
      arguments: authenticatedUser,
    );
    return;
  }

  Navigator.of(context)
      .pushNamedAndRemoveUntil('/', (_) => false, arguments: authenticatedUser);
}
