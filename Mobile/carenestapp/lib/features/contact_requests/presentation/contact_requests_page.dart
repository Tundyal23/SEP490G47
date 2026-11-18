import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/carenest_account_trigger.dart';
import '../../../shared/widgets/site_chrome.dart';
import '../../auth/models/authenticated_user.dart';
import '../../contracts/presentation/create_direct_hire_booking_dialog.dart';
import '../../home/presentation/screen/profile_screen.dart';
import '../../messages/data/message_service.dart';
import '../data/contact_request_service.dart';
import '../models/contact_request_models.dart';

class ContactRequestsPage extends StatefulWidget {
  const ContactRequestsPage({super.key, required this.user, this.service});

  final AuthenticatedUser user;
  final ContactRequestService? service;

  @override
  State<ContactRequestsPage> createState() => _ContactRequestsPageState();
}

class _ContactRequestsPageState extends State<ContactRequestsPage> {
  late final ContactRequestService _service =
      widget.service ?? ContactRequestService();
  ContactRequestPageResult? _result;
  String? _error;
  var _loading = true;
  var _busyId = '';
  var _messagingId = '';

  bool get _isFamily => widget.user.hasRole('family');

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await _service.list(isFamily: _isFamily);
      if (mounted) setState(() => _result = result);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _respond(ContactRequestItem item, bool accept) async {
    String? message;
    if (!accept) {
      message = await _askForRejectionReason();
      if (message == null) return;
    }
    setState(() => _busyId = item.id);
    try {
      await _service.respond(
        id: item.id,
        accept: accept,
        responseMessage: message,
      );
      if (!mounted) return;
      _show(
        accept
            ? 'Đã chấp nhận yêu cầu. Hai bên có thể bắt đầu nhắn tin.'
            : 'Đã từ chối yêu cầu liên hệ.',
      );
      await _load();
    } on ApiException catch (error) {
      if (mounted) _show(error.message, error: true);
    } finally {
      if (mounted) setState(() => _busyId = '');
    }
  }

  Future<void> _cancel(ContactRequestItem item) async {
    setState(() => _busyId = item.id);
    try {
      await _service.cancel(item.id);
      if (!mounted) return;
      _show('Đã hủy yêu cầu liên hệ.');
      await _load();
    } on ApiException catch (error) {
      if (mounted) _show(error.message, error: true);
    } finally {
      if (mounted) setState(() => _busyId = '');
    }
  }

