import 'package:carenestapp/features/auth/models/authenticated_user.dart';
import 'package:carenestapp/features/care_tasks/data/care_task_service.dart';
import 'package:carenestapp/features/care_tasks/models/care_task_models.dart';
import 'package:carenestapp/features/care_tasks/presentation/care_tasks_page.dart';
import 'package:carenestapp/features/profile/data/profile_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _TaskService extends CareTaskService {
  int contractLoads = 0;
  int occurrenceLoads = 0;

  @override
  Future<List<CareTaskContract>> familyContracts() async {
    contractLoads++;
    return [
      CareTaskContract(
        id: 'contract-1',
        caregiverUserId: 'caregiver-1',
        startDate: DateTime(2026, 1, 1),
        scheduleSlots: const [
          CareTaskContractSlot(dayOfWeek: 1, timeSlot: 0),
          CareTaskContractSlot(dayOfWeek: 3, timeSlot: 0),
        ],
      ),
    ];
  }

  @override
  Future<List<CareTaskOccurrence>> familyOccurrences({
    required String contractId,
    required DateTime date,
  }) async {
    occurrenceLoads++;
    return [];
  }
}

class _ProfileService extends ProfileService {
  int profileLoads = 0;

  @override
  Future<Map<String, dynamic>> profile() async {
    profileLoads++;
    return {
      'elders': [
        {'id': 'elder-1', 'characteristic': 'Ông An'},
      ],
    };
  }
}

void main() {
  testWidgets('create care task dialog lays out and can be dismissed', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: CareTasksPage(
          user: const AuthenticatedUser(
            id: 'family-1',
            email: 'family@example.test',
            firstName: 'Family',
            lastName: 'Test',
            roles: {'family'},
          ),
          service: _TaskService(),
          profileService: _ProfileService(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Tạo nhiệm vụ').first);
    await tester.pumpAndSettle();

    expect(find.text('Tạo nhiệm vụ chăm sóc'), findsOneWidget);
    expect(find.text('Tên nhiệm vụ'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Hủy').last);
    await tester.pumpAndSettle();
    expect(find.text('Tạo nhiệm vụ chăm sóc'), findsNothing);
  });

  testWidgets(
    'changing date reloads tasks without reloading profile or contracts',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final tasks = _TaskService();
      final profile = _ProfileService();
      await tester.pumpWidget(
        MaterialApp(
          home: CareTasksPage(
            user: const AuthenticatedUser(
              id: 'family-1',
              email: 'family@example.test',
              firstName: 'Family',
              lastName: 'Test',
              roles: {'family'},
            ),
            service: tasks,
            profileService: profile,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tasks.contractLoads, 1);
      expect(profile.profileLoads, 1);
      expect(tasks.occurrenceLoads, 1);

      await tester.tap(find.byIcon(Icons.calendar_month_outlined));
      await tester.pumpAndSettle();
    final today = DateTime.now();
    final targetDay = today.day < 27 ? today.day + 1 : today.day - 1;
    final day = find.descendant(
      of: find.byType(CalendarDatePicker),
      matching: find.text('$targetDay'),
    );
    await tester.tap(day.first);
      await tester.pumpAndSettle();
    await tester.tap(find.text('OK').last);
    await tester.pumpAndSettle();

      expect(tasks.contractLoads, 1);
      expect(profile.profileLoads, 1);
      expect(tasks.occurrenceLoads, 2);
      expect(tester.takeException(), isNull);
    },
  );
}
