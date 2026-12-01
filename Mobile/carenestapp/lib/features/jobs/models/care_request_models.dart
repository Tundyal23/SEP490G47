class CareRequestItem {
  const CareRequestItem({
    required this.id,
    required this.title,
    required this.description,
    required this.careType,
    required this.rateNegotiable,
    required this.numberOfElders,
    required this.requirements,
    required this.schedule,
    this.elderProfileId,
    this.rateMin,
    this.rateMax,
    this.rateType,
    this.city,
    this.district,
    this.location,
    this.latitude,
    this.longitude,
    this.minCaregiverAge,
    this.maxCaregiverAge,
    this.publishedAt,
    this.expiresAt,
    this.applicationId,
    this.applicationStatusLabel,
    this.canApply = false,
    this.applyBlockReason,
    this.isFavorite = false,
    this.isOwner = false,
    this.status,
    this.moderationStatus,
    this.moderationNote,
    this.applicationCount = 0,
    this.posterUserId,
    this.posterName,
    this.posterAvatarUrl,
    this.posterDescription,
    this.posterAddress,
  });

  factory CareRequestItem.fromJson(Map<String, dynamic> json) {
    final rawRequirements = json['requirements'];
    final rawSchedule = json['schedule'] ?? json['scheduleSlots'];
    return CareRequestItem(
      id: _text(json['id']),
      title: _text(json['title']),
      description: _text(json['description']),
      careType: _integer(json['careType']),
      rateMin: _number(json['rateMin']),
      rateMax: _number(json['rateMax']),
      rateType: _nullableInteger(json['rateType']),
      rateNegotiable: json['rateNegotiable'] == true,
      numberOfElders: _integer(json['numberOfElders'], fallback: 1),
      elderProfileId: _optionalText(json['elderProfileId']),
      city: _optionalText(json['city']),
      district: _optionalText(json['district']),
      location: _optionalText(json['location']),
      latitude: _number(json['latitude']),
      longitude: _number(json['longitude']),
      minCaregiverAge: _nullableInteger(json['minCaregiverAge']),
      maxCaregiverAge: _nullableInteger(json['maxCaregiverAge']),
      publishedAt: DateTime.tryParse(_text(json['publishedAt'])),
      expiresAt: DateTime.tryParse(_text(json['expiresAt'])),
      requirements: rawRequirements is List
          ? rawRequirements
                .whereType<Map>()
                .map(
                  (item) => CareRequestSkill.fromJson(
                    Map<String, dynamic>.from(item),
                  ),
                )
                .toList()
          : const [],
      schedule: rawSchedule is List
          ? rawSchedule
                .whereType<Map>()
                .map(
                  (item) => CareRequestSchedule.fromJson(
                    Map<String, dynamic>.from(item),
                  ),
                )
                .toList()
          : const [],
      applicationId: _optionalText(json['applicationId']),
      applicationStatusLabel: _optionalText(json['applicationStatusLabel']),
      canApply: json['canApply'] == true,
      applyBlockReason: _optionalText(json['applyBlockReason']),
      isFavorite: json['isFavorite'] == true,
      isOwner: json['isOwner'] == true,
      status: _nullableInteger(json['status']),
      moderationStatus: _nullableInteger(json['moderationStatus']),
      moderationNote: _optionalText(json['moderationNote']),
      applicationCount: _integer(json['applicationCount']),
      posterUserId: _optionalText(json['posterUserId']),
      posterName: _optionalText(json['posterName']),
      posterAvatarUrl: _optionalText(json['posterAvatarUrl']),
      posterDescription: _optionalText(json['posterDescription']),
      posterAddress: _optionalText(json['posterAddress']),
    );
  }

  final String id;
  final String title;
  final String description;
  final int careType;
  final double? rateMin;
  final double? rateMax;
  final int? rateType;
  final bool rateNegotiable;
  final int numberOfElders;
  final String? elderProfileId;
  final String? city;
  final String? district;
  final String? location;
  final double? latitude;
  final double? longitude;
  final int? minCaregiverAge;
  final int? maxCaregiverAge;
  final DateTime? publishedAt;
  final DateTime? expiresAt;
  final List<CareRequestSkill> requirements;
  final List<CareRequestSchedule> schedule;
  final String? applicationId;
  final String? applicationStatusLabel;
  final bool canApply;
  final String? applyBlockReason;
  final bool isFavorite;
  final bool isOwner;
  final int? status;
  final int? moderationStatus;
  final String? moderationNote;
  final int applicationCount;
  final String? posterUserId;
  final String? posterName;
  final String? posterAvatarUrl;
  final String? posterDescription;
  final String? posterAddress;

  bool get hasCoordinates => latitude != null && longitude != null;

  CareRequestItem copyWith({
    bool? isFavorite,
    bool? canApply,
    String? applicationStatusLabel,
    bool? isOwner,
  }) {
    return CareRequestItem(
      id: id,
      title: title,
      description: description,
      careType: careType,
      rateMin: rateMin,
      rateMax: rateMax,
      rateType: rateType,
      rateNegotiable: rateNegotiable,
      numberOfElders: numberOfElders,
      elderProfileId: elderProfileId,
      city: city,
      district: district,
      location: location,
      latitude: latitude,
      longitude: longitude,
      minCaregiverAge: minCaregiverAge,
      maxCaregiverAge: maxCaregiverAge,
      publishedAt: publishedAt,
      expiresAt: expiresAt,
      requirements: requirements,
      schedule: schedule,
      applicationId: applicationId,
      applicationStatusLabel:
          applicationStatusLabel ?? this.applicationStatusLabel,
      canApply: canApply ?? this.canApply,
      applyBlockReason: applyBlockReason,
      isFavorite: isFavorite ?? this.isFavorite,
      isOwner: isOwner ?? this.isOwner,
      status: status,
      moderationStatus: moderationStatus,
      moderationNote: moderationNote,
      applicationCount: applicationCount,
      posterUserId: posterUserId,
      posterName: posterName,
      posterAvatarUrl: posterAvatarUrl,
      posterDescription: posterDescription,
      posterAddress: posterAddress,
    );
  }
}

