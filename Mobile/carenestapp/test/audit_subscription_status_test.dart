import 'package:carenestapp/features/subscription/models/subscription_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('backend inactive subscription status zero is displayed as expired', () {
    final subscription = OwnSubscription.fromJson({
      'id': 'audit-only',
      'status': 0, // Backend UserSubscriptionStatus.Inactive
      'isActive': false,
      'startDate': '2026-01-01T00:00:00Z',
      'endDate': '2026-02-01T00:00:00Z',
      'plan': {
        'id': 'audit-plan',
        'name': 'Audit',
        'targetRole': 'Family',
        'price': 0,
        'durationDays': 30,
        'benefits': {},
        'features': [],
      },
    });
    expect(subscription.statusLabel, 'Hết hạn');
  });
}
