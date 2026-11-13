enum ModeratorDashboardPeriod { last7Days, last30Days, last12Months }

class ModeratorDashboardStats {
  const ModeratorDashboardStats({
    required this.users,
    required this.platformHealth,
    required this.queue,
    required this.results,
    required this.userGrowth,
  });

  final ModeratorDashboardUserStats users;
  final ModeratorDashboardPlatformHealth platformHealth;
  final ModeratorDashboardQueue queue;
  final ModeratorDashboardResults results;
  final ModeratorDashboardUserGrowth userGrowth;

  factory ModeratorDashboardStats.fromJson(Map<String, dynamic> json) =>
      ModeratorDashboardStats(
        users: ModeratorDashboardUserStats.fromJson(_map(json['userStats'])),
        platformHealth: ModeratorDashboardPlatformHealth.fromJson(
          _map(json['platformHealth']),
        ),
        queue: ModeratorDashboardQueue.fromJson(_map(json['moderationQueue'])),
        results: ModeratorDashboardResults.fromJson(
          _map(json['moderationResults']),
        ),
        userGrowth: ModeratorDashboardUserGrowth.fromJson(
          _map(json['userGrowth']),
        ),
      );
}

class ModeratorDashboardUserStats {
  const ModeratorDashboardUserStats({
    required this.totalUsers,
    required this.totalFamilies,
    required this.totalCaregivers,
    required this.activeUsers,
  });

  final int totalUsers;
  final int totalFamilies;
  final int totalCaregivers;
  final int activeUsers;

  factory ModeratorDashboardUserStats.fromJson(Map<String, dynamic> json) =>
      ModeratorDashboardUserStats(
        totalUsers: _asInt(json['totalUsers']),
        totalFamilies: _asInt(json['totalFamilies']),
        totalCaregivers: _asInt(json['totalCaregivers']),
        activeUsers: _asInt(json['activeUsers']),
      );
}

class ModeratorDashboardPlatformHealth {
  const ModeratorDashboardPlatformHealth({
    required this.activeCareRequests,
    required this.totalContracts,
  });

  final int activeCareRequests;
  final int totalContracts;

  factory ModeratorDashboardPlatformHealth.fromJson(
    Map<String, dynamic> json,
  ) => ModeratorDashboardPlatformHealth(
    activeCareRequests: _asInt(json['activeCareRequest']),
    totalContracts: _asInt(json['totalContracts']),
  );
}

class ModeratorDashboardQueue {
  const ModeratorDashboardQueue({
    required this.pendingVerifications,
    required this.pendingCareRequests,
    required this.pendingReports,
    required this.last7Days,
    required this.last30Days,
    required this.last12Months,
  });

  final int pendingVerifications;
  final int pendingCareRequests;
  final int pendingReports;
  final List<ModeratorDashboardQueuePoint> last7Days;
  final List<ModeratorDashboardQueuePoint> last30Days;
  final List<ModeratorDashboardQueuePoint> last12Months;

  List<ModeratorDashboardQueuePoint> forPeriod(
    ModeratorDashboardPeriod period,
  ) => switch (period) {
    ModeratorDashboardPeriod.last7Days => last7Days,
    ModeratorDashboardPeriod.last30Days => last30Days,
    ModeratorDashboardPeriod.last12Months => last12Months,
  };

  factory ModeratorDashboardQueue.fromJson(Map<String, dynamic> json) =>
      ModeratorDashboardQueue(
        pendingVerifications: _asInt(json['pendingVerifications']),
        pendingCareRequests: _asInt(json['pendingCareRequests']),
        pendingReports: _asInt(json['pendingReports']),
        last7Days: _mapList(
          json['last7Days'] is Map ? _map(json['last7Days'])['timeline'] : null,
          ModeratorDashboardQueuePoint.fromJson,
        ),
        last30Days: _mapList(
          json['last30Days'] is Map
              ? _map(json['last30Days'])['timeline']
              : null,
          ModeratorDashboardQueuePoint.fromJson,
        ),
        last12Months: _mapList(
          json['last12Months'] is Map
              ? _map(json['last12Months'])['timeline']
              : null,
          ModeratorDashboardQueuePoint.fromJson,
        ),
      );
}

class ModeratorDashboardQueuePoint {
  const ModeratorDashboardQueuePoint({
    required this.label,
    required this.pendingVerifications,
    required this.pendingCareRequests,
    required this.pendingReports,
  });

