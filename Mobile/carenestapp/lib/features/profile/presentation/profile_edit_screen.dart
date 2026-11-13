import 'package:flutter/material.dart';

import '../data/profile_service.dart';
import 'family_profile_form.dart';
import 'caregiver_profile_form.dart';

class ProfileEditScreen extends StatelessWidget {
  const ProfileEditScreen({
    super.key,
    required this.role,
    this.onboarding = false,
    this.initialSection = 'personal',
    this.singlePageEdit = false,
    this.service,
  });
  final String role;
  final bool onboarding;
  final String initialSection;
  final bool singlePageEdit;
  final ProfileService? service;
  @override
  Widget build(BuildContext context) => role == 'Family'
      ? FamilyProfileForm(
          onboarding: onboarding,
          initialSection: initialSection,
          singlePageEdit: singlePageEdit,
          service: service,
        )
      : CaregiverProfileForm(
          onboarding: onboarding,
          initialSection: initialSection,
          singlePageEdit: singlePageEdit,
          service: service,
        );
}
