class CareAgreementParty {
  const CareAgreementParty({
    required this.profileId,
    required this.userId,
    required this.fullName,
    this.avatarUrl,
  });

  factory CareAgreementParty.fromJson(Map<String, dynamic> json) =>
      CareAgreementParty(
        profileId: _text(json['profileId']),
        userId: _text(json['userId']),
        fullName: _text(json['fullName'], fallback: 'Người dùng CareNest'),
        avatarUrl: _optionalText(json['avatarUrl']),
      );

  final String profileId;
  final String userId;
  final String fullName;
  final String? avatarUrl;
}

class CareAgreementScheduleSlot {
  const CareAgreementScheduleSlot({
    required this.dayOfWeek,
    required this.dayOfWeekLabel,
    required this.timeSlot,
    required this.timeSlotLabel,
  });

  factory CareAgreementScheduleSlot.fromJson(Map<String, dynamic> json) =>
      CareAgreementScheduleSlot(
        dayOfWeek: _integer(json['dayOfWeek']),
        dayOfWeekLabel: _text(json['dayOfWeekLabel']),
        timeSlot: _integer(json['timeSlot']),
        timeSlotLabel: _text(json['timeSlotLabel']),
      );

  final int dayOfWeek;
  final String dayOfWeekLabel;
  final int timeSlot;
  final String timeSlotLabel;
}

class CareAgreementSummary {
  const CareAgreementSummary({
    required this.id,
    required this.bookingId,
    required this.careRequestTitle,
    required this.counterparty,
    required this.startDate,
    required this.endDate,
    required this.agreedRate,
    required this.rateType,
    required this.status,
    required this.statusLabel,
    required this.bookingStatusLabel,
    required this.lifecycleLabel,
    required this.signedByFamily,
    required this.signedByCaregiver,
    required this.canCurrentUserSign,
    required this.canReviewCaregiver,
    required this.reviewId,
    required this.createdAt,
  });

  factory CareAgreementSummary.fromJson(
    Map<String, dynamic> json, {
    required bool isFamily,
  }) => CareAgreementSummary(
    id: _text(json['id']),
    bookingId: _text(json['bookingId']),
    careRequestTitle: _text(
      json['careRequestTitle'],
      fallback: 'Công việc chăm sóc',
    ),
    counterparty: CareAgreementParty.fromJson(
      _map(json[isFamily ? 'caregiver' : 'family']),
    ),
    startDate: _date(json['startDate']),
    endDate: _date(json['endDate']),
    agreedRate: _decimal(json['agreedRate']),
    rateType: _integer(json['rateType']),
    status: _integer(json['status']),
    statusLabel: _text(json['statusLabel'], fallback: 'Chờ ký'),
    bookingStatusLabel: _text(json['bookingStatusLabel']),
    lifecycleLabel: _text(json['lifecycleLabel']),
    signedByFamily: json['signedByFamily'] == true,
    signedByCaregiver: json['signedByCaregiver'] == true,
    canCurrentUserSign: json['canCurrentUserSign'] == true,
    canReviewCaregiver: json['canReviewCaregiver'] == true,
    reviewId: _optionalText(json['reviewId']),
    createdAt: _dateTime(json['createdAt']),
  );

  final String id;
  final String bookingId;
  final String careRequestTitle;
  final CareAgreementParty counterparty;
  final DateTime? startDate;
  final DateTime? endDate;
  final double? agreedRate;
  final int rateType;
  final int status;
  final String statusLabel;
  final String bookingStatusLabel;
  final String lifecycleLabel;
  final bool signedByFamily;
  final bool signedByCaregiver;
  final bool canCurrentUserSign;
  final bool canReviewCaregiver;
  final String? reviewId;
  final DateTime? createdAt;

  String get rateUnit => switch (rateType) {
    0 => '/giờ',
    1 => '/ngày',
    2 => '/tuần',
    3 => '/tháng',
    _ => '',
  };
}

class CareAgreementPageResult {
  const CareAgreementPageResult({
    required this.items,
    required this.total,
    required this.page,
    required this.pageSize,
  });

  factory CareAgreementPageResult.fromJson(
    Map<String, dynamic> json, {
    required bool isFamily,
  }) {
    final raw = json['items'];
    return CareAgreementPageResult(
      items: raw is List
          ? raw.whereType<Map>().map((item) {
              return CareAgreementSummary.fromJson(
                Map<String, dynamic>.from(item),
                isFamily: isFamily,
              );
            }).toList()
          : const [],
      total: _integer(json['total']),
      page: _integer(json['page'], fallback: 1),
      pageSize: _integer(json['pageSize'], fallback: 10),
    );
  }

  final List<CareAgreementSummary> items;
  final int total;
  final int page;
  final int pageSize;
  int get totalPages => total == 0 ? 1 : (total / pageSize).ceil();
}

