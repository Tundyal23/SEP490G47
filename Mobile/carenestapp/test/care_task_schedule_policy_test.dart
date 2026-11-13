import 'package:carenestapp/features/care_tasks/models/care_task_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('reads contract working slots from the task API', () {
    final contract = CareTaskContract.fromJson({
      'contractId': 'contract',
      'caregiverUserId': 'caregiver',
      'startDate': '2026-11-09',
      'endDate': '2026-11-20',
      'scheduleSlots': [
        {'dayOfWeek': 1, 'timeSlot': 0},
        {'dayOfWeek': 3, 'timeSlot': 0},
      ],
    });
    expect(contract.scheduleSlots.map((slot) => slot.dayOfWeek), [1, 3]);
    expect(contract.scheduleSlots.every((slot) => slot.timeSlot == 0), isTrue);
  });

  final policy = CareTaskSchedulePolicy(
    CareTaskContract(
      id: 'contract',
      caregiverUserId: 'caregiver',
      startDate: DateTime(2026, 11, 9),
      endDate: DateTime(2026, 11, 20),
      scheduleSlots: const [
        CareTaskContractSlot(dayOfWeek: 1, timeSlot: 0),
        CareTaskContractSlot(dayOfWeek: 3, timeSlot: 0),
      ],
    ),
  );
  const morningStart = Duration(hours: 9);
  const morningEnd = Duration(hours: 10);

  test('tasks follow Monday and Wednesday morning contract slots', () {
    expect(
      policy.allows(DateTime(2026, 11, 9), morningStart, morningEnd),
      isTrue,
    );
    expect(
      policy.allows(DateTime(2026, 11, 10), morningStart, morningEnd),
      isFalse,
    );
    expect(
      policy.allows(DateTime(2026, 11, 11), morningStart, morningEnd),
      isTrue,
    );
    expect(policy.eligibleDays(morningStart, morningEnd), {1, 3});
    expect(
      policy.nextDate(DateTime(2026, 11, 10), morningStart, morningEnd),
      DateTime(2026, 11, 11),
    );
  });

  test('tasks cannot start outside contract dates or morning hours', () {
    expect(
      policy.allows(DateTime(2026, 11, 2), morningStart, morningEnd),
      isFalse,
    );
    expect(
      policy.allows(DateTime(2026, 11, 23), morningStart, morningEnd),
      isFalse,
    );
    expect(
      policy.allows(
        DateTime(2026, 11, 9),
        const Duration(hours: 11),
        const Duration(hours: 13),
      ),
      isFalse,
    );
    expect(
      policy.nextDate(DateTime(2026, 11, 21), morningStart, morningEnd),
      isNull,
    );
  });

  test('after-midnight work belongs to the previous night shift', () {
    final night = CareTaskSchedulePolicy(
      CareTaskContract(
        id: 'night-contract',
        caregiverUserId: 'caregiver',
        startDate: DateTime(2026, 11, 9),
        endDate: DateTime(2026, 11, 11),
        scheduleSlots: const [CareTaskContractSlot(dayOfWeek: 1, timeSlot: 3)],
      ),
    );
    const start = Duration(hours: 1);
    const end = Duration(hours: 2);
    expect(night.allows(DateTime(2026, 11, 10), start, end), isTrue);
    expect(night.allows(DateTime(2026, 11, 9), start, end), isFalse);
    expect(night.eligibleDays(start, end), {2});
  });
}
