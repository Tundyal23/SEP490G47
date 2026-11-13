import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/carenest_account_trigger.dart';
import '../../../shared/widgets/site_chrome.dart';
import '../../auth/models/authenticated_user.dart';
import '../../contracts/presentation/care_agreements_page.dart';
import '../../contracts/presentation/caregiver_contract_button.dart';
import '../../home/presentation/screen/profile_screen.dart';
import '../data/message_realtime_service.dart';
import '../data/message_service.dart';
import '../models/message_models.dart';

class MessagesPage extends StatefulWidget {
  const MessagesPage({
    super.key,
    required this.user,
    this.initialConversationId,
  });

  final AuthenticatedUser user;
  final String? initialConversationId;

  @override
  State<MessagesPage> createState() => _MessagesPageState();
}

class _MessagesPageState extends State<MessagesPage> {
  final _service = MessageService();
  final _realtime = MessageRealtimeService();
  final _searchController = TextEditingController();
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();

  List<ChatConversation> _conversations = const [];
  ChatConversation? _selected;
  ChatHistory? _history;
  Timer? _conversationTimer;
  Timer? _messageTimer;
  bool _loadingConversations = true;
  bool _loadingMessages = false;
  bool _sending = false;
  bool _realtimeConnected = false;
  String? _conversationError;
  String? _messageError;
  String _messageSignature = '';

