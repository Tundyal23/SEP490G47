import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/carenest_account_trigger.dart';
import '../../../shared/widgets/carenest_brand.dart';
import '../../auth/models/authenticated_user.dart';
import '../../home/presentation/screen/profile_screen.dart';
import '../../jobs/data/care_request_service.dart';
import '../../messages/data/message_service.dart';
import '../../subscription/presentation/subscription_screen.dart';
import '../data/notification_realtime_service.dart';
import '../data/notification_service.dart';
import '../models/app_notification.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({
    super.key,
    required this.user,
    this.initialNotificationId,
  });

  final AuthenticatedUser user;
  final String? initialNotificationId;

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  final _service = NotificationService();
  final _careRequestService = CareRequestService();
  final _messageService = MessageService();
  final _realtime = NotificationRealtimeService.shared;
  Timer? _timer;
  StreamSubscription<void>? _realtimeSubscription;
  List<AppNotification> _items = const [];
  AppNotification? _selected;
  bool _loading = true;
  bool _markingAll = false;
  bool _unreadOnly = false;
  bool _initialSelectionApplied = false;
  String? _error;

  int get _unreadCount => _items.where((item) => !item.isRead).length;
  List<AppNotification> get _visibleItems => _unreadOnly
      ? _items.where((item) => !item.isRead).toList(growable: false)
      : _items;

  @override
  void initState() {
    super.initState();
    _realtimeSubscription = _realtime.changes.listen(
      (_) => _load(silent: true),
    );
    _realtime.acquire(widget.user.id);
    _load();
    _timer = Timer.periodic(
      const Duration(seconds: 15),
      (_) => _load(silent: true),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _realtimeSubscription?.cancel();
    _realtime.release();
    super.dispose();
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent && mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final items = await _service.getNotifications();
      if (!mounted) return;
      final selectedId = _selected?.id;
      AppNotification? selected;
      if (selectedId != null) {
        for (final item in items) {
          if (item.id == selectedId) {
            selected = item;
            break;
          }
        }
      }
      setState(() {
        _items = items;
        if (!_initialSelectionApplied && widget.initialNotificationId != null) {
          _initialSelectionApplied = true;
          for (final item in items) {
            if (item.id == widget.initialNotificationId) {
              selected = item;
              break;
            }
          }
        }
        _selected = selected ?? (items.isEmpty ? null : items.first);
        _loading = false;
        _error = null;
      });
    } catch (error) {
      if (!mounted || silent) return;
      setState(() {
        _loading = false;
        _error = _errorText(error);
      });
    }
  }

  Future<AppNotification> _markRead(AppNotification item) async {
    if (item.isRead) return item;
    try {
      final updated = await _service.markRead(item.id);
      if (mounted) {
        setState(() {
          _items = _items
              .map((current) => current.id == item.id ? updated : current)
              .toList(growable: false);
          if (_selected?.id == item.id) _selected = updated;
        });
      }
      return updated;
    } catch (error) {
      if (mounted) _notify(_errorText(error), error: true);
      return item;
    }
  }

  Future<void> _markAllRead() async {
    if (_markingAll || _unreadCount == 0) return;
    setState(() => _markingAll = true);
    try {
      await _service.markAllRead();
      if (!mounted) return;
      final now = DateTime.now();
      setState(() {
        _items = _items
            .map((item) => item.copyWith(isRead: true, readAt: now))
            .toList(growable: false);
        final selected = _selected;
        if (selected != null) {
          _selected = selected.copyWith(isRead: true, readAt: now);
        }
      });
    } catch (error) {
      if (mounted) _notify(_errorText(error), error: true);
    } finally {
      if (mounted) setState(() => _markingAll = false);
    }
  }

  Future<void> _select(AppNotification item, {required bool mobile}) async {
    final updated = await _markRead(item);
    if (!mounted) return;
    setState(() => _selected = updated);
    if (mobile) await _showMobileDetail(updated);
  }

  Future<void> _showMobileDetail(AppNotification item) =>
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (context) => DraggableScrollableSheet(
          initialChildSize: 0.66,
          minChildSize: 0.45,
          maxChildSize: 0.9,
          expand: false,
          builder: (context, controller) => Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
            ),
            child: SingleChildScrollView(
              controller: controller,
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 30),
              child: Column(
                children: [
                  SizedBox(
                    height: 38,
                    child: Stack(
                      alignment: Alignment.topCenter,
                      children: [
                        Container(
                          width: 44,
                          height: 5,
                          margin: const EdgeInsets.only(top: 4),
                          decoration: BoxDecoration(
                            color: CareNestColors.border,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                        Align(
                          alignment: Alignment.topRight,
                          child: IconButton(
                            onPressed: () => Navigator.pop(context),
                            tooltip: 'Đóng',
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.close_rounded),
                          ),
                        ),
                      ],
                    ),
                  ),
                  _NotificationDetail(
                    item: item,
                    mobile: true,
                    onOpen: () {
                      Navigator.pop(context);
                      _openRelated(item);
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      );

  bool _canManageApplication(AppNotification item) =>
      item.type == 23 && widget.user.hasRole('family');

  Future<Map<String, dynamic>?> _findRelatedApplication(
    AppNotification notification,
  ) async {
    final careRequestId = notification.relatedEntityId;
    if (careRequestId == null || careRequestId.isEmpty) return null;

    final data = await _careRequestService.familyApplications(careRequestId);
    final raw = data['applications'];
    final applications = raw is List
        ? raw
              .whereType<Map>()
              .map((item) => Map<String, dynamic>.from(item))
              .toList(growable: false)
        : <Map<String, dynamic>>[];
    if (applications.isEmpty) return null;

    final sender = notification.senderLabel?.trim().toLowerCase();
    if (sender?.isNotEmpty == true) {
      for (final application in applications) {
        final caregiver = application['caregiver'];
        if (caregiver is! Map) continue;
        final name = caregiver['fullName']?.toString().trim().toLowerCase();
        if (name == sender) return application;
      }
    }

    for (final application in applications) {
      if (application['canReview'] == true) return application;
    }
    return applications.first;
  }

  Future<void> _showApplicationDetail(AppNotification notification) async {
    try {
      final application = await _findRelatedApplication(notification);
      if (!mounted) return;
      if (application == null) {
        _notify('Không tìm thấy đơn ứng tuyển liên quan.', error: true);
        return;
      }
      await showDialog<void>(
        context: context,
        barrierColor: Colors.black.withValues(alpha: 0.48),
        builder: (_) => _CareApplicationDetailDialog(
          application: application,
          careRequestTitle: _careRequestTitle(notification, application),
          service: _careRequestService,
          onOpenProfile: _openCaregiverProfile,
        ),
      );
    } catch (error) {
      if (mounted) _notify(_applicationError(error), error: true);
    }
  }

  Future<void> _approveRelatedApplication(AppNotification notification) async {
    try {
      final application = await _findRelatedApplication(notification);
      if (!mounted) return;
      if (application == null) {
        _notify('Không tìm thấy đơn ứng tuyển liên quan.', error: true);
        return;
      }
      if (application['canReview'] != true) {
        await _showApplicationDetail(notification);
        return;
      }
      final caregiver = application['caregiver'] is Map
          ? Map<String, dynamic>.from(application['caregiver'] as Map)
          : <String, dynamic>{};
      final accepted = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Chấp nhận đơn ứng tuyển?'),
          content: Text(
            'Bạn có chắc muốn chấp nhận đơn của '
            '${caregiver['fullName'] ?? 'người chăm sóc này'} không?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Đóng'),
            ),
            FilledButton.icon(
              onPressed: () => Navigator.pop(context, true),
              icon: const Icon(Icons.check_circle_outline_rounded),
              label: const Text('Đồng ý'),
            ),
          ],
        ),
      );
      if (accepted != true) return;
      final result = await _careRequestService.reviewApplication(
        applicationId: application['id']?.toString() ?? '',
        approve: true,
      );
      if (!mounted) return;
      _notify(result.message, error: !result.success);
    } catch (error) {
      if (mounted) _notify(_applicationError(error), error: true);
    }
  }

  String _careRequestTitle(
    AppNotification notification,
    Map<String, dynamic> application,
  ) => application['careRequestTitle']?.toString() ?? notification.title;

  Future<void> _openCaregiverProfile(
    Map<String, dynamic> caregiver,
    bool canMessage,
  ) {
    final fullName = caregiver['fullName']?.toString() ?? 'Người chăm sóc';
    final caregiverUserId = caregiver['userId']?.toString().trim() ?? '';
    final profile = <String, dynamic>{
      'firstName': fullName,
      'lastName': '',
      'avatarUrl': caregiver['avatarUrl'],
      'phoneNumber': caregiver['phoneNumber'],
      'city': caregiver['city'],
      'district': caregiver['district'],
      'yearsOfExperience': caregiver['yearsOfExperience'],
      'expectedSalaryMin': caregiver['expectedRateMin'],
      'expectedSalaryMax': caregiver['expectedRateMax'],
      'verificationStatusCode': caregiver['verificationStatus'],
    };
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProfileScreen(
          fullName: fullName,
          email: '',
          role: 'Caregiver',
          initialProfileData: profile,
          readOnly: true,
          onMessage: canMessage && caregiverUserId.isNotEmpty
              ? () => _openConversation(caregiverUserId)
              : null,
        ),
      ),
    );
  }

  Future<void> _openConversation(String caregiverUserId) async {
    try {
      final conversation = await _messageService.getOrCreateConversation(
        caregiverUserId,
      );
      if (!mounted) return;
      await Navigator.of(context).pushNamed(
        '/messages?conversationId=${Uri.encodeComponent(conversation.id)}',
      );
    } catch (error) {
      if (mounted) _notify(_messageError(error), error: true);
    }
  }

  String _messageError(Object error) => error is ApiException
      ? error.message
      : 'Không thể mở cuộc trò chuyện. Vui lòng thử lại.';

  String _applicationError(Object error) => error is CareRequestApiException
      ? error.message
      : 'Không thể tải chi tiết đơn ứng tuyển.';

  Future<void> _openRelated(AppNotification item) async {
    if (item.type == 23 &&
        widget.user.hasRole('family') &&
        item.relatedEntityId?.isNotEmpty == true) {
      final requestId = Uri.encodeComponent(item.relatedEntityId!);
      await Navigator.of(context).pushNamed(
        '/jobs?view=history&careRequestId=$requestId&openApplications=true',
        arguments: widget.user,
      );
      return;
    }
    final action = item.actionUrl;
    if (action == null || action.isEmpty) return;
    if (action.startsWith('/messages')) {
      await Navigator.of(context).pushNamed(action, arguments: widget.user);
      return;
    }
    if (action.startsWith('/subscriptions')) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const SubscriptionScreen()),
      );
      return;
    }
    if (action.startsWith('/care-requests') ||
        action.startsWith('/care-applications')) {
      await Navigator.of(context).pushNamed('/jobs', arguments: widget.user);
      return;
    }
    if (action.startsWith('/moderator')) {
      await Navigator.of(context)
          .pushNamed('/moderator', arguments: widget.user);
      return;
    }
    _notify('Nội dung liên quan đang được hoàn thiện trên ứng dụng.');
  }

  void _notify(String message, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error ? Colors.red.shade700 : CareNestColors.forest,
      ),
    );
  }

  String _errorText(Object error) => error is ApiException
      ? error.message
      : 'Không thể tải thông báo. Vui lòng thử lại.';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7F5),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final mobile = constraints.maxWidth < 760;
            return Column(
              children: [
                _buildHeader(mobile),
                if (mobile) _buildMobileFilters(),
                Expanded(
                  child: mobile
                      ? _buildList(mobile: true)
                      : Row(
                          children: [
                            SizedBox(width: 390, child: _buildList()),
                            const VerticalDivider(width: 1),
                            Expanded(
                              child: _selected == null
                                  ? const _NotificationEmpty(
                                      icon: Icons.notifications_none_rounded,
                                      title: 'Chọn một thông báo để xem',
                                      subtitle: 'Nội dung chi tiết sẽ xuất hiện tại đây.',
                                    )
                                  : SingleChildScrollView(
                                      padding: const EdgeInsets.all(32),
                                      child: _NotificationDetail(
                                        item: _selected!,
                                        onOpen: () => _openRelated(_selected!),
                                      ),
                                    ),
                            ),
                          ],
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeader(bool mobile) => Container(
    height: mobile ? 62 : 72,
    padding: EdgeInsets.symmetric(horizontal: mobile ? 10 : 22),
    decoration: const BoxDecoration(
      color: Colors.white,
      border: Border(bottom: BorderSide(color: CareNestColors.border)),
    ),
    child: Row(
      children: [
        IconButton(
          onPressed: () => Navigator.maybePop(context),
          tooltip: 'Quay lại',
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        if (!mobile) ...[
          const SizedBox(width: 5),
          const CareNestBrand(compact: true),
          const SizedBox(width: 22),
        ],
        Expanded(
          child: Text(
            !mobile && _unreadCount > 0
                ? 'Thông báo · $_unreadCount chưa đọc'
                : 'Thông báo',
            style: TextStyle(
              color: CareNestColors.ink,
              fontSize: mobile ? 17 : 19,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        if (mobile)
          IconButton(
            onPressed: _unreadCount == 0 || _markingAll ? null : _markAllRead,
            tooltip: 'Đánh dấu tất cả đã đọc',
            icon: _markingAll
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.done_all_rounded),
          )
        else
          TextButton.icon(
            onPressed: _unreadCount == 0 || _markingAll ? null : _markAllRead,
            icon: _markingAll
                ? const SizedBox(
                    width: 15,
                    height: 15,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.done_all_rounded, size: 18),
            label: const Text('Đánh dấu tất cả đã đọc'),
          ),
      ],
    ),
  );

  Widget _buildMobileFilters() => Container(
    width: double.infinity,
    padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
    color: Colors.white,
    child: Row(
      children: [
        _NotificationFilterChip(
          label: 'Tất cả',
          count: _items.length,
          selected: !_unreadOnly,
          onTap: () => setState(() => _unreadOnly = false),
        ),
        const SizedBox(width: 8),
        _NotificationFilterChip(
          label: 'Chưa đọc',
          count: _unreadCount,
          selected: _unreadOnly,
          onTap: () => setState(() => _unreadOnly = true),
        ),
      ],
    ),
  );

  Widget _buildList({bool mobile = false}) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return _NotificationEmpty(
        icon: Icons.cloud_off_rounded,
        title: 'Không thể tải thông báo',
        subtitle: _error!,
        onRetry: _load,
      );
    }
    if (_items.isEmpty) {
      return const _NotificationEmpty(
        icon: Icons.notifications_off_outlined,
        title: 'Bạn chưa có thông báo',
        subtitle: 'Các cập nhật mới của CareNest sẽ xuất hiện tại đây.',
      );
    }
    final visibleItems = _visibleItems;
    if (visibleItems.isEmpty) {
      return const _NotificationEmpty(
        icon: Icons.mark_email_read_outlined,
        title: 'Không còn thông báo chưa đọc',
        subtitle: 'Các thông báo mới sẽ xuất hiện tại đây.',
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        padding: EdgeInsets.fromLTRB(
          mobile ? 12 : 10,
          12,
          mobile ? 12 : 10,
          24,
        ),
        itemCount: visibleItems.length,
        itemBuilder: (context, index) {
          final item = visibleItems[index];
          return _NotificationTile(
            item: item,
            selected: !mobile && item.id == _selected?.id,
            onTap: () => _select(item, mobile: mobile),
          );
        },
      ),
    );
  }
}

class _NotificationFilterChip extends StatelessWidget {
  const _NotificationFilterChip({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: selected ? CareNestColors.forest : CareNestColors.mist,
    borderRadius: BorderRadius.circular(999),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        child: Text(
          '$label ($count)',
          style: TextStyle(
            color: selected ? Colors.white : CareNestColors.ink,
            fontSize: 12,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    ),
  );
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final AppNotification item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = _notificationColor(item.type);
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Material(
        color: selected
            ? const Color(0xFFE7F3EA)
            : item.isRead
            ? Colors.white
            : const Color(0xFFF1F8F3),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: selected || !item.isRead
                ? CareNestColors.leaf
                : CareNestColors.border,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(13),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(_notificationIcon(item.type), color: accent),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              item.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: CareNestColors.ink,
                                fontSize: 13.5,
                                fontWeight: item.isRead
                                    ? FontWeight.w700
                                    : FontWeight.w900,
                              ),
                            ),
                          ),
                          if (!item.isRead) ...[
                            const SizedBox(width: 8),
                            const CircleAvatar(
                              radius: 4,
                              backgroundColor: CareNestColors.forest,
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 4),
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
                        _relativeTime(item.createdAt),
                        style: TextStyle(
                          color: accent,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NotificationDetail extends StatelessWidget {
  const _NotificationDetail({
    required this.item,
    required this.onOpen,
    this.mobile = false,
  });

  final AppNotification item;
  final VoidCallback onOpen;
  final bool mobile;

  @override
  Widget build(BuildContext context) {
    final accent = _notificationColor(item.type);
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 720),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: mobile ? 50 : 58,
            height: mobile ? 50 : 58,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Icon(
              _notificationIcon(item.type),
              color: accent,
              size: mobile ? 25 : 29,
            ),
          ),
          SizedBox(height: mobile ? 14 : 20),
          Text(
            item.typeLabel.isEmpty ? 'Thông báo CareNest' : item.typeLabel,
            style: TextStyle(
              color: accent,
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.3,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            item.title,
            style: TextStyle(
              color: CareNestColors.ink,
              fontSize: mobile ? 20 : 24,
              fontWeight: FontWeight.w900,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 9),
          Text(
            _fullTime(item.createdAt),
            style: const TextStyle(color: CareNestColors.muted, fontSize: 12),
          ),
          SizedBox(height: mobile ? 18 : 24),
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(mobile ? 16 : 20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: CareNestColors.border),
            ),
            child: Text(
              item.content,
              style: const TextStyle(
                color: CareNestColors.ink,
                fontSize: 15,
                height: 1.65,
              ),
            ),
          ),
          if (item.senderLabel?.isNotEmpty == true) ...[
            const SizedBox(height: 12),
            Text(
              'Gửi bởi: ${item.senderLabel}',
              style: const TextStyle(color: CareNestColors.muted, fontSize: 12),
            ),
          ],
          if (item.actionUrl?.isNotEmpty == true) ...[
            const SizedBox(height: 22),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                FilledButton.icon(
                  onPressed: onOpen,
                  style: FilledButton.styleFrom(
                    backgroundColor: CareNestColors.forest,
                    foregroundColor: Colors.white,
                    minimumSize: mobile ? const Size.fromHeight(48) : null,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 14,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                  icon: const Icon(Icons.open_in_new_rounded, size: 18),
                  label: const Text('Xem chi tiết'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _CareApplicationDetailDialog extends StatefulWidget {
  const _CareApplicationDetailDialog({
    required this.application,
    required this.careRequestTitle,
    required this.service,
    required this.onOpenProfile,
  });

  final Map<String, dynamic> application;
  final String careRequestTitle;
  final CareRequestService service;
  final Future<void> Function(Map<String, dynamic> caregiver, bool canMessage)
  onOpenProfile;

  @override
  State<_CareApplicationDetailDialog> createState() =>
      _CareApplicationDetailDialogState();
}

class _CareApplicationDetailDialogState
    extends State<_CareApplicationDetailDialog> {
  late Map<String, dynamic> _application;
  bool _submitting = false;

  Map<String, dynamic> get _caregiver => _application['caregiver'] is Map
      ? Map<String, dynamic>.from(_application['caregiver'] as Map)
      : <String, dynamic>{};

  bool get _canReview => _application['canReview'] == true && !_submitting;

  @override
  void initState() {
    super.initState();
    _application = Map<String, dynamic>.from(widget.application);
  }

  Future<void> _review({required bool approve}) async {
    String? rejectionReason;
    if (!approve) {
      rejectionReason = await _askRejectionReason();
      if (rejectionReason == null || !mounted) return;
    } else {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Chấp nhận đơn ứng tuyển?'),
          content: Text(
            'Bạn có chắc muốn chấp nhận đơn của '
            '${_caregiver['fullName'] ?? 'người chăm sóc này'} không?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Đóng'),
            ),
            FilledButton.icon(
              onPressed: () => Navigator.pop(context, true),
              icon: const Icon(Icons.check_circle_outline_rounded),
              label: const Text('Chấp nhận'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }

    setState(() => _submitting = true);
    final result = await widget.service.reviewApplication(
      applicationId: _application['id']?.toString() ?? '',
      approve: approve,
      rejectionReason: rejectionReason,
    );
    if (!mounted) return;
    setState(() {
      _submitting = false;
      if (result.success) {
        if (result.data is Map) {
          final updated = Map<String, dynamic>.from(result.data as Map);
          _application = <String, dynamic>{..._application, ...updated};
        }
        _application['canReview'] = false;
        _application['statusLabel'] = approve
            ? 'Đã được chấp nhận'
            : 'Đã bị từ chối';
        _application['status'] = approve ? 1 : 2;
        if (!approve) _application['rejectionReason'] = rejectionReason;
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(result.message),
        backgroundColor: result.success
            ? CareNestColors.forest
            : CareNestColors.danger,
      ),
    );
  }

  Future<String?> _askRejectionReason() async {
    final controller = TextEditingController();
    String? validationMessage;
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Lý do từ chối'),
          content: TextField(
            controller: controller,
            autofocus: true,
            minLines: 3,
            maxLines: 5,
            decoration: InputDecoration(
              hintText: 'Nhập lý do để người chăm sóc hiểu rõ...',
              errorText: validationMessage,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: () {
                final value = controller.text.trim();
                if (value.isEmpty) {
                  setDialogState(
                    () => validationMessage = 'Vui lòng nhập lý do từ chối.',
                  );
                  return;
                }
                Navigator.pop(dialogContext, value);
              },
              child: const Text('Xác nhận'),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
    return result;
  }

  Future<void> _openProfile() async {
    final caregiver = _caregiver;
    if (caregiver.isEmpty) return;
    final canMessage = _isApprovedApplication(_application);
    Navigator.pop(context);
    await widget.onOpenProfile(caregiver, canMessage);
  }

  @override
  Widget build(BuildContext context) {
    final caregiver = _caregiver;
    final status = _application['statusLabel']?.toString().trim();
    final appliedAt = _applicationDate(_application['appliedAt']);
    final rejectionReason = _application['rejectionReason']?.toString().trim();

    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      backgroundColor: Colors.transparent,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680, maxHeight: 760),
        child: Material(
          color: const Color(0xFFFFFDFC),
          elevation: 18,
          shadowColor: Colors.black.withValues(alpha: 0.24),
          borderRadius: BorderRadius.circular(24),
          clipBehavior: Clip.antiAlias,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 12, 14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'ĐƠN ỨNG TUYỂN',
                            style: TextStyle(
                              color: Color(0xFFE8733A),
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.2,
                            ),
                          ),
                          const SizedBox(height: 7),
                          Text(
                            widget.careRequestTitle,
                            style: const TextStyle(
                              color: CareNestColors.ink,
                              fontSize: 19,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            _canReview
                                ? 'Xem thông tin người chăm sóc trước khi duyệt đơn.'
                                : 'Đơn này đã được xử lý. Bạn đang xem lại chi tiết.',
                            style: const TextStyle(
                              color: CareNestColors.muted,
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: _submitting
                          ? null
                          : () => Navigator.pop(context),
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: const Color(0xFF8A9AAF),
                        side: const BorderSide(color: CareNestColors.border),
                      ),
                      icon: const Icon(Icons.close_rounded),
                      tooltip: 'Đóng',
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: Color(0xFFF1E7E1)),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final compact = constraints.maxWidth < 540;
                      final cardWidth = compact
                          ? constraints.maxWidth
                          : (constraints.maxWidth - 12) / 2;
                      return Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          SizedBox(
                            width: cardWidth,
                            child: _ApplicationInfoCard(
                              label: 'NGƯỜI CHĂM SÓC',
                              highlighted: true,
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    radius: 19,
                                    backgroundColor: CareNestColors.mist,
                                    backgroundImage:
                                        caregiver['avatarUrl'] == null
                                        ? null
                                        : NetworkImage(
                                            caregiver['avatarUrl'].toString(),
                                          ),
                                    child: caregiver['avatarUrl'] == null
                                        ? const Icon(
                                            Icons.person_rounded,
                                            color: CareNestColors.forest,
                                            size: 21,
                                          )
                                        : null,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          caregiver['fullName']?.toString() ??
                                              'Người chăm sóc',
                                          style: const TextStyle(
                                            color: CareNestColors.ink,
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          _locationText(caregiver),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: CareNestColors.muted,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          SizedBox(
                            width: cardWidth,
                            child: _ApplicationInfoCard(
                              label: 'TRẠNG THÁI ĐƠN',
                              highlighted: true,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _ApplicationStatusChip(
                                    label: status?.isNotEmpty == true
                                        ? status!
                                        : 'Đang chờ duyệt',
                                    status: _application['status'],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Ngày ứng tuyển: $appliedAt',
                                    style: const TextStyle(
                                      color: CareNestColors.muted,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          SizedBox(
                            width: cardWidth,
                            child: _ApplicationTextCard(
                              label: 'SỐ ĐIỆN THOẠI',
                              value: _displayValue(caregiver['phoneNumber']),
                            ),
                          ),
                          SizedBox(
                            width: cardWidth,
                            child: _ApplicationTextCard(
                              label: 'KINH NGHIỆM',
                              value:
                                  '${caregiver['yearsOfExperience'] ?? 0} năm',
                            ),
                          ),
                          SizedBox(
                            width: cardWidth,
                            child: _ApplicationTextCard(
                              label: 'MỨC LƯƠNG MONG MUỐN',
                              value: _expectedRate(caregiver),
                            ),
                          ),
                          SizedBox(
                            width: cardWidth,
                            child: _ApplicationTextCard(
                              label: 'LÝ DO TỪ CHỐI',
                              value: rejectionReason?.isNotEmpty == true
                                  ? rejectionReason!
                                  : 'Chưa có.',
                              muted: rejectionReason?.isNotEmpty != true,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: CareNestColors.border)),
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final compact = constraints.maxWidth < 560;
                    final buttons = <Widget>[
                      OutlinedButton.icon(
                        onPressed: _submitting ? null : _openProfile,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFE56C2F),
                          side: const BorderSide(color: Color(0xFFFFB587)),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                        ),
                        icon: const Icon(Icons.badge_outlined, size: 18),
                        label: const Text('Xem hồ sơ người chăm sóc'),
                      ),
                      OutlinedButton(
                        onPressed: _submitting
                            ? null
                            : () => Navigator.pop(context),
                        child: const Text('Đóng'),
                      ),
                      FilledButton.icon(
                        onPressed: _canReview
                            ? () => _review(approve: true)
                            : null,
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFFDDF7E9),
                          foregroundColor: const Color(0xFF218B62),
                          disabledBackgroundColor: const Color(0xFFEAF4EF),
                          disabledForegroundColor: const Color(0xFF8CB6A4),
                        ),
                        icon: _submitting
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.check_circle_rounded, size: 18),
                        label: const Text('Chấp nhận'),
                      ),
                      OutlinedButton.icon(
                        onPressed: _canReview
                            ? () => _review(approve: false)
                            : null,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFD86072),
                          side: const BorderSide(color: Color(0xFFF2C8D0)),
                        ),
                        icon: const Icon(Icons.cancel_rounded, size: 18),
                        label: const Text('Từ chối'),
                      ),
                    ];
                    if (compact) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: buttons
                            .map(
                              (button) => Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: button,
                              ),
                            )
                            .toList(growable: false),
                      );
                    }
                    return Wrap(
                      alignment: WrapAlignment.end,
                      spacing: 10,
                      runSpacing: 10,
                      children: buttons,
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ApplicationInfoCard extends StatelessWidget {
  const _ApplicationInfoCard({
    required this.label,
    required this.child,
    this.highlighted = false,
  });

  final String label;
  final Widget child;
  final bool highlighted;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 90),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: highlighted ? const Color(0xFFF7FAFC) : Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: const Color(0xFFE6ECF1)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Color(0xFF8FA0B4),
            fontSize: 10.5,
            fontWeight: FontWeight.w900,
            letterSpacing: 1,
          ),
        ),
        const SizedBox(height: 8),
        child,
      ],
    ),
  );
}

class _ApplicationTextCard extends StatelessWidget {
  const _ApplicationTextCard({
    required this.label,
    required this.value,
    this.muted = false,
  });

  final String label;
  final String value;
  final bool muted;

  @override
  Widget build(BuildContext context) => _ApplicationInfoCard(
    label: label,
    child: Text(
      value,
      style: TextStyle(
        color: muted ? CareNestColors.muted : CareNestColors.ink,
        fontSize: 13,
        fontWeight: muted ? FontWeight.w500 : FontWeight.w800,
        height: 1.35,
      ),
    ),
  );
}

class _ApplicationStatusChip extends StatelessWidget {
  const _ApplicationStatusChip({required this.label, required this.status});

  final String label;
  final dynamic status;

  @override
  Widget build(BuildContext context) {
    final normalized = label.toLowerCase();
    final rejected = status == 2 || normalized.contains('từ chối');
    final accepted =
        status == 1 ||
        normalized.contains('chấp nhận') ||
        normalized.contains('được chọn');
    final color = rejected
        ? const Color(0xFFCB5265)
        : accepted
        ? const Color(0xFF218B62)
        : const Color(0xFFC17A24);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.circle, size: 7, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

bool _isApprovedApplication(Map<String, dynamic> application) {
  if (application['status'] == 1) return true;
  final label = application['statusLabel']?.toString().toLowerCase() ?? '';
  return label.contains('chấp nhận') || label.contains('được chọn');
}

String _applicationDate(dynamic value) {
  final parsed = DateTime.tryParse(value?.toString() ?? '')?.toLocal();
  if (parsed == null) return 'Chưa cập nhật';
  return '${parsed.hour.toString().padLeft(2, '0')}:'
      '${parsed.minute.toString().padLeft(2, '0')} '
      '${parsed.day.toString().padLeft(2, '0')}/'
      '${parsed.month.toString().padLeft(2, '0')}/${parsed.year}';
}

String _displayValue(dynamic value) {
  final text = value?.toString().trim() ?? '';
  return text.isEmpty ? 'Chưa cập nhật' : text;
}

String _locationText(Map<String, dynamic> caregiver) {
  final parts = [caregiver['district'], caregiver['city']]
      .map((value) => value?.toString().trim() ?? '')
      .where((value) => value.isNotEmpty)
      .toList(growable: false);
  return parts.isEmpty ? 'Chưa cập nhật khu vực' : parts.join(', ');
}

String _expectedRate(Map<String, dynamic> caregiver) {
  final min = _formatMoney(caregiver['expectedRateMin']);
  final max = _formatMoney(caregiver['expectedRateMax']);
  if (min == null && max == null) return 'Chưa cập nhật';
  if (min != null && max != null) return '$min VND - $max VND';
  return '${min ?? max} VND';
}

String? _formatMoney(dynamic value) {
  final number = value is num ? value.round() : num.tryParse('$value')?.round();
  if (number == null) return null;
  final digits = number.toString();
  final buffer = StringBuffer();
  for (var index = 0; index < digits.length; index++) {
    if (index > 0 && (digits.length - index) % 3 == 0) buffer.write('.');
    buffer.write(digits[index]);
  }
  return buffer.toString();
}

class _NotificationEmpty extends StatelessWidget {
  const _NotificationEmpty({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onRetry,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Future<void> Function()? onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(30),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 50, color: CareNestColors.leaf),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: CareNestColors.ink,
              fontSize: 17,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(color: CareNestColors.muted, height: 1.45),
          ),
          if (onRetry != null) ...[
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Thử lại'),
            ),
          ],
        ],
      ),
    ),
  );
}

IconData _notificationIcon(int type) {
  if ({1, 6}.contains(type)) return Icons.workspace_premium_outlined;
  if ({2, 3, 4, 7, 8, 9, 11, 94}.contains(type)) {
    return Icons.assignment_outlined;
  }
  if ({23, 24, 25, 26}.contains(type)) return Icons.work_outline_rounded;
  if ({12, 13, 14}.contains(type)) return Icons.contact_phone_outlined;
  if ({
    15,
    16,
    17,
    18,
    19,
    20,
    21,
    22,
    108,
    109,
    110,
    111,
    112,
  }.contains(type)) {
    return Icons.event_available_outlined;
  }
  if ({92, 103, 104}.contains(type)) return Icons.flag_outlined;
  if ({95, 96, 97, 98}.contains(type)) return Icons.verified_user_outlined;
  if ({100, 101, 102}.contains(type)) return Icons.task_alt_rounded;
  if (type == 93) return Icons.forum_outlined;
  if (type == 10) return Icons.favorite_border_rounded;
  if ({99, 105, 106, 107}.contains(type)) {
    return Icons.campaign_outlined;
  }
  return Icons.notifications_none_rounded;
}

Color _notificationColor(int type) {
  if ({4, 8, 14, 17, 20, 22, 26, 96, 102, 106, 110}.contains(type)) {
    return const Color(0xFFC94343);
  }
  if ({3, 7, 13, 16, 18, 19, 25, 95, 101, 109, 112}.contains(type)) {
    return const Color(0xFF26845E);
  }
  if ({1, 6}.contains(type)) return const Color(0xFFC47A2C);
  if ({92, 103, 104}.contains(type)) return const Color(0xFFCB5A45);
  return CareNestColors.forest;
}

String _relativeTime(DateTime time) {
  final difference = DateTime.now().difference(time);
  if (difference.inMinutes < 1) return 'Vừa xong';
  if (difference.inHours < 1) return '${difference.inMinutes} phút trước';
  if (difference.inDays < 1) return '${difference.inHours} giờ trước';
  if (difference.inDays < 7) return '${difference.inDays} ngày trước';
  return '${time.day.toString().padLeft(2, '0')}/${time.month.toString().padLeft(2, '0')}/${time.year}';
}

String _fullTime(DateTime time) =>
    '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')} · '
    '${time.day.toString().padLeft(2, '0')}/${time.month.toString().padLeft(2, '0')}/${time.year}';
