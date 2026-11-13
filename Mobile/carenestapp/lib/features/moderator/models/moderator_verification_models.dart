class ModeratorVerificationListItem {
  const ModeratorVerificationListItem({
    required this.id,
    required this.requestType,
    required this.status,
    required this.caregiverName,
    required this.caregiverEmail,
    required this.createdAt,
    this.certificateName,
  });

  final String id;
  final int requestType;
  final int status;
  final String caregiverName;
  final String caregiverEmail;
  final String? certificateName;
  final DateTime createdAt;

  factory ModeratorVerificationListItem.fromJson(Map<String, dynamic> json) =>
      ModeratorVerificationListItem(
        id: json['id']?.toString() ?? '',
        requestType: _asInt(json['requestType']),
        status: _asInt(json['status']),
        caregiverName: json['caregiverName']?.toString() ?? '',
        caregiverEmail: json['caregiverEmail']?.toString() ?? '',
        certificateName: _textOrNull(json['certificateName']),
        createdAt: _date(json['createdAt']),
      );
}

class ModeratorVerificationPageResult {
  const ModeratorVerificationPageResult({
    required this.items,
    required this.totalCount,
    required this.page,
    required this.pageSize,
  });

  final List<ModeratorVerificationListItem> items;
  final int totalCount;
  final int page;
  final int pageSize;

  int get totalPages => totalCount == 0
      ? 1
      : (totalCount / (pageSize <= 0 ? 10 : pageSize)).ceil();

  factory ModeratorVerificationPageResult.fromJson(Map<String, dynamic> json) =>
      ModeratorVerificationPageResult(
        items: _mapList(json['items'], ModeratorVerificationListItem.fromJson),
        totalCount: _asInt(json['totalCount']),
        page: _asInt(json['page'], fallback: 1),
        pageSize: _asInt(json['pageSize'], fallback: 10),
      );
}

class ModeratorVerificationDetail {
  const ModeratorVerificationDetail({
    required this.id,
    required this.requestType,
    required this.status,
    required this.caregiverName,
    required this.caregiverEmail,
    required this.createdAt,
    required this.documents,
    this.caregiverPhoneNumber,
    this.certificateName,
    this.rejectionReason,
    this.reviewedAt,
    this.reviewedByName,
  });

  final String id;
  final int requestType;
  final int status;
  final String caregiverName;
  final String caregiverEmail;
  final String? caregiverPhoneNumber;
  final String? certificateName;
  final String? rejectionReason;
  final String? reviewedByName;
  final DateTime createdAt;
  final DateTime? reviewedAt;
  final List<ModeratorVerificationDocument> documents;

  factory ModeratorVerificationDetail.fromJson(Map<String, dynamic> json) =>
      ModeratorVerificationDetail(
        id: json['id']?.toString() ?? '',
        requestType: _asInt(json['requestType']),
        status: _asInt(json['status']),
        caregiverName: json['caregiverName']?.toString() ?? '',
        caregiverEmail: json['caregiverEmail']?.toString() ?? '',
        caregiverPhoneNumber: _textOrNull(json['caregiverPhoneNumber']),
        certificateName: _textOrNull(json['certificateName']),
        rejectionReason: _textOrNull(json['rejectionReason']),
        reviewedByName: _textOrNull(json['reviewedByName']),
        createdAt: _date(json['createdAt']),
        reviewedAt: _nullableDate(json['reviewedAt']),
        documents: _mapList(
          json['documents'],
          ModeratorVerificationDocument.fromJson,
        ),
      );
}

class ModeratorVerificationDocument {
  const ModeratorVerificationDocument({
    required this.id,
    required this.documentType,
    required this.fileName,
    required this.createdAt,
    this.fileSize,
    this.expiryDate,
    this.documentUrl,
  });

  final String id;
  final int documentType;
  final String fileName;
  final int? fileSize;
  final DateTime? expiryDate;
  final String? documentUrl;
  final DateTime createdAt;

  bool get isExpired {
    final expiry = expiryDate;
    if (expiry == null) return false;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return DateTime(expiry.year, expiry.month, expiry.day).isBefore(today);
  }

  factory ModeratorVerificationDocument.fromJson(Map<String, dynamic> json) =>
      ModeratorVerificationDocument(
        id: json['id']?.toString() ?? '',
        documentType: _asInt(json['documentType']),
        fileName: json['fileName']?.toString() ?? '',
        fileSize: json['fileSize'] == null ? null : _asInt(json['fileSize']),
        expiryDate: _nullableDate(json['expiryDate']),
        documentUrl: _textOrNull(json['documentUrl']),
        createdAt: _date(json['createdAt']),
      );
}

int _asInt(dynamic value, {int fallback = 0}) =>
    value is int ? value : int.tryParse('$value') ?? fallback;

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
