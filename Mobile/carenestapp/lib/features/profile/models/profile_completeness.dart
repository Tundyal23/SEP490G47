class ProfileSection {
  ProfileSection.fromJson(Map<String, dynamic> json)
    : key = json['key'] as String,
      title = json['title'] as String,
      isComplete = json['isComplete'] as bool,
      missingFields = List<String>.from(json['missingFields'] as List);
  final String key;
  final String title;
  final bool isComplete;
  final List<String> missingFields;
}

class ProfileCompleteness {
  ProfileCompleteness.fromJson(Map<String, dynamic> json)
    : profile = Map<String, dynamic>.from(json['profile'] as Map),
      role = json['role'] as String,
      percentage = json['percentage'] as int,
      isComplete = json['isComplete'] as bool,
      sections = (json['sections'] as List)
          .map(
            (e) => ProfileSection.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList();
  final Map<String, dynamic> profile;
  final String role;
  final int percentage;
  final bool isComplete;
  final List<ProfileSection> sections;
  String get fullName =>
      '${profile['firstName'] ?? ''} ${profile['lastName'] ?? ''}'.trim();
}
