class CaregiverApplicationHistoryResult {
  const CaregiverApplicationHistoryResult({
    required this.items,
    required this.total,
    required this.page,
    required this.pageSize,
  });

  factory CaregiverApplicationHistoryResult.fromJson(
    Map<String, dynamic> json,
  ) {
    final rawItems = json['items'];
    return CaregiverApplicationHistoryResult(
      items: rawItems is List
          ? rawItems
                .whereType<Map>()
                .map(
                  (item) => CaregiverApplicationHistoryItem.fromJson(
                    Map<String, dynamic>.from(item),
                  ),
                )
                .toList()
          : const [],
      total: _integer(json['total']),
      page: _integer(json['page'], fallback: 1),
      pageSize: _integer(json['pageSize'], fallback: 10),
    );
  }

  final List<CaregiverApplicationHistoryItem> items;
  final int total;
  final int page;
  final int pageSize;

  int get totalPages => total == 0 ? 1 : (total / pageSize).ceil();
}

class CaregiverApplicationHistoryItem {
  const CaregiverApplicationHistoryItem({
    required this.id,
    required this.careRequestId,
    required this.familyUserId,
    required this.careRequestTitle,
    required this.familyName,
    required this.status,
    required this.statusLabel,
    required this.canWithdraw,
    required this.appliedAt,
    this.city,
    this.district,
    this.location,
    this.reviewedAt,
    this.withdrawnAt,
    this.rejectionReason,
  });

  factory CaregiverApplicationHistoryItem.fromJson(Map<String, dynamic> json) =>
      CaregiverApplicationHistoryItem(
        id: _text(json['id']),
        careRequestId: _text(json['careRequestId']),
        familyUserId: _text(json['familyUserId']),
        careRequestTitle: _text(
          json['careRequestTitle'],
          fallback: 'Yêu cầu chăm sóc',
        ),
        familyName: _text(json['familyName'], fallback: 'Gia đình'),
        city: _optionalText(json['city']),
        district: _optionalText(json['district']),
        location: _optionalText(json['location']),
        status: _integer(json['status']),
        statusLabel: _text(json['statusLabel'], fallback: 'Chưa xác định'),
        canWithdraw: json['canWithdraw'] == true,
        appliedAt: DateTime.tryParse(_text(json['appliedAt'])),
        reviewedAt: DateTime.tryParse(_text(json['reviewedAt'])),
        withdrawnAt: DateTime.tryParse(_text(json['withdrawnAt'])),
        rejectionReason: _optionalText(json['rejectionReason']),
      );

  final String id;
  final String careRequestId;
  final String familyUserId;
  final String careRequestTitle;
  final String familyName;
  final String? city;
  final String? district;
  final String? location;
  final int status;
  final String statusLabel;
  final bool canWithdraw;
  final DateTime? appliedAt;
  final DateTime? reviewedAt;
  final DateTime? withdrawnAt;
  final String? rejectionReason;

  String get area => [district, city].whereType<String>().join(', ');

  bool get isApproved => status == 1;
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
