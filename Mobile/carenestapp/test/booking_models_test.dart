import 'package:carenestapp/features/contracts/models/booking_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('serializes an approved-application booking request for the API', () {
    final input = CreateBookingInput(
      careApplicationId: 'application-1',
      startDate: DateTime(2026, 11, 10),
      endDate: DateTime(2026, 12, 10),
      agreedRate: 2500000,
      scheduleSlots: const [
        BookingScheduleSlot(dayOfWeek: 1, timeSlot: 1),
        BookingScheduleSlot(dayOfWeek: 3, timeSlot: 2),
      ],
    );

    expect(input.toJson(), {
      'careApplicationId': 'application-1',
      'startDate': '2026-11-10',
      'endDate': '2026-12-10',
      'agreedRate': 2500000.0,
      'scheduleSlots': [
        {'dayOfWeek': 1, 'timeSlot': 1},
        {'dayOfWeek': 3, 'timeSlot': 2},
      ],
    });
  });

  test('reads the booking and generated care agreement identifiers', () {
    final booking = CreatedBooking.fromJson({
      'id': 'booking-1',
      'careApplicationId': 'application-1',
      'careAgreement': {'id': 'agreement-1'},
    });

    expect(booking.id, 'booking-1');
    expect(booking.careApplicationId, 'application-1');
    expect(booking.careAgreementId, 'agreement-1');
  });

  test(
    'serializes a direct-hire booking request without leaking contact id',
    () {
      final input = CreateDirectHireBookingInput(
        contactRequestId: 'contact-request-1',
        elderProfileId: 'elder-1',
        careType: 1,
        description: 'Chăm sóc tại nhà buổi tối.',
        startDate: DateTime(2026, 11, 10),
        endDate: DateTime(2026, 12, 10),
        agreedRate: 3000000,
        scheduleSlots: const [BookingScheduleSlot(dayOfWeek: 1, timeSlot: 2)],
      );

      expect(input.toJson(), {
        'startDate': '2026-11-10',
        'endDate': '2026-12-10',
        'agreedRate': 3000000.0,
        'elderProfileId': 'elder-1',
        'careType': 1,
        'description': 'Chăm sóc tại nhà buổi tối.',
        'scheduleSlots': [
          {'dayOfWeek': 1, 'timeSlot': 2},
        ],
      });
    },
  );
}
