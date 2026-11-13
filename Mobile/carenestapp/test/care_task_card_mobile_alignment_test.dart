import 'package:carenestapp/features/auth/models/authenticated_user.dart';
import 'package:carenestapp/features/care_tasks/data/care_task_service.dart';
import 'package:carenestapp/features/care_tasks/models/care_task_models.dart';
import 'package:carenestapp/features/care_tasks/presentation/care_tasks_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _CareTaskServiceFake extends CareTaskService {
  @override
  Future<List<CareTaskOccurrence>> caregiverOccurrences({
    required DateTime fromDate,
    required DateTime toDate,
  }) async => [
    CareTaskOccurrence(
      id: 'occurrence-1',
      templateId: 'template-1',
      contractId: 'contract-1',
      elderProfileId: 'elder-1',
      title: 'Nhiệm vụ thử nghiệm',
      description: 'Hỗ trợ sinh hoạt',
      scheduledStartAt: DateTime.now(),
      status: CareTaskOccurrenceStatus.missed,
    ),
  ];
}

void main() {
  const caregiver = AuthenticatedUser(
    id: 'caregiver-1',
    email: 'caregiver@example.test',
    firstName: 'Caregiver',
    lastName: 'Test',
    roles: {'caregiver'},
  );

  for (final width in [320.0, 393.0, 470.0]) {
    testWidgets('care task cards fill and center within $width px', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = Size(width, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          home: CareTasksPage(user: caregiver, service: _CareTaskServiceFake()),
        ),
      );
      await tester.pump();
      await tester.pump();

      final card = find
          .ancestor(
            of: find.text('Nhiệm vụ thử nghiệm'),
            matching: find.byType(Material),
          )
          .first;
      expect(card, findsOneWidget);
      final cardRect = tester.getRect(card);
      expect(cardRect.width, closeTo(width - 40, 1));
      expect(cardRect.center.dx, closeTo(width / 2, 1));
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 1));
    });
  }
}
