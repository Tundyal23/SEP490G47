class AdminMasterDataPage<T> {
  const AdminMasterDataPage({
    required this.items,
    required this.total,
    required this.page,
    required this.pageSize,
  });

  final List<T> items;
  final int total;
  final int page;
  final int pageSize;

  int get totalPages => total == 0 ? 1 : (total / pageSize).ceil();
}

class AdminSkill {
  const AdminSkill({
    required this.id,
    required this.name,
    required this.category,
    required this.description,
    required this.sortOrder,
    required this.isActive,
    required this.careRequirementCount,
    required this.caregiverSkillCount,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final String category;
  final String? description;
  final int sortOrder;
  final bool isActive;
  final int careRequirementCount;
  final int caregiverSkillCount;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  int get usageCount => careRequirementCount + caregiverSkillCount;

  factory AdminSkill.fromJson(Map<String, dynamic> json) => AdminSkill(
    id: json['id']?.toString() ?? '',
    name: json['name']?.toString() ?? '',
    category: json['category']?.toString() ?? '',
    description: _optionalText(json['description']),
    sortOrder: _asInt(json['sortOrder']),
    isActive: json['isActive'] == true,
    careRequirementCount: _asInt(json['careRequirementCount']),
    caregiverSkillCount: _asInt(json['caregiverSkillCount']),
    createdAt: _asDate(json['createdAt']),
    updatedAt: _asDate(json['updatedAt']),
  );
}

class AdminContractTemplate {
  const AdminContractTemplate({
    required this.id,
    required this.name,
    required this.version,
    required this.content,
    required this.isActive,
    required this.bookingRecordCount,
    required this.contractCount,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final String version;
  final String content;
  final bool isActive;
  final int bookingRecordCount;
  final int contractCount;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  int get usageCount => bookingRecordCount + contractCount;

  factory AdminContractTemplate.fromJson(Map<String, dynamic> json) =>
      AdminContractTemplate(
        id: json['id']?.toString() ?? '',
        name: json['name']?.toString() ?? '',
        version: json['version']?.toString() ?? '',
        content: json['content']?.toString() ?? '',
        isActive: json['isActive'] == true,
        bookingRecordCount: _asInt(json['bookingRecordCount']),
        contractCount: _asInt(json['contractCount']),
        createdAt: _asDate(json['createdAt']),
        updatedAt: _asDate(json['updatedAt']),
      );
}

AdminMasterDataPage<T> parseMasterDataPage<T>(
  Map<String, dynamic> json,
  T Function(Map<String, dynamic>) fromJson,
) => AdminMasterDataPage<T>(
  items: (json['items'] as List? ?? const [])
      .whereType<Map>()
      .map((item) => fromJson(Map<String, dynamic>.from(item)))
      .toList(),
  total: _asInt(json['total']),
  page: _asInt(json['page'], fallback: 1),
  pageSize: _asInt(json['pageSize'], fallback: 20),
);

String? _optionalText(dynamic value) {
  final text = value?.toString().trim();
  return text == null || text.isEmpty ? null : text;
}

int _asInt(dynamic value, {int fallback = 0}) =>
    value is num ? value.toInt() : fallback;

DateTime? _asDate(dynamic value) => DateTime.tryParse(value?.toString() ?? '');
