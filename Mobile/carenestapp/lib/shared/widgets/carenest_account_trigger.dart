import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../features/auth/models/authenticated_user.dart';
import '../../features/home/presentation/account_screens.dart';
import 'carenest_notification_button.dart';

class CareNestAccountTrigger extends StatelessWidget {
  const CareNestAccountTrigger({
    super.key,
    required this.user,
    this.compact = false,
    this.onLogout,
  });

  final AuthenticatedUser user;
  final bool compact;
  final Future<void> Function()? onLogout;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CareNestNotificationButton(user: user, compact: compact),
        SizedBox(width: compact ? 5 : 9),
        _buildAccountButton(context),
      ],
    );
  }

  Widget _buildAccountButton(BuildContext context) {
    return InkWell(
      onTap: () => showAccountMenuForUser(context, user, onLogout: onLogout),
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: EdgeInsets.fromLTRB(5, 5, compact ? 5 : 10, 5),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: CareNestColors.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: CareNestColors.mist,
              backgroundImage: user.avatarUrl == null
                  ? null
                  : NetworkImage(user.avatarUrl!),
              child: user.avatarUrl == null
                  ? Text(
                      user.initial,
                      style: const TextStyle(
                        color: CareNestColors.forest,
                        fontWeight: FontWeight.w800,
                      ),
                    )
                  : null,
            ),
            if (!compact) ...[
              const SizedBox(width: 9),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 135),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: CareNestColors.ink,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      user.roleLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: CareNestColors.muted,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              const Icon(
                Icons.expand_more_rounded,
                size: 18,
                color: CareNestColors.muted,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
