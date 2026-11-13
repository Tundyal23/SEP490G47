class AdminDashboardStats {
  const AdminDashboardStats({
    required this.accounts,
    required this.masterData,
    required this.announcements,
    required this.audit,
  });

  final AdminAccountOverview accounts;
  final AdminMasterDataOverview masterData;
  final AdminAnnouncementOverview announcements;
  final AdminAuditOverview audit;

  factory AdminDashboardStats.fromJson(Map<String, dynamic> json) =>
      AdminDashboardStats(
        accounts: AdminAccountOverview.fromJson(_map(json['accountOverview'])),
        masterData: AdminMasterDataOverview.fromJson(
          _map(json['masterDataOverview']),
        ),
        announcements: AdminAnnouncementOverview.fromJson(
          _map(json['announcementOverview']),
        ),
        audit: AdminAuditOverview.fromJson(_map(json['auditOverview'])),
      );
}

class AdminAccountOverview {
  const AdminAccountOverview({
    required this.totalUsers,
    required this.activeUsers,
    required this.inactiveUsers,
    required this.pendingUsers,
    required this.bannedUsers,
    required this.newUsersLast7Days,
    required this.families,
    required this.caregivers,
    required this.admins,
    required this.managers,
    required this.moderators,
    required this.financeStaff,
  });

  final int totalUsers;
  final int activeUsers;
  final int inactiveUsers;
  final int pendingUsers;
  final int bannedUsers;
  final int newUsersLast7Days;
  final int families;
  final int caregivers;
  final int admins;
  final int managers;
  final int moderators;
  final int financeStaff;

  factory AdminAccountOverview.fromJson(Map<String, dynamic> json) =>
      AdminAccountOverview(
        totalUsers: _int(json['totalUsers']),
        activeUsers: _int(json['activeUsers']),
        inactiveUsers: _int(json['inactiveUsers']),
        pendingUsers: _int(json['pendingUsers']),
        bannedUsers: _int(json['bannedUsers']),
        newUsersLast7Days: _int(json['newUsersLast7Days']),
        families: _int(json['families']),
        caregivers: _int(json['caregivers']),
        admins: _int(json['admins']),
        managers: _int(json['managers']),
        moderators: _int(json['moderators']),
        financeStaff: _int(json['financeStaff']),
      );
}

class AdminMasterDataOverview {
  const AdminMasterDataOverview({
    required this.totalSkills,
    required this.activeSkills,
    required this.inactiveSkills,
    required this.totalContractTemplates,
    required this.activeContractTemplates,
    required this.inactiveContractTemplates,
  });

  final int totalSkills;
  final int activeSkills;
  final int inactiveSkills;
  final int totalContractTemplates;
  final int activeContractTemplates;
  final int inactiveContractTemplates;

  factory AdminMasterDataOverview.fromJson(Map<String, dynamic> json) =>
      AdminMasterDataOverview(
        totalSkills: _int(json['totalSkills']),
        activeSkills: _int(json['activeSkills']),
        inactiveSkills: _int(json['inactiveSkills']),
        totalContractTemplates: _int(json['totalContractTemplates']),
        activeContractTemplates: _int(json['activeContractTemplates']),
        inactiveContractTemplates: _int(json['inactiveContractTemplates']),
      );
}

class AdminAnnouncementOverview {
  const AdminAnnouncementOverview({
    required this.activeAnnouncements,
    required this.archivedAnnouncements,
    required this.createdLast7Days,
  });

  final int activeAnnouncements;
  final int archivedAnnouncements;
  final int createdLast7Days;

  factory AdminAnnouncementOverview.fromJson(Map<String, dynamic> json) =>
      AdminAnnouncementOverview(
        activeAnnouncements: _int(json['activeAnnouncements']),
        archivedAnnouncements: _int(json['archivedAnnouncements']),
        createdLast7Days: _int(json['createdLast7Days']),
      );
}

class AdminAuditOverview {
  const AdminAuditOverview({
    required this.activitiesLast24Hours,
    required this.activitiesLast7Days,
    required this.recentActivities,
  });

  final int activitiesLast24Hours;
  final int activitiesLast7Days;
  final List<AdminAuditActivity> recentActivities;

  factory AdminAuditOverview.fromJson(Map<String, dynamic> json) =>
      AdminAuditOverview(
        activitiesLast24Hours: _int(json['activitiesLast24Hours']),
        activitiesLast7Days: _int(json['activitiesLast7Days']),
        recentActivities: _list(
          json['recentActivities'],
          AdminAuditActivity.fromJson,
        ),
      );
}

class AdminAuditActivity {
  const AdminAuditActivity({
    required this.action,
    required this.entityType,
    required this.actorName,
    required this.createdAt,
  });

  final String action;
  final String? entityType;
  final String? actorName;
  final DateTime? createdAt;

  factory AdminAuditActivity.fromJson(Map<String, dynamic> json) =>
      AdminAuditActivity(
        action: json['action']?.toString() ?? '',
        entityType: json['entityType']?.toString(),
        actorName: json['actorName']?.toString(),
        createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? ''),
      );
}

Map<String, dynamic> _map(dynamic value) =>
    value is Map ? Map<String, dynamic>.from(value) : const <String, dynamic>{};

List<T> _list<T>(dynamic value, T Function(Map<String, dynamic>) parse) =>
    value is List
    ? value.whereType<Map>().map((item) => parse(_map(item))).toList()
    : const [];

int _int(dynamic value) => value is num ? value.toInt() : 0;
