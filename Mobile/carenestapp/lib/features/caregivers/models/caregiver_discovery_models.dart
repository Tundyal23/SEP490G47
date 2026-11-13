class CaregiverDiscoveryPageResult {
  const CaregiverDiscoveryPageResult({
    required this.items,
    required this.totalCount,
    required this.page,
    required this.pageSize,
  });

  factory CaregiverDiscoveryPageResult.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    return CaregiverDiscoveryPageResult(
      items: rawItems is List
          ? rawItems
                .whereType<Map>()
                .map(
                  (item) => CaregiverDiscoveryItem.fromJson(
                    Map<String, dynamic>.from(item),
                  ),
                )
                .toList(growable: false)
          : const [],
      totalCount: _integer(json['totalCount']),
      page: _integer(json['page'], fallback: 1),
      pageSize: _integer(json['pageSize'], fallback: 50),
    );
  }

  final List<CaregiverDiscoveryItem> items;
  final int totalCount;
  final int page;
  final int pageSize;
}

class CaregiverDiscoveryItem {
  const CaregiverDiscoveryItem({
    required this.id,
    required this.userId,
    required this.fullName,
    required this.isFavorite,
    required this.verificationStatus,
    required this.skills,
    required this.availabilitySlots,
    this.avatarUrl,
    this.bio,
    this.city,
    this.district,
    this.age,
    this.yearsOfExperience,
    this.expectedSalaryMin,
    this.expectedSalaryMax,
    this.averageRating,
    this.totalReviews = 0,
    this.subscriptionPlanCode,
    this.featuredBadge = false,
    this.searchPriority = false,
    this.verificationStatusLabel,
    this.educationLevel,
    this.educationLevelLabel,
    this.latitude,
    this.longitude,
    this.phoneNumber,
    this.address,
    this.ward,
    this.maxTravelDistance,
    this.verifiedAt,
  });

  factory CaregiverDiscoveryItem.fromJson(Map<String, dynamic> json) {
    final rawSkills = json['skills'];
    final rawSlots = json['availabilitySlots'];
    return CaregiverDiscoveryItem(
      id: _text(json['id']),
      userId: _text(json['userId']),
      fullName: _optionalText(json['fullName']) ?? 'Người chăm sóc CareNest',
      avatarUrl: _optionalText(json['avatarUrl']),
      bio: _optionalText(json['bio']),
      city: _optionalText(json['city']),
      district: _optionalText(json['district']),
      age: _nullableInteger(json['age']),
      yearsOfExperience: _nullableInteger(json['yearsOfExperience']),
      expectedSalaryMin: _nullableNumber(json['expectedSalaryMin']),
      expectedSalaryMax: _nullableNumber(json['expectedSalaryMax']),
      averageRating: _nullableNumber(json['averageRating']),
      totalReviews: _integer(json['totalReviews']),
      subscriptionPlanCode: _optionalText(json['subscriptionPlanCode']),
      featuredBadge: json['featuredBadge'] == true,
      searchPriority: json['searchPriority'] == true,
      verificationStatus: _integer(json['verificationStatus']),
      verificationStatusLabel: _optionalText(json['verificationStatusLabel']),
      educationLevel: _nullableInteger(json['educationLevel']),
      educationLevelLabel: _optionalText(json['educationLevelLabel']),
      skills: rawSkills is List
          ? rawSkills
                .whereType<Map>()
                .map(
                  (item) => CaregiverDiscoverySkill.fromJson(
                    Map<String, dynamic>.from(item),
                  ),
                )
                .toList(growable: false)
          : const [],
      availabilitySlots: rawSlots is List
          ? rawSlots
                .whereType<Map>()
                .map(
                  (item) => CaregiverAvailabilitySlot.fromJson(
                    Map<String, dynamic>.from(item),
                  ),
                )
                .toList(growable: false)
          : const [],
      latitude: _nullableNumber(json['latitude']),
      longitude: _nullableNumber(json['longitude']),
      phoneNumber: _optionalText(json['phoneNumber']),
      address: _optionalText(json['address']),
      ward: _optionalText(json['ward']),
      maxTravelDistance: _nullableInteger(json['maxTravelDistance']),
      verifiedAt: _nullableDate(json['verifiedAt']),
      isFavorite: json['isFavorite'] == true,
    );
  }

  final String id;
  final String userId;
  final String fullName;
  final String? avatarUrl;
  final String? bio;
  final String? city;
  final String? district;
  final int? age;
  final int? yearsOfExperience;
  final double? expectedSalaryMin;
  final double? expectedSalaryMax;
  final double? averageRating;
  final int totalReviews;
  final String? subscriptionPlanCode;
  final bool featuredBadge;
  final bool searchPriority;
  final int verificationStatus;
  final String? verificationStatusLabel;
  final int? educationLevel;
  final String? educationLevelLabel;
  final List<CaregiverDiscoverySkill> skills;
  final List<CaregiverAvailabilitySlot> availabilitySlots;
  final double? latitude;
  final double? longitude;
  final String? phoneNumber;
  final String? address;
  final String? ward;
  final int? maxTravelDistance;
  final DateTime? verifiedAt;
  final bool isFavorite;

