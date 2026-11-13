class AdminSystemAnnouncementListPage {
  const AdminSystemAnnouncementListPage({
    required this.items,
    required this.total,
    required this.page,
    required this.pageSize,
  });

  final List<AdminSystemAnnouncement> items;
  final int total;
  final int page;
  final int pageSize;

  int get totalPages => total == 0 ? 1 : (total / pageSize).ceil();

  factory AdminSystemAnnouncementListPage.fromJson(Map<String, dynamic> json) =>
      AdminSystemAnnouncementListPage(
        items: (json['items'] as List? ?? const [])
            .whereType<Map>()
            .map(
              (item) => AdminSystemAnnouncement.fromJson(
                Map<String, dynamic>.from(item),
              ),
            )
            .toList(),
        total: _asInt(json['totalCount']),
        page: _asInt(json['page'], fallback: 1),
        pageSize: _asInt(json['pageSize'], fallback: 20),
      );
}

class AdminSystemAnnouncement {
  const AdminSystemAnnouncement({
    required this.id,
    required this.title,
    required this.contentPreview,
    required this.targetType,
    required this.targetRole,
    required this.isArchived,
    required this.recipientCount,
    required this.readCount,
    required this.unreadCount,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final String contentPreview;
  final String targetType;
  final String? targetRole;
  final bool isArchived;
  final int recipientCount;
  final int readCount;
  final int unreadCount;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  String get audienceLabel => targetType.toLowerCase() == 'role'
      ? _roleLabel(targetRole)
      : 'Tất cả tài khoản đang hoạt động';

  factory AdminSystemAnnouncement.fromJson(Map<String, dynamic> json) =>
      AdminSystemAnnouncement(
        id: json['id']?.toString() ?? '',
        title: json['title']?.toString() ?? '',
        contentPreview: json['contentPreview']?.toString() ?? '',
        targetType: json['targetType']?.toString() ?? 'All',
        targetRole: _optionalText(json['targetRole']),
        isArchived: json['isArchived'] == true,
        recipientCount: _asInt(json['recipientCount']),
        readCount: _asInt(json['readCount']),
        unreadCount: _asInt(json['unreadCount']),
        createdAt: _asDate(json['createdAt']),
        updatedAt: _asDate(json['updatedAt']),
      );
}

class AdminSystemAnnouncementDetail extends AdminSystemAnnouncement {
  const AdminSystemAnnouncementDetail({
    required super.id,
    required super.title,
    required super.targetType,
    required super.targetRole,
    required super.isArchived,
    required super.recipientCount,
    required super.readCount,
    required super.unreadCount,
    required super.createdAt,
    required super.updatedAt,
    required this.content,
    this.createdBy,
    this.updatedBy,
  }) : super(contentPreview: '');

  final String content;
  final String? createdBy;
  final String? updatedBy;

  factory AdminSystemAnnouncementDetail.fromJson(Map<String, dynamic> json) =>
      AdminSystemAnnouncementDetail(
        id: json['id']?.toString() ?? '',
        title: json['title']?.toString() ?? '',
        content: json['content']?.toString() ?? '',
        targetType: json['targetType']?.toString() ?? 'All',
        targetRole: _optionalText(json['targetRole']),
        isArchived: json['isArchived'] == true,
        recipientCount: _asInt(json['recipientCount']),
        readCount: _asInt(json['readCount']),
        unreadCount: _asInt(json['unreadCount']),
        createdAt: _asDate(json['createdAt']),
        updatedAt: _asDate(json['updatedAt']),
        createdBy: _optionalText(json['createdBy']),
        updatedBy: _optionalText(json['updatedBy']),
      );
}

String roleLabel(String? role) => _roleLabel(role);

String _roleLabel(String? role) => switch (role?.toLowerCase()) {
  'family' => 'Gia đình',
  'caregiver' => 'Người chăm sóc',
  'moderator' => 'Kiểm duyệt viên',
  'manager' => 'Quản lý',
  'admin' => 'Quản trị viên',
  'financestaff' => 'Nhân viên tài chính',
  _ => role ?? 'Tất cả tài khoản đang hoạt động',
};

int _asInt(dynamic value, {int fallback = 0}) => value is num
    ? value.toInt()
    : int.tryParse(value?.toString() ?? '') ?? fallback;

String? _optionalText(dynamic value) {
  final valueText = value?.toString().trim();
  return valueText == null || valueText.isEmpty ? null : valueText;
}

DateTime? _asDate(dynamic value) => DateTime.tryParse(value?.toString() ?? '');