  Future<void> _viewFamilyProfile(ContactRequestItem item) {
    final family = item.family;
    if (family.userId.isEmpty) {
      _show('Không xác định được hồ sơ Family.', error: true);
      return Future.value();
    }

    final profile = <String, dynamic>{
      'userId': family.userId,
      'firstName': family.fullName,
      'lastName': '',
      'avatarUrl': family.avatarUrl,
      'city': family.city,
      'district': family.district,
    };
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProfileScreen(
          fullName: family.fullName,
          email: '',
          role: 'Family',
          initialProfileData: profile,
          readOnly: true,
        ),
      ),
    );
  }

  Future<void> _openMessages(ContactRequestItem item) async {
    final otherUser = _isFamily ? item.caregiver : item.family;
    if (otherUser.userId.isEmpty) {
      _show(
        'Không xác định được tài khoản để bắt đầu trò chuyện.',
        error: true,
      );
      return;
    }

    setState(() => _messagingId = item.id);
    try {
      final conversation = await MessageService().getOrCreateConversation(
        otherUser.userId,
      );
      if (!mounted) return;
      await Navigator.of(context).pushNamed(
        '/messages?conversationId=${Uri.encodeComponent(conversation.id)}',
        arguments: widget.user,
      );
    } on ApiException catch (error) {
      if (mounted) _show(error.message, error: true);
    } finally {
      if (mounted) setState(() => _messagingId = '');
    }
  }

  Future<void> _createDirectHire(ContactRequestItem item) async {
    if (!item.isAccepted || item.caregiver.userId.isEmpty) {
      _show(
        'Yêu cầu liên hệ này chưa đủ điều kiện để tạo hợp đồng.',
        error: true,
      );
      return;
    }
    final created = await showDialog<bool>(
      context: context,
      builder: (_) => CreateDirectHireBookingDialog(
        contactRequestId: item.id,
        caregiverName: item.caregiver.fullName,
      ),
    );
    if (created != true || !mounted) return;
    _show('Đã gửi hợp đồng. Chờ người chăm sóc xác nhận.');
    await Navigator.of(context).pushNamed('/contracts');
    if (mounted) await _load();
  }

  Future<String?> _askForRejectionReason() async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Lý do từ chối'),
        content: TextField(
          controller: controller,
          minLines: 3,
          maxLines: 5,
          decoration: const InputDecoration(
            hintText: 'Nhập lý do để gia đình biết...',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () {
              final value = controller.text.trim();
              if (value.isNotEmpty) Navigator.pop(context, value);
            },
            child: const Text('Xác nhận'),
          ),
        ],
      ),
    );
    controller.dispose();
    return result;
  }

  void _show(String message, {bool error = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: error
              ? CareNestColors.danger
              : CareNestColors.forest,
        ),
      );
  }

  @override
  Widget build(BuildContext context) => CareNestSiteFrame(
    backgroundColor: CareNestColors.mist,
    onBack: () => Navigator.of(context).maybePop(),
    trailing: CareNestAccountTrigger(user: widget.user),
    body: RefreshIndicator(
      onRefresh: _load,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 980),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 34, 20, 48),
                  child: _buildContent(),
                ),
              ),
            ),
          ),
          const SliverToBoxAdapter(child: CareNestSiteFooter()),
        ],
      ),
    ),
  );

  Widget _buildContent() {
    final result = _result;
    final title = _isFamily
        ? 'Lịch sử yêu cầu liên hệ'
        : 'Yêu cầu liên hệ đã nhận';
    final description = _isFamily
        ? 'Theo dõi phản hồi của người chăm sóc trước khi bắt đầu trò chuyện.'
        : 'Chấp nhận hoặc từ chối yêu cầu liên hệ từ các gia đình.';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 30,
            fontWeight: FontWeight.w900,
            color: CareNestColors.ink,
          ),
        ),
        const SizedBox(height: 8),
        Text(description, style: const TextStyle(color: CareNestColors.muted)),
        const SizedBox(height: 24),
        if (_loading && result == null)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 96),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_error != null && result == null)
          _ContactRequestError(message: _error!, onRetry: _load)
        else if (result == null || result.items.isEmpty)
          _ContactRequestEmpty(isFamily: _isFamily)
        else ...[
          Text(
            '${result.total} yêu cầu',
            style: const TextStyle(
              color: CareNestColors.muted,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          ...result.items.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _ContactRequestCard(
                item: item,
                isFamily: _isFamily,
                busy: _busyId == item.id,
                openingMessages: _messagingId == item.id,
                onAccept: () => _respond(item, true),
                onReject: () => _respond(item, false),
                onCancel: () => _cancel(item),
                onViewFamilyProfile: _isFamily
                    ? null
                    : () => _viewFamilyProfile(item),
                onOpenMessages: () => _openMessages(item),
                onCreateContract: _isFamily
                    ? () => _createDirectHire(item)
                    : null,
              ),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(_error!, style: const TextStyle(color: CareNestColors.danger)),
          ],
        ],
      ],
    );
  }
}

class _ContactRequestCard extends StatelessWidget {
  const _ContactRequestCard({
    required this.item,
    required this.isFamily,
    required this.busy,
    required this.openingMessages,
    required this.onAccept,
    required this.onReject,
    required this.onCancel,
    required this.onViewFamilyProfile,
    required this.onOpenMessages,
    required this.onCreateContract,
  });

  final ContactRequestItem item;
  final bool isFamily;
  final bool busy;
  final bool openingMessages;
  final VoidCallback onAccept;
  final VoidCallback onReject;
  final VoidCallback onCancel;
  final VoidCallback? onViewFamilyProfile;
  final VoidCallback onOpenMessages;
  final VoidCallback? onCreateContract;

