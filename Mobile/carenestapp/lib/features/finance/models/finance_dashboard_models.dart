class FinanceDashboard {
  const FinanceDashboard({
    required this.summary,
    required this.revenueTrend,
    required this.recentTransactions,
  });

  final FinanceSummary summary;
  final List<FinanceRevenueTrendPoint> revenueTrend;
  final List<FinanceTransactionItem> recentTransactions;

  factory FinanceDashboard.fromJson(Map<String, dynamic> json) =>
      FinanceDashboard(
        summary: FinanceSummary.fromJson(_map(json['summary'])),
        revenueTrend: _list(
          json['revenueTrend'],
          FinanceRevenueTrendPoint.fromJson,
        ),
        recentTransactions: _list(
          json['recentTransactions'],
          FinanceTransactionItem.fromJson,
        ),
      );
}

class FinanceSummary {
  const FinanceSummary({
    required this.recognizedRevenue,
    required this.successfulPayments,
    required this.pendingPayments,
    required this.failedPayments,
    required this.activeSubscriptions,
    required this.newSubscriptions,
    required this.revenueByPlan,
    required this.revenueByProvider,
  });

  final double recognizedRevenue;
  final int successfulPayments;
  final int pendingPayments;
  final int failedPayments;
  final int activeSubscriptions;
  final int newSubscriptions;
  final List<FinanceRevenueBreakdown> revenueByPlan;
  final List<FinanceRevenueBreakdown> revenueByProvider;

  factory FinanceSummary.fromJson(Map<String, dynamic> json) => FinanceSummary(
    recognizedRevenue: _double(json['recognizedRevenue']),
    successfulPayments: _int(json['successfulPayments']),
    pendingPayments: _int(json['pendingPayments']),
    failedPayments: _int(json['failedPayments']),
    activeSubscriptions: _int(json['activeSubscriptions']),
    newSubscriptions: _int(json['newSubscriptions']),
    revenueByPlan: _list(
      json['revenueByPlan'],
      FinanceRevenueBreakdown.fromJson,
    ),
    revenueByProvider: _list(
      json['revenueByProvider'],
      FinanceRevenueBreakdown.fromJson,
    ),
  );
}

class FinanceRevenueBreakdown {
  const FinanceRevenueBreakdown({
    required this.label,
    required this.revenue,
    required this.paymentCount,
  });

  final String label;
  final double revenue;
  final int paymentCount;

  factory FinanceRevenueBreakdown.fromJson(Map<String, dynamic> json) =>
      FinanceRevenueBreakdown(
        label:
            json['planName']?.toString() ??
            json['provider']?.toString() ??
            'Chưa xác định',
        revenue: _double(json['revenue']),
        paymentCount: _int(json['paymentCount']),
      );
}

class FinanceRevenueTrendPoint {
  const FinanceRevenueTrendPoint({
    required this.date,
    required this.revenue,
    required this.paymentCount,
  });

  final DateTime? date;
  final double revenue;
  final int paymentCount;

  factory FinanceRevenueTrendPoint.fromJson(Map<String, dynamic> json) =>
      FinanceRevenueTrendPoint(
        date: DateTime.tryParse(json['dateUtc']?.toString() ?? ''),
        revenue: _double(json['revenue']),
        paymentCount: _int(json['paymentCount']),
      );
}

class FinanceTransactionPage {
  const FinanceTransactionPage({
    required this.items,
    required this.page,
    required this.pageSize,
    required this.totalCount,
    required this.totalPages,
  });

  final List<FinanceTransactionItem> items;
  final int page;
  final int pageSize;
  final int totalCount;
  final int totalPages;

  factory FinanceTransactionPage.fromJson(Map<String, dynamic> json) =>
      FinanceTransactionPage(
        items: _list(json['items'], FinanceTransactionItem.fromJson),
        page: _int(json['page']),
        pageSize: _int(json['pageSize']),
        totalCount: _int(json['totalCount']),
        totalPages: _int(json['totalPages']),
      );
}

class FinanceTransactionItem {
  const FinanceTransactionItem({
    required this.id,
    required this.userName,
    required this.email,
    required this.planName,
    required this.amount,
    required this.status,
    required this.statusLabel,
    required this.paymentProvider,
    required this.providerLabel,
    required this.gatewayReference,
    required this.createdAt,
    required this.completedAt,
  });

  final String id;
  final String userName;
  final String email;
  final String? planName;
  final double amount;
  final int status;
  final String statusLabel;
  final int paymentProvider;
  final String providerLabel;
  final String? gatewayReference;
  final DateTime? createdAt;
  final DateTime? completedAt;

  factory FinanceTransactionItem.fromJson(Map<String, dynamic> json) =>
      FinanceTransactionItem(
        id: json['id']?.toString() ?? '',
        userName: json['userName']?.toString() ?? 'Chưa xác định',
        email: json['email']?.toString() ?? '',
        planName: json['planName']?.toString(),
        amount: _double(json['amount']),
        status: _int(json['status']),
        statusLabel: json['statusLabel']?.toString() ?? 'Chưa xác định',
        paymentProvider: _int(json['paymentProvider']),
        providerLabel: json['providerLabel']?.toString() ?? 'Chưa xác định',
        gatewayReference: json['gatewayReference']?.toString(),
        createdAt: DateTime.tryParse(json['createdAtUtc']?.toString() ?? ''),
        completedAt: DateTime.tryParse(
          json['completedAtUtc']?.toString() ?? '',
        ),
      );
}

Map<String, dynamic> _map(dynamic value) =>
    value is Map ? Map<String, dynamic>.from(value) : const <String, dynamic>{};

List<T> _list<T>(dynamic value, T Function(Map<String, dynamic>) parse) =>
    value is List
    ? value.whereType<Map>().map((item) => parse(_map(item))).toList()
    : const [];

int _int(dynamic value) => value is num ? value.toInt() : 0;

double _double(dynamic value) => value is num ? value.toDouble() : 0;
