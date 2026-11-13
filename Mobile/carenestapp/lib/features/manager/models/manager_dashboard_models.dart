class ManagerDashboardStats {
  const ManagerDashboardStats({
    required this.careOperations,
    required this.contracts,
    required this.seriousReports,
    required this.activities,
  });

  final ManagerCareOperations careOperations;
  final ManagerContractOverview contracts;
  final ManagerSeriousReportOverview seriousReports;
  final ManagerActivityOverview activities;

  factory ManagerDashboardStats.fromJson(Map<String, dynamic> json) =>
      ManagerDashboardStats(
        careOperations: ManagerCareOperations.fromJson(
          _map(json['careOperations']),
        ),
        contracts: ManagerContractOverview.fromJson(
          _map(json['contractOverview']),
        ),
        seriousReports: ManagerSeriousReportOverview.fromJson(
          _map(json['seriousReportOverview']),
        ),
        activities: ManagerActivityOverview.fromJson(
          _map(json['activityOverview']),
        ),
      );
}

class ManagerCareOperations {
  const ManagerCareOperations({
    required this.totalCareRequests,
    required this.pendingModerationCareRequests,
    required this.publicCareRequests,
    required this.hiddenCareRequests,
    required this.expiredCareRequests,
    required this.rejectedCareRequests,
    required this.totalApplications,
    required this.pendingApplications,
    required this.approvedApplications,
    required this.rejectedApplications,
    required this.withdrawnApplications,
    required this.totalBookings,
    required this.confirmedBookings,
    required this.upcomingBookings,
    required this.activeBookings,
  });

  final int totalCareRequests;
  final int pendingModerationCareRequests;
  final int publicCareRequests;
  final int hiddenCareRequests;
  final int expiredCareRequests;
  final int rejectedCareRequests;
  final int totalApplications;
  final int pendingApplications;
  final int approvedApplications;
  final int rejectedApplications;
  final int withdrawnApplications;
  final int totalBookings;
  final int confirmedBookings;
  final int upcomingBookings;
  final int activeBookings;

  factory ManagerCareOperations.fromJson(Map<String, dynamic> json) =>
      ManagerCareOperations(
        totalCareRequests: _int(json['totalCareRequests']),
        pendingModerationCareRequests: _int(
          json['pendingModerationCareRequests'],
        ),
        publicCareRequests: _int(json['publicCareRequests']),
        hiddenCareRequests: _int(json['hiddenCareRequests']),
        expiredCareRequests: _int(json['expiredCareRequests']),
        rejectedCareRequests: _int(json['rejectedCareRequests']),
        totalApplications: _int(json['totalApplications']),
        pendingApplications: _int(json['pendingApplications']),
        approvedApplications: _int(json['approvedApplications']),
        rejectedApplications: _int(json['rejectedApplications']),
        withdrawnApplications: _int(json['withdrawnApplications']),
        totalBookings: _int(json['totalBookings']),
        confirmedBookings: _int(json['confirmedBookings']),
        upcomingBookings: _int(json['upcomingBookings']),
        activeBookings: _int(json['activeBookings']),
      );
}

class ManagerContractOverview {
  const ManagerContractOverview({
    required this.totalContracts,
    required this.fullySignedContracts,
    required this.pendingSignatureContracts,
    required this.activeContracts,
    required this.completedContracts,
  });

  final int totalContracts;
  final int fullySignedContracts;
  final int pendingSignatureContracts;
  final int activeContracts;
  final int completedContracts;

  factory ManagerContractOverview.fromJson(Map<String, dynamic> json) =>
      ManagerContractOverview(
        totalContracts: _int(json['totalContracts']),
        fullySignedContracts: _int(json['fullySignedContracts']),
        pendingSignatureContracts: _int(json['pendingSignatureContracts']),
        activeContracts: _int(json['activeContracts']),
        completedContracts: _int(json['completedContracts']),
      );
}

class ManagerSeriousReportOverview {
  const ManagerSeriousReportOverview({required this.pendingManagerDecisions});

  final int pendingManagerDecisions;

  factory ManagerSeriousReportOverview.fromJson(Map<String, dynamic> json) =>
      ManagerSeriousReportOverview(
        pendingManagerDecisions: _int(json['pendingManagerDecisions']),
      );
}

class ManagerActivityOverview {
  const ManagerActivityOverview({
    required this.activitiesLast24Hours,
    required this.activitiesLast7Days,
    required this.recentActivities,
  });

  final int activitiesLast24Hours;
  final int activitiesLast7Days;
  final List<ManagerRecentActivity> recentActivities;

  factory ManagerActivityOverview.fromJson(Map<String, dynamic> json) =>
      ManagerActivityOverview(
        activitiesLast24Hours: _int(json['activitiesLast24Hours']),
        activitiesLast7Days: _int(json['activitiesLast7Days']),
        recentActivities: _list(
          json['recentActivities'],
          ManagerRecentActivity.fromJson,
        ),
      );
}

class ManagerRecentActivity {
  const ManagerRecentActivity({
    required this.action,
    required this.entityType,
    required this.actorName,
    required this.createdAt,
  });

  final String action;
  final String? entityType;
  final String? actorName;
  final DateTime? createdAt;

  factory ManagerRecentActivity.fromJson(Map<String, dynamic> json) =>
      ManagerRecentActivity(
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
