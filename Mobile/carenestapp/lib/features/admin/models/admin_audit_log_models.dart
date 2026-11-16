class AdminAuditLogResult {
  const AdminAuditLogResult({
    required this.items,
    required this.totalCount,
    required this.page,
    required this.pageSize,
  });

  final List<AdminAuditLog> items;
  final int totalCount;
  final int page;
  final int pageSize;
  int get totalPages => totalCount == 0 ? 1 : (totalCount / pageSize).ceil();

  factory AdminAuditLogResult.fromJson(Map<String, dynamic> json) =>
      AdminAuditLogResult(
        items: (json['items'] as List? ?? const [])
            .whereType<Map>()
            .map(
              (item) => AdminAuditLog.fromJson(Map<String, dynamic>.from(item)),
            )
            .toList(),
        totalCount: (json['totalCount'] as num?)?.toInt() ?? 0,
        page: (json['page'] as num?)?.toInt() ?? 1,
        pageSize: (json['pageSize'] as num?)?.toInt() ?? 20,
      );
}

class AdminAuditLog {
  const AdminAuditLog({
    required this.id,
    required this.createdAt,
    required this.actorUserId,
    required this.actorName,
    required this.actorEmail,
    required this.roleGroup,
    required this.action,
    required this.actionLabel,
    required this.entityType,
    required this.entityId,
    required this.summary,
    this.oldValue,
    this.newValue,
  });

  final String id;
  final DateTime? createdAt;
  final String? actorUserId;
  final String actorName;
  final String actorEmail;
  final String roleGroup;
  final String action;
  final String actionLabel;
  final String entityType;
  final String? entityId;
  final String summary;
  final AdminAuditPayload? oldValue;
  final AdminAuditPayload? newValue;

  factory AdminAuditLog.fromJson(Map<String, dynamic> json) => AdminAuditLog(
    id: json['id']?.toString() ?? '',
    createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? ''),
    actorUserId: json['actorUserId']?.toString(),
    actorName: json['actorName']?.toString() ?? '',
    actorEmail: json['actorEmail']?.toString() ?? '',
    roleGroup: json['roleGroup']?.toString() ?? '',
    action: json['action']?.toString() ?? '',
    actionLabel: json['actionLabel']?.toString() ?? '',
    entityType: json['entityType']?.toString() ?? '',
    entityId: json['entityId']?.toString(),
    summary: json['summary']?.toString() ?? '',
    oldValue: json['oldValue'] is Map
        ? AdminAuditPayload.fromJson(
            Map<String, dynamic>.from(json['oldValue'] as Map),
          )
        : null,
    newValue: json['newValue'] is Map
        ? AdminAuditPayload.fromJson(
            Map<String, dynamic>.from(json['newValue'] as Map),
          )
        : null,
  );
}

class AdminAuditPayload {
  const AdminAuditPayload({this.value, required this.isUnavailable});
  final Object? value;
  final bool isUnavailable;
  factory AdminAuditPayload.fromJson(Map<String, dynamic> json) =>
      AdminAuditPayload(
        value: json['value'],
        isUnavailable: json['isUnavailable'] == true,
      );
}

class AdminAuditFilterOptions {
  const AdminAuditFilterOptions({
    required this.roleGroups,
    required this.actions,
    required this.entityTypes,
  });
  final List<String> roleGroups;
  final List<String> actions;
  final List<String> entityTypes;
  factory AdminAuditFilterOptions.fromJson(Map<String, dynamic> json) {
    List<String> values(String key) => (json[key] as List? ?? const [])
        .map((value) => value.toString())
        .toList();
    return AdminAuditFilterOptions(
      roleGroups: values('roleGroups'),
      actions: values('actions'),
      entityTypes: values('entityTypes'),
    );
  }
}
