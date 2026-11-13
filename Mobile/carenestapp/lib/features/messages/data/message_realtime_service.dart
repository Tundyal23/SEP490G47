import 'package:signalr_netcore/signalr_client.dart';

import '../../../core/network/api_config.dart';
import '../../../core/network/session_store.dart';

typedef RealtimePayloadHandler = void Function(Map<String, dynamic> payload);

class MessageRealtimeService {
  HubConnection? _connection;
  String? _joinedConversationId;

  bool get connected => _connection?.state == HubConnectionState.Connected;

  Future<void> connect({
    required RealtimePayloadHandler onMessage,
    required RealtimePayloadHandler onDeleted,
    required RealtimePayloadHandler onStatusChanged,
    required RealtimePayloadHandler onConversationRead,
    required void Function(String message) onError,
    required void Function(bool connected) onConnectionChanged,
  }) async {
    if (_connection != null) return;
    final options = HttpConnectionOptions(
      accessTokenFactory: () async {
        final session = await SessionStore.read();
        return session?['accessToken']?.toString() ?? '';
      },
    );
    final connection = HubConnectionBuilder()
        .withUrl('${ApiConfig.hostUrl}/hubs/chat', options: options)
        .withAutomaticReconnect(
          retryDelays: const [0, 2000, 5000, 10000, 20000, 30000],
        )
        .build();

    connection.on('ReceiveMessage', (arguments) {
      final payload = _payload(arguments);
      if (payload != null) onMessage(payload);
    });
    connection.on('MessageDeleted', (arguments) {
      final payload = _payload(arguments);
      if (payload != null) onDeleted(payload);
    });
    connection.on('ConversationStatusChanged', (arguments) {
      final payload = _payload(arguments);
      if (payload != null) onStatusChanged(payload);
    });
    connection.on('ConversationRead', (arguments) {
      final payload = _payload(arguments);
      if (payload != null) onConversationRead(payload);
    });
    connection.on('Error', (arguments) {
      final value = arguments?.isNotEmpty == true ? arguments!.first : null;
      if (value != null) onError(value.toString());
    });
    connection.onclose(({error}) => onConnectionChanged(false));
    connection.onreconnecting(({error}) => onConnectionChanged(false));
    connection.onreconnected(({connectionId}) async {
      onConnectionChanged(true);
      final conversationId = _joinedConversationId;
      if (conversationId != null) await join(conversationId);
    });

    _connection = connection;
    try {
      await connection.start();
      onConnectionChanged(true);
    } catch (_) {
      onConnectionChanged(false);
    }
  }

  Future<void> join(String conversationId) async {
    _joinedConversationId = conversationId;
    final connection = _connection;
    if (connection?.state != HubConnectionState.Connected) return;
    try {
      await connection!.invoke(
        'JoinConversation',
        args: <Object>[conversationId],
      );
    } catch (_) {}
  }

  Future<void> leave(String conversationId) async {
    if (_joinedConversationId == conversationId) {
      _joinedConversationId = null;
    }
    final connection = _connection;
    if (connection?.state != HubConnectionState.Connected) return;
    try {
      await connection!.invoke(
        'LeaveConversation',
        args: <Object>[conversationId],
      );
    } catch (_) {}
  }

  Future<bool> send(String conversationId, String content) async {
    final connection = _connection;
    if (connection?.state != HubConnectionState.Connected) return false;
    try {
      await connection!.invoke(
        'SendMessage',
        args: <Object>[conversationId, content, 1],
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> disconnect() async {
    final connection = _connection;
    _connection = null;
    _joinedConversationId = null;
    if (connection == null) return;
    try {
      await connection.stop();
    } catch (_) {}
  }

  Map<String, dynamic>? _payload(List<Object?>? arguments) {
    if (arguments == null || arguments.isEmpty) return null;
    final value = arguments.first;
    return value is Map ? Map<String, dynamic>.from(value) : null;
  }
}
