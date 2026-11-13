import '../../../core/network/api_client.dart';
import '../models/contact_request_models.dart';

class ContactRequestService {
  ContactRequestService({ApiClient? client})
    : _client = client ?? ApiClient.shared;

  final ApiClient _client;

  Future<void> create({
    required String caregiverProfileId,
    String? message,
  }) async {
    await _client.request(
      'POST',
      '/contact-requests',
      body: {
        'caregiverProfileId': caregiverProfileId,
        if (message?.trim().isNotEmpty == true) 'message': message!.trim(),
      },
    );
  }

  Future<ContactRequestPageResult> list({
    required bool isFamily,
    int page = 1,
    int pageSize = 50,
    int? status,
  }) async {
    final data = await _client.request(
      'GET',
      '/contact-requests/${isFamily ? 'family' : 'caregiver'}?page=$page&pageSize=$pageSize${status == null ? '' : '&status=$status'}',
    );
    return ContactRequestPageResult.fromJson(
      Map<String, dynamic>.from(data as Map),
    );
  }

  Future<void> cancel(String id) =>
      _client.request('POST', '/contact-requests/$id/cancel');

  Future<void> respond({
    required String id,
    required bool accept,
    String? responseMessage,
  }) => _client.request(
    'POST',
    '/contact-requests/$id/respond',
    body: {
      'action': accept ? 1 : 2,
      if (responseMessage?.trim().isNotEmpty == true)
        'responseMessage': responseMessage!.trim(),
    },
  );
}
