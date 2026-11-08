import '../../../core/network/api_client.dart';
import '../models/app_notification.dart';

class NotificationService {
  NotificationService({ApiClient? client})
    : _client = client ?? ApiClient.shared;

  final ApiClient _client;

  Future<List<AppNotification>> getNotifications({
    int page = 1,
    int pageSize = 50,
  }) async {
    final data = await _client.request(
      'GET',
      '/notifications/me?page=$page&pageSize=$pageSize',
    );
    if (data is! List) return const [];
    return data
        .whereType<Map>()
        .map(
          (item) => AppNotification.fromJson(Map<String, dynamic>.from(item)),
        )
        .toList(growable: false);
  }

  Future<int> getUnreadCount() async {
    final data = await _client.request('GET', '/notifications/unread-count');
    if (data is! Map) return 0;
    final value = data['unreadCount'];
    return value is num ? value.toInt() : int.tryParse('$value') ?? 0;
  }

  Future<AppNotification> markRead(String id) async {
    final data = await _client.request('POST', '/notifications/$id/mark-read');
    return AppNotification.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<void> markAllRead() =>
      _client.request('POST', '/notifications/mark-all-read');
}
