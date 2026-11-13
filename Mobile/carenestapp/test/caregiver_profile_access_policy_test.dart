import 'package:carenestapp/features/auth/models/authenticated_user.dart';
import 'package:carenestapp/features/caregivers/presentation/caregiver_discovery_page.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('only family accounts can view a caregiver full profile', () {
    const caregiver = AuthenticatedUser(
      id: 'caregiver-id',
      email: 'caregiver@example.com',
      firstName: 'Care',
      lastName: 'Giver',
      roles: {'caregiver'},
    );
    const family = AuthenticatedUser(
      id: 'family-id',
      email: 'family@example.com',
      firstName: 'Family',
      lastName: 'Member',
      roles: {'family'},
    );

    expect(canViewCaregiverFullProfile(caregiver), isFalse);
    expect(canViewCaregiverFullProfile(family), isTrue);
    expect(canViewCaregiverFullProfile(null), isFalse);
  });
}
