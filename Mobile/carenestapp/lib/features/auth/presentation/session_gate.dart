import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/session_store.dart';
import '../../admin/presentation/admin_shell.dart';
import '../../finance/presentation/finance_shell.dart';
import '../../home/presentation/home_page.dart';
import '../../manager/presentation/manager_shell.dart';
import '../../moderator/presentation/moderator_shell.dart';
import '../../profile/data/profile_service.dart';
import '../../profile/presentation/profile_edit_screen.dart';
import 'login_screen.dart';
import '../models/authenticated_user.dart';
import 'role_selection_screen.dart';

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
      final session = await SessionStore.read();
      final rawUser = session?['user'];
      final user = rawUser is Map
          ? AuthenticatedUser.fromJson(Map<String, dynamic>.from(rawUser))
          : null;
      if (roles.contains('Admin')) {
        return AdminShell(adminName: user?.displayName ?? 'Quản trị viên');
      }
      if (roles.contains('Manager')) {
        return ManagerShell(managerName: user?.displayName ?? 'Quản lý');
      }
      if (roles.contains('FinanceStaff')) {
        return FinanceShell(
          financeStaffName: user?.displayName ?? 'Nhân viên tài chính',
        );
      }
      if (roles.contains('Moderator')) {
        if (user == null) return const LoginScreen();
        return ModeratorShell(
          user: user,
          moderatorName: user.displayName,
        );
      }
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
      return widget.authenticatedDestination ?? HomePage(user: user);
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
