import '../../../core/network/api_client.dart';
import '../models/finance_dashboard_models.dart';

class FinanceDashboardService {
  FinanceDashboardService({ApiClient? client})
    : _client = client ?? ApiClient.shared;

  final ApiClient _client;

  Future<FinanceDashboard> getDashboard({
    required DateTime from,
    required DateTime to,
  }) async {
    final data = await _client.request(
      'GET',
      '/finance/dashboard${_reportQuery(from: from, to: to)}',
    );
    return FinanceDashboard.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<FinanceTransactionPage> getTransactions({
    required DateTime from,
    required DateTime to,
    required int page,
    int? status,
  }) async {
    final query = _reportQuery(from: from, to: to, status: status, page: page);
    final data = await _client.request('GET', '/finance/transactions$query');
    return FinanceTransactionPage.fromJson(
      Map<String, dynamic>.from(data as Map),
    );
  }

  Future<ApiDownload> exportTransactions({
    required DateTime from,
    required DateTime to,
    required String format,
    int? status,
  }) => _client.download(
    '/finance/reports/transactions/export${_reportQuery(from: from, to: to, status: status, format: format)}',
  );

  String _reportQuery({
    required DateTime from,
    required DateTime to,
    int? status,
    int? page,
    String? format,
  }) {
    final parameters = <String, String>{
      'fromDateUtc': from.toUtc().toIso8601String(),
      'toDateUtc': to.toUtc().toIso8601String(),
      if (status != null) 'status': '$status',
      if (page != null) 'page': '$page',
      if (format?.isNotEmpty == true) 'format': format!,
    };
    return '?${Uri(queryParameters: parameters).query}';
  }
}