class LocationProvince {
  const LocationProvince({
    required this.code,
    required this.name,
    required this.districts,
    this.latitude,
    this.longitude,
  });

  factory LocationProvince.fromJson(Map<String, dynamic> json) =>
      LocationProvince(
        code: _integer(json['code']),
        name: _text(json['name']),
        latitude: _number(json['latitude']),
        longitude: _number(json['longitude']),
        districts: json['districts'] is List
            ? (json['districts'] as List)
                  .whereType<Map>()
                  .map(
                    (item) => LocationDistrict.fromJson(
                      Map<String, dynamic>.from(item),
                    ),
                  )
                  .toList()
            : const [],
      );

  final int code;
  final String name;
  final double? latitude;
  final double? longitude;
  final List<LocationDistrict> districts;
}

class LocationDistrict {
  const LocationDistrict({
    required this.code,
    required this.name,
    required this.wards,
    this.latitude,
    this.longitude,
  });

  factory LocationDistrict.fromJson(Map<String, dynamic> json) =>
      LocationDistrict(
        code: _integer(json['code']),
        name: _text(json['name']),
        latitude: _number(json['latitude']),
        longitude: _number(json['longitude']),
        wards: json['wards'] is List
            ? (json['wards'] as List)
                  .whereType<Map>()
                  .map(
                    (item) =>
                        LocationWard.fromJson(Map<String, dynamic>.from(item)),
                  )
                  .toList()
            : const [],
      );

  final int code;
  final String name;
  final double? latitude;
  final double? longitude;
  final List<LocationWard> wards;
}

class LocationWard {
  const LocationWard({
    required this.code,
    required this.name,
    this.latitude,
    this.longitude,
  });

  factory LocationWard.fromJson(Map<String, dynamic> json) => LocationWard(
    code: _integer(json['code']),
    name: _text(json['name']),
    latitude: _number(json['latitude']),
    longitude: _number(json['longitude']),
  );

  final int code;
  final String name;
  final double? latitude;
  final double? longitude;
}

class CareRequestSkill {
  const CareRequestSkill({
    required this.id,
    required this.name,
    this.category,
    this.isRequired = true,
  });

  factory CareRequestSkill.fromJson(Map<String, dynamic> json) =>
      CareRequestSkill(
        id: _text(json['id'] ?? json['skillId']),
        name: _text(json['name'] ?? json['skillName']),
        category: _optionalText(json['category']),
        isRequired: json['isRequired'] != false,
      );

  final String id;
  final String name;
  final String? category;
  final bool isRequired;
}

class CareRequestSchedule {
  const CareRequestSchedule({
    required this.dayOfWeek,
    required this.timeSlot,
    this.isRequired = true,
  });

  factory CareRequestSchedule.fromJson(Map<String, dynamic> json) =>
      CareRequestSchedule(
        dayOfWeek: _integer(json['dayOfWeek']),
        timeSlot: _integer(json['timeSlot']),
        isRequired: json['isRequired'] != false,
      );

  final int dayOfWeek;
  final int timeSlot;
  final bool isRequired;
}

