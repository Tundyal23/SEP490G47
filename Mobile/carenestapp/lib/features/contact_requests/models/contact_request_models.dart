class ContactRequestParty {
  const ContactRequestParty({
    required this.profileId,
    required this.userId,
    required this.fullName,
    this.avatarUrl,
    this.city,
    this.district,
  });

  factory ContactRequestParty.fromJson(Map<String, dynamic> json) =>
      ContactRequestParty(
        profileId: json['profileId']?.toString() ?? '',
        userId: json['userId']?.toString() ?? '',
        fullName: json['fullName']?.toString() ?? 'Người dùng CareNest',
        avatarUrl: _text(json['avatarUrl']),
        city: _text(json['city']),
        district: _text(json['district']),
      );

  final String profileId;
  final String userId;
  final String fullName;
  final String? avatarUrl;
  final String? city;
  final String? district;

  String get location => [
    district,
    city,
  ].whereType<String>().where((part) => part.trim().isNotEmpty).join(', ');
}

class ContactRequestItem {
  const ContactRequestItem({
    required this.id,
    required this.status,
    required this.statusLabel,
    required this.createdAt,
    required this.canCancel,
    required this.canRespond,
    required this.family,
    required this.caregiver,
    this.message,
    this.responseMessage,
    this.respondedAt,
  });

  factory ContactRequestItem.fromJson(Map<String, dynamic> json) =>
      ContactRequestItem(
        id: json['id']?.toString() ?? '',
        status: _int(json['status']),
        statusLabel: json['statusLabel']?.toString() ?? 'Không xác định',
        message: _text(json['message']),
        responseMessage: _text(json['responseMessage']),
        createdAt:
            DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
            DateTime.now(),
        respondedAt: DateTime.tryParse(json['respondedAt']?.toString() ?? ''),
        canCancel: json['canCancel'] == true,
        canRespond: json['canRespond'] == true,
        family: ContactRequestParty.fromJson(_map(json['family'])),
        caregiver: ContactRequestParty.fromJson(_map(json['caregiver'])),
      );

  final String id;
  final int status;
  final String statusLabel;
  final String? message;
  final String? responseMessage;
  final DateTime createdAt;
  final DateTime? respondedAt;
  final bool canCancel;
  final bool canRespond;
  final ContactRequestParty family;
  final ContactRequestParty caregiver;

  bool get isAccepted => status == 1;
}

class ContactRequestPageResult {
  const ContactRequestPageResult({
    required this.items,
    required this.total,
    required this.page,
    required this.pageSize,
  });

  factory ContactRequestPageResult.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    return ContactRequestPageResult(
      items: rawItems is List
          ? rawItems
                .whereType<Map>()
                .map(
                  (item) => ContactRequestItem.fromJson(
                    Map<String, dynamic>.from(item),
                  ),
                )
                .toList(growable: false)
          : const [],
      total: _int(json['total']),
      page: _int(json['page'], fallback: 1),
      pageSize: _int(json['pageSize'], fallback: 20),
    );
  }

  final List<ContactRequestItem> items;
  final int total;
  final int page;
  final int pageSize;
}

Map<String, dynamic> _map(dynamic value) =>
    value is Map ? Map<String, dynamic>.from(value) : const <String, dynamic>{};

String? _text(dynamic value) {
  final text = value?.toString().trim() ?? '';
  return text.isEmpty ? null : text;
}

int _int(dynamic value, {int fallback = 0}) => value is int
    ? value
    : value is num
    ? value.toInt()
    : int.tryParse(value?.toString() ?? '') ?? fallback;
