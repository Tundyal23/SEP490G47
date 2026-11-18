import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../features/auth/data/auth_service.dart';
import '../../features/auth/models/authenticated_user.dart';
import '../../features/home/presentation/account_screens.dart';
import 'carenest_notification_button.dart';

class CareNestSessionAccountTrigger extends StatefulWidget {
  const CareNestSessionAccountTrigger({super.key, this.compact = false});

  final bool compact;

  @override
  State<CareNestSessionAccountTrigger> createState() =>
      _CareNestSessionAccountTriggerState();
}

class _CareNestSessionAccountTriggerState
    extends State<CareNestSessionAccountTrigger> {
  AuthenticatedUser? _user;

  @override
  void initState() {
    super.initState();
    _restoreUser();
  }

  Future<void> _restoreUser() async {
    final user = await AuthService().restoreUser();
    if (mounted) setState(() => _user = user);
  }

  @override
  Widget build(BuildContext context) {
    final user = _user;
    if (user == null) return const SizedBox.shrink();
    return CareNestAccountTrigger(
      user: user,
      compact: widget.compact,
      showNotifications: false,
    );
  }
}

class CareNestAccountTrigger extends StatelessWidget {
  const CareNestAccountTrigger({
    super.key,
    required this.user,
    this.compact = false,
    this.onLogout,
    this.showNotifications = true,
    this.showMessages = false,
  });

  final AuthenticatedUser user;
  final bool compact;
  final Future<void> Function()? onLogout;
  final bool showNotifications;
  final bool showMessages;

  @override
  Widget build(BuildContext context) {
    final useCompactLayout = compact || MediaQuery.sizeOf(context).width < 520;
    if (!showNotifications && !showMessages) {
      return _buildAccountButton(context, useCompactLayout);
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showMessages) ...[
          IconButton(
            tooltip: 'Tin nhắn',
            constraints: const BoxConstraints(minWidth: 38, minHeight: 38),
            padding: const EdgeInsets.all(7),
            style: IconButton.styleFrom(
              backgroundColor: Colors.white,
              side: const BorderSide(color: CareNestColors.border),
            ),
            onPressed: () =>
                Navigator.of(context).pushNamed('/messages', arguments: user),
            icon: const Icon(Icons.chat_bubble_outline_rounded, size: 21),
          ),
          SizedBox(width: compact ? 5 : 9),
        ],
        if (showNotifications) ...[
          CareNestNotificationButton(user: user, compact: compact),
          SizedBox(width: compact ? 5 : 9),
        ],
        _buildAccountButton(context, useCompactLayout),
      ],
    );
  }

  Widget _buildAccountButton(BuildContext context, bool useCompactLayout) {
    return InkWell(
      key: const ValueKey('account-trigger'),
      onTap: () => showAccountMenuForUser(context, user, onLogout: onLogout),
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: EdgeInsets.fromLTRB(5, 5, useCompactLayout ? 5 : 10, 5),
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
            if (!useCompactLayout) ...[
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
