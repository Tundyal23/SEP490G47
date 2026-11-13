import '../../../core/network/api_client.dart';

class ReviewService {
  ReviewService({ApiClient? client}) : _client = client ?? ApiClient.shared;

  final ApiClient _client;

  Future<Map<String, dynamic>> eligibleBookings({int page = 1}) async =>
      _page('/reviews/family/eligible-bookings?page=$page&pageSize=20');

  Future<Map<String, dynamic>> myReviews({int page = 1}) async =>
      _page('/reviews/family/me?page=$page&pageSize=20');

  Future<Map<String, dynamic>> review(String id) async =>
      Map<String, dynamic>.from(
        await _client.request('GET', '/reviews/$id') as Map,
      );

  Future<void> create({
    required String bookingRecordId,
    required int rating,
    String? comment,
  }) async {
    await _client.request(
      'POST',
      '/reviews',
      body: {
        'bookingRecordId': bookingRecordId,
        'rating': rating,
        'comment': comment,
      },
    );
  }

  Future<void> update(String id, {required int rating, String? comment}) async {
    await _client.request(
      'PUT',
      '/reviews/$id',
      body: {'rating': rating, 'comment': comment},
    );
  }

  Future<void> delete(String id) async {
    await _client.request('DELETE', '/reviews/$id');
  }

  Future<Map<String, dynamic>> _page(String path) async =>
      Map<String, dynamic>.from(await _client.request('GET', path) as Map);
}
