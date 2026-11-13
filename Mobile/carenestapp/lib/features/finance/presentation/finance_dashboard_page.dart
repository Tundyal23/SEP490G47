import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../moderator/presentation/widgets/moderator_widgets.dart';
import '../data/finance_dashboard_service.dart';
import '../data/finance_report_exporter.dart';
import '../models/finance_dashboard_models.dart';

class FinanceDashboardPage extends StatefulWidget {
  const FinanceDashboardPage({super.key});

  @override
  State<FinanceDashboardPage> createState() => _FinanceDashboardPageState();
}

class _FinanceDashboardPageState extends State<FinanceDashboardPage> {
  final _service = FinanceDashboardService();
  late DateTime _from;
  late DateTime _to;
  FinanceDashboard? _dashboard;
  FinanceTransactionPage? _transactions;
  int? _status;
  String? _error;
  var _loading = true;
  var _exporting = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _to = DateTime(now.year, now.month, now.day, 23, 59, 59);
    _from = DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(const Duration(days: 29));
    _load();
  }

  Future<void> _load({int page = 1}) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait<dynamic>([
        _service.getDashboard(from: _from, to: _to),
        _service.getTransactions(
          from: _from,
          to: _to,
          page: page,
          status: _status,
        ),
      ]);
      if (!mounted) return;
      setState(() {
        _dashboard = results[0] as FinanceDashboard;
        _transactions = results[1] as FinanceTransactionPage;
      });
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'Không thể tải dữ liệu tài chính. Vui lòng thử lại.',
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _selectPeriod() async {
    final selected = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2024),
      lastDate: DateTime.now(),
      initialDateRange: DateTimeRange(start: _from, end: _to),
    );
    if (selected == null || !mounted) {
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

  Future<void> _selectQuickPeriod(int days) async {
    final now = DateTime.now();
    setState(() {
      _to = DateTime(now.year, now.month, now.day, 23, 59, 59);
      _from = DateTime(
        now.year,
        now.month,
        now.day,
      ).subtract(Duration(days: days - 1));
    });
    await _load();
  }

  Future<void> _export(String format) async {
    setState(() => _exporting = true);
    try {
      final download = await _service.exportTransactions(
        from: _from,
        to: _to,
        status: _status,
        format: format,
      );
      final saved = await saveFinanceReport(
        bytes: download.bytes,
        filename: download.filename,
        mimeType: download.mimeType,
      );
      if (mounted && saved) {
        _showMessage('Đã lưu báo cáo ${format.toUpperCase()}.');
      }
    } on ApiException catch (error) {
      if (mounted) {
        _showMessage(error.message, error: true);
      }
    } catch (_) {
      if (mounted) {
        _showMessage('Không thể xuất báo cáo. Vui lòng thử lại.', error: true);
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  void _showMessage(String message, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error ? CareNestColors.danger : CareNestColors.forest,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading && _dashboard == null) {
      return const Padding(
        padding: EdgeInsets.only(top: 150),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_error != null && _dashboard == null) {
      return ModeratorErrorPanel(message: _error!, onRetry: _load);
    }

    final dashboard = _dashboard!;
    final summary = dashboard.summary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ModeratorPageHeader(
          title: 'Bảng',
          highlight: 'tài chính',
          subtitle:
              'Theo dõi thanh toán, doanh thu và hiệu lực các gói dịch vụ.',
          actionLabel: _loading ? 'Đang làm mới' : 'Làm mới',
          actionIcon: Icons.refresh_rounded,
          onAction: _loading ? () {} : _load,
        ),
        const SizedBox(height: 22),
        _FilterPanel(
          from: _from,
          to: _to,
          selectedStatus: _status,
          loading: _loading,
          exporting: _exporting,
          onQuickPeriod: _selectQuickPeriod,
          onPeriod: _selectPeriod,
          onStatusChanged: (value) async {
            setState(() => _status = value);
            await _load();
          },
          onExport: _export,
        ),
        const SizedBox(height: 25),
        const _SectionHeading(
          title: 'Tổng quan thanh toán',
          subtitle: 'Các chỉ số được tính theo khoảng thời gian đã chọn.',
        ),
        const SizedBox(height: 12),
        _MetricGrid(
          children: [
            _MetricCard(
              icon: Icons.account_balance_wallet_outlined,
              label: 'Doanh thu đã ghi nhận',
              value: formatVnd(summary.recognizedRevenue),
              color: const Color(0xFFE77B43),
            ),
            _MetricCard(
              icon: Icons.check_circle_outline_rounded,
              label: 'Thanh toán thành công',
              value: '${summary.successfulPayments}',
              color: const Color(0xFF177764),
            ),
            _MetricCard(
              icon: Icons.hourglass_top_rounded,
              label: 'Đang chờ / đối soát',
              value: '${summary.pendingPayments}',
              color: const Color(0xFF357FAF),
            ),
            _MetricCard(
              icon: Icons.error_outline_rounded,
              label: 'Thanh toán thất bại',
              value: '${summary.failedPayments}',
              color: const Color(0xFFC83D4D),
            ),
          ],
        ),
        const SizedBox(height: 24),
        _RevenueTrendPanel(points: dashboard.revenueTrend),
        const SizedBox(height: 18),
        LayoutBuilder(
          builder: (context, constraints) {
            final byPlan = _BreakdownPanel(
              title: 'Doanh thu theo gói',
              subtitle: 'Các gói có giao dịch hoàn tất trong kỳ.',
              emptyMessage: 'Chưa có doanh thu theo gói trong kỳ này.',
              items: summary.revenueByPlan,
              color: const Color(0xFF177764),
            );
            final byProvider = _BreakdownPanel(
              title: 'Theo cổng thanh toán',
              subtitle: 'Phân bổ doanh thu theo nhà cung cấp.',
              emptyMessage: 'Chưa có dữ liệu cổng thanh toán trong kỳ này.',
              items: summary.revenueByProvider,
              color: const Color(0xFF357FAF),
            );
            if (constraints.maxWidth < 880) {
              return Column(
                children: [byPlan, const SizedBox(height: 18), byProvider],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: byPlan),
                const SizedBox(width: 18),
                Expanded(child: byProvider),
              ],
            );
          },
        ),
        const SizedBox(height: 24),
        _TransactionsPanel(
          transactions: _transactions,
          loading: _loading,
          onPageChanged: (page) => _load(page: page),
        ),
        if (_error != null) ...[
          const SizedBox(height: 14),
          Text(_error!, style: const TextStyle(color: CareNestColors.danger)),
        ],
      ],
    );
  }
}