  @override
  Widget build(BuildContext context) {
    final person = isFamily ? item.caregiver : item.family;
    final color = switch (item.status) {
      1 => CareNestColors.forest,
      2 => CareNestColors.danger,
      3 => CareNestColors.muted,
      _ => CareNestColors.peach,
    };
    final avatar = person.avatarUrl;
    return Container(
      key: ValueKey('contact-request-card-${item.id}'),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: CareNestColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: CareNestColors.mist,
                backgroundImage: avatar == null ? null : NetworkImage(avatar),
                child: avatar == null
                    ? const Icon(
                        Icons.person_rounded,
                        color: CareNestColors.forest,
                      )
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      person.fullName,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        color: CareNestColors.ink,
                      ),
                    ),
                    if (person.location.isNotEmpty)
                      Text(
                        person.location,
                        style: const TextStyle(color: CareNestColors.muted),
                      ),
                  ],
                ),
              ),
              _ContactStatus(label: item.statusLabel, color: color),
            ],
          ),
          if (item.message != null) ...[
            const SizedBox(height: 14),
            Text(
              'Lời nhắn',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              item.message!,
              style: const TextStyle(color: CareNestColors.muted),
            ),
          ],
          if (item.responseMessage != null) ...[
            const SizedBox(height: 12),
            Text(
              'Phản hồi',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              item.responseMessage!,
              style: const TextStyle(color: CareNestColors.muted),
            ),
          ],
          const SizedBox(height: 16),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 8,
            runSpacing: 8,
            children: [
              if (item.isAccepted)
                if (isFamily && onCreateContract != null)
                  OutlinedButton.icon(
                    onPressed: busy ? null : onCreateContract,
                    icon: const Icon(Icons.description_outlined, size: 18),
                    label: const Text('Tạo hợp đồng'),
                  ),
              if (item.isAccepted)
                FilledButton.icon(
                  onPressed: openingMessages ? null : onOpenMessages,
                  icon: openingMessages
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.chat_bubble_outline_rounded),
                  label: Text(openingMessages ? 'Đang mở...' : 'Nhắn tin'),
                ),
              if (item.canCancel)
                OutlinedButton(
                  onPressed: busy ? null : onCancel,
                  child: const Text('Hủy yêu cầu'),
                ),
              if (item.canRespond) ...[
                if (onViewFamilyProfile != null)
                  OutlinedButton.icon(
                    onPressed: busy ? null : onViewFamilyProfile,
                    icon: const Icon(Icons.visibility_outlined, size: 18),
                    label: const Text('Xem hồ sơ'),
                  ),
                OutlinedButton(
                  onPressed: busy ? null : onReject,
                  child: const Text('Từ chối'),
                ),
                FilledButton.icon(
                  onPressed: busy ? null : onAccept,
                  icon: const Icon(Icons.check_rounded),
                  label: Text(busy ? 'Đang xử lý' : 'Chấp nhận'),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _ContactStatus extends StatelessWidget {
  const _ContactStatus({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .1),
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(
      label,
      style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 12),
    ),
  );
}

class _ContactRequestEmpty extends StatelessWidget {
  const _ContactRequestEmpty({required this.isFamily});
  final bool isFamily;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(vertical: 72, horizontal: 20),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: CareNestColors.border),
    ),
    child: Column(
      children: [
        const Icon(
          Icons.forum_outlined,
          size: 42,
          color: CareNestColors.forest,
        ),
        const SizedBox(height: 14),
        Text(
          isFamily
              ? 'Chưa có yêu cầu liên hệ nào.'
              : 'Chưa có yêu cầu liên hệ mới.',
          style: const TextStyle(
            fontWeight: FontWeight.w900,
            color: CareNestColors.ink,
          ),
        ),
      ],
    ),
  );
}

class _ContactRequestError extends StatelessWidget {
  const _ContactRequestError({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      children: [
        Text(message, style: const TextStyle(color: CareNestColors.danger)),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: onRetry,
          icon: const Icon(Icons.refresh_rounded),
          label: const Text('Thử lại'),
        ),
      ],
    ),
  );
}
