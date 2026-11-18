import '../../../core/network/api_client.dart';

class ProfileReportService {
  ProfileReportService({ApiClient? client})
    : _client = client ?? ApiClient.shared;

  final ApiClient _client;

  Future<void> submit({
    required String targetUserId,
    required String reason,
    String? evidence,
    List<ApiFile> files = const [],
  }) async {
    final path = '/reports/profiles/$targetUserId';
    final cleanedReason = reason.trim();
    final cleanedEvidence = evidence?.trim() ?? '';
    if (files.isEmpty) {
      await _client.request(
        'POST',
        path,
        body: {
          'reason': cleanedReason,
          'evidence': cleanedEvidence.isEmpty ? null : cleanedEvidence,
        },
      );
      return;
    }

    await _client.request(
      'POST',
      '$path/with-media',
      body: ApiMultipartFiles(
        files: files,
        fields: {
          'Reason': cleanedReason,
          if (cleanedEvidence.isNotEmpty) 'Evidence': cleanedEvidence,
        },
      ),
    );
  }
}
