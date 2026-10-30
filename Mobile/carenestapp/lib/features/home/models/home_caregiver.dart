class HomeCaregiver {
  const HomeCaregiver({
    required this.id,
    required this.fullName,
    required this.avatarUrl,
    required this.city,
    required this.district,
    required this.yearsOfExperience,
    required this.expectedSalaryMin,
    required this.expectedSalaryMax,
    required this.averageRating,
    required this.totalReviews,
    required this.subscriptionPlanCode,
    required this.featuredBadge,
    required this.searchPriority,
    required this.verificationStatus,
    required this.verificationStatusLabel,
    required this.skills,
  });

  factory HomeCaregiver.fromJson(Map<String, dynamic> json) {
    final rawSkills = json['skills'];
    final skills = rawSkills is List
        ? rawSkills
              .whereType<Map>()
              .map((item) => item['skillName']?.toString().trim() ?? '')
              .where((skill) => skill.isNotEmpty)
              .toList(growable: false)
        : const <String>[];

    return HomeCaregiver(
      id: json['id']?.toString() ?? '',
      fullName: _textOrFallback(json['fullName'], 'Người chăm sóc CareNest'),
      avatarUrl: _nullableText(json['avatarUrl']),
      city: _nullableText(json['city']),
      district: _nullableText(json['district']),
      yearsOfExperience: _asInt(json['yearsOfExperience']),
      expectedSalaryMin: _asNullableDouble(json['expectedSalaryMin']),
      expectedSalaryMax: _asNullableDouble(json['expectedSalaryMax']),
      averageRating: _asDouble(json['averageRating']),
      totalReviews: _asInt(json['totalReviews']),
      subscriptionPlanCode: _nullableText(json['subscriptionPlanCode']),
      featuredBadge: json['featuredBadge'] == true,
      searchPriority: json['searchPriority'] == true,
      verificationStatus: _asInt(json['verificationStatus']),
      verificationStatusLabel: _nullableText(json['verificationStatusLabel']),
      skills: skills,
    );
  }

  final String id;
  final String fullName;
  final String? avatarUrl;
  final String? city;
  final String? district;
  final int yearsOfExperience;
  final double? expectedSalaryMin;
  final double? expectedSalaryMax;
  final double averageRating;
  final int totalReviews;
  final String? subscriptionPlanCode;
  final bool featuredBadge;
  final bool searchPriority;
  final int verificationStatus;
  final String? verificationStatusLabel;
  final List<String> skills;

  bool get isVerified => verificationStatus == 2;

  String get primarySkill =>
      skills.isEmpty ? 'Người chăm sóc chuyên nghiệp' : skills.first;

  String get location {
    final parts = <String>[
      if (district != null) district!,
      if (city != null && city != district) city!,
    ];
    return parts.isEmpty ? 'Chưa cập nhật khu vực' : parts.join(', ');
  }

  String get experienceLabel => yearsOfExperience > 0
      ? '$yearsOfExperience năm kinh nghiệm'
      : 'Mới tham gia CareNest';

  String get ratingLabel =>
      averageRating > 0 ? averageRating.toStringAsFixed(1) : 'Mới';

  String? get planBadge {
    if (searchPriority) return 'GÓI PRO';
    if (featuredBadge) return 'GÓI PLUS';
    return null;
  }

  String get salaryLabel {
    final min = expectedSalaryMin;
    final max = expectedSalaryMax;
    if (min != null && max != null) {
      return '${_compactMoney(min)} - ${_compactMoney(max)}';
    }
    if (min != null) return 'Từ ${_compactMoney(min)}';
    if (max != null) return 'Đến ${_compactMoney(max)}';
    return 'Thỏa thuận';
  }

  static String _compactMoney(double value) {
    if (value >= 1000000) {
      final millions = value / 1000000;
      final amount = millions == millions.roundToDouble()
          ? millions.toStringAsFixed(0)
          : millions.toStringAsFixed(1);
      return '$amount tr';
    }
    if (value >= 1000) return '${(value / 1000).round()}k';
    return value.round().toString();
  }

  static String _textOrFallback(dynamic value, String fallback) {
    return _nullableText(value) ?? fallback;
  }

  static String? _nullableText(dynamic value) {
    final text = value?.toString().trim() ?? '';
    return text.isEmpty ? null : text;
  }

  static int _asInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static double _asDouble(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  static double? _asNullableDouble(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString());
  }
}
