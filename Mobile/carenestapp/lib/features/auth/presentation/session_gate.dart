import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/session_store.dart';
import '../../profile/data/profile_service.dart';
import '../../profile/presentation/profile_edit_screen.dart';
import 'login_screen.dart';
import 'role_selection_screen.dart';
import 'welcome_screen.dart';

class SessionGate extends StatefulWidget {
  const SessionGate({super.key, this.client, this.authenticatedDestination});
  final ApiClient? client;
  final Widget? authenticatedDestination;
  @override
  State<SessionGate> createState() => _SessionGateState();
}

class _SessionGateState extends State<SessionGate> {
  late Future<Widget> _destination;
  @override
  void initState() {
    super.initState();
    _destination = _resolve();
  }

  Future<Widget> _resolve() async {
    if (await SessionStore.read() == null) return const LoginScreen();
    try {
      final service = ProfileService(client: widget.client);
      final profile = await service.profile();
      final roles = List<String>.from(profile['roles'] as List);
      if (roles.isEmpty) return RoleSelectionScreen(client: widget.client);
      if (roles.length != 1 ||
          !['Family', 'Caregiver'].contains(roles.single)) {
        return const Scaffold(
          body: Center(
            child: Text('Tài khoản nội bộ vui lòng sử dụng cổng quản trị.'),
          ),
        );
      }
      final status = await service.status();
      if (status['requiresOnboarding'] == true) {
        return ProfileEditScreen(
          role: roles.single,
          onboarding: true,
          initialSection: roles.single == 'Caregiver'
              ? switch (status['nextStep']) {
                  'CaregiverProfile' => 'experience',
                  'CaregiverSkills' => 'skills',
                  'CaregiverAvailability' => 'availability',
                  _ => 'personal',
                }
              : 'personal',
          service: service,
        );
      }
      return widget.authenticatedDestination ??
          WelcomeScreen(
            fullName: '${profile['firstName']} ${profile['lastName']}'.trim(),
          );
    } on ApiException catch (error) {
      if (error.unauthorized) return const LoginScreen();
      rethrow;
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Widget>(
    future: _destination,
    builder: (context, snapshot) {
      if (snapshot.hasData) return snapshot.data!;
      if (snapshot.hasError) {
        return Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(snapshot.error.toString(), textAlign: TextAlign.center),
                  FilledButton(
                    onPressed: () => setState(() => _destination = _resolve()),
                    child: const Text('Thử lại'),
                  ),
                  TextButton(
                    onPressed: () async {
                      await SessionStore.clear();
                      if (mounted) setState(() => _destination = _resolve());
                    },
                    child: const Text('Đăng nhập lại'),
                  ),
                ],
              ),
            ),
          ),
        );
      }
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    },
  );
}
