import 'package:flutter/material.dart';

import '../models/authenticated_user.dart';
import '../models/auth_result.dart';
import 'session_gate.dart';

void navigateAfterAuthentication(BuildContext context, AuthResult result) {
  final user = result.data?['user'];
  final userData = user is Map<String, dynamic> ? user : null;
  if (userData == null) return;
  final authenticatedUser = AuthenticatedUser.fromJson(userData);

  if (authenticatedUser.hasRole('admin')) {
    Navigator.of(context).pushNamedAndRemoveUntil(
      '/admin',
      (_) => false,
      arguments: authenticatedUser,
    );
    return;
  }

  if (authenticatedUser.hasRole('manager')) {
    Navigator.of(context).pushNamedAndRemoveUntil(
      '/manager',
      (_) => false,
      arguments: authenticatedUser,
    );
    return;
  }

  if (authenticatedUser.hasRole('financestaff')) {
    Navigator.of(context).pushNamedAndRemoveUntil(
      '/finance',
      (_) => false,
      arguments: authenticatedUser,
    );
    return;
  }

  if (authenticatedUser.hasRole('moderator')) {
    Navigator.of(context).pushNamedAndRemoveUntil(
      '/moderator',
      (_) => false,
      arguments: authenticatedUser,
    );
    return;
  }

  Navigator.of(context).pushAndRemoveUntil(
    MaterialPageRoute(builder: (_) => const SessionGate()),
    (_) => false,
  );
}
