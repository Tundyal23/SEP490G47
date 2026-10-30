class OnboardingChoice {
  OnboardingChoice.fromJson(Map<String, dynamic> data)
    : value = data['value'] as int,
      label = data['label'] as String;
  final int value;
  final String label;
}

class CaregiverOptions {
  CaregiverOptions.fromJson(Map<String, dynamic> data)
    : minimumRate = (data['minimumRateVnd'] as num).toDouble(),
      maximumRate = (data['maximumRateVnd'] as num).toDouble(),
      rateType = data['rateType'] as int,
      rateUnitLabel = data['rateUnitLabel'] as String,
      minimumAge = data['minimumAge'] as int,
      maximumExperience = data['maximumExperience'] as int,
      maximumDistance = data['maximumTravelDistance'] as int,
      education = (data['educationLevels'] as List)
          .map(
            (e) =>
                OnboardingChoice.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList(),
      proficiency = (data['proficiencyLevels'] as List)
          .map(
            (e) =>
                OnboardingChoice.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList();
  final double minimumRate, maximumRate;
  final int rateType, minimumAge, maximumExperience, maximumDistance;
  final String rateUnitLabel;
  final List<OnboardingChoice> education, proficiency;
}

class CareSkill {
  CareSkill.fromJson(Map<String, dynamic> data)
    : id = data['skillId'] as String,
      originalName = data['skillName'] as String,
      category = data['category'] as String? ?? '';
  final String id, originalName, category;
  String get _normalized {
    var text = originalName.toLowerCase();
    for (final entry in {
      'a': 'àáạảãâầấậẩẫăằắặẳẵ',
      'e': 'èéẹẻẽêềếệểễ',
      'i': 'ìíịỉĩ',
      'o': 'òóọỏõôồốộổỗơờớợởỡ',
      'u': 'ùúụủũưừứựửữ',
      'y': 'ỳýỵỷỹ',
      'd': 'đ',
    }.entries) {
      for (final char in entry.value.split('')) {
        text = text.replaceAll(char, entry.key);
      }
    }
    return text.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  bool get isElderCare =>
      originalName.trim().isNotEmpty &&
      ![
        'tre so sinh',
        'tre mau giao',
        'cho tre',
        'cham soc tre',
        'babysit',
        'childcare',
        'infant',
        'toddler',
      ].any(_normalized.contains);
  String get label =>
      const {
        'cham soc nguoi cao tuoi': 'Chăm sóc người cao tuổi',
        'ho tro sinh hoat hang ngay': 'Hỗ trợ sinh hoạt hằng ngày',
        'nau an dinh duong': 'Nấu ăn dinh dưỡng',
        'so cap cuu co ban': 'Sơ cấp cứu cơ bản',
        'giao tiep nhe nhang': 'Giao tiếp nhẹ nhàng',
        'ho tro viec nha nhe': 'Hỗ trợ việc nhà nhẹ',
      }[_normalized] ??
      originalName;
}

enum ScheduleTemplate {
  custom('Lịch tùy chỉnh'),
  business('Giờ hành chính (thứ 2–6)'),
  mornings('Chỉ làm buổi sáng'),
  afternoons('Chỉ làm buổi chiều'),
  evenings('Chỉ làm buổi tối'),
  weekends('Chỉ làm cuối tuần'),
  fullTime('Toàn thời gian (mọi khung giờ)');

  const ScheduleTemplate(this.label);
  final String label;
}

/// Server DayOfWeek: Sunday=0. Display order starts on Monday without changing persisted values.
class WeeklyAvailability {
  static const days = [1, 2, 3, 4, 5, 6, 0];
  static const dayLabels = [
    'Thứ 2',
    'Thứ 3',
    'Thứ 4',
    'Thứ 5',
    'Thứ 6',
    'Thứ 7',
    'Chủ nhật',
  ];
  static const slotLabels = ['Buổi sáng', 'Buổi chiều', 'Buổi tối', 'Ban đêm'];
  final selected = <(int, int)>{};
  ScheduleTemplate template = ScheduleTemplate.custom;
  void restore(List<dynamic> values) {
    selected.clear();
    for (final value in values) {
      final day = value['dayOfWeek'] as int;
      final slot = value['timeSlot'] as int;
      if (value['isAvailable'] == true &&
          day >= 0 &&
          day <= 6 &&
          slot >= 0 &&
          slot <= 3) {
        selected.add((day, slot));
      }
    }
    template = ScheduleTemplate.custom;
  }

  bool contains(int day, int slot) => selected.contains((day, slot));
  void toggle(int day, int slot) {
    if (day < 0 || day > 6 || slot < 0 || slot > 3) {
      throw ArgumentError('Invalid weekly slot');
    }
    if (!selected.remove((day, slot))) selected.add((day, slot));
    template = ScheduleTemplate.custom;
  }

  void apply(ScheduleTemplate value) {
    template = value;
    if (value == ScheduleTemplate.custom) return;
    selected.clear();
    for (final day in days) {
      for (var slot = 0; slot < 4; slot++) {
        final include = switch (value) {
          ScheduleTemplate.business => day >= 1 && day <= 5 && slot < 2,
          ScheduleTemplate.mornings => slot == 0,
          ScheduleTemplate.afternoons => slot == 1,
          ScheduleTemplate.evenings => slot == 2,
          ScheduleTemplate.weekends => day == 0 || day == 6,
          ScheduleTemplate.fullTime => true,
          ScheduleTemplate.custom => false,
        };
        if (include) selected.add((day, slot));
      }
    }
  }

  List<Map<String, dynamic>> toRequest() => List.generate(
    7,
    (day) => {
      'dayOfWeek': day,
      'morning': contains(day, 0),
      'afternoon': contains(day, 1),
      'evening': contains(day, 2),
      'night': contains(day, 3),
    },
  );
}