class CareRequestPageResult {
  const CareRequestPageResult({
    required this.items,
    required this.page,
    required this.totalCount,
    required this.totalPages,
  });

  factory CareRequestPageResult.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    return CareRequestPageResult(
      items: rawItems is List
          ? rawItems
                .whereType<Map>()
                .map(
                  (item) =>
                      CareRequestItem.fromJson(Map<String, dynamic>.from(item)),
                )
                .toList()
          : const [],
      page: _integer(json['page'], fallback: 1),
      totalCount: _integer(json['totalCount']),
      totalPages: _integer(json['totalPages'], fallback: 1),
    );
  }

  final List<CareRequestItem> items;
  final int page;
  final int totalCount;
  final int totalPages;
}

class CareRequestFilterOptions {
  const CareRequestFilterOptions({
    required this.cities,
    required this.districtsByCity,
    required this.careTypes,
    required this.skills,
  });

  factory CareRequestFilterOptions.fromJson(Map<String, dynamic> json) {
    final districts = <String, List<String>>{};
    final rawDistricts = json['districtsByCity'];
    if (rawDistricts is Map) {
      for (final entry in rawDistricts.entries) {
        districts[entry.key.toString()] = entry.value is List
            ? (entry.value as List).map((value) => value.toString()).toList()
            : <String>[];
      }
    }
    return CareRequestFilterOptions(
      cities: _stringList(json['cities']),
      districtsByCity: districts,
      careTypes: json['careTypes'] is List
          ? (json['careTypes'] as List).map(_integer).toList()
          : const [],
      skills: json['skills'] is List
          ? (json['skills'] as List)
                .whereType<Map>()
                .map(
                  (item) => CareRequestSkill.fromJson(
                    Map<String, dynamic>.from(item),
                  ),
                )
                .toList()
          : const [],
    );
  }

  static const empty = CareRequestFilterOptions(
    cities: [],
    districtsByCity: {},
    careTypes: [],
    skills: [],
  );

  final List<String> cities;
  final Map<String, List<String>> districtsByCity;
  final List<int> careTypes;
  final List<CareRequestSkill> skills;
}

class CareRequestPrefill {
  const CareRequestPrefill({
    required this.familyName,
    required this.elders,
    required this.skills,
  });

  factory CareRequestPrefill.fromJson(
    Map<String, dynamic> json,
  ) => CareRequestPrefill(
    familyName: _text(json['familyName']),
    elders: json['elders'] is List
        ? (json['elders'] as List)
              .whereType<Map>()
              .map(
                (item) =>
                    CareRequestElder.fromJson(Map<String, dynamic>.from(item)),
              )
              .toList()
        : const [],
    skills: json['skills'] is List
        ? (json['skills'] as List)
              .whereType<Map>()
              .map(
                (item) =>
                    CareRequestSkill.fromJson(Map<String, dynamic>.from(item)),
              )
              .toList()
        : const [],
  );

  final String familyName;
  final List<CareRequestElder> elders;
  final List<CareRequestSkill> skills;
}

class CareRequestElder {
  const CareRequestElder({
    required this.id,
    this.characteristic,
    this.specialNeeds,
    this.notes,
    this.careLevel,
  });

  factory CareRequestElder.fromJson(Map<String, dynamic> json) =>
      CareRequestElder(
        id: _text(json['id']),
        characteristic: _optionalText(json['characteristic']),
        specialNeeds: _optionalText(json['specialNeeds']),
        notes: _optionalText(json['notes']),
        careLevel: _nullableInteger(json['elderCareLevel']),
      );

  final String id;
  final String? characteristic;
  final String? specialNeeds;
  final String? notes;
  final int? careLevel;

  String get label => characteristic ?? specialNeeds ?? 'Người cao tuổi';
}

class CareRequestActionResult {
  const CareRequestActionResult({
    required this.success,
    required this.message,
    this.data,
  });
  final bool success;
  final String message;
  final dynamic data;
}

String _text(dynamic value) => value?.toString().trim() ?? '';
String? _optionalText(dynamic value) {
  final text = _text(value);
  return text.isEmpty ? null : text;
}

int _integer(dynamic value, {int fallback = 0}) =>
    value is num ? value.toInt() : int.tryParse(_text(value)) ?? fallback;
int? _nullableInteger(dynamic value) => value == null ? null : _integer(value);
double? _number(dynamic value) =>
    value is num ? value.toDouble() : double.tryParse(_text(value));
List<String> _stringList(dynamic value) =>
    value is List ? value.map((item) => item.toString()).toList() : const [];