class CareAgreementDetail {
  const CareAgreementDetail({
    required this.id,
    required this.bookingId,
    required this.careRequestTitle,
    required this.family,
    required this.caregiver,
    required this.startDate,
    required this.endDate,
    required this.contractDuration,
    required this.agreedRate,
    required this.rateType,
    required this.status,
    required this.statusLabel,
    required this.bookingStatusLabel,
    required this.lifecycleLabel,
    required this.contractContent,
    required this.templateName,
    required this.signedByFamily,
    required this.familySignedAt,
    required this.signedByCaregiver,
    required this.caregiverSignedAt,
    required this.signedAt,
    required this.canCurrentUserSign,
    required this.canReviewCaregiver,
    required this.reviewId,
    required this.canDownloadPdf,
    required this.scheduleSlots,
    required this.createdAt,
  });

  factory CareAgreementDetail.fromJson(Map<String, dynamic> json) =>
      CareAgreementDetail(
        id: _text(json['id']),
        bookingId: _text(json['bookingId']),
        careRequestTitle: _text(
          json['careRequestTitle'],
          fallback: 'Công việc chăm sóc',
        ),
        family: CareAgreementParty.fromJson(_map(json['family'])),
        caregiver: CareAgreementParty.fromJson(_map(json['caregiver'])),
        startDate: _date(json['startDate']),
        endDate: _date(json['endDate']),
        contractDuration: _integerOrNull(json['contractDuration']),
        agreedRate: _decimal(json['agreedRate']),
        rateType: _integer(json['rateType']),
        status: _integer(json['status']),
        statusLabel: _text(json['statusLabel'], fallback: 'Chờ ký'),
        bookingStatusLabel: _text(json['bookingStatusLabel']),
        lifecycleLabel: _text(json['lifecycleLabel']),
        contractContent: _text(json['contractContent']),
        templateName: _optionalText(json['contractTemplateName']),
        signedByFamily: json['signedByFamily'] == true,
        familySignedAt: _dateTime(json['familySignedAt']),
        signedByCaregiver: json['signedByCaregiver'] == true,
        caregiverSignedAt: _dateTime(json['caregiverSignedAt']),
        signedAt: _dateTime(json['signedAt']),
        canCurrentUserSign: json['canCurrentUserSign'] == true,
        canReviewCaregiver: json['canReviewCaregiver'] == true,
        reviewId: _optionalText(json['reviewId']),
        canDownloadPdf: json['canDownloadPdf'] == true,
        scheduleSlots: _list(json['scheduleSlots'])
            .map(CareAgreementScheduleSlot.fromJson)
            .toList(),
        createdAt: _dateTime(json['createdAt']),
      );

  final String id;
  final String bookingId;
  final String careRequestTitle;
  final CareAgreementParty family;
  final CareAgreementParty caregiver;
  final DateTime? startDate;
  final DateTime? endDate;
  final int? contractDuration;
  final double? agreedRate;
  final int rateType;
  final int status;
  final String statusLabel;
  final String bookingStatusLabel;
  final String lifecycleLabel;
  final String contractContent;
  final String? templateName;
  final bool signedByFamily;
  final DateTime? familySignedAt;
  final bool signedByCaregiver;
  final DateTime? caregiverSignedAt;
  final DateTime? signedAt;
  final bool canCurrentUserSign;
  final bool canReviewCaregiver;
  final String? reviewId;
  final bool canDownloadPdf;
  final List<CareAgreementScheduleSlot> scheduleSlots;
  final DateTime? createdAt;

  String get rateUnit => switch (rateType) {
    0 => '/giờ',
    1 => '/ngày',
    2 => '/tuần',
    3 => '/tháng',
    _ => '',
  };
}

String _text(dynamic value, {String fallback = ''}) {
  final text = value?.toString().trim();
  return text == null || text.isEmpty ? fallback : text;
}

String? _optionalText(dynamic value) {
  final text = _text(value);
  return text.isEmpty ? null : text;
}

int _integer(dynamic value, {int fallback = 0}) =>
    value is num ? value.toInt() : int.tryParse(_text(value)) ?? fallback;

int? _integerOrNull(dynamic value) {
  if (value == null) return null;
  return _integer(value);
}

double? _decimal(dynamic value) =>
    value is num ? value.toDouble() : double.tryParse(value?.toString() ?? '');

DateTime? _date(dynamic value) => DateTime.tryParse(_text(value));
DateTime? _dateTime(dynamic value) => DateTime.tryParse(_text(value));

Map<String, dynamic> _map(dynamic value) =>
    value is Map ? Map<String, dynamic>.from(value) : const <String, dynamic>{};

List<Map<String, dynamic>> _list(dynamic value) => value is List
    ? value
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList()
    : const [];
