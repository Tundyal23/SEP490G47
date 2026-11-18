class ModeratorCareRequest {
  const ModeratorCareRequest({
    required this.id,
    required this.title,
    required this.description,
    required this.familyName,
    required this.familyEmail,
    required this.careType,
    required this.rateType,
    required this.rateNegotiable,
    required this.status,
    required this.moderationStatus,
    required this.isDeleted,
    required this.createdAt,
    required this.applicationCount,
    required this.requirements,
    required this.scheduleSlots,
    this.familyPhoneNumber,
    this.rateMin,
    this.rateMax,
    this.numberOfElders,
    this.minCaregiverAge,
    this.maxCaregiverAge,
    this.moderationNote,
    this.moderatedByName,
    this.moderatedAt,
    this.city,
    this.district,
    this.location,
    this.publishedAt,
    this.expiresAt,
    this.elderCharacteristic,
    this.elderCareLevel,
    this.elderSpecialNeeds,
    this.elderNotes,
  });

  final String id;
  final String title;
  final String description;
  final String familyName;
  final String familyEmail;
  final String? familyPhoneNumber;
  final int careType;
  final double? rateMin;
  final double? rateMax;
  final int rateType;
  final bool rateNegotiable;
  final int? numberOfElders;
  final int? minCaregiverAge;
  final int? maxCaregiverAge;
  final int status;
  final int moderationStatus;
  final bool isDeleted;
  final String? moderationNote;
  final String? moderatedByName;
  final DateTime? moderatedAt;
  final String? city;
  final String? district;
  final String? location;
  final DateTime createdAt;
  final DateTime? publishedAt;
  final DateTime? expiresAt;
  final int applicationCount;
  final List<ModeratorCareRequirement> requirements;
  final List<ModeratorCareScheduleSlot> scheduleSlots;
  final String? elderCharacteristic;
  final int? elderCareLevel;
  final String? elderSpecialNeeds;
  final String? elderNotes;

  String get locationLabel => [location, district, city]
      .where((value) => value != null && value.trim().isNotEmpty)
      .map((value) => value!.trim())
      .join(', ');

  factory ModeratorCareRequest.fromJson(Map<String, dynamic> json) =>
      ModeratorCareRequest(
        id: json['id']?.toString() ?? '',
        title: json['title']?.toString() ?? '',
        description: json['description']?.toString() ?? '',
        familyName: json['familyName']?.toString() ?? '',
        familyEmail: json['familyEmail']?.toString() ?? '',
        familyPhoneNumber: _textOrNull(json['familyPhoneNumber']),
        careType: _asInt(json['careType']),
        rateMin: _asDouble(json['rateMin']),
        rateMax: _asDouble(json['rateMax']),
        rateType: _asInt(json['rateType']),
        rateNegotiable: json['rateNegotiable'] == true,
        numberOfElders: _nullableInt(json['numberOfElders']),
        minCaregiverAge: _nullableInt(json['minCaregiverAge']),
        maxCaregiverAge: _nullableInt(json['maxCaregiverAge']),
        status: _asInt(json['status']),
        moderationStatus: _asInt(json['moderationStatus']),
        isDeleted: json['isDeleted'] == true,
        moderationNote: _textOrNull(json['moderationNote']),
        moderatedByName: _textOrNull(json['moderatedByName']),
        moderatedAt: _nullableDate(json['moderatedAt']),
        city: _textOrNull(json['city']),
        district: _textOrNull(json['district']),
        location: _textOrNull(json['location']),
        createdAt: _date(json['createdAt']),
        publishedAt: _nullableDate(json['publishedAt']),
        expiresAt: _nullableDate(json['expiresAt']),
        applicationCount: _asInt(json['applicationCount']),
        requirements: _mapList(
          json['requirements'],
          ModeratorCareRequirement.fromJson,
        ),
        scheduleSlots: _mapList(
          json['scheduleSlots'],
          ModeratorCareScheduleSlot.fromJson,
        ),
        elderCharacteristic: _textOrNull(json['elderCharacteristic']),
        elderCareLevel: _nullableInt(json['elderCareLevel']),
        elderSpecialNeeds: _textOrNull(json['elderSpecialNeeds']),
        elderNotes: _textOrNull(json['elderNotes']),
      );
}

class ModeratorCareRequestPageResult {
  const ModeratorCareRequestPageResult({
    required this.items,
    required this.totalCount,
    required this.page,
    required this.pageSize,
  });
  final List<ModeratorCareRequest> items;
  final int totalCount;
  final int page;
  final int pageSize;
  int get totalPages => totalCount == 0
      ? 1
      : (totalCount / (pageSize <= 0 ? 10 : pageSize)).ceil();

  factory ModeratorCareRequestPageResult.fromJson(Map<String, dynamic> json) =>
      ModeratorCareRequestPageResult(
        items: _mapList(json['items'], ModeratorCareRequest.fromJson),
        totalCount: _asInt(json['totalCount']),
        page: _asInt(json['page'], fallback: 1),
        pageSize: _asInt(json['pageSize'], fallback: 10),
      );
}

class ModeratorCareRequirement {
  const ModeratorCareRequirement({
    required this.skillName,
    required this.isRequired,
    this.minProficiencyLevel,
  });
  final String skillName;
  final bool isRequired;
  final int? minProficiencyLevel;

  factory ModeratorCareRequirement.fromJson(Map<String, dynamic> json) =>
      ModeratorCareRequirement(
        skillName: json['skillName']?.toString() ?? '',
        isRequired: json['isRequired'] == true,
        minProficiencyLevel: _nullableInt(json['minProficiencyLevel']),
      );
}

class ModeratorCareScheduleSlot {
  const ModeratorCareScheduleSlot({
    required this.dayOfWeek,
    required this.timeSlot,
    required this.isRequired,
  });
  final int dayOfWeek;
  final int timeSlot;
  final bool isRequired;

  factory ModeratorCareScheduleSlot.fromJson(Map<String, dynamic> json) =>
      ModeratorCareScheduleSlot(
        dayOfWeek: _asInt(json['dayOfWeek']),
        timeSlot: _asInt(json['timeSlot']),
        isRequired: json['isRequired'] == true,
      );
}

int _asInt(dynamic value, {int fallback = 0}) =>
    value is int ? value : int.tryParse('$value') ?? fallback;

int? _nullableInt(dynamic value) => value == null ? null : _asInt(value);

double? _asDouble(dynamic value) => value == null
    ? null
    : value is num
    ? value.toDouble()
    : double.tryParse('$value');

DateTime _date(dynamic value) =>
    DateTime.tryParse(value?.toString() ?? '')?.toLocal() ?? DateTime.now();

DateTime? _nullableDate(dynamic value) =>
    value == null ? null : DateTime.tryParse(value.toString())?.toLocal();

String? _textOrNull(dynamic value) {
  final text = value?.toString().trim() ?? '';
  return text.isEmpty ? null : text;
}

List<T> _mapList<T>(dynamic value, T Function(Map<String, dynamic>) mapper) =>
    value is List
    ? value
          .whereType<Map>()
          .map((item) => mapper(Map<String, dynamic>.from(item)))
          .toList()
    : const [];
