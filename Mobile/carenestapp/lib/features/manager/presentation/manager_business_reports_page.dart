import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';
import '../../finance/data/finance_report_exporter.dart';
import '../../moderator/presentation/widgets/moderator_widgets.dart';

class ManagerBusinessReportsPage extends StatefulWidget {
  const ManagerBusinessReportsPage({super.key});

  @override
  State<ManagerBusinessReportsPage> createState() =>
      _ManagerBusinessReportsPageState();
}

class _ManagerBusinessReportsPageState
    extends State<ManagerBusinessReportsPage> {
  static const _types = <(String, String)>[
    ('users', 'Tài khoản'),
    ('care-requests', 'Yêu cầu chăm sóc'),
    ('contracts', 'Hợp đồng'),
    ('moderation-reports', 'Báo cáo vi phạm'),
    ('subscriptions', 'Gói đăng ký'),
  ];
  DateTimeRange _range = DateTimeRange(
    start: DateTime.now().subtract(const Duration(days: 29)),
    end: DateTime.now(),
  );
  Map<String, dynamic>? _summary;
  String _type = 'users';
  String? _error;
  bool _loading = true;
  bool _exporting = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  String _query({String? format}) {
    final end = DateTime(
      _range.end.year,
      _range.end.month,
      _range.end.day,
      23,
      59,
      59,
    );
    return Uri(
      queryParameters: {
        'fromDateUtc': _range.start.toUtc().toIso8601String(),
        'toDateUtc': end.toUtc().toIso8601String(),
        'format': ?format,
      },
    ).query;
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await ApiClient.shared.request(
        'GET',
        '/manager/business-reports/summary?${_query()}',
      );
      if (mounted) {
        setState(() => _summary = Map<String, dynamic>.from(data as Map));
      }
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Không thể tải báo cáo kinh doanh.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _pickDates() async {
    final range = await showDialog<DateTimeRange>(
      context: context,
      builder: (context) => _CompactReportDateRangeDialog(
        initialRange: _range,
        firstDate: DateTime(2024),
        lastDate: DateTime.now(),
      ),
    );
    if (range == null || !mounted) return;
    if (range.duration.inDays > 365) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Khoảng thời gian tối đa là 365 ngày.')),
      );
      return;
    }
    setState(() => _range = range);
    _load();
  }

  Future<void> _export(String format) async {
    setState(() => _exporting = true);
    try {
      final file = await ApiClient.shared.download(
        '/manager/business-reports/$_type/export?${_query(format: format)}',
      );
      final saved = await saveFinanceReport(
        bytes: file.bytes,
        filename: file.filename,
        mimeType: file.mimeType,
      );
      if (mounted && saved) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Đã tải báo cáo.')));
      }
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      ModeratorPageHeader(
        title: 'Báo cáo kinh doanh',
        highlight: 'Manager',
        subtitle: 'Theo dõi hoạt động và xuất dữ liệu theo kỳ.',
        actionLabel: 'Làm mới',
        actionIcon: Icons.refresh_rounded,
        onAction: _load,
      ),
      const SizedBox(height: 18),
      ModeratorPanel(
        padding: const EdgeInsets.all(18),
        child: Wrap(
          spacing: 12,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            OutlinedButton.icon(
              onPressed: _pickDates,
              icon: const Icon(Icons.date_range_outlined),
              label: Text(
                '${_range.start.day}/${_range.start.month}/${_range.start.year} – ${_range.end.day}/${_range.end.month}/${_range.end.year}',
              ),
            ),
            SizedBox(
              width: 205,
              child: DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: _type,
                decoration: const InputDecoration(labelText: 'Loại báo cáo'),
                items: _types
                    .map(
                      (item) => DropdownMenuItem(
                        value: item.$1,
                        child: Text(item.$2),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) setState(() => _type = value);
                },
              ),
            ),
            OutlinedButton(
              onPressed: _exporting ? null : () => _export('csv'),
              child: const Text('Tải CSV'),
            ),
            FilledButton(
              onPressed: _exporting ? null : () => _export('xlsx'),
              child: const Text('Tải Excel'),
            ),
          ],
        ),
      ),
      const SizedBox(height: 18),
      if (_loading) const LinearProgressIndicator(),
      if (_error != null) ModeratorErrorPanel(message: _error!, onRetry: _load),
      if (_summary != null && !_loading)
        LayoutBuilder(
          builder: (context, constraints) => Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _metric('Người dùng mới', 'newUsers'),
              _metric('Yêu cầu chăm sóc mới', 'newCareRequests'),
              _metric('Yêu cầu đã duyệt', 'approvedCareRequests'),
              _metric('Đơn ứng tuyển', 'applications'),
              _metric('Lịch đã xác nhận', 'confirmedBookings'),
              _metric('Hợp đồng ký đủ', 'fullySignedContracts'),
              _metric('Nhiệm vụ hoàn thành', 'completedCareTasks'),
              _metric('Nhiệm vụ quá hạn', 'overdueCareTasks'),
              _metric('Báo cáo mới', 'reportsCreated'),
              _metric('Báo cáo đã xử lý', 'reportsResolved'),
              _metric('Gói đang hoạt động', 'activeSubscriptions'),
            ],
          ),
        ),
      if (_summary != null && !_loading) ...[
        const SizedBox(height: 24),
        Text(
          'Hoạt động theo kỳ',
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 5),
        const Text(
          'So sánh số lượng theo từng nhóm trong khoảng thời gian đã chọn.',
        ),
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final panelWidth = width >= 1080
                ? (width - 24) / 3
                : width >= 700
                ? (width - 12) / 2
                : width;
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                _chartPanel(
                  'Tài khoản và nhu cầu',
                  Icons.people_outline_rounded,
                  panelWidth,
                  const [
                    ('Người dùng mới', 'newUsers'),
                    ('Yêu cầu chăm sóc mới', 'newCareRequests'),
                    ('Yêu cầu đã duyệt', 'approvedCareRequests'),
                    ('Đơn ứng tuyển', 'applications'),
                  ],
                  const Color(0xFF176E5F),
                ),
                _chartPanel(
                  'Lịch và chăm sóc',
                  Icons.event_available_outlined,
                  panelWidth,
                  const [
                    ('Lịch đã xác nhận', 'confirmedBookings'),
                    ('Hợp đồng ký đủ', 'fullySignedContracts'),
                    ('Nhiệm vụ hoàn thành', 'completedCareTasks'),
                    ('Nhiệm vụ quá hạn', 'overdueCareTasks'),
                  ],
                  const Color(0xFF287B9F),
                ),
                _chartPanel(
                  'Báo cáo và gói',
                  Icons.insights_outlined,
                  panelWidth,
                  const [
                    ('Báo cáo mới', 'reportsCreated'),
                    ('Báo cáo đã xử lý', 'reportsResolved'),
                    ('Gói đang hoạt động', 'activeSubscriptions'),
                  ],
                  const Color(0xFFE89A51),
                ),
              ],
            );
          },
        ),
      ],
    ],
  );

  Widget _metric(String label, String key) => SizedBox(
    width: 220,
    child: ModeratorPanel(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label),
          const SizedBox(height: 8),
          Text(
            '${_summary?[key] ?? 0}',
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    ),
  );

  Widget _chartPanel(
    String title,
    IconData icon,
    double width,
    List<(String, String)> rows,
    Color color,
  ) {
    final maximum = rows
        .map((row) => _count(row.$2))
        .fold<int>(0, (a, b) => a > b ? a : b);
    return SizedBox(
      width: width,
      child: ModeratorPanel(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 22),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),
            ...rows.map(
              (row) => Padding(
                padding: const EdgeInsets.only(bottom: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            row.$1,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${_count(row.$2)}',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: maximum == 0 ? 0 : _count(row.$2) / maximum,
                        minHeight: 13,
                        backgroundColor: color.withValues(alpha: 0.10),
                        valueColor: AlwaysStoppedAnimation<Color>(color),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Text(
              'Thang đo cao nhất trong nhóm: $maximum',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  int _count(String key) => (_summary?[key] as num?)?.toInt() ?? 0;
}

class _CompactReportDateRangeDialog extends StatefulWidget {
  const _CompactReportDateRangeDialog({
    required this.initialRange,
    required this.firstDate,
    required this.lastDate,
  });

  final DateTimeRange initialRange;
  final DateTime firstDate;
  final DateTime lastDate;

  @override
  State<_CompactReportDateRangeDialog> createState() =>
      _CompactReportDateRangeDialogState();
}

class _CompactReportDateRangeDialogState
    extends State<_CompactReportDateRangeDialog> {
  late DateTime _start = DateUtils.dateOnly(widget.initialRange.start);
  DateTime? _end;
  bool _editingStart = true;

  @override
  void initState() {
    super.initState();
    _end = DateUtils.dateOnly(widget.initialRange.end);
  }

  String _format(DateTime? date) => date == null
      ? 'Chọn ngày'
      : '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

  @override
  Widget build(BuildContext context) {
    final first = _editingStart ? widget.firstDate : _start;
    final latestEnd = _start.add(const Duration(days: 365));
    final last = !_editingStart && latestEnd.isBefore(widget.lastDate)
        ? latestEnd
        : widget.lastDate;
    final selected = _editingStart ? _start : _end ?? _start;

    return Dialog(
      child: ConstrainedBox(
        key: const Key('reportDateDialogContent'),
        constraints: const BoxConstraints(maxWidth: 410),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Chọn khoảng thời gian',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: ChoiceChip(
                      label: Text('Từ ${_format(_start)}'),
                      selected: _editingStart,
                      onSelected: (_) => setState(() => _editingStart = true),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ChoiceChip(
                      label: Text('Đến ${_format(_end)}'),
                      selected: !_editingStart,
                      onSelected: (_) => setState(() => _editingStart = false),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              CalendarDatePicker(
                key: ValueKey(
                  '${_editingStart ? 'start' : 'end'}-${selected.toIso8601String()}',
                ),
                initialDate: selected,
                firstDate: first,
                lastDate: last,
                onDateChanged: (date) {
                  setState(() {
                    if (_editingStart) {
                      _start = date;
                      _end = null;
                      _editingStart = false;
                    } else {
                      _end = date;
                    }
                  });
                },
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Hủy'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _end == null
                        ? null
                        : () => Navigator.pop(
                            context,
                            DateTimeRange(start: _start, end: _end!),
                          ),
                    child: const Text('Áp dụng'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
