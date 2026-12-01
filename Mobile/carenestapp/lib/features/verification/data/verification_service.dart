import '../../../core/network/api_client.dart';

String _dateOnly(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

const facePortraitDocumentType = 6;

const verificationStatuses = {
  0: 'Bản nháp',
  1: 'Chờ duyệt',
  2: 'Đã duyệt',
  3: 'Từ chối',
};
const verificationTypes = {
  1: 'Căn cước công dân',
  2: 'Chứng chỉ/bằng cấp',
  3: 'Giấy khám sức khỏe',
};
const documentTypes = {
  1: 'CCCD mặt trước',
  2: 'CCCD mặt sau',
  3: 'Ảnh cùng CCCD',
  4: 'Chứng chỉ/bằng cấp',
  5: 'Giấy khám sức khỏe',
  facePortraitDocumentType: 'Ảnh khuôn mặt',
};

String? validateVerificationFile(String name, int size, int type) {
  final ext = name.split('.').last.toLowerCase();
  final certificate = type == 4 || type == 5;
  if (!(certificate ? ['jpg', 'jpeg', 'png', 'pdf'] : ['jpg', 'jpeg', 'png'])
      .contains(ext)) {
    return certificate
        ? 'Chỉ nhận JPG, JPEG, PNG hoặc PDF.'
        : 'Chỉ nhận JPG, JPEG hoặc PNG.';
  }
  if (size <= 0 || size > (certificate ? 10 : 5) * 1024 * 1024) {
    return certificate
        ? 'File phải từ 1 byte đến 10 MB.'
        : 'File phải từ 1 byte đến 5 MB.';
  }
  return null;
}

class VerificationService {
  VerificationService({ApiClient? client})
    : client = client ?? ApiClient.shared;
  final ApiClient client;
  static const path = '/caregiver-verifications';
  Future<Map<String, dynamic>> page(
    int page,
    int? status,
  ) async => Map<String, dynamic>.from(
    await client.request(
      'GET',
      '$path/me/paged?page=$page&pageSize=10${status == null ? '' : '&status=$status'}',
    ) as Map,
  );
  Future<Map<String, dynamic>> detail(String id) async =>
      Map<String, dynamic>.from(
        await client.request('GET', '$path/$id') as Map,
      );
  Future<Map<String, dynamic>> draft(
    int type,
    String? certificateId, {
    String? name,
    String? issuingOrganization,
    DateTime? issueDate,
    DateTime? expiryDate,
  }) async => Map<String, dynamic>.from(
    await client.request(
      'POST',
      '$path/${{1: 'identity', 2: 'certificate', 3: 'health-certificate'}[type]}/draft',
      body: type == 2
          ? (<String, dynamic>{
              'caregiverCertificateId': certificateId,
              'name': name,
              'issuingOrganization': issuingOrganization,
              'issueDate': issueDate == null ? null : _dateOnly(issueDate),
              'expiryDate': expiryDate == null ? null : _dateOnly(expiryDate),
            }..removeWhere((_, value) => value == null))
          : null,
    ) as Map,
  );
  Future<void> upload(
    String id,
    int type,
    ApiFile file,
    DateTime? issueDate,
  ) async {
    await client.request(
      'POST',
      '$path/$id/documents',
      body: ApiMultipart(file, {
        'documentType': '$type',
        if (issueDate != null) 'issueDate': issueDate.toIso8601String(),
      }),
    );
  }

  Future<void> submit(String id) => client.request('POST', '$path/$id/submit');
  Future<void> deleteDocument(String id, String documentId) =>
      client.request('DELETE', '$path/$id/documents/$documentId');
  Future<String> readUrl(String id, String documentId) async =>
      await client.request('GET', '$path/$id/documents/$documentId/read-url')
          as String;
}
