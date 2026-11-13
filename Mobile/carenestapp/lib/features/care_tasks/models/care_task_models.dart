enum CareTaskRepeatPattern {
  once(1, 'Một lần'),
  daily(2, 'Hằng ngày'),
  weekly(3, 'Hằng tuần');

  const CareTaskRepeatPattern(this.value, this.label);
  final int value;
  final String label;

  static CareTaskRepeatPattern fromValue(Object? value) =>
      CareTaskRepeatPattern.values.firstWhere(
        (pattern) => pattern.value == _asInt(value),
        orElse: () => CareTaskRepeatPattern.once,
      );
}

enum CareTaskOccurrenceStatus {
  pending(0, 'Chờ thực hiện'),
  completed(1, 'Đã hoàn thành'),
  overdue(2, 'Quá hạn'),
  missed(3, 'Đã bỏ lỡ');

  const CareTaskOccurrenceStatus(this.value, this.label);
  final int value;
  final String label;

  static CareTaskOccurrenceStatus fromValue(Object? value) =>
      CareTaskOccurrenceStatus.values.firstWhere(
        (status) => status.value == _asInt(value),
        orElse: () => CareTaskOccurrenceStatus.pending,
      );
}

class CareTaskContract {
  const CareTaskContract({
    required this.id,
    required this.caregiverUserId,
    required this.startDate,
    this.endDate,
    this.scheduleSlots = const [],
  });

  factory CareTaskContract.fromJson(Map<String, dynamic> json) =>
      CareTaskContract(
        id: json['contractId']?.toString() ?? '',
        caregiverUserId: json['caregiverUserId']?.toString() ?? '',
        startDate: _date(json['startDate']) ?? DateTime.now(),
        endDate: _date(json['endDate']),
        scheduleSlots:
            (json['scheduleSlots'] as List?)
                ?.whereType<Map>()
                .map(
                  (slot) => CareTaskContractSlot.fromJson(
                    Map<String, dynamic>.from(slot),
                  ),
                )
                .toList(growable: false) ??
            const [],
      );

  final String id;
  final String caregiverUserId;
  final DateTime startDate;
  final DateTime? endDate;
  final List<CareTaskContractSlot> scheduleSlots;
}

class CareTaskContractSlot {
  const CareTaskContractSlot({required this.dayOfWeek, required this.timeSlot});

  factory CareTaskContractSlot.fromJson(Map<String, dynamic> json) =>
      CareTaskContractSlot(
        dayOfWeek: _asInt(json['dayOfWeek']),
        timeSlot: _asInt(json['timeSlot']),
      );

  final int dayOfWeek; // Sunday = 0.
  final int timeSlot; // Morning, afternoon, evening, night = 0..3.
}

class CareTaskSchedulePolicy {
  const CareTaskSchedulePolicy(this.contract);

  final CareTaskContract contract;

  static int dayOfWeek(DateTime date) => date.weekday % 7;

  static bool fitsSlot(int slot, Duration start, Duration end) {
    if (start >= end) return false;
    switch (slot) {
      case 0:
        return start >= const Duration(hours: 6) &&
            end <= const Duration(hours: 12);
      case 1:
        return start >= const Duration(hours: 12) &&
            end <= const Duration(hours: 18);
      case 2:
        return start >= const Duration(hours: 18) &&
            end <= const Duration(hours: 22);
      case 3:
        return (start >= const Duration(hours: 22) &&
                end <= const Duration(days: 1)) ||
            (start >= Duration.zero && end <= const Duration(hours: 6));
      default:
        return false;
    }
  }

  bool withinContract(DateTime date) {
    final day = DateTime(date.year, date.month, date.day);
    final start = DateTime(
      contract.startDate.year,
      contract.startDate.month,
      contract.startDate.day,
    );
    final end = contract.endDate;
    return !day.isBefore(start) &&
        (end == null || !day.isAfter(DateTime(end.year, end.month, end.day)));
  }

  bool allows(DateTime date, Duration start, Duration end) =>
      withinContract(date) &&
      contract.scheduleSlots.any(
        (slot) =>
            _occurrenceDay(slot, end) == dayOfWeek(date) &&
            fitsSlot(slot.timeSlot, start, end),
      );

  Set<int> eligibleDays(Duration start, Duration end) => contract.scheduleSlots
      .where((slot) => fitsSlot(slot.timeSlot, start, end))
      .map((slot) => _occurrenceDay(slot, end))
      .toSet();

  static int _occurrenceDay(CareTaskContractSlot slot, Duration end) =>
      slot.timeSlot == 3 && end <= const Duration(hours: 6)
      ? (slot.dayOfWeek + 1) % 7
      : slot.dayOfWeek;

  DateTime? nextDate(DateTime from, Duration start, Duration end) {
    final lower = from.isAfter(contract.startDate) ? from : contract.startDate;
    final limit = contract.endDate ?? lower.add(const Duration(days: 366));
    for (
      var date = DateTime(lower.year, lower.month, lower.day);
      !date.isAfter(limit);
      date = date.add(const Duration(days: 1))
    ) {
      if (allows(date, start, end)) return date;
    }
    return null;
  }
}

