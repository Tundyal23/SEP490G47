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
    String? search,
    String? planId,
    int? paymentProvider,
  }) async {
    final query = _reportQuery(
      from: from,
      to: to,
      status: status,
      page: page,
      search: search,
      planId: planId,
      paymentProvider: paymentProvider,
    );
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
    String? planId,
    int? paymentProvider,
    String? search,
  }) => _client.download(
    '/finance/reports/transactions/export${_reportQuery(from: from, to: to, status: status, format: format, planId: planId, paymentProvider: paymentProvider, search: search)}',
  );

  Future<FinanceSummary> getSummary({
    required DateTime from,
    required DateTime to,
    int? status,
    String? planId,
    int? paymentProvider,
    String? search,
  }) async {
    final data = await _client.request(
      'GET',
      '/finance/reports/summary${_reportQuery(from: from, to: to, status: status, planId: planId, paymentProvider: paymentProvider, search: search)}',
    );
    return FinanceSummary.fromJson(Map<String, dynamic>.from(data as Map));
  }

  String _reportQuery({
    required DateTime from,
    required DateTime to,
    int? status,
    int? page,
    String? format,
    String? search,
    String? planId,
    int? paymentProvider,
  }) {
    final parameters = <String, String>{
      'fromDateUtc': from.toUtc().toIso8601String(),
      'toDateUtc': to.toUtc().toIso8601String(),
      if (status != null) 'status': '$status',
      if (page != null) 'page': '$page',
      if (format?.isNotEmpty == true) 'format': format!,
      if (search?.trim().isNotEmpty == true) 'search': search!.trim(),
      if (planId?.isNotEmpty == true) 'planId': planId!,
      if (paymentProvider != null) 'paymentProvider': '$paymentProvider',
    };
    return '?${Uri(queryParameters: parameters).query}';
  }
}