class _FilterPanel extends StatelessWidget {
  const _FilterPanel({
    required this.from,
    required this.to,
    required this.selectedStatus,
    required this.loading,
    required this.exporting,
    required this.onQuickPeriod,
    required this.onPeriod,
    required this.onStatusChanged,
    required this.onExport,
  });

  final DateTime from;
  final DateTime to;
  final int? selectedStatus;
  final bool loading;
  final bool exporting;
  final ValueChanged<int> onQuickPeriod;
  final VoidCallback onPeriod;
  final ValueChanged<int?> onStatusChanged;
  final ValueChanged<String> onExport;

  @override
  Widget build(BuildContext context) => ModeratorPanel(
    padding: const EdgeInsets.all(16),
    child: Wrap(
      spacing: 12,
      runSpacing: 12,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        ChoiceChip(
          label: const Text('7 ngày'),
          selected: _sameDays(from, to, 7),
          onSelected: loading ? null : (_) => onQuickPeriod(7),
        ),
        ChoiceChip(
          label: const Text('30 ngày'),
          selected: _sameDays(from, to, 30),
          onSelected: loading ? null : (_) => onQuickPeriod(30),
        ),
        OutlinedButton.icon(
          onPressed: loading ? null : onPeriod,
          icon: const Icon(Icons.date_range_outlined, size: 18),
          label: Text('${formatDate(from)} - ${formatDate(to)}'),
        ),
        SizedBox(
          width: 210,
          child: DropdownButtonFormField<int?>(
            initialValue: selectedStatus,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Trạng thái giao dịch',
              prefixIcon: Icon(Icons.filter_alt_outlined),
            ),
            items: const [
              DropdownMenuItem(value: null, child: Text('Tất cả trạng thái')),
              DropdownMenuItem(value: 1, child: Text('Chờ thanh toán')),
              DropdownMenuItem(value: 2, child: Text('Hoàn tất')),
              DropdownMenuItem(value: 3, child: Text('Thất bại')),
              DropdownMenuItem(value: 5, child: Text('Chờ đối soát')),
            ],
            onChanged: loading ? null : onStatusChanged,
          ),
        ),
        const SizedBox(width: 2),
        OutlinedButton.icon(
          onPressed: exporting ? null : () => onExport('xlsx'),
          icon: exporting
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.file_download_outlined, size: 18),
          label: const Text('Xuất Excel'),
        ),
        TextButton.icon(
          onPressed: exporting ? null : () => onExport('csv'),
          icon: const Icon(Icons.download_outlined, size: 18),
          label: const Text('CSV'),
        ),
      ],
    ),
  );
}

