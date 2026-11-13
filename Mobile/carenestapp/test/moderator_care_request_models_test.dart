import 'package:carenestapp/features/moderator/models/moderator_care_request_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses care-request moderation data and review details', () {
    final request = ModeratorCareRequest.fromJson({
      'id': 'care-1',
      'title': 'Chăm sóc người cao tuổi tại nhà',
      'description': 'Cần hỗ trợ sinh hoạt hàng ngày.',
      'familyName': 'Nguyen Van A',
      'familyEmail': 'family@example.com',
      'careType': 1,
      'rateMin': 100000,
      'rateMax': 200000,
      'rateType': 3,
      'rateNegotiable': false,
      'status': 1,
      'moderationStatus': 0,
      'createdAt': '2026-11-02T10:00:00Z',
      'applicationCount': 2,
      'city': 'Hà Nội',
      'district': 'Đống Đa',
      'requirements': [
        {'skillName': 'Chăm sóc người cao tuổi', 'isRequired': true},
      ],
      'scheduleSlots': [
        {'dayOfWeek': 1, 'timeSlot': 2, 'isRequired': true},
      ],
    });

    expect(request.locationLabel, 'Đống Đa, Hà Nội');
    expect(request.rateMax, 200000);
    expect(request.requirements.single.skillName, 'Chăm sóc người cao tuổi');
    expect(request.scheduleSlots.single.timeSlot, 2);
  });
}
