import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../admin/presentation/widgets/admin_full_width_table.dart';
import '../../moderator/presentation/widgets/moderator_widgets.dart';
import '../data/finance_dashboard_service.dart';
import '../data/finance_plan_service.dart';
import '../data/finance_report_exporter.dart';
import '../models/finance_dashboard_models.dart';
import '../models/finance_plan_models.dart';

class FinanceTransactionsPage extends StatefulWidget {
  const FinanceTransactionsPage({super.key});
  @override
  State<FinanceTransactionsPage> createState() =>
      _FinanceTransactionsPageState();
}

class _FinanceTransactionsPageState extends State<FinanceTransactionsPage> {
  final _service = FinanceDashboardService();
  final _planService = FinancePlanService();
  final _search = TextEditingController();
  late DateTime _from;
  late DateTime _to;
  FinanceSummary? _summary;
  FinanceTransactionPage? _page;
  List<FinancePlan> _plans = const [];
  String? _planId;
  int? _provider;
  int? _status;
  String _appliedSearch = '';
  String? _error;
  bool _loading = true;
  bool _exporting = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _from = DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(const Duration(days: 29));
    _to = DateTime(now.year, now.month, now.day, 23, 59, 59);
    _loadPlans();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _loadPlans() async {
    try {
      final plans = <FinancePlan>[];
      var page = 1;
      while (true) {
        final result = await _planService.getPlans(page: page, pageSize: 100);
        plans.addAll(result.items);
        if (page >= result.totalPages) break;
        page++;
      }
      if (mounted) setState(() => _plans = plans);
    } catch (_) {
      /* The other filters remain available. */
    }
  }