class _MetricGrid extends StatelessWidget {
  const _MetricGrid({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final columns = constraints.maxWidth >= 1150
          ? 4
          : constraints.maxWidth >= 690
          ? 2
          : 1;
      final width = (constraints.maxWidth - (columns - 1) * 12) / columns;
      return Wrap(
        spacing: 12,
        runSpacing: 12,
        children: children
            .map((child) => SizedBox(width: width, child: child))
            .toList(),
      );
    },
  );
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) => ModeratorPanel(
    padding: const EdgeInsets.all(18),
    child: SizedBox(
      height: 92,
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: color.withValues(alpha: .12),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, color: color),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: CareNestColors.muted,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _RevenueTrendPanel extends StatelessWidget {
  const _RevenueTrendPanel({required this.points});
  final List<FinanceRevenueTrendPoint> points;

  @override
  Widget build(BuildContext context) {
    final max = points.fold<double>(
      0,
      (value, item) => item.revenue > value ? item.revenue : value,
    );
    return ModeratorPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _PanelTitle(
            title: 'Xu hướng doanh thu',
            subtitle: 'Doanh thu thanh toán hoàn tất theo ngày.',
          ),
          const SizedBox(height: 22),
          SizedBox(
            height: 176,
            child: points.isEmpty
                ? const Center(
                    child: Text(
                      'Chưa có doanh thu trong khoảng thời gian này.',
                      style: TextStyle(color: CareNestColors.muted),
                    ),
                  )
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: points.map((point) {
                      final ratio = max == 0 ? 0.04 : point.revenue / max;
                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Tooltip(
                                message:
                                    '${formatDate(point.date)}: ${formatVnd(point.revenue)}',
                                child: Container(
                                  height: 128 * ratio + 6,
                                  decoration: BoxDecoration(
                                    color: CareNestColors.forest.withValues(
                                      alpha: .82,
                                    ),
                                    borderRadius: const BorderRadius.vertical(
                                      top: Radius.circular(5),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                formatDay(point.date),
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: CareNestColors.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
          ),
        ],
      ),
    );
  }
}

class _BreakdownPanel extends StatelessWidget {
  const _BreakdownPanel({
    required this.title,
    required this.subtitle,
    required this.emptyMessage,
    required this.items,
    required this.color,
  });
  final String title;
  final String subtitle;
  final String emptyMessage;
  final List<FinanceRevenueBreakdown> items;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final maximum = items.fold<double>(
      0,
      (value, item) => item.revenue > value ? item.revenue : value,
    );
    return ModeratorPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _PanelTitle(title: title, subtitle: subtitle),
          const SizedBox(height: 18),
          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Text(
                  emptyMessage,
                  style: const TextStyle(color: CareNestColors.muted),
                ),
              ),
            )
          else
            ...items
                .take(5)
                .map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                item.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Text(
                              formatVnd(item.revenue),
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 7),
                        LinearProgressIndicator(
                          value: maximum == 0 ? 0 : item.revenue / maximum,
                          minHeight: 8,
                          borderRadius: BorderRadius.circular(99),
                          color: color,
                          backgroundColor: color.withValues(alpha: .12),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          '${item.paymentCount} giao dịch',
                          style: const TextStyle(
                            fontSize: 11,
                            color: CareNestColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
        ],
      ),
    );
  }
}

class _TransactionsPanel extends StatelessWidget {
  const _TransactionsPanel({
    required this.transactions,
    required this.loading,
    required this.onPageChanged,
  });
  final FinanceTransactionPage? transactions;
  final bool loading;
  final ValueChanged<int> onPageChanged;