  final String label;
  final int pendingVerifications;
  final int pendingCareRequests;
  final int pendingReports;

  factory ModeratorDashboardQueuePoint.fromJson(Map<String, dynamic> json) =>
      ModeratorDashboardQueuePoint(
        label: json['label']?.toString() ?? '',
        pendingVerifications: _asInt(json['pendingVerifications']),
        pendingCareRequests: _asInt(json['pendingCareRequests']),
        pendingReports: _asInt(json['pendingReports']),
      );
}

class ModeratorDashboardResults {
  const ModeratorDashboardResults({
    required this.last7Days,
    required this.last30Days,
    required this.last12Months,
  });

  final List<ModeratorDashboardResultPoint> last7Days;
  final List<ModeratorDashboardResultPoint> last30Days;
  final List<ModeratorDashboardResultPoint> last12Months;

  List<ModeratorDashboardResultPoint> forPeriod(
    ModeratorDashboardPeriod period,
  ) => switch (period) {
    ModeratorDashboardPeriod.last7Days => last7Days,
    ModeratorDashboardPeriod.last30Days => last30Days,
    ModeratorDashboardPeriod.last12Months => last12Months,
  };

  factory ModeratorDashboardResults.fromJson(Map<String, dynamic> json) =>
      ModeratorDashboardResults(
        last7Days: _mapList(
          json['last7Days'],
          ModeratorDashboardResultPoint.fromJson,
        ),
        last30Days: _mapList(
          json['last30Days'],
          ModeratorDashboardResultPoint.fromJson,
        ),
        last12Months: _mapList(
          json['last12Months'],
          ModeratorDashboardResultPoint.fromJson,
        ),
      );
}

class ModeratorDashboardResultPoint {
  const ModeratorDashboardResultPoint({
    required this.label,
    required this.approved,
    required this.rejected,
  });

  final String label;
  final int approved;
  final int rejected;

  factory ModeratorDashboardResultPoint.fromJson(Map<String, dynamic> json) =>
      ModeratorDashboardResultPoint(
        label: json['label']?.toString() ?? '',
        approved:
            _asInt(json['verificationApproved']) + _asInt(json['careApproved']),
        rejected:
            _asInt(json['verificationRejected']) + _asInt(json['careRejected']),
      );
}

class ModeratorDashboardUserGrowth {
  const ModeratorDashboardUserGrowth({
    required this.last7Days,
    required this.last30Days,
    required this.last12Months,
  });

  final List<ModeratorDashboardUserGrowthPoint> last7Days;
  final List<ModeratorDashboardUserGrowthPoint> last30Days;
  final List<ModeratorDashboardUserGrowthPoint> last12Months;

  List<ModeratorDashboardUserGrowthPoint> forPeriod(
    ModeratorDashboardPeriod period,
  ) => switch (period) {
    ModeratorDashboardPeriod.last7Days => last7Days,
    ModeratorDashboardPeriod.last30Days => last30Days,
    ModeratorDashboardPeriod.last12Months => last12Months,
  };

  factory ModeratorDashboardUserGrowth.fromJson(Map<String, dynamic> json) =>
      ModeratorDashboardUserGrowth(
        last7Days: _mapList(
          json['last7Days'],
          ModeratorDashboardUserGrowthPoint.fromJson,
        ),
        last30Days: _mapList(
          json['last30Days'],
          ModeratorDashboardUserGrowthPoint.fromJson,
        ),
        last12Months: _mapList(
          json['last12Months'],
          ModeratorDashboardUserGrowthPoint.fromJson,
        ),
      );
}

class ModeratorDashboardUserGrowthPoint {
  const ModeratorDashboardUserGrowthPoint({
    required this.label,
    required this.newUsers,
  });

  final String label;
  final int newUsers;

  factory ModeratorDashboardUserGrowthPoint.fromJson(
    Map<String, dynamic> json,
  ) => ModeratorDashboardUserGrowthPoint(
    label: json['label']?.toString() ?? '',
    newUsers: _asInt(json['newUsers']),
  );
}

int _asInt(dynamic value) => value is int ? value : int.tryParse('$value') ?? 0;

Map<String, dynamic> _map(dynamic value) =>
    value is Map ? Map<String, dynamic>.from(value) : const <String, dynamic>{};

List<T> _mapList<T>(dynamic value, T Function(Map<String, dynamic>) parser) =>
    value is List
    ? value.whereType<Map>().map((item) => parser(_map(item))).toList()
    : const [];
