class BookingScheduleSlot {
  const BookingScheduleSlot({required this.dayOfWeek, required this.timeSlot});

  final int dayOfWeek;
  final int timeSlot;

  Map<String, dynamic> toJson() => {
    'dayOfWeek': dayOfWeek,
    'timeSlot': timeSlot,
  };
}

class CreateBookingInput {
  const CreateBookingInput({
    required this.careApplicationId,
    required this.startDate,
    required this.endDate,
    required this.agreedRate,
    required this.scheduleSlots,
  });

  final String careApplicationId;
  final DateTime startDate;
  final DateTime endDate;
  final double agreedRate;
  final List<BookingScheduleSlot> scheduleSlots;

  Map<String, dynamic> toJson() => {
    'careApplicationId': careApplicationId,
    'startDate': _dateOnly(startDate),
    'endDate': _dateOnly(endDate),
    'agreedRate': agreedRate,
    'scheduleSlots': scheduleSlots.map((slot) => slot.toJson()).toList(),
  };
}

class CreateDirectHireBookingInput {
  const CreateDirectHireBookingInput({
    required this.contactRequestId,
    required this.startDate,
    required this.endDate,
    required this.agreedRate,
    required this.elderProfileId,
    required this.careType,
    required this.scheduleSlots,
    this.description,
  });

  final String contactRequestId;
  final DateTime startDate;
  final DateTime endDate;
  final double agreedRate;
  final String elderProfileId;
  final int careType;
  final String? description;
  final List<BookingScheduleSlot> scheduleSlots;

  Map<String, dynamic> toJson() => {
    'startDate': _dateOnly(startDate),
    'endDate': _dateOnly(endDate),
    'agreedRate': agreedRate,
    'elderProfileId': elderProfileId,
    'careType': careType,
    if (description?.trim().isNotEmpty == true)
      'description': description!.trim(),
    'scheduleSlots': scheduleSlots.map((slot) => slot.toJson()).toList(),
  };
}

class CreatedBooking {
  const CreatedBooking({
    required this.id,
    required this.careApplicationId,
    this.careAgreementId,
  });

  factory CreatedBooking.fromJson(Map<String, dynamic> json) => CreatedBooking(
    id: json['id']?.toString() ?? '',
    careApplicationId: json['careApplicationId']?.toString() ?? '',
    careAgreementId: json['careAgreement'] is Map
        ? (json['careAgreement'] as Map)['id']?.toString()
        : null,
  );

  final String id;
  final String careApplicationId;
  final String? careAgreementId;
}

String _dateOnly(DateTime value) {
  final year = value.year.toString().padLeft(4, '0');
  final month = value.month.toString().padLeft(2, '0');
  final day = value.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}