  @override
  void initState() {
    super.initState();
    _connectRealtime();
    _loadConversations();
    _conversationTimer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => _loadConversations(silent: true),
    );
    _messageTimer = Timer.periodic(const Duration(milliseconds: 2500), (_) {
      final selected = _selected;
      if (selected != null) _loadMessages(selected, silent: true);
    });
  }

  @override
  void dispose() {
    _conversationTimer?.cancel();
    _messageTimer?.cancel();
    _searchController.dispose();
    _messageController.dispose();
    _scrollController.dispose();
    _realtime.disconnect();
    super.dispose();
  }

  Future<void> _connectRealtime() => _realtime.connect(
    onMessage: _handleRealtimeMessage,
    onDeleted: _handleRealtimeDeleted,
    onStatusChanged: _handleRealtimeStatus,
    onConversationRead: _handleRealtimeRead,
    onError: (message) {
      if (mounted) _notify(message, error: true);
    },
    onConnectionChanged: (connected) {
      if (!mounted) return;
      setState(() => _realtimeConnected = connected);
      final selected = _selected;
      if (connected && selected != null) _realtime.join(selected.id);
    },
  );

  void _handleRealtimeMessage(Map<String, dynamic> payload) {
    if (!mounted) return;
    final message = ChatMessage.fromJson(payload);
    final current = _history;
    if (current != null && current.conversationId == message.conversationId) {
      if (!current.messages.any((item) => item.id == message.id)) {
        setState(() {
          _history = ChatHistory(
            conversationId: current.conversationId,
            otherUserId: current.otherUserId,
            otherUserName: current.otherUserName,
            isBlocked: current.isBlocked,
            blockedByUserId: current.blockedByUserId,
            isHidden: current.isHidden,
            messages: [...current.messages, message],
            totalCount: current.totalCount + 1,
          );
        });
        _scrollToBottom();
      }
      if (!message.isMine) {
        _service.markRead(message.conversationId).catchError((_) {});
      }
    }
    _loadConversations(silent: true);
  }

  void _handleRealtimeDeleted(Map<String, dynamic> payload) {
    final conversationId = payload['conversationId']?.toString();
    final selected = _selected;
    if (selected != null && selected.id == conversationId) {
      _loadMessages(selected, silent: true);
    }
  }

  void _handleRealtimeStatus(Map<String, dynamic> payload) {
    final conversationId = payload['conversationId']?.toString();
    final selected = _selected;
    final history = _history;
    if (!mounted ||
        selected == null ||
        history == null ||
        selected.id != conversationId) {
      return;
    }
    setState(() {
      _history = ChatHistory(
        conversationId: history.conversationId,
        otherUserId: history.otherUserId,
        otherUserName: history.otherUserName,
        isBlocked: payload['isBlocked'] == true,
        blockedByUserId: payload['blockedByUserId']?.toString(),
        isHidden: history.isHidden,
        messages: history.messages,
        totalCount: history.totalCount,
      );
    });
  }

  void _handleRealtimeRead(Map<String, dynamic> payload) {
    final conversationId = payload['conversationId']?.toString();
    final selected = _selected;
    if (selected != null && selected.id == conversationId) {
      _loadMessages(selected, silent: true);
    }
  }

  List<ChatConversation> get _filteredConversations {
    final query = _searchController.text.trim().toLowerCase();
    if (query.isEmpty) return _conversations;
    return _conversations
        .where((item) => item.otherUserName.toLowerCase().contains(query))
        .toList(growable: false);
  }

  bool _sameConversation(ChatConversation? left, ChatConversation? right) {
    if (identical(left, right)) return true;
    if (left == null || right == null) return false;
    return left.id == right.id &&
        left.otherUserId == right.otherUserId &&
        left.otherUserName == right.otherUserName &&
        left.otherUserAvatar == right.otherUserAvatar &&
        left.lastMessage == right.lastMessage &&
        left.lastMessageAt == right.lastMessageAt &&
        left.unreadCount == right.unreadCount &&
        left.isBlocked == right.isBlocked &&
        left.isHidden == right.isHidden;
  }

  bool _sameConversationList(
    List<ChatConversation> left,
    List<ChatConversation> right,
  ) {
    if (left.length != right.length) return false;
    for (var index = 0; index < left.length; index++) {
      if (!_sameConversation(left[index], right[index])) return false;
    }
    return true;
  }

  Future<void> _loadConversations({bool silent = false}) async {
    if (!silent && mounted) {
      setState(() {
        _loadingConversations = true;
        _conversationError = null;
      });
    }
    try {
      final items = await _service.conversations();
      if (!mounted) return;
      ChatConversation? selected = _selected;
      if (selected != null) {
        final selectedId = selected.id;
        for (final item in items) {
          if (item.id == selectedId) {
            selected = item;
            break;
          }
        }
      }
      final conversationsChanged = !_sameConversationList(
        _conversations,
        items,
      );
      final selectionChanged = !_sameConversation(_selected, selected);
      if (conversationsChanged ||
          selectionChanged ||
          _loadingConversations ||
          _conversationError != null) {
        setState(() {
          _conversations = items;
          _selected = selected;
          _loadingConversations = false;
          _conversationError = null;
        });
      }

      final initialId = widget.initialConversationId;
      if (_selected == null && initialId != null && initialId.isNotEmpty) {
        for (final item in items) {
          if (item.id == initialId) {
            await _selectConversation(item);
            break;
          }
        }
      }
    } catch (error) {
      if (!mounted || silent) return;
      setState(() {
        _loadingConversations = false;
        _conversationError = _errorText(error);
      });
    }
  }

  Future<void> _selectConversation(ChatConversation conversation) async {
    final previousId = _selected?.id;
    if (previousId != null && previousId != conversation.id) {
      await _realtime.leave(previousId);
    }
    setState(() {
      _selected = conversation.copyWith(unreadCount: 0);
      _history = null;
      _messageError = null;
      _messageSignature = '';
    });
    await _realtime.join(conversation.id);
    await _loadMessages(conversation);
    try {
      await _service.markRead(conversation.id);
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _conversations = _conversations
          .map(
            (item) => item.id == conversation.id
                ? item.copyWith(unreadCount: 0)
                : item,
          )
          .toList(growable: false);
    });
  }

  Future<void> _loadMessages(
    ChatConversation conversation, {
    bool silent = false,
  }) async {
    if (!silent && mounted) {
      setState(() {
        _loadingMessages = true;
        _messageError = null;
      });
    }
    try {
      final history = await _service.messages(conversation.id);
      if (!mounted || _selected?.id != conversation.id) return;
      final signature = history.messages
          .map(
            (message) =>
                '${message.id}:${message.isDeleted}:${message.readAt?.millisecondsSinceEpoch}',
          )
          .join('|');
      final messagesChanged = signature != _messageSignature;
      final historyChanged =
          _history == null ||
          messagesChanged ||
          _history!.isBlocked != history.isBlocked ||
          _history!.isHidden != history.isHidden ||
          _history!.otherUserId != history.otherUserId ||
          _history!.otherUserName != history.otherUserName;
      if (historyChanged || _loadingMessages || _messageError != null) {
        setState(() {
          _history = history;
          _loadingMessages = false;
          _messageError = null;
          _messageSignature = signature;
          _selected = _selected?.copyWith(isBlocked: history.isBlocked);
        });
      }
      if (messagesChanged) _scrollToBottom();
    } catch (error) {
      if (!mounted || silent || _selected?.id != conversation.id) return;
      setState(() {
        _loadingMessages = false;
        _messageError = _errorText(error);
      });
    }
  }

  Future<void> _sendMessage() async {
    final selected = _selected;
    final text = _messageController.text.trim();
    if (selected == null ||
        text.isEmpty ||
        _sending ||
        _history?.isBlocked == true) {
      return;
    }
    setState(() => _sending = true);
    try {
      final sentRealtime = await _realtime.send(selected.id, text);
      if (sentRealtime) {
        if (!mounted) return;
        _messageController.clear();
        return;
      }
      final message = await _service.send(selected.id, text);
      if (!mounted) return;
      _messageController.clear();
      final current = _history;
      if (current != null) {
        setState(() {
          _history = ChatHistory(
            conversationId: current.conversationId,
            otherUserId: current.otherUserId,
            otherUserName: current.otherUserName,
            isBlocked: current.isBlocked,
            blockedByUserId: current.blockedByUserId,
            isHidden: current.isHidden,
            messages: [...current.messages, message],
            totalCount: current.totalCount + 1,
          );
        });
      }
      _scrollToBottom();
      await _loadConversations(silent: true);
    } catch (error) {
      if (mounted) _notify(_errorText(error), error: true);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _toggleBlock() async {
    final selected = _selected;
    final history = _history;
    if (selected == null || history == null) return;

    final blockedByMe = history.blockedByUserId == widget.user.id;
    if (history.isBlocked && !blockedByMe) {
      _notify('Chỉ người đã khóa hội thoại mới có thể mở khóa.', error: true);
      return;
    }
    final action = history.isBlocked ? 'unblock' : 'block';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          history.isBlocked ? 'Mở khóa hội thoại?' : 'Khóa hội thoại?',
        ),
        content: Text(
          history.isBlocked
              ? 'Bạn và ${selected.otherUserName} sẽ có thể tiếp tục nhắn tin.'
              : 'Hai bên sẽ không thể gửi tin nhắn cho đến khi bạn mở khóa.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(history.isBlocked ? 'Mở khóa' : 'Khóa'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      final status = await _service.updateStatus(selected.id, action);
      if (!mounted) return;
      setState(() {
        _history = ChatHistory(
          conversationId: history.conversationId,
          otherUserId: history.otherUserId,
          otherUserName: history.otherUserName,
          isBlocked: status.isBlocked,
          blockedByUserId: status.blockedByUserId,
          isHidden: status.isHidden,
          messages: history.messages,
          totalCount: history.totalCount,
        );
        _selected = selected.copyWith(isBlocked: status.isBlocked);
      });
    } catch (error) {
      if (mounted) _notify(_errorText(error), error: true);
    }
  }

  Future<void> _deleteMessage(ChatMessage message) async {
    final confirmed = await showDialog<bool>(
      context: context,
      barrierColor: const Color(0x990F172A),
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        child: Container(
          width: 330,
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            boxShadow: const [
              BoxShadow(
                color: Color(0x33000000),
                blurRadius: 30,
                offset: Offset(0, 14),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Xóa tin nhắn',
                style: TextStyle(
                  color: CareNestColors.ink,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 7),
              const Text(
                'Tin nhắn sẽ bị xóa khỏi cuộc hội thoại này. Hành động này không thể hoàn tác.',
                style: TextStyle(
                  color: CareNestColors.muted,
                  fontSize: 12.5,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton(
                    onPressed: () => Navigator.pop(context, false),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: CareNestColors.muted,
                      side: const BorderSide(color: CareNestColors.border),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 17,
                        vertical: 13,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text('Hủy'),
                  ),
                  const SizedBox(width: 9),
                  FilledButton(
                    onPressed: () => Navigator.pop(context, true),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFED2D3A),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 13,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      elevation: 4,
                      shadowColor: const Color(0x66ED2D3A),
                    ),
                    child: const Text('Xóa'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (confirmed != true) return;
    try {
      await _service.deleteMessage(message.id);
      final selected = _selected;
      if (selected != null) await _loadMessages(selected);
    } catch (error) {
      if (mounted) _notify(_errorText(error), error: true);
    }
  }

  Future<void> _reportMessage(ChatMessage message) async {
    final reasonController = TextEditingController();
    final evidenceController = TextEditingController();
    String? validationMessage;
    final submit = await showDialog<bool>(
      context: context,
      barrierColor: const Color(0x990F172A),
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 16),
          child: Container(
            width: 440,
            padding: const EdgeInsets.fromLTRB(28, 26, 28, 24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x330F172A),
                  blurRadius: 40,
                  offset: Offset(0, 20),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Báo cáo tin nhắn',
                  style: TextStyle(
                    color: CareNestColors.ink,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Vui lòng cho chúng tôi biết lý do bạn báo cáo tin nhắn này.',
                  style: TextStyle(
                    color: CareNestColors.muted,
                    fontSize: 13.5,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: reasonController,
                  minLines: 3,
                  maxLines: 3,
                  autofocus: true,
                  onChanged: (_) {
                    if (validationMessage != null) {
                      setDialogState(() => validationMessage = null);
                    }
                  },
                  decoration: _reportInputDecoration(
                    hintText: 'Lý do báo cáo...',
                    errorText: validationMessage,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: evidenceController,
                  minLines: 2,
                  maxLines: 2,
                  decoration: _reportInputDecoration(
                    hintText: 'Bằng chứng / mô tả thêm (tùy chọn)...',
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    OutlinedButton(
                      onPressed: () => Navigator.pop(dialogContext, false),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: CareNestColors.muted,
                        side: const BorderSide(color: CareNestColors.border),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 13,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('Hủy'),
                    ),
                    const SizedBox(width: 10),
                    FilledButton(
                      onPressed: () {
                        if (reasonController.text.trim().isEmpty) {
                          setDialogState(
                            () => validationMessage =
                                'Vui lòng nhập lý do báo cáo.',
                          );
                          return;
                        }
                        Navigator.pop(dialogContext, true);
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFED2D3A),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 13,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 4,
                        shadowColor: const Color(0x66ED2D3A),
                      ),
                      child: const Text('Gửi báo cáo'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
    final reason = reasonController.text.trim();
    final evidence = evidenceController.text.trim();
    reasonController.dispose();
    evidenceController.dispose();
    if (submit != true) return;
    try {
      await _service.reportMessage(
        message.id,
        reason: reason,
        evidence: evidence.isEmpty ? null : evidence,
      );
      if (mounted) {
        _notify('Báo cáo đã được gửi. Cảm ơn bạn đã giúp giữ gìn cộng đồng.');
      }
    } catch (error) {
      if (mounted) _notify(_errorText(error), error: true);
    }
  }

  InputDecoration _reportInputDecoration({
    required String hintText,
    String? errorText,
  }) => InputDecoration(
    hintText: hintText,
    errorText: errorText,
    hintStyle: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 14),
    filled: true,
    fillColor: Colors.white,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: CareNestColors.border, width: 1.5),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: CareNestColors.forest, width: 1.5),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Color(0xFFED2D3A), width: 1.5),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Color(0xFFED2D3A), width: 1.5),
    ),
  );

  Future<void> _openPublicProfile() async {
    final selected = _selected;
    if (selected == null) return;
    try {
      final profile = await _service.publicProfile(selected.otherUserId);
      if (!mounted) return;
      final roles = profile['roles'];
      final roleNames = roles is List
          ? roles.map((role) => role.toString().toLowerCase()).toSet()
          : <String>{};
      final role = roleNames.contains('caregiver') ? 'Caregiver' : 'Family';
      final rawElders = profile['elders'];
      final elders = rawElders is List
          ? rawElders
                .whereType<Map>()
                .map((item) => Map<String, dynamic>.from(item))
                .toList(growable: false)
          : <Map<String, dynamic>>[];
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ProfileScreen(
            fullName: selected.otherUserName,
            email: profile['email']?.toString() ?? '',
            role: role,
            initialProfileData: profile,
            initialElders: elders,
            readOnly: true,
            headerAction: role == 'Caregiver' && widget.user.hasRole('family')
                ? Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.end,
                    children: [
                      FilledButton.icon(
                        onPressed: () => Navigator.of(context).maybePop(),
                        icon: const Icon(Icons.chat_bubble_outline_rounded),
                        label: const Text('Nhắn tin'),
                      ),
                      CaregiverContractButton(
                        caregiverUserId: selected.otherUserId,
                        caregiverName: selected.otherUserName,
                      ),
                    ],
                  )
                : null,
          ),
        ),
      );
    } catch (error) {
      if (mounted) _notify(_errorText(error), error: true);
    }
  }

  Future<void> _openContract(String contractId) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            CareAgreementDetailPage(user: widget.user, contractId: contractId),
      ),
    );
    if (!mounted) return;
    final selected = _selected;
    if (selected != null) {
      await _loadMessages(selected, silent: true);
    }
    await _loadConversations(silent: true);
  }

  Future<void> _showMessageActions(
    ChatMessage message, {
    Offset? position,
  }) async {
    if (message.isDeleted) return;
    final desktop = MediaQuery.sizeOf(context).width >= 760;
    if (desktop) {
      final overlay =
          Overlay.of(context).context.findRenderObject() as RenderBox;
      final menuPosition = position ?? overlay.size.center(Offset.zero);
      final action = await showMenu<String>(
        context: context,
        position: RelativeRect.fromLTRB(
          menuPosition.dx,
          menuPosition.dy,
          overlay.size.width - menuPosition.dx,
          overlay.size.height - menuPosition.dy,
        ),
        color: Colors.white,
        elevation: 12,
        shadowColor: const Color(0x33000000),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        constraints: const BoxConstraints(minWidth: 130),
        items: [
          PopupMenuItem<String>(
            value: message.isMine ? 'delete' : 'report',
            height: 44,
            child: Row(
              children: [
                Icon(
                  message.isMine ? Icons.delete_rounded : Icons.flag_rounded,
                  size: 18,
                  color: const Color(0xFFED2D3A),
                ),
                const SizedBox(width: 9),
                Text(
                  message.isMine ? 'Xóa' : 'Báo cáo',
                  style: const TextStyle(
                    color: Color(0xFFED2D3A),
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      );
      if (!mounted || action == null) return;
      if (action == 'delete') {
        await _deleteMessage(message);
      } else {
        await _reportMessage(message);
      }
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 4, 18, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: Icon(
                  message.isMine ? Icons.delete_outline : Icons.flag_outlined,
                  color: Colors.red.shade600,
                ),
                title: Text(
                  message.isMine ? 'Xóa tin nhắn' : 'Báo cáo tin nhắn',
                ),
                onTap: () {
                  Navigator.pop(context);
                  if (message.isMine) {
                    _deleteMessage(message);
                  } else {
                    _reportMessage(message);
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOut,
      );
    });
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
      : 'Không thể kết nối tới hệ thống nhắn tin.';

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _selected == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _selected != null) {
          setState(() {
            _selected = null;
            _history = null;
          });
        }
      },
      child: CareNestSiteFrame(
        backgroundColor: const Color(0xFFF6F8F6),
        trailing: CareNestAccountTrigger(user: widget.user),
        onBack: () {
          if (_selected != null) {
            setState(() {
              _selected = null;
              _history = null;
            });
            return;
          }
          Navigator.maybePop(context);
        },
        body: LayoutBuilder(
          builder: (context, constraints) {
            final mobile = constraints.maxWidth < 760;
            return Column(
              children: [
                _buildTopBar(mobile),
                Expanded(
                  child: mobile
                      ? (_selected == null
                            ? _buildConversationSidebar(mobile: true)
                            : _buildChatPane(mobile: true))
                      : Row(
                          children: [
                            SizedBox(
                              width: 350,
                              child: _buildConversationSidebar(),
                            ),
                            const VerticalDivider(width: 1),
                            Expanded(child: _buildChatPane()),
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

  Widget _buildTopBar(bool mobile) {
    final selected = _selected;
    return Container(
      height: 72,
      padding: EdgeInsets.symmetric(horizontal: mobile ? 10 : 22),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: CareNestColors.border)),
      ),
      child: Row(
        children: [
          if (mobile && selected != null)
            IconButton(
              onPressed: () => setState(() {
                _selected = null;
                _history = null;
              }),
              tooltip: 'Danh sách hội thoại',
              icon: const Icon(Icons.arrow_back_rounded),
            )
          else
            IconButton(
              onPressed: () => Navigator.maybePop(context),
              tooltip: 'Quay lại',
              icon: const Icon(Icons.arrow_back_rounded),
            ),
          if (mobile && selected != null) ...[
            _ChatAvatar(
              name: selected.otherUserName,
              imageUrl: selected.otherUserAvatar,
              size: 40,
              radius: 13,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                selected.otherUserName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: CareNestColors.ink,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ] else
            const Expanded(
              child: Text(
                'Tin nhắn',
                style: TextStyle(
                  color: CareNestColors.ink,
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          if (mobile && selected != null) ...[
            IconButton(
              onPressed: _openPublicProfile,
              tooltip: 'Xem hồ sơ',
              icon: const Icon(Icons.person_outline_rounded),
            ),
            IconButton(
              onPressed: _toggleBlock,
              tooltip: _history?.isBlocked == true
                  ? 'Mở khóa'
                  : 'Khóa hội thoại',
              icon: Icon(
                _history?.isBlocked == true
                    ? Icons.lock_open_rounded
                    : Icons.block_rounded,
              ),
            ),
          ] else
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    color: _realtimeConnected
                        ? const Color(0xFF39A96B)
                        : Colors.orange.shade500,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildConversationSidebar({bool mobile = false}) {
    final items = _filteredConversations;
    return ColoredBox(
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              mobile ? 18 : 16,
              18,
              mobile ? 18 : 16,
              12,
            ),
            child: TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Tìm hội thoại...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searchController.text.isEmpty
                    ? null
                    : IconButton(
                        onPressed: () {
                          _searchController.clear();
                          setState(() {});
                        },
                        icon: const Icon(Icons.close_rounded),
                      ),
                filled: true,
                fillColor: const Color(0xFFF7F9F7),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide: const BorderSide(color: CareNestColors.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide: const BorderSide(color: CareNestColors.border),
                ),
              ),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _loadConversations,
              color: CareNestColors.forest,
              child: _loadingConversations
                  ? ListView(
                      children: const [
                        SizedBox(height: 180),
                        Center(child: CircularProgressIndicator()),
                      ],
                    )
                  : _conversationError != null
                  ? ListView(
                      padding: const EdgeInsets.all(24),
                      children: [
                        _ChatEmptyState(
                          icon: Icons.cloud_off_rounded,
                          title: 'Không thể tải hội thoại',
                          subtitle: _conversationError!,
                          onRetry: _loadConversations,
                        ),
                      ],
                    )
                  : items.isEmpty
                  ? ListView(
                      padding: const EdgeInsets.all(24),
                      children: const [
                        _ChatEmptyState(
                          icon: Icons.forum_outlined,
                          title: 'Chưa có hội thoại nào',
                          subtitle: 'Hội thoại sẽ xuất hiện sau khi yêu cầu liên hệ hoặc ứng tuyển được chấp nhận.',
                        ),
                      ],
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(8, 2, 8, 16),
                      itemCount: items.length,
                      itemBuilder: (context, index) {
                        final item = items[index];
                        return _ConversationTile(
                          conversation: item,
                          selected: item.id == _selected?.id,
                          mobile: mobile,
                          onTap: () => _selectConversation(item),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChatPane({bool mobile = false}) {
    final selected = _selected;
    if (selected == null) {
      return const _ChatEmptyState(
        icon: Icons.chat_bubble_outline_rounded,
        title: 'Chọn một hội thoại để bắt đầu',
        subtitle: 'Các tin nhắn của bạn sẽ xuất hiện ở đây.',
        centered: true,
      );
    }

    return ColoredBox(
      color: const Color(0xFFF7F9F7),
      child: Column(
        children: [
          if (!mobile) _buildChatHeader(selected),
          Expanded(child: _buildMessages()),
          if (_history?.isBlocked == true)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
              color: const Color(0xFFFFEEEE),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.block_rounded, size: 17, color: Color(0xFFC83D3D)),
                  SizedBox(width: 7),
                  Flexible(
                    child: Text(
                      'Cuộc trò chuyện đã bị khóa. Bạn không thể gửi tin nhắn.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Color(0xFFC83D3D),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          _buildComposer(),
        ],
      ),
    );
  }

  Widget _buildChatHeader(ChatConversation selected) {
    return Container(
      height: 74,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: CareNestColors.border)),
      ),
      child: Row(
        children: [
          _ChatAvatar(
            name: selected.otherUserName,
            imageUrl: selected.otherUserAvatar,
            size: 44,
            radius: 14,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  selected.otherUserName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: CareNestColors.ink,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const Text(
                  'Hội thoại CareNest',
                  style: TextStyle(color: CareNestColors.muted, fontSize: 12),
                ),
              ],
            ),
          ),
          OutlinedButton.icon(
            onPressed: _openPublicProfile,
            icon: const Icon(Icons.person_outline_rounded, size: 18),
            label: const Text('Xem hồ sơ'),
          ),
          const SizedBox(width: 8),
          IconButton.outlined(
            onPressed: _toggleBlock,
            tooltip: _history?.isBlocked == true ? 'Mở khóa' : 'Khóa hội thoại',
            icon: Icon(
              _history?.isBlocked == true
                  ? Icons.lock_open_rounded
                  : Icons.block_rounded,
              color: _history?.isBlocked == true
                  ? CareNestColors.forest
                  : Colors.red.shade600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessages() {
    if (_loadingMessages) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_messageError != null) {
      return _ChatEmptyState(
        icon: Icons.cloud_off_rounded,
        title: 'Không thể tải tin nhắn',
        subtitle: _messageError!,
        centered: true,
        onRetry: () {
          final selected = _selected;
          if (selected != null) _loadMessages(selected);
        },
      );
    }
    final messages = [...?_history?.messages]
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    if (messages.isEmpty) {
      return const _ChatEmptyState(
        icon: Icons.waving_hand_outlined,
        title: 'Hãy bắt đầu cuộc trò chuyện',
        subtitle: 'Gửi lời chào để trao đổi về quá trình chăm sóc.',
        centered: true,
      );
    }

    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
      itemCount: messages.length,
      itemBuilder: (context, index) {
        final message = messages[index];
        final previous = index == 0 ? null : messages[index - 1];
        final showDate =
            previous == null ||
            !_sameDate(previous.createdAt, message.createdAt);
        return Column(
          children: [
            if (showDate) _DateSeparator(date: message.createdAt),
            _MessageBubble(
              message: message,
              contractActionLabel: widget.user.hasRole('caregiver')
                  ? 'Xem và ký hợp đồng'
                  : 'Xem hợp đồng',
              onOpenContract:
                  message.messageType != 4 ||
                      (message.attachmentUrl?.isEmpty ?? true)
                  ? null
                  : () => _openContract(message.attachmentUrl!),
              onLongPress: () => _showMessageActions(message),
              onSecondaryTapDown: (details) => _showMessageActions(
                message,
                position: details.globalPosition,
              ),
              onDoubleTapDown: (details) => _showMessageActions(
                message,
                position: details.globalPosition,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildComposer() {
    final blocked = _history?.isBlocked == true;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: CareNestColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: TextField(
                controller: _messageController,
                enabled: !blocked && !_sending,
                minLines: 1,
                maxLines: 4,
                textInputAction: TextInputAction.newline,
                onSubmitted: (_) => _sendMessage(),
                decoration: InputDecoration(
                  hintText: blocked ? 'Hội thoại đã bị khóa' : 'Nhắn tin...',
                  filled: true,
                  fillColor: const Color(0xFFF7F9F7),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 13,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: const BorderSide(color: CareNestColors.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: const BorderSide(color: CareNestColors.border),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              width: 48,
              height: 48,
              child: FilledButton(
                onPressed: blocked || _sending ? null : _sendMessage,
                style: FilledButton.styleFrom(
                  padding: EdgeInsets.zero,
                  backgroundColor: CareNestColors.forest,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                ),
                child: _sending
                    ? const SizedBox(
                        width: 19,
                        height: 19,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.send_rounded),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ConversationTile extends StatelessWidget {
  const _ConversationTile({
    required this.conversation,
    required this.selected,
    required this.mobile,
    required this.onTap,
  });

  final ChatConversation conversation;
  final bool selected;
  final bool mobile;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: mobile ? 10 : 3),
      child: Material(
        color: selected
            ? const Color(0xFFEAF4ED)
            : mobile
            ? Colors.white
            : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: mobile
              ? const BorderSide(color: CareNestColors.border, width: 1)
              : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
            child: Row(
              children: [
                _ChatAvatar(
                  name: conversation.otherUserName,
                  imageUrl: conversation.otherUserAvatar,
                  size: 49,
                  radius: 16,
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        conversation.otherUserName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: CareNestColors.ink,
                          fontSize: 14,
                          fontWeight: conversation.unreadCount > 0
                              ? FontWeight.w900
                              : FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        conversation.lastMessage ??
                            'Bắt đầu cuộc trò chuyện...',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: conversation.unreadCount > 0
                              ? CareNestColors.ink
                              : CareNestColors.muted,
                          fontSize: 12.5,
                          fontWeight: conversation.unreadCount > 0
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      _conversationTime(conversation.lastMessageAt),
                      style: const TextStyle(
                        color: CareNestColors.muted,
                        fontSize: 10.5,
                      ),
                    ),
                    const SizedBox(height: 5),
                    if (conversation.unreadCount > 0)
                      Container(
                        constraints: const BoxConstraints(minWidth: 20),
                        height: 20,
                        padding: const EdgeInsets.symmetric(horizontal: 5),
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(
                          color: CareNestColors.peach,
                          borderRadius: BorderRadius.all(Radius.circular(999)),
                        ),
                        child: Text(
                          conversation.unreadCount > 99
                              ? '99+'
                              : '${conversation.unreadCount}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    required this.message,
    required this.contractActionLabel,
    required this.onLongPress,
    required this.onSecondaryTapDown,
    required this.onDoubleTapDown,
    this.onOpenContract,
  });

  final ChatMessage message;
  final String contractActionLabel;
  final VoidCallback? onOpenContract;
  final VoidCallback onLongPress;
  final GestureTapDownCallback onSecondaryTapDown;
  final GestureTapDownCallback onDoubleTapDown;

  @override
  Widget build(BuildContext context) {
    final mine = message.isMine;
    final hasContract =
        message.messageType == 4 &&
        (message.attachmentUrl?.isNotEmpty ?? false) &&
        !message.isDeleted;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: mine
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!mine) ...[
            _ChatAvatar(
              name: message.senderName,
              imageUrl: message.senderAvatar,
              size: 31,
              radius: 10,
            ),
            const SizedBox(width: 7),
          ],
          Flexible(
            child: GestureDetector(
              onLongPress: onLongPress,
              onSecondaryTapDown: onSecondaryTapDown,
              onDoubleTapDown: onDoubleTapDown,
              child: Column(
                crossAxisAlignment: mine
                    ? CrossAxisAlignment.end
                    : CrossAxisAlignment.start,
                children: [
                  Container(
                    constraints: const BoxConstraints(maxWidth: 560),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      gradient: mine && !message.isDeleted && !hasContract
                          ? const LinearGradient(
                              colors: [
                                CareNestColors.forest,
                                Color(0xFF3E8367),
                              ],
                            )
                          : null,
                      color: mine && !message.isDeleted && !hasContract
                          ? null
                          : Colors.white,
                      borderRadius: BorderRadius.only(
                        topLeft: const Radius.circular(18),
                        topRight: const Radius.circular(18),
                        bottomLeft: Radius.circular(mine ? 18 : 5),
                        bottomRight: Radius.circular(mine ? 5 : 18),
                      ),
                      border: mine && !message.isDeleted && !hasContract
                          ? null
                          : Border.all(
                              color: hasContract
                                  ? CareNestColors.forest.withValues(
                                      alpha: 0.28,
                                    )
                                  : CareNestColors.border,
                            ),
                      boxShadow: [
                        BoxShadow(
                          color: CareNestColors.ink.withValues(alpha: 0.06),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: hasContract
                        ? Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.description_outlined,
                                    color: CareNestColors.forest,
                                    size: 19,
                                  ),
                                  SizedBox(width: 8),
                                  Text(
                                    'Hợp đồng chăm sóc',
                                    style: TextStyle(
                                      color: CareNestColors.ink,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                message.content,
                                style: const TextStyle(
                                  color: CareNestColors.muted,
                                  fontSize: 14,
                                  height: 1.45,
                                ),
                              ),
                              const SizedBox(height: 10),
                              OutlinedButton.icon(
                                onPressed: onOpenContract,
                                icon: const Icon(Icons.edit_document, size: 18),
                                label: Text(contractActionLabel),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: CareNestColors.forest,
                                  side: const BorderSide(
                                    color: CareNestColors.forest,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 9,
                                  ),
                                ),
                              ),
                            ],
                          )
                        : Text(
                            message.content,
                            style: TextStyle(
                              color: mine && !message.isDeleted
                                  ? Colors.white
                                  : message.isDeleted
                                  ? CareNestColors.muted
                                  : CareNestColors.ink,
                              fontSize: 14,
                              height: 1.45,
                              fontStyle: message.isDeleted
                                  ? FontStyle.italic
                                  : FontStyle.normal,
                            ),
                          ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${_messageTime(message.createdAt)}${mine && message.readAt != null ? '  ✓✓' : ''}',
                    style: const TextStyle(
                      color: CareNestColors.muted,
                      fontSize: 10.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChatAvatar extends StatelessWidget {
  const _ChatAvatar({
    required this.name,
    required this.imageUrl,
    required this.size,
    required this.radius,
  });

  final String name;
  final String? imageUrl;
  final double size;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: const LinearGradient(
          colors: [CareNestColors.forest, Color(0xFF72A886)],
        ),
      ),
      child: Text(
        name.trim().isEmpty ? 'U' : name.trim()[0].toUpperCase(),
        style: TextStyle(
          color: Colors.white,
          fontSize: size * 0.36,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
    final source = imageUrl?.trim();
    if (source == null || source.isEmpty) return fallback;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Image.network(
        source,
        width: size,
        height: size,
        fit: BoxFit.cover,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => fallback,
      ),
    );
  }
}

class _DateSeparator extends StatelessWidget {
  const _DateSeparator({required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final label =
        '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/${date.year}';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          const Expanded(child: Divider(color: CareNestColors.border)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Text(
              label,
              style: const TextStyle(
                color: CareNestColors.muted,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const Expanded(child: Divider(color: CareNestColors.border)),
        ],
      ),
    );
  }
}

class _ChatEmptyState extends StatelessWidget {
  const _ChatEmptyState({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.centered = false,
    this.onRetry,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool centered;
  final FutureOr<void> Function()? onRetry;

  @override
  Widget build(BuildContext context) {
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 72,
          height: 72,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: Color(0xFFEAF4ED),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: CareNestColors.forest, size: 34),
        ),
        const SizedBox(height: 15),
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
          style: const TextStyle(
            color: CareNestColors.muted,
            fontSize: 13,
            height: 1.45,
          ),
        ),
        if (onRetry != null) ...[
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: () => onRetry!(),
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Thử lại'),
          ),
        ],
      ],
    );
    if (!centered) return content;
    return Center(
      child: Padding(padding: const EdgeInsets.all(28), child: content),
    );
  }
}

bool _sameDate(DateTime first, DateTime second) =>
    first.year == second.year &&
    first.month == second.month &&
    first.day == second.day;

String _messageTime(DateTime value) =>
    '${value.hour.toString().padLeft(2, '0')}:'
    '${value.minute.toString().padLeft(2, '0')}';

String _conversationTime(DateTime? value) {
  if (value == null) return '';
  final now = DateTime.now();
  if (_sameDate(now, value)) return _messageTime(value);
  if (now.difference(value).inDays < 7) {
    const labels = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];
    return labels[value.weekday - 1];
  }
  return '${value.day.toString().padLeft(2, '0')}/'
      '${value.month.toString().padLeft(2, '0')}';
}
