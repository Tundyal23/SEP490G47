class ModeratorReportListItem {
  const ModeratorReportListItem({
    required this.id,
    required this.reporterName,
    required this.reporterEmail,
    required this.reportedEntityType,
    required this.reason,
    required this.status,
    required this.severity,
    required this.createdAt,
    required this.isDeleted,
    this.handledByName,
    this.handledAt,
    this.resolution,
    this.actionTaken,
  });

  final String id;
  final String reporterName;
  final String reporterEmail;
  final String reportedEntityType;
  final String reason;
  final int status;
  final int severity;
  final DateTime createdAt;
  final bool isDeleted;
  final String? handledByName;
  final DateTime? handledAt;
  final String? resolution;
  final String? actionTaken;

  factory ModeratorReportListItem.fromJson(Map<String, dynamic> json) =>
      ModeratorReportListItem(
        id: json['id']?.toString() ?? '',
        reporterName: json['reporterName']?.toString() ?? '',
        reporterEmail: json['reporterEmail']?.toString() ?? '',
        reportedEntityType: json['reportedEntityType']?.toString() ?? '',
        reason: json['reason']?.toString() ?? '',
        status: _asInt(json['status']),
        severity: _asInt(json['severity']),
        createdAt: _date(json['createdAt']),
        isDeleted: json['isDeleted'] == true,
        handledByName: _textOrNull(json['handledByName']),
        handledAt: _nullableDate(json['handledAt']),
        resolution: _textOrNull(json['resolution']),
        actionTaken: _textOrNull(json['actionTaken']),
      );
}

class ModeratorReportPageResult {
  const ModeratorReportPageResult({
    required this.items,
    required this.totalCount,
    required this.page,
    required this.pageSize,
  });

  final List<ModeratorReportListItem> items;
  final int totalCount;
  final int page;
  final int pageSize;

  int get totalPages => totalCount == 0
      ? 1
      : (totalCount / (pageSize <= 0 ? 10 : pageSize)).ceil();

  factory ModeratorReportPageResult.fromJson(Map<String, dynamic> json) =>
      ModeratorReportPageResult(
        items: _mapList(json['items'], ModeratorReportListItem.fromJson),
        totalCount: _asInt(json['totalCount']),
        page: _asInt(json['page'], fallback: 1),
        pageSize: _asInt(json['pageSize'], fallback: 10),
      );
}

class ModeratorReportDetail {
  const ModeratorReportDetail({
    required this.id,
    required this.reporterName,
    required this.reporterEmail,
    required this.reportedEntityId,
    required this.reportedEntityType,
    required this.reason,
    required this.status,
    required this.severity,
    required this.createdAt,
    required this.isDeleted,
    required this.evidenceMedia,
    this.evidence,
    this.evidenceText,
    this.handledByName,
    this.handledAt,
    this.resolution,
    this.actionTaken,
    this.offenderName,
    this.offenderEmail,
    this.offenderStatus,
    this.reportedMessageContent,
    this.careRequestTitle,
    this.escalationReason,
    this.moderatorRecommendation,
    this.managerDecision,
    this.managerDecisionNote,
    this.managerDecidedByName,
    this.managerDecidedAt,
  });

  final String id;
  final String reporterName;
  final String reporterEmail;
  final String reportedEntityId;
  final String reportedEntityType;
  final String reason;
  final int status;
  final int severity;
  final DateTime createdAt;
  final bool isDeleted;
  final List<ReportEvidenceMedia> evidenceMedia;
  final String? evidence;
  final String? evidenceText;
  final String? handledByName;
  final DateTime? handledAt;
  final String? resolution;
  final String? actionTaken;
  final String? offenderName;
  final String? offenderEmail;
  final int? offenderStatus;
  final String? reportedMessageContent;
  final String? careRequestTitle;
  final String? escalationReason;
  final String? moderatorRecommendation;
  final String? managerDecision;
  final String? managerDecisionNote;
  final String? managerDecidedByName;
  final DateTime? managerDecidedAt;

  factory ModeratorReportDetail.fromJson(Map<String, dynamic> json) =>
      ModeratorReportDetail(
        id: json['id']?.toString() ?? '',
        reporterName: json['reporterName']?.toString() ?? '',
        reporterEmail: json['reporterEmail']?.toString() ?? '',
        reportedEntityId: json['reportedEntityId']?.toString() ?? '',
        reportedEntityType: json['reportedEntityType']?.toString() ?? '',
        reason: json['reason']?.toString() ?? '',
        status: _asInt(json['status']),
        severity: _asInt(json['severity']),
        createdAt: _date(json['createdAt']),
        isDeleted: json['isDeleted'] == true,
        evidenceMedia: _mapList(
          json['evidenceMedia'],
          ReportEvidenceMedia.fromJson,
        ),
        evidence: _textOrNull(json['evidence']),
        evidenceText: _textOrNull(json['evidenceText']),
        handledByName: _textOrNull(json['handledByName']),
        handledAt: _nullableDate(json['handledAt']),
        resolution: _textOrNull(json['resolution']),
        actionTaken: _textOrNull(json['actionTaken']),
        offenderName: _textOrNull(json['offenderName']),
        offenderEmail: _textOrNull(json['offenderEmail']),
        offenderStatus: json['offenderStatus'] == null
            ? null
            : _asInt(json['offenderStatus']),
        reportedMessageContent: _textOrNull(json['reportedMessageContent']),
        careRequestTitle: _textOrNull(json['careRequestTitle']),
        escalationReason: _textOrNull(json['escalationReason']),
        moderatorRecommendation: _textOrNull(json['moderatorRecommendation']),
        managerDecision: _textOrNull(json['managerDecision']),
        managerDecisionNote: _textOrNull(json['managerDecisionNote']),
        managerDecidedByName: _textOrNull(json['managerDecidedByName']),
        managerDecidedAt: _nullableDate(json['managerDecidedAt']),
      );
}

class ReportEvidenceMedia {
  const ReportEvidenceMedia({required this.url, required this.contentType});
  final String url;
  final String contentType;

  bool get isImage => contentType.toLowerCase().startsWith('image/');

  factory ReportEvidenceMedia.fromJson(Map<String, dynamic> json) =>
      ReportEvidenceMedia(
        url: json['url']?.toString() ?? '',
        contentType: json['contentType']?.toString() ?? '',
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