  @override
  Widget build(BuildContext context) => ModeratorPanel(
    padding: EdgeInsets.zero,
    clipBehavior: Clip.antiAlias,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(20, 18, 20, 14),
          child: _PanelTitle(
            title: 'Giao dịch',
            subtitle: 'Danh sách giao dịch theo bộ lọc đang áp dụng.',
          ),
        ),
        const Divider(height: 1),
        if (transactions == null)
          const Padding(
            padding: EdgeInsets.all(30),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (transactions!.items.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 44),
            child: Center(
              child: Text(
                'Không có giao dịch phù hợp.',
                style: TextStyle(color: CareNestColors.muted),
              ),
            ),
          )
        else
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              columnSpacing: 28,
              headingTextStyle: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 12,
                color: CareNestColors.muted,
              ),
              columns: const [
                DataColumn(label: Text('KHÁCH HÀNG')),
                DataColumn(label: Text('GÓI DỊCH VỤ')),
                DataColumn(label: Text('SỐ TIỀN'), numeric: true),
                DataColumn(label: Text('CỔNG THANH TOÁN')),
                DataColumn(label: Text('THỜI GIAN')),
                DataColumn(label: Text('TRẠNG THÁI')),
              ],
              rows: transactions!.items
                  .map(
                    (item) => DataRow(
                      cells: [
                        DataCell(_UserCell(item: item)),
                        DataCell(
                          SizedBox(
                            width: 155,
                            child: Text(
                              item.planName ?? 'Chưa xác định',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        DataCell(
                          Text(
                            formatVnd(item.amount),
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                        DataCell(Text(item.providerLabel)),
                        DataCell(
                          Text(
                            formatDateTime(item.completedAt ?? item.createdAt),
                          ),
                        ),
                        DataCell(
                          _PaymentStatusChip(
                            status: item.status,
                            label: item.statusLabel,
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
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 10),
          child: ModeratorPagination(
            page: transactions?.page ?? 1,
            totalPages: transactions?.totalPages ?? 1,
            onPageChanged: loading ? (_) {} : onPageChanged,
          ),
        ),
      ],
    ),
  );
}

class _UserCell extends StatelessWidget {
  const _UserCell({required this.item});
  final FinanceTransactionItem item;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 175,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          item.userName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 3),
        Text(
          item.email,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 11, color: CareNestColors.muted),
        ),
      ],
    ),
  );
}

class _PaymentStatusChip extends StatelessWidget {
  const _PaymentStatusChip({required this.status, required this.label});
  final int status;
  final String label;

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      2 => const Color(0xFF177764),
      3 => const Color(0xFFC83D4D),
      5 => const Color(0xFF7B5BB7),
      _ => const Color(0xFFB8791F),
    };
    return ModeratorStatusChip(label: label, color: color);
  }
}

class _PanelTitle extends StatelessWidget {
  const _PanelTitle({required this.title, required this.subtitle});
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 4),
      Text(
        subtitle,
        style: const TextStyle(fontSize: 12, color: CareNestColors.muted),
      ),
    ],
  );
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title, required this.subtitle});
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title,
        style: const TextStyle(
          fontSize: 19,
          fontWeight: FontWeight.w800,
          color: CareNestColors.ink,
        ),
      ),
      const SizedBox(height: 4),
      Text(subtitle, style: const TextStyle(color: CareNestColors.muted)),
    ],
  );
}

bool _sameDays(DateTime from, DateTime to, int days) =>
    to.difference(from).inDays == days - 1;

String formatVnd(double value) {
  final text = value.round().toString();
  final buffer = StringBuffer();
  for (var index = 0; index < text.length; index++) {
    if (index > 0 && (text.length - index) % 3 == 0) buffer.write('.');
    buffer.write(text[index]);
  }
  return '${buffer.toString()} đ';
}

String formatDate(DateTime? value) {
  if (value == null) return '--';
  String pad(int item) => item.toString().padLeft(2, '0');
  return '${pad(value.day)}/${pad(value.month)}/${value.year}';
}

String formatDay(DateTime? value) {
  if (value == null) return '--';
  return '${value.day}/${value.month}';
}

String formatDateTime(DateTime? value) {
  if (value == null) return '--';
  String pad(int item) => item.toString().padLeft(2, '0');
  return '${formatDate(value)} ${pad(value.hour)}:${pad(value.minute)}';
}
