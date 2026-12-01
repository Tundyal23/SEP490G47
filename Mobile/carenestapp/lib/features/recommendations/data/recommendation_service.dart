import '../../../core/network/api_client.dart';

class RecommendationScore {
  const RecommendationScore({required this.overall, this.semantic});

  final double overall;
  final double? semantic;

  factory RecommendationScore.fromJson(Map<String, dynamic> json) =>
      RecommendationScore(
        overall: (json['overall'] as num?)?.toDouble() ?? 0,
        semantic: (json['semantic'] as num?)?.toDouble(),
      );
}

class RecommendedItem {
  const RecommendedItem({
    required this.id,
    required this.title,
    required this.description,
    required this.location,
    required this.score,
    required this.reasons,
    this.avatarUrl,
  });

  final String id;
  final String title;
  final String description;
  final String location;
  final RecommendationScore score;
  final List<String> reasons;
  final String? avatarUrl;

  factory RecommendedItem.caregiver(Map<String, dynamic> json) =>
      RecommendedItem(
        id: json['caregiverProfileId']?.toString() ?? '',
        title: json['fullName']?.toString() ?? 'Người chăm sóc',
        description: json['bio']?.toString() ?? '',
        location: _location(json),
        score: RecommendationScore.fromJson(_map(json['score'])),
        reasons: _reasons(json['reasons']),
        avatarUrl: json['avatarUrl']?.toString(),
      );

  factory RecommendedItem.careRequest(Map<String, dynamic> json) =>
      RecommendedItem(
        id: json['careRequestId']?.toString() ?? '',
        title: json['title']?.toString() ?? 'Công việc chăm sóc',
        description: json['description']?.toString() ?? '',
        location: _location(json),
        score: RecommendationScore.fromJson(_map(json['score'])),
        reasons: _reasons(json['reasons']),
      );

  static String _location(Map<String, dynamic> json) => [
    json['district']?.toString(),
    json['city']?.toString(),
  ].whereType<String>().where((value) => value.isNotEmpty).join(', ');

  static List<String> _reasons(dynamic value) =>
      value is List ? value.map((item) => item.toString()).toList() : const [];

  static Map<String, dynamic> _map(dynamic value) =>
      value is Map ? Map<String, dynamic>.from(value) : const {};
}

class RecommendationResult {
  const RecommendationResult({
    required this.items,
    required this.usesAi,
    this.canApply = true,
    this.applyBlockReason,
  });

  final List<RecommendedItem> items;
  final bool usesAi;
  final bool canApply;
  final String? applyBlockReason;

  factory RecommendationResult.fromJson(dynamic data, {required bool family}) {
    final json = Map<String, dynamic>.from(data as Map);
    return RecommendationResult(
      items: (json['items'] as List? ?? const [])
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .map(family ? RecommendedItem.caregiver : RecommendedItem.careRequest)
          .where((item) => item.id.isNotEmpty)
          .toList(),
      usesAi: json['usesAiSemanticRanking'] == true,
      canApply: family || json['canApply'] == true,
      applyBlockReason: json['applyBlockReason']?.toString(),
    );
  }
}

class RecommendationService {
  const RecommendationService();

  Future<RecommendationResult> caregiversForRequest(String requestId) async =>
      RecommendationResult.fromJson(
        await ApiClient.shared.request(
          'GET',
          '/recommendations/caregivers-for-care-request/$requestId?topK=10',
          timeout: const Duration(minutes: 2),
        ),
        family: true,
      );

  Future<RecommendationResult> careRequestsForMe() async =>
      RecommendationResult.fromJson(
        await ApiClient.shared.request(
          'GET',
          '/recommendations/care-requests-for-me?topK=10',
          timeout: const Duration(minutes: 2),
        ),
        family: false,
      );
}