class CareTaskOccurrence {
  const CareTaskOccurrence({
    required this.id,
    required this.templateId,
    required this.contractId,
    required this.elderProfileId,
    required this.title,
    this.description,
    required this.scheduledStartAt,
    this.scheduledEndAt,
    required this.status,
    this.completedAt,
    this.completionNote,
    this.evidences = const [],
  });

  factory CareTaskOccurrence.fromJson(Map<String, dynamic> json) {
    final evidences = json['evidences'];
    return CareTaskOccurrence(
      id: json['id']?.toString() ?? '',
      templateId: json['templateId']?.toString() ?? '',
      contractId: json['contractId']?.toString() ?? '',
      elderProfileId: json['elderProfileId']?.toString() ?? '',
      title: json['title']?.toString() ?? 'Nhiệm vụ chăm sóc',
      description: json['description']?.toString(),
      scheduledStartAt: _utcDate(json['scheduledStartAtUtc']) ?? DateTime.now(),
      scheduledEndAt: _utcDate(json['scheduledEndAtUtc']),
      status: CareTaskOccurrenceStatus.fromValue(json['status']),
      completedAt: _utcDate(json['completedAt']),
      completionNote: json['completionNote']?.toString(),
      evidences: evidences is List
          ? evidences
                .whereType<Map>()
                .map(
                  (item) => CareTaskEvidence.fromJson(
                    Map<String, dynamic>.from(item),
                  ),
                )
                .toList()
          : const [],
    );
  }

  final String id;
  final String templateId;
  final String contractId;
  final String elderProfileId;
  final String title;
  final String? description;
  final DateTime scheduledStartAt;
  final DateTime? scheduledEndAt;
  final CareTaskOccurrenceStatus status;
  final DateTime? completedAt;
  final String? completionNote;
  final List<CareTaskEvidence> evidences;
  int get evidenceCount => evidences.length;

  bool get canComplete =>
      status == CareTaskOccurrenceStatus.pending ||
      status == CareTaskOccurrenceStatus.overdue;
}

class CareTaskEvidence {
  const CareTaskEvidence({
    required this.id,
    required this.mediaType,
    required this.fileName,
    required this.url,
  });

  factory CareTaskEvidence.fromJson(Map<String, dynamic> json) =>
      CareTaskEvidence(
        id: json['id']?.toString() ?? '',
        mediaType: _asInt(json['mediaType']),
        fileName: json['fileName']?.toString() ?? 'Minh chứng',
        url: json['url']?.toString() ?? '',
      );

  final String id;
  final int mediaType;
  final String fileName;
  final String url;
  bool get isVideo => mediaType == 2;
}

class CareTaskTemplateDraft {
  const CareTaskTemplateDraft({
    required this.contractId,
    required this.elderProfileId,
    required this.title,
    this.description,
    required this.repeatPattern,
    required this.startDate,
    required this.endDate,
    required this.startTime,
    required this.endTime,
    this.daysOfWeekMask,
    this.reminderOffsetMinutes = 30,
  });

  final String contractId;
  final String elderProfileId;
  final String title;
  final String? description;
  final CareTaskRepeatPattern repeatPattern;
  final DateTime startDate;
  final DateTime endDate;
  final Duration startTime;
  final Duration endTime;
  final int? daysOfWeekMask;
  final int reminderOffsetMinutes;

  Map<String, dynamic> toJson() => {
    'contractId': contractId,
    'elderProfileId': elderProfileId,
    'title': title,
    if (description != null && description!.trim().isNotEmpty)
      'description': description!.trim(),
    'repeatPattern': repeatPattern.value,
    'startDate': _dateOnly(startDate),
    'endDate': _dateOnly(endDate),
    'scheduledStartTime': _timeOnly(startTime),
    'scheduledEndTime': _timeOnly(endTime),
    if (daysOfWeekMask != null) 'daysOfWeekMask': daysOfWeekMask,
    'timeZoneId': 'SE Asia Standard Time',
    'reminderOffsetMinutes': reminderOffsetMinutes,
  };
}

DateTime? _date(Object? value) {
  final text = value?.toString();
  if (text == null || text.isEmpty) return null;
  return DateTime.tryParse(text)?.toLocal();
}

DateTime? _utcDate(Object? value) {
  final text = value?.toString();
  if (text == null || text.isEmpty) return null;
  final parsed = DateTime.tryParse(text);
  if (parsed == null) return null;
  // SQL datetime2 values can reach the app without a UTC suffix.
  final utc = parsed.isUtc
      ? parsed
      : DateTime.utc(
          parsed.year,
          parsed.month,
          parsed.day,
          parsed.hour,
          parsed.minute,
          parsed.second,
          parsed.millisecond,
          parsed.microsecond,
        );
  return utc.toLocal();
}

int _asInt(Object? value) => value is int ? value : int.tryParse('$value') ?? 0;

String _dateOnly(DateTime value) =>
    '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';

String _timeOnly(Duration value) =>
    '${value.inHours.toString().padLeft(2, '0')}:${(value.inMinutes % 60).toString().padLeft(2, '0')}:00';
