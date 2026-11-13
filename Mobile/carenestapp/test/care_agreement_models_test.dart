import 'package:carenestapp/features/contracts/models/care_agreement_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('maps family agreements and uses caregiver as counterparty', () {
    final result = CareAgreementPageResult.fromJson({
      'total': 12,
      'page': 2,
      'pageSize': 10,
      'items': [
        {
          'id': 'agreement-1',
          'bookingId': 'booking-1',
          'careRequestTitle': 'Chăm sóc buổi chiều',
          'caregiver': {
            'profileId': 'cg-1',
            'userId': 'user-1',
            'fullName': 'Mai Pham',
          },
          'startDate': '2026-11-06',
          'endDate': '2026-12-06',
          'agreedRate': 120000,
          'rateType': 1,
          'status': 0,
          'statusLabel': 'Chờ ký',
          'signedByFamily': true,
          'signedByCaregiver': false,
          'canCurrentUserSign': false,
          'createdAt': '2026-11-05T08:30:00Z',
        },
      ],
    }, isFamily: true);

    expect(result.totalPages, 2);
    expect(result.items.single.counterparty.fullName, 'Mai Pham');
    expect(result.items.single.rateUnit, '/ngày');
    expect(result.items.single.signedByFamily, isTrue);
  });

  test('maps agreement detail schedule and signing permissions', () {
    final agreement = CareAgreementDetail.fromJson({
      'id': 'agreement-1',
      'bookingId': 'booking-1',
      'careRequestTitle': 'Chăm sóc tại nhà',
      'family': {'fullName': 'Gia đình Linh'},
      'caregiver': {'fullName': 'Nguyen Tuan'},
      'status': 0,
      'statusLabel': 'Chờ ký',
      'canCurrentUserSign': true,
      'canDownloadPdf': false,
      'scheduleSlots': [
        {
          'dayOfWeek': 1,
          'dayOfWeekLabel': 'Thứ hai',
          'timeSlot': 1,
          'timeSlotLabel': 'Chiều',
        },
      ],
    });

    expect(agreement.family.fullName, 'Gia đình Linh');
    expect(agreement.scheduleSlots.single.dayOfWeek, 1);
    expect(agreement.canCurrentUserSign, isTrue);
  });
}
