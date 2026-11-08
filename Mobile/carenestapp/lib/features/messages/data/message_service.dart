import '../../../core/network/api_client.dart';
import '../models/message_models.dart';

class MessageService {
  MessageService({ApiClient? client}) : _client = client ?? ApiClient.shared;

  final ApiClient _client;
  static const _base = '/communication';

  Future<List<ChatConversation>> conversations() async {
    final data = await _client.request('GET', '$_base/conversations');
    if (data is! List) return const [];
    return data
        .whereType<Map>()
        .map(
          (item) => ChatConversation.fromJson(Map<String, dynamic>.from(item)),
        )
        .where((item) => !item.isHidden)
        .toList(growable: false);
  }

  Future<ChatConversation> getOrCreateConversation(String otherUserId) async {
    final data = await _client.request(
      'POST',
      '$_base/conversations',
      body: {'otherUserId': otherUserId},
    );
    return ChatConversation.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<ChatHistory> messages(String conversationId) async {
    final data = await _client.request(
      'GET',
      '$_base/conversations/$conversationId/messages?page=1&pageSize=100',
    );
    return ChatHistory.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<ChatMessage> send(String conversationId, String content) async {
    final data = await _client.request(
      'POST',
      '$_base/conversations/$conversationId/messages',
      body: {'content': content, 'messageType': 1},
    );
    return ChatMessage.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<void> markRead(String conversationId) =>
      _client.request('POST', '$_base/conversations/$conversationId/mark-read');

  Future<void> deleteMessage(String messageId) =>
      _client.request('DELETE', '$_base/messages/$messageId');

  Future<void> reportMessage(
    String messageId, {
    required String reason,
    String? evidence,
  }) => _client.request(
    'POST',
    '$_base/messages/$messageId/report',
    body: {'reason': reason, 'evidence': evidence},
  );

  Future<ConversationStatus> updateStatus(
    String conversationId,
    String action,
  ) async {
    final data = await _client.request(
      'PATCH',
      '$_base/conversations/$conversationId/status',
      body: {'action': action},
    );
    return ConversationStatus.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<Map<String, dynamic>> publicProfile(String userId) async {
    final data = await _client.request('GET', '/Profile/public/$userId');
    return Map<String, dynamic>.from(data as Map);
  }
}
