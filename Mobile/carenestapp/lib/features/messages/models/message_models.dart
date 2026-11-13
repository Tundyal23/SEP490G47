class ChatConversation {
  const ChatConversation({
    required this.id,
    required this.otherUserId,
    required this.otherUserName,
    required this.isBlocked,
    required this.isHidden,
    required this.unreadCount,
    this.otherUserAvatar,
    this.lastMessage,
    this.lastMessageAt,
  });

  factory ChatConversation.fromJson(Map<String, dynamic> json) =>
      ChatConversation(
        id: _text(json['id']),
        otherUserId: _text(json['otherUserId']),
        otherUserName: _optionalText(json['otherUserName']) ?? 'Người dùng',
        otherUserAvatar: _optionalText(json['otherUserAvatar']),
        lastMessage: _optionalText(json['lastMessage']),
        lastMessageAt: _date(json['lastMessageAt']),
        isBlocked: json['isBlocked'] == true,
        isHidden: json['isHidden'] == true,
        unreadCount: _integer(json['unreadCount']),
      );

  final String id;
  final String otherUserId;
  final String otherUserName;
  final String? otherUserAvatar;
  final String? lastMessage;
  final DateTime? lastMessageAt;
  final bool isBlocked;
  final bool isHidden;
  final int unreadCount;

  ChatConversation copyWith({
    String? lastMessage,
    DateTime? lastMessageAt,
    bool? isBlocked,
    bool? isHidden,
    int? unreadCount,
  }) => ChatConversation(
    id: id,
    otherUserId: otherUserId,
    otherUserName: otherUserName,
    otherUserAvatar: otherUserAvatar,
    lastMessage: lastMessage ?? this.lastMessage,
    lastMessageAt: lastMessageAt ?? this.lastMessageAt,
    isBlocked: isBlocked ?? this.isBlocked,
    isHidden: isHidden ?? this.isHidden,
    unreadCount: unreadCount ?? this.unreadCount,
  );
}

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.senderName,
    required this.content,
    required this.messageType,
    required this.createdAt,
    required this.isDeleted,
    required this.isMine,
    this.senderAvatar,
    this.attachmentUrl,
    this.readAt,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> json) => ChatMessage(
    id: _text(json['id']),
    conversationId: _text(json['conversationId']),
    senderId: _text(json['senderId']),
    senderName: _optionalText(json['senderName']) ?? 'Người dùng',
    senderAvatar: _optionalText(json['senderAvatar']),
    content: _optionalText(json['content']) ?? '',
    messageType: _integer(json['messageType'], fallback: 1),
    attachmentUrl: _optionalText(json['attachmentUrl']),
    readAt: _date(json['readAt']),
    createdAt: _date(json['createdAt']) ?? DateTime.now(),
    isDeleted: json['isDeleted'] == true,
    isMine: json['isMine'] == true,
  );

  final String id;
  final String conversationId;
  final String senderId;
  final String senderName;
  final String? senderAvatar;
  final String content;
  final int messageType;
  final String? attachmentUrl;
  final DateTime? readAt;
  final DateTime createdAt;
  final bool isDeleted;
  final bool isMine;
}

class ChatHistory {
  const ChatHistory({
    required this.conversationId,
    required this.otherUserId,
    required this.otherUserName,
    required this.isBlocked,
    required this.isHidden,
    required this.messages,
    required this.totalCount,
    this.blockedByUserId,
  });

  factory ChatHistory.fromJson(Map<String, dynamic> json) {
    final rawMessages = json['messages'];
    return ChatHistory(
      conversationId: _text(json['conversationId']),
      otherUserId: _text(json['otherUserId']),
      otherUserName: _optionalText(json['otherUserName']) ?? 'Người dùng',
      isBlocked: json['isBlocked'] == true,
      blockedByUserId: _optionalText(json['blockedByUserId']),
      isHidden: json['isHidden'] == true,
      messages: rawMessages is List
          ? rawMessages
                .whereType<Map>()
                .map(
                  (item) =>
                      ChatMessage.fromJson(Map<String, dynamic>.from(item)),
                )
                .toList(growable: false)
          : const [],
      totalCount: _integer(json['totalCount']),
    );
  }

  final String conversationId;
  final String otherUserId;
  final String otherUserName;
  final bool isBlocked;
  final String? blockedByUserId;
  final bool isHidden;
  final List<ChatMessage> messages;
  final int totalCount;
}

class ConversationStatus {
  const ConversationStatus({
    required this.isBlocked,
    required this.isHidden,
    this.blockedByUserId,
  });

  factory ConversationStatus.fromJson(Map<String, dynamic> json) =>
      ConversationStatus(
        isBlocked: json['isBlocked'] == true,
        isHidden: json['isHidden'] == true,
        blockedByUserId: _optionalText(json['blockedByUserId']),
      );

  final bool isBlocked;
  final bool isHidden;
  final String? blockedByUserId;
}

String _text(dynamic value) => value?.toString() ?? '';

String? _optionalText(dynamic value) {
  final text = value?.toString().trim();
  return text == null || text.isEmpty ? null : text;
}

int _integer(dynamic value, {int fallback = 0}) =>
    value is num ? value.toInt() : int.tryParse('$value') ?? fallback;

DateTime? _date(dynamic value) {
  final text = _optionalText(value);
  return text == null ? null : DateTime.tryParse(text)?.toLocal();
}
