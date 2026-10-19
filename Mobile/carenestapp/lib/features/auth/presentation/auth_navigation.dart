import 'package:flutter/material.dart';

import '../../moderator/presentation/moderator_shell.dart';
import '../models/auth_result.dart';
import 'welcome_screen.dart';

void navigateAfterAuthentication(BuildContext context, AuthResult result) {
  final user = result.data?['user'];
  final userData = user is Map<String, dynamic> ? user : null;
  final firstName = userData?['firstName']?.toString().trim() ?? '';
  final lastName = userData?['lastName']?.toString().trim() ?? '';
  final name = [firstName, lastName].where((part) => part.isNotEmpty).join(' ');
  final displayName = name.isNotEmpty
      ? name
      : userData?['email']?.toString() ?? 'bạn';

  final roles = userData?['roles'] is List
      ? (userData!['roles'] as List)
            .map((role) => role.toString().toLowerCase())
            .toSet()
      : <String>{};

  if (roles.contains('moderator')) {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => ModeratorShell(moderatorName: displayName),
      ),
      (_) => false,
    );
    return;
  }

  Navigator.of(context).pushAndRemoveUntil(
    MaterialPageRoute(builder: (_) => WelcomeScreen(fullName: displayName)),
    (_) => false,
  );
}