  Future<void> _load({int page = 1}) async {
    final search = _search.text.trim();
    setState(() {
      _loading = true;
      _error = null;
      _appliedSearch = search;
    });
    try {
      final results = await Future.wait<dynamic>([
        _service.getSummary(
          from: _from,
          to: _to,
          status: _status,
          planId: _planId,
          paymentProvider: _provider,
          search: search,
        ),
        _service.getTransactions(
          from: _from,
          to: _to,
          page: page,
          status: _status,
          planId: _planId,
          paymentProvider: _provider,
          search: search,
        ),
      ]);
      if (mounted) {
        setState(() {
          _summary = results[0] as FinanceSummary;
          _page = results[1] as FinanceTransactionPage;
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Không thể tải giao dịch.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _pickPeriod() async {
    final selected = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2024),
      lastDate: DateTime.now(),
      initialDateRange: DateTimeRange(start: _from, end: _to),
    );
    if (selected == null || !mounted) return;
    if (selected.end.difference(selected.start).inDays >= 365) {
      _notice('Khoảng thời gian tối đa là 365 ngày.', error: true);
      return;
    }
    setState(() {
      _from = DateTime(
        selected.start.year,
        selected.start.month,
        selected.start.day,
      );
      _to = DateTime(
        selected.end.year,
        selected.end.month,
        selected.end.day,
        23,
        59,
        59,
      );
    });
    await _load();
  }

  Future<void> _export(String format) async {
    setState(() => _exporting = true);
    try {
      final file = await _service.exportTransactions(
        from: _from,
        to: _to,
        format: format,
        status: _status,
        planId: _planId,
        paymentProvider: _provider,
        search: _appliedSearch,
      );
      final saved = await saveFinanceReport(
        bytes: file.bytes,
        filename: file.filename,
        mimeType: file.mimeType,
      );
      if (mounted && saved) _notice('Đã tải báo cáo ${format.toUpperCase()}.');
    } on ApiException catch (e) {
      if (mounted) _notice(e.message, error: true);
    } catch (_) {
      if (mounted) _notice('Không thể tải báo cáo.', error: true);
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  void _notice(String message, {bool error = false}) =>
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: error
              ? CareNestColors.danger
              : CareNestColors.forest,
        ),
      );

  @override
  Widget build(BuildContext context) {
    if (_loading && _page == null) {
      return const Padding(
        padding: EdgeInsets.only(top: 120),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    final page = _page;
    final summary = _summary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ModeratorPageHeader(
          title: 'Giao dịch &',
          highlight: 'báo cáo',
          subtitle: 'Tra cứu thanh toán và xuất báo cáo theo cùng bộ lọc.',
          actionLabel: 'Làm mới',
          actionIcon: Icons.refresh_rounded,
          onAction: () => _load(page: page?.page ?? 1),
        ),
        const SizedBox(height: 20),
        ModeratorPanel(
          child: Wrap(
            spacing: 12,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 280,
                child: TextField(
                  controller: _search,
                  maxLength: 100,
                  onSubmitted: (_) => _load(),
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    hintText: 'Tên, email hoặc mã cổng thanh toán...',
                  ),
                ),
              ),
              OutlinedButton.icon(
                onPressed: _pickPeriod,
                icon: const Icon(Icons.date_range),
                label: Text('${_date(_from)} – ${_date(_to)}'),
              ),
              SizedBox(
                width: 180,
                child: DropdownButtonFormField<int>(
                  initialValue: _status,
                  decoration: const InputDecoration(labelText: 'Trạng thái'),
                  items: const [
                    DropdownMenuItem(value: null, child: Text('Tất cả')),
                    DropdownMenuItem(value: 1, child: Text('Chờ thanh toán')),
                    DropdownMenuItem(value: 2, child: Text('Thành công')),
                    DropdownMenuItem(value: 3, child: Text('Thất bại')),
                    DropdownMenuItem(value: 5, child: Text('Chờ đối soát')),
                  ],
                  onChanged: (v) {
                    setState(() => _status = v);
                    _load();
                  },
                ),
              ),
              SizedBox(
                width: 180,
                child: DropdownButtonFormField<int>(
                  initialValue: _provider,
                  decoration: const InputDecoration(
                    labelText: 'Cổng thanh toán',
                  ),
                  items: const [
                    DropdownMenuItem(value: null, child: Text('Tất cả')),
                    DropdownMenuItem(value: 0, child: Text('Khác')),
                    DropdownMenuItem(value: 1, child: Text('PayOS')),
                    DropdownMenuItem(value: 2, child: Text('Casso')),
                  ],
                  onChanged: (v) {
                    setState(() => _provider = v);
                    _load();
                  },
                ),
              ),
              SizedBox(
                width: 220,
                child: DropdownButtonFormField<String>(
                  initialValue: _planId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Gói dịch vụ'),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('Tất cả')),
                    ..._plans.map(
                      (plan) => DropdownMenuItem(
                        value: plan.id,
                        child: Text(plan.name, overflow: TextOverflow.ellipsis),
                      ),
                    ),
                  ],
                  onChanged: (v) {
                    setState(() => _planId = v);
                    _load();
                  },
                ),
              ),
              FilledButton.icon(
                onPressed: _loading ? null : () => _load(),
                icon: const Icon(Icons.search),
                label: const Text('Tìm kiếm'),
              ),
              OutlinedButton.icon(
                onPressed: _exporting ? null : () => _export('xlsx'),
                icon: const Icon(Icons.download),
                label: const Text('Excel'),
              ),
              TextButton.icon(
                onPressed: _exporting ? null : () => _export('csv'),
                icon: const Icon(Icons.download_outlined),
                label: const Text('CSV'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: ModeratorErrorPanel(
              message: _error!,
              onRetry: () => _load(page: page?.page ?? 1),
            ),
          ),
        if (summary != null)
          ModeratorPanel(
            child: Wrap(
              spacing: 24,
              runSpacing: 10,
              children: [
                Text(
                  'Doanh thu: ${_money(summary.recognizedRevenue)}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text('Thành công: ${summary.successfulPayments}'),
                Text('Chờ: ${summary.pendingPayments}'),
                Text('Thất bại: ${summary.failedPayments}'),
                Text('Đăng ký mới: ${summary.newSubscriptions}'),
              ],
            ),
          ),
        const SizedBox(height: 18),
        if (page != null)
          ModeratorPanel(
            padding: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.all(18),
                  child: Text(
                    'Giao dịch · ${page.totalCount} kết quả',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const Divider(height: 1),
                if (page.items.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(40),
                    child: Center(child: Text('Không có giao dịch phù hợp.')),
                  )
                else
                  AdminFullWidthTable(
                    table: DataTable(
                      columns: const [
                        DataColumn(label: Text('KHÁCH HÀNG')),
                        DataColumn(label: Text('GÓI')),
                        DataColumn(label: Text('SỐ TIỀN')),
                        DataColumn(label: Text('CỔNG')),
                        DataColumn(label: Text('MÃ CỔNG')),
                        DataColumn(label: Text('TẠO LÚC')),
                        DataColumn(label: Text('HOÀN TẤT')),
                        DataColumn(label: Text('TRẠNG THÁI')),
                      ],
                      rows: page.items
                          .map(
                            (item) => DataRow(
                              cells: [
                                DataCell(
                                  SizedBox(
                                    width: 190,
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          item.userName,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        Text(
                                          item.email,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: CareNestColors.muted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                DataCell(Text(item.planName ?? '—')),
                                DataCell(Text(_money(item.amount))),
                                DataCell(Text(item.providerLabel)),
                                DataCell(
                                  SelectableText(item.gatewayReference ?? '—'),
                                ),
                                DataCell(Text(_dateTime(item.createdAt))),
                                DataCell(Text(_dateTime(item.completedAt))),
                                DataCell(
                                  ModeratorStatusChip(
                                    label: item.statusLabel,
                                    color: item.status == 2
                                        ? CareNestColors.forest
                                        : item.status == 3
                                        ? CareNestColors.danger
                                        : CareNestColors.muted,
                                  ),
                                ),
                              ],
                            ),
                          )
                          .toList(),
                    ),
                  ),
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: ModeratorPagination(
                    page: page.page,
                    totalPages: page.totalPages,
                    onPageChanged: _loading
                        ? (_) {}
                        : (next) => _load(page: next),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  String _date(DateTime? value) => value == null
      ? '—'
      : '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}/${value.year}';
  String _dateTime(DateTime? value) {
    if (value == null) return '—';
    final local = value.toLocal();
    return '${_date(local)} ${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
  }

  String _money(double amount) =>
      '${amount.round().toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (m) => '${m[1]}.')} đ';
}
