import 'dart:async';

import 'package:signalr_netcore/signalr_client.dart';

import '../../../core/network/api_config.dart';
import '../../../core/network/session_store.dart';

class NotificationRealtimeService {
  NotificationRealtimeService._();

  static final shared = NotificationRealtimeService._();

  final _changes = StreamController<void>.broadcast();
  HubConnection? _connection;
  Timer? _retryTimer;
  Timer? _disconnectTimer;
  String? _userId;
  int _references = 0;
  bool _starting = false;

  Stream<void> get changes => _changes.stream;

  Future<void> acquire(String userId) async {
    _references++;
    _disconnectTimer?.cancel();

    if (_userId != userId) {
      await _stop();
      _userId = userId;
    }

    await _start();
  }

  void release() {
    if (_references > 0) _references--;
    if (_references != 0) return;
    _retryTimer?.cancel();

    _disconnectTimer?.cancel();
    _disconnectTimer = Timer(const Duration(seconds: 2), () {
      if (_references == 0) _stop();
    });
  }

  Future<void> _start() async {
    if (_starting || _references == 0 || _userId == null) return;
    if (_connection?.state == HubConnectionState.Connected) return;

    _starting = true;
    try {
      final connection = _connection ?? _buildConnection();
      _connection = connection;
      await connection.start();
      _retryTimer?.cancel();
      _changes.add(null);
    } catch (_) {
      _scheduleRetry();
    } finally {
      _starting = false;
    }
  }

  HubConnection _buildConnection() {
    final options = HttpConnectionOptions(
      accessTokenFactory: () async {
        final session = await SessionStore.read();
        return session?['accessToken']?.toString() ?? '';
      },
    );
    final connection = HubConnectionBuilder()
        .withUrl('${ApiConfig.hostUrl}/hubs/notifications', options: options)
        .withAutomaticReconnect(
          retryDelays: const [0, 2000, 5000, 10000, 20000, 30000],
        )
        .build();

    for (final eventName in const [
      'NotificationReceived',
      'NotificationUpdated',
      'NotificationRead',
      'NotificationsRead',
    ]) {
      connection.on(eventName, (_) => _changes.add(null));
    }
    connection.onclose(({error}) => _scheduleRetry());
    connection.onreconnected(({connectionId}) => _changes.add(null));
    return connection;
  }

  void _scheduleRetry() {
    if (_references == 0) return;
    _retryTimer?.cancel();
    _retryTimer = Timer(const Duration(seconds: 5), _start);
  }

  Future<void> _stop() async {
    _retryTimer?.cancel();
    final connection = _connection;
    _connection = null;
    if (connection == null) return;
    try {
      await connection.stop();
    } catch (_) {}
  }
}