  bool get hasCoordinates => latitude != null && longitude != null;
  bool get isVerified => verificationStatus == 2;

  String get locationLabel {
    final parts = <String>[
      if (district != null) district!,
      if (city != null && city != district) city!,
    ];
    return parts.isEmpty ? 'Chưa cập nhật khu vực' : parts.join(', ');
  }

  String get experienceLabel {
    final years = yearsOfExperience;
    return years == null || years <= 0
        ? 'Mới tham gia CareNest'
        : '$years năm kinh nghiệm';
  }

  String get salaryLabel {
    final min = expectedSalaryMin;
    final max = expectedSalaryMax;
    if (min != null && max != null) {
      return '${_money(min)} - ${_money(max)}';
    }
    if (min != null) return 'Từ ${_money(min)}';
    if (max != null) return 'Đến ${_money(max)}';
    return 'Lương thỏa thuận';
  }

  CaregiverDiscoveryItem copyWith({bool? isFavorite}) => CaregiverDiscoveryItem(
    id: id,
    userId: userId,
    fullName: fullName,
    avatarUrl: avatarUrl,
    bio: bio,
    city: city,
    district: district,
    age: age,
    yearsOfExperience: yearsOfExperience,
    expectedSalaryMin: expectedSalaryMin,
    expectedSalaryMax: expectedSalaryMax,
    averageRating: averageRating,
    totalReviews: totalReviews,
    subscriptionPlanCode: subscriptionPlanCode,
    featuredBadge: featuredBadge,
    searchPriority: searchPriority,
    verificationStatus: verificationStatus,
    verificationStatusLabel: verificationStatusLabel,
    educationLevel: educationLevel,
    educationLevelLabel: educationLevelLabel,
    skills: skills,
    availabilitySlots: availabilitySlots,
    latitude: latitude,
    longitude: longitude,
    phoneNumber: phoneNumber,
    address: address,
    ward: ward,
    maxTravelDistance: maxTravelDistance,
    verifiedAt: verifiedAt,
    isFavorite: isFavorite ?? this.isFavorite,
  );
}

class CaregiverDiscoverySkill {
  const CaregiverDiscoverySkill({
    required this.id,
    required this.name,
    this.category,
    this.proficiencyLabel,
  });

  factory CaregiverDiscoverySkill.fromJson(Map<String, dynamic> json) =>
      CaregiverDiscoverySkill(
        id: _text(json['skillId']),
        name: _optionalText(json['skillName']) ?? 'Kỹ năng chăm sóc',
        category: _optionalText(json['category']),
        proficiencyLabel: _optionalText(json['proficiencyLevelLabel']),
      );

  final String id;
  final String name;
  final String? category;
  final String? proficiencyLabel;
}

class CaregiverAvailabilitySlot {
  const CaregiverAvailabilitySlot({
    required this.dayOfWeek,
    required this.timeSlot,
    required this.dayLabel,
    required this.timeSlotLabel,
  });

  factory CaregiverAvailabilitySlot.fromJson(Map<String, dynamic> json) =>
      CaregiverAvailabilitySlot(
        dayOfWeek: _integer(json['dayOfWeek']),
        timeSlot: _integer(json['timeSlot']),
        dayLabel:
            _optionalText(json['dayLabel']) ?? 'Ngày ${json['dayOfWeek']}',
        timeSlotLabel:
            _optionalText(json['timeSlotLabel']) ?? 'Ca ${json['timeSlot']}',
      );

  final int dayOfWeek;
  final int timeSlot;
  final String dayLabel;
  final String timeSlotLabel;
}

class CaregiverActionResult {
  const CaregiverActionResult({
    required this.success,
    required this.message,
    this.data,
  });

  final bool success;
  final String message;
  final dynamic data;
}

String _money(double value) {
  final rounded = value.round().toString();
  final buffer = StringBuffer();
  for (var index = 0; index < rounded.length; index++) {
    if (index > 0 && (rounded.length - index) % 3 == 0) buffer.write('.');
    buffer.write(rounded[index]);
  }
  return '${buffer.toString()} đ';
}

String _text(dynamic value) => value?.toString() ?? '';

String? _optionalText(dynamic value) {
  final text = value?.toString().trim() ?? '';
  return text.isEmpty ? null : text;
}

int _integer(dynamic value, {int fallback = 0}) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? fallback;
}

int? _nullableInteger(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value.toString());
}

double? _nullableNumber(dynamic value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString());
}

DateTime? _nullableDate(dynamic value) =>
    value == null ? null : DateTime.tryParse(value.toString());
