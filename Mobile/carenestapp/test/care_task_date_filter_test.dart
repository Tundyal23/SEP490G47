import 'package:carenestapp/features/auth/models/authenticated_user.dart';
import 'package:carenestapp/features/care_tasks/data/care_task_service.dart';
import 'package:carenestapp/features/care_tasks/models/care_task_models.dart';
import 'package:carenestapp/features/care_tasks/presentation/care_tasks_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _CareTaskServiceFake extends CareTaskService {
  _CareTaskServiceFake(this.today, this.filteredDate);

  final DateTime today;
  final DateTime filteredDate;
  final List<(DateTime, DateTime)> queries = [];

  @override
  Future<List<CareTaskOccurrence>> caregiverOccurrences({
    required DateTime fromDate,
    required DateTime toDate,
  }) async {
    queries.add((fromDate, toDate));
    return [
      _occurrence('Hôm nay', today),
      _occurrence('Ngày đã chọn', filteredDate),
    ].where((task) {
      final date = DateUtils.dateOnly(task.scheduledStartAt);
      return !date.isBefore(fromDate) && !date.isAfter(toDate);
    }).toList();
  }

  CareTaskOccurrence _occurrence(String title, DateTime date) =>
      CareTaskOccurrence(
        id: title,
        templateId: title,
        contractId: 'contract-1',
        elderProfileId: 'elder-1',
        title: title,
        scheduledStartAt: DateTime(date.year, date.month, date.day, 9),
        status: CareTaskOccurrenceStatus.pending,
      );
}

void main() {
  testWidgets('caregiver date filter shows one day and can be cleared', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final today = DateUtils.dateOnly(DateTime.now());
    final selectedDay = today.day == 1 ? 2 : 1;
    final selectedDate = DateTime(today.year, today.month, selectedDay);
    final service = _CareTaskServiceFake(today, selectedDate);

    await tester.pumpWidget(
      MaterialApp(
        home: CareTasksPage(
          user: const AuthenticatedUser(
            id: 'caregiver-1',
            email: 'caregiver@example.test',
            firstName: 'Caregiver',
            lastName: 'Test',
            roles: {'caregiver'},
          ),
          service: service,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      service.queries.last.$2.difference(service.queries.last.$1).inDays,
      6,
    );

    await tester.tap(find.byIcon(Icons.calendar_month_outlined));
    await tester.pumpAndSettle();
    await tester.tap(
      find
          .descendant(
            of: find.byType(DatePickerDialog),
            matching: find.text('$selectedDay'),
          )
          .last,
    );
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(service.queries.last.$1, selectedDate);
    expect(service.queries.last.$2, selectedDate);
    expect(find.text('Ngày đã chọn'), findsOneWidget);
    expect(find.text('Hôm nay'), findsNothing);
    expect(find.text('Xóa lọc ngày'), findsOneWidget);

    await tester.tap(find.text('Xóa lọc ngày'));
    await tester.pumpAndSettle();
    expect(service.queries.last.$1, today);
    expect(service.queries.last.$2.difference(today).inDays, 6);
    expect(find.text('Xóa lọc ngày'), findsNothing);
  });
}
