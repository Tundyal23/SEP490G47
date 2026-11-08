import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../features/auth/models/authenticated_user.dart';
import '../../features/notifications/data/notification_realtime_service.dart';
import '../../features/notifications/data/notification_service.dart';
import '../../features/notifications/models/app_notification.dart';

class CareNestNotificationButton extends StatefulWidget {
  const CareNestNotificationButton({
    super.key,
    required this.user,
    this.compact = false,
  });

  final AuthenticatedUser user;
  final bool compact;

  @override
  State<CareNestNotificationButton> createState() =>
      _CareNestNotificationButtonState();
}

class _CareNestNotificationButtonState
    extends State<CareNestNotificationButton> {
  final _service = NotificationService();
  final _realtime = NotificationRealtimeService.shared;
  Timer? _timer;
  StreamSubscription<void>? _realtimeSubscription;
  int _unreadCount = 0;
  bool _refreshing = false;

  @override
  void initState() {
    super.initState();
    _realtimeSubscription = _realtime.changes.listen((_) => _refresh());
    _realtime.acquire(widget.user.id);
    _refresh();
    _timer = Timer.periodic(const Duration(seconds: 20), (_) => _refresh());
  }

  @override
  void didUpdateWidget(CareNestNotificationButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.user.id == widget.user.id) return;
    _realtime.release();
    _realtime.acquire(widget.user.id);
    _refresh();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _realtimeSubscription?.cancel();
    _realtime.release();
    super.dispose();
  }

  Future<void> _refresh() async {
    if (_refreshing) return;
    _refreshing = true;
    try {
      final count = await _service.getUnreadCount();
      if (mounted && count != _unreadCount) {
        setState(() => _unreadCount = count);
      }
    } catch (_) {
    } finally {
      _refreshing = false;
    }
  }

  Future<void> _openNotifications() async {
    if (MediaQuery.sizeOf(context).width >= 760) {
      await showDialog<void>(
        context: context,
        barrierColor: Colors.transparent,
        builder: (dialogContext) => Dialog(
          alignment: Alignment.topRight,
          insetPadding: const EdgeInsets.only(top: 76, right: 22),
          backgroundColor: Colors.transparent,
          elevation: 0,
          child: _NotificationPreviewPanel(
            service: _service,
            onOpenAll: () {
              Navigator.pop(dialogContext);
              Navigator.of(context)
                  .pushNamed('/notifications', arguments: widget.user);
            },
            onOpenItem: (item) async {
              if (!item.isRead) await _service.markRead(item.id);
              if (!dialogContext.mounted || !mounted) return;
              Navigator.pop(dialogContext);
              await Navigator.of(context).pushNamed(
                '/notifications?notificationId=${Uri.encodeComponent(item.id)}',
                arguments: widget.user,
              );
            },
            onChanged: _refresh,
          ),
        ),
      );
      await _refresh();
      return;
    }
    await Navigator.of(context)
        .pushNamed('/notifications', arguments: widget.user);
    await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        IconButton(
          onPressed: _openNotifications,
          tooltip: 'Thông báo',
          icon: Icon(
            Icons.notifications_none_rounded,
            size: widget.compact ? 20 : 21,
          ),
          color: CareNestColors.ink,
          constraints: BoxConstraints.tightFor(
            width: widget.compact ? 40 : 48,
            height: widget.compact ? 40 : 48,
          ),
          style: IconButton.styleFrom(
            backgroundColor: Colors.white,
            side: const BorderSide(color: CareNestColors.border),
          ),
        ),
        if (_unreadCount > 0)
          Positioned(
            right: widget.compact ? -4 : -3,
            top: widget.compact ? -5 : -4,
            child: Container(
              constraints: BoxConstraints(
                minWidth: widget.compact ? 18 : 19,
                minHeight: widget.compact ? 18 : 19,
              ),
              padding: EdgeInsets.symmetric(horizontal: widget.compact ? 4 : 5),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: const Color(0xFFE5484D),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: Colors.white, width: 2),
              ),
              child: Text(
                _unreadCount > 99 ? '99+' : '$_unreadCount',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: widget.compact ? 9 : 9.5,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _NotificationPreviewPanel extends StatefulWidget {
  const _NotificationPreviewPanel({
    required this.service,
    required this.onOpenAll,
    required this.onOpenItem,
    required this.onChanged,
  });

  final NotificationService service;
  final VoidCallback onOpenAll;
  final ValueChanged<AppNotification> onOpenItem;
  final Future<void> Function() onChanged;

  @override
  State<_NotificationPreviewPanel> createState() =>
      _NotificationPreviewPanelState();
}

class _NotificationPreviewPanelState extends State<_NotificationPreviewPanel> {
  late Future<List<AppNotification>> _future;
  bool _markingAll = false;

  @override
  void initState() {
    super.initState();
    _future = widget.service.getNotifications(pageSize: 4);
  }

  Future<void> _markAll() async {
    if (_markingAll) return;
    setState(() => _markingAll = true);
    try {
      await widget.service.markAllRead();
      await widget.onChanged();
      if (mounted) {
        setState(() => _future = widget.service.getNotifications(pageSize: 4));
      }
    } finally {
      if (mounted) setState(() => _markingAll = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 410,
      constraints: const BoxConstraints(maxHeight: 560),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFCF7),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: CareNestColors.peach.withValues(alpha: 0.55)),
        boxShadow: [
          BoxShadow(
            color: CareNestColors.ink.withValues(alpha: 0.16),
            blurRadius: 32,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 15, 12, 12),
            child: Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Thông báo',
                        style: TextStyle(
                          color: CareNestColors.ink,
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Những cập nhật quan trọng',
                        style: TextStyle(
                          color: CareNestColors.muted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                OutlinedButton(
                  onPressed: widget.onOpenAll,
                  child: const Text('Xem tất cả'),
                ),
                const SizedBox(width: 7),
                OutlinedButton(
                  onPressed: _markingAll ? null : _markAll,
                  child: Text(_markingAll ? 'Đang xử lý' : 'Đánh dấu đã đọc'),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: CareNestColors.border),
          Flexible(
            child: FutureBuilder<List<AppNotification>>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const SizedBox(
                    height: 190,
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                final items = snapshot.data ?? const <AppNotification>[];
                if (items.isEmpty) {
                  return const SizedBox(
                    height: 190,
                    child: Center(child: Text('Bạn chưa có thông báo nào.')),
                  );
                }
                return ListView.separated(
                  shrinkWrap: true,
                  padding: const EdgeInsets.all(11),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 9),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    return _NotificationPreviewItem(
                      item: item,
                      onTap: () => widget.onOpenItem(item),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _NotificationPreviewItem extends StatelessWidget {
  const _NotificationPreviewItem({required this.item, required this.onTap});

  final AppNotification item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: item.isRead ? Colors.white : const Color(0xFFFFF7ED),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: BorderSide(
        color: item.isRead
            ? CareNestColors.border
            : CareNestColors.peach.withValues(alpha: 0.75),
      ),
    ),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.all(13),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    item.title,
                    style: const TextStyle(
                      color: CareNestColors.ink,
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                if (!item.isRead)
                  const CircleAvatar(
                    radius: 4,
                    backgroundColor: CareNestColors.peach,
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 5,
              children: [
                _PreviewChip(label: item.typeLabel),
                if (item.senderLabel?.isNotEmpty == true)
                  _PreviewChip(label: 'Từ ${item.senderLabel}', neutral: true),
              ],
            ),
            const SizedBox(height: 7),
            Text(
              item.content,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: CareNestColors.muted,
                fontSize: 12,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              _previewTime(item.createdAt),
              style: const TextStyle(
                color: CareNestColors.muted,
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _PreviewChip extends StatelessWidget {
  const _PreviewChip({required this.label, this.neutral = false});

  final String label;
  final bool neutral;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
    decoration: BoxDecoration(
      color: neutral ? CareNestColors.mist : const Color(0xFFFFF1E6),
      borderRadius: BorderRadius.circular(999),
      border: Border.all(
        color: neutral ? CareNestColors.border : CareNestColors.peach,
      ),
    ),
    child: Text(
      label,
      style: TextStyle(
        color: neutral ? CareNestColors.muted : CareNestColors.forest,
        fontSize: 10,
        fontWeight: FontWeight.w800,
      ),
    ),
  );
}

String _previewTime(DateTime time) =>
    '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')} '
    '${time.day.toString().padLeft(2, '0')}/${time.month.toString().padLeft(2, '0')}/${time.year}';
