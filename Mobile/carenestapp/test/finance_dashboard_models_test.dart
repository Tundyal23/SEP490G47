import 'package:carenestapp/features/finance/models/finance_dashboard_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses finance dashboard and paged transactions', () {
    final dashboard = FinanceDashboard.fromJson({
      'summary': {
        'recognizedRevenue': 199000,
        'successfulPayments': 2,
        'pendingPayments': 1,
        'failedPayments': 1,
        'activeSubscriptions': 3,
        'newSubscriptions': 2,
        'revenueByPlan': [
          {'planName': 'Care Basic', 'revenue': 99000, 'paymentCount': 1},
        ],
        'revenueByProvider': [
          {'provider': 'PayOS', 'revenue': 199000, 'paymentCount': 2},
        ],
      },
      'revenueTrend': [
        {
          'dateUtc': '2026-11-01T00:00:00Z',
          'revenue': 199000,
          'paymentCount': 2,
        },
      ],
      'recentTransactions': [
        {
          'id': '4b8d3d20-528b-4774-a817-bc01b0b6aec1',
          'userName': 'Nguyen An',
          'email': 'an@carenest.local',
          'planName': 'Care Basic',
          'amount': 99000,
          'status': 2,
          'statusLabel': 'Successful',
          'paymentProvider': 1,
          'providerLabel': 'PayOS',
          'createdAtUtc': '2026-11-01T10:00:00Z',
          'completedAtUtc': '2026-11-01T10:01:00Z',
        },
      ],
    });
    final page = FinanceTransactionPage.fromJson({
      'items': [],
      'page': 2,
      'pageSize': 10,
      'totalCount': 13,
      'totalPages': 2,
    });

    expect(dashboard.summary.recognizedRevenue, 199000);
    expect(dashboard.summary.revenueByPlan.single.label, 'Care Basic');
    expect(dashboard.recentTransactions.single.status, 2);
    expect(page.page, 2);
    expect(page.totalPages, 2);
  });
}
