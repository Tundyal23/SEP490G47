class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    required this.content,
    required this.type,
    required this.typeLabel,
    required this.isRead,
    required this.createdAt,
    this.senderLabel,
    this.relatedEntityId,
    this.relatedEntityType,
    this.actionUrl,
    this.readAt,
  });

  factory AppNotification.fromJson(Map<String, dynamic> json) =>
      AppNotification(
        id: _text(json['id']),
        title: _text(json['title']),
        content: _text(json['content']),
        type: _integer(json['type']),
        typeLabel: _text(json['typeLabel']),
        isRead: json['isRead'] == true,
        senderLabel: _optionalText(json['senderLabel']),
        relatedEntityId: _optionalText(json['relatedEntityId']),
        relatedEntityType: _optionalText(json['relatedEntityType']),
        actionUrl: _optionalText(json['actionUrl']),
        createdAt: _date(json['createdAt']) ?? DateTime.now(),
        readAt: _date(json['readAt']),
      );

  final String id;
  final String title;
  final String content;
  final int type;
  final String typeLabel;
  final bool isRead;
  final String? senderLabel;
  final String? relatedEntityId;
  final String? relatedEntityType;
  final String? actionUrl;
  final DateTime createdAt;
  final DateTime? readAt;

  AppNotification copyWith({bool? isRead, DateTime? readAt}) => AppNotification(
    id: id,
    title: title,
    content: content,
    type: type,
    typeLabel: typeLabel,
    isRead: isRead ?? this.isRead,
    senderLabel: senderLabel,
    relatedEntityId: relatedEntityId,
    relatedEntityType: relatedEntityType,
    actionUrl: actionUrl,
    createdAt: createdAt,
    readAt: readAt ?? this.readAt,
  );
}

String _text(dynamic value) => value?.toString() ?? '';

String? _optionalText(dynamic value) {
  final text = value?.toString().trim();
  return text == null || text.isEmpty ? null : text;
}

int _integer(dynamic value) =>
    value is num ? value.toInt() : int.tryParse('$value') ?? 0;

DateTime? _date(dynamic value) {
  final text = _optionalText(value);
  return text == null ? null : DateTime.tryParse(text)?.toLocal();
}
