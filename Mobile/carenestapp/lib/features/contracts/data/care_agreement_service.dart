import '../../../core/network/api_client.dart';
import '../models/care_agreement_models.dart';

class CareAgreementService {
  CareAgreementService({ApiClient? client})
    : _client = client ?? ApiClient.shared;

  final ApiClient _client;

  Future<CareAgreementPageResult> list({
    required bool isFamily,
    int? status,
    String? search,
    int page = 1,
    int pageSize = 10,
  }) async {
    final query = <String, String>{
      if (status != null) 'status': '$status',
      if (search?.trim().isNotEmpty == true) 'search': search!.trim(),
      'page': '$page',
      'pageSize': '$pageSize',
    };
    final path =
        '/contracts/${isFamily ? 'family' : 'caregiver'}?${Uri(queryParameters: query).query}';
    final data = await _client.request('GET', path);
    return CareAgreementPageResult.fromJson(
      Map<String, dynamic>.from(data as Map),
      isFamily: isFamily,
    );
  }

  Future<CareAgreementDetail> detail({
    required bool isFamily,
    required String contractId,
  }) async {
    final path = isFamily
        ? '/contracts/$contractId'
        : '/contracts/caregiver/$contractId';
    final data = await _client.request('GET', path);
    return CareAgreementDetail.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<void> sign(String contractId) async {
    await _client.request('POST', '/contracts/$contractId/sign');
  }

  Future<ApiDownload> download(String contractId) => _client.download(
    '/contracts/$contractId/download',
    fallbackFilename: 'CareNest_Care_Agreement_$contractId.pdf',
  );
}
