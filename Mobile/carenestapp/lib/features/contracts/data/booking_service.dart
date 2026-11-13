import '../../../core/network/api_client.dart';
import '../models/booking_models.dart';

class BookingService {
  BookingService({ApiClient? client}) : _client = client ?? ApiClient.shared;

  final ApiClient _client;

  Future<CreatedBooking> createForApprovedApplication(
    CreateBookingInput input,
  ) async {
    final data = await _client.request(
      'POST',
      '/bookings',
      body: input.toJson(),
    );
    return CreatedBooking.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<CreatedBooking> createDirectHire(
    CreateDirectHireBookingInput input,
  ) async {
    final data = await _client.request(
      'POST',
      '/bookings/contact-requests/${input.contactRequestId}/hire',
      body: input.toJson(),
    );
    return CreatedBooking.fromJson(Map<String, dynamic>.from(data as Map));
  }
}
