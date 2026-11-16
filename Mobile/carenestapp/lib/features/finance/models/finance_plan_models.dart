class FinancePlanPage {
  const FinancePlanPage(this.items, this.total, this.page, this.pageSize);
  final List<FinancePlan> items;
  final int total;
  final int page;
  final int pageSize;
  int get totalPages => total == 0 ? 1 : (total / pageSize).ceil();

  factory FinancePlanPage.fromJson(Map<String, dynamic> json) =>
      FinancePlanPage(
        (json['items'] as List? ?? const [])
            .whereType<Map>()
            .map(
              (value) => FinancePlan.fromJson(Map<String, dynamic>.from(value)),
            )
            .toList(),
        (json['total'] as num?)?.toInt() ?? 0,
        (json['page'] as num?)?.toInt() ?? 1,
        (json['pageSize'] as num?)?.toInt() ?? 20,
      );
}

class FinancePlan {
  const FinancePlan({
    required this.id,
    required this.name,
    required this.code,
    required this.targetRole,
    required this.price,
    required this.durationDays,
    required this.sortOrder,
    required this.isActive,
    required this.activeSubscriberCount,
    this.description,
    this.features = const [],
    this.benefits = const {},
    this.canUseRecommendation = false,
  });
  final String id;
  final String name;
  final String code;
  final String targetRole;
  final double price;
  final int durationDays;
  final int sortOrder;
  final bool isActive;
  final int activeSubscriberCount;
  final String? description;
  final List<String> features;
  final Map<String, dynamic> benefits;
  final bool canUseRecommendation;

  factory FinancePlan.fromJson(Map<String, dynamic> json) => FinancePlan(
    id: json['id']?.toString() ?? '',
    name: json['name']?.toString() ?? '',
    code: json['code']?.toString() ?? '',
    targetRole: json['targetRole']?.toString() ?? '',
    price: (json['price'] as num?)?.toDouble() ?? 0,
    durationDays: (json['durationDays'] as num?)?.toInt() ?? 0,
    sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
    isActive: json['isActive'] == true,
    activeSubscriberCount:
        (json['activeSubscriberCount'] as num?)?.toInt() ?? 0,
    description: json['description']?.toString(),
    features: (json['features'] as List? ?? const [])
        .map((value) => value.toString())
        .toList(),
    benefits: json['benefits'] is Map
        ? Map<String, dynamic>.from(json['benefits'] as Map)
        : const {},
    canUseRecommendation: json['canUseRecommendation'] == true,
  );
}
