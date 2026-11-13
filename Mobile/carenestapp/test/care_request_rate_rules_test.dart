import 'package:carenestapp/features/jobs/utils/care_request_rate_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('accepts the allowed daily range', () {
    expect(
      CareRequestRateRules.validate(
        minimum: 100000,
        maximum: 1000000,
        rateType: 1,
        negotiable: false,
      ),
      isNull,
    );
  });

  test('rejects a reversed rate range', () {
    expect(
      CareRequestRateRules.validate(
        minimum: 300000,
        maximum: 200000,
        rateType: 1,
        negotiable: false,
      ),
      'Mức giá từ không được lớn hơn mức giá đến.',
    );
  });

  test('uses different bounds for hour, week, and month rates', () {
    expect(
      CareRequestRateRules.validate(
        minimum: 19999,
        maximum: 200000,
        rateType: 0,
        negotiable: false,
      ),
      isNotNull,
    );
    expect(
      CareRequestRateRules.validate(
        minimum: 20000,
        maximum: 5000000,
        rateType: 2,
        negotiable: false,
      ),
      isNull,
    );
    expect(
      CareRequestRateRules.validate(
        minimum: 2000000,
        maximum: 50000000,
        rateType: 3,
        negotiable: false,
      ),
      isNull,
    );
  });
}
