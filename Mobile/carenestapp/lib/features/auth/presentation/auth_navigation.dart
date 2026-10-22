import 'package:flutter/material.dart';

import '../../home/presentation/home_page.dart';
import '../../moderator/presentation/moderator_shell.dart';
import '../models/authenticated_user.dart';
import '../models/auth_result.dart';

void navigateAfterAuthentication(BuildContext context, AuthResult result) {
  final user = result.data?['user'];
  final userData = user is Map<String, dynamic> ? user : null;
  if (userData == null) return;
  final authenticatedUser = AuthenticatedUser.fromJson(userData);

  if (authenticatedUser.hasRole('moderator')) {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) =>
            ModeratorShell(moderatorName: authenticatedUser.displayName),
      ),
      (_) => false,
    );
    return;
  }

  Navigator.of(context).pushAndRemoveUntil(
    MaterialPageRoute(builder: (_) => HomePage(user: authenticatedUser)),
    (_) => false,
  );
}
