import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../data/moderator_dashboard_service.dart';
import '../models/moderator_dashboard_models.dart';
import 'widgets/moderator_widgets.dart';

class ModeratorDashboardPage extends StatefulWidget {
  const ModeratorDashboardPage({
    super.key,
    required this.onOpenCareRequests,
    required this.onOpenVerifications,
    required this.onOpenReports,
    required this.onOpenBlogs,
    required this.onOpenCategories,
    required this.onOpenFaqs,
  });

  final VoidCallback onOpenCareRequests;
  final VoidCallback onOpenVerifications;
  final VoidCallback onOpenReports;
  final VoidCallback onOpenBlogs;
  final VoidCallback onOpenCategories;
  final VoidCallback onOpenFaqs;

  @override
  State<ModeratorDashboardPage> createState() => _ModeratorDashboardPageState();
}

class _ModeratorDashboardPageState extends State<ModeratorDashboardPage> {
  final _service = ModeratorDashboardService();
  ModeratorDashboardStats? _stats;
  ModeratorDashboardPeriod _period = ModeratorDashboardPeriod.last7Days;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final stats = await _service.getDashboard();
      if (!mounted) return;
      setState(() => _stats = stats);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final stats = _stats;
    if (_loading && stats == null) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 100),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_error != null && stats == null) {
      return ModeratorErrorPanel(message: _error!, onRetry: _load);
    }
    if (stats == null) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ModeratorPageHeader(
          title: 'Bảng',
          highlight: 'điều khiển',
          subtitle: 'Theo dõi hàng chờ và hoạt động kiểm duyệt trên CareNest.',
          actionLabel: _loading ? 'Đang tải...' : 'Làm mới',
          actionIcon: Icons.refresh_rounded,
          onAction: _loading ? () {} : _load,
        ),
        const SizedBox(height: 22),
        _SectionHeading(
          title: 'Việc cần xử lý',
          subtitle: 'Các hạng mục đang chờ kiểm duyệt.',
        ),
        const SizedBox(height: 12),
        _MetricsGrid(
          children: [
            _MetricCard(
              icon: Icons.verified_user_outlined,
              label: 'Chờ xác minh',
              value: stats.queue.pendingVerifications,
              color: const Color(0xFFE77B43),
              onTap: widget.onOpenVerifications,
            ),
            _MetricCard(
              icon: Icons.assignment_outlined,
              label: 'Bài đăng chờ duyệt',
              value: stats.queue.pendingCareRequests,
              color: const Color(0xFF2C7DA0),
              onTap: widget.onOpenCareRequests,
            ),
            _MetricCard(
              icon: Icons.flag_outlined,
              label: 'Báo cáo chờ xử lý',
              value: stats.queue.pendingReports,
              color: CareNestColors.danger,
              onTap: widget.onOpenReports,
            ),
          ],
        ),
        const SizedBox(height: 24),
        _buildTrendControls(),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            final narrow = constraints.maxWidth < 920;
            final results = _ResultsPanel(
              points: stats.results.forPeriod(_period),
              period: _period,
            );
            final queue = _QueuePanel(
              points: stats.queue.forPeriod(_period),
              period: _period,
            );
            if (narrow) {
              return Column(
                children: [results, const SizedBox(height: 16), queue],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: results),
                const SizedBox(width: 16),
                Expanded(child: queue),
              ],
            );
          },
        ),
        const SizedBox(height: 24),
        _SectionHeading(
          title: 'Tình hình nền tảng',
          subtitle: 'Các chỉ số vận hành liên quan đến công việc kiểm duyệt.',
        ),
        const SizedBox(height: 12),
        _MetricsGrid(
          children: [
            _MetricCard(
              icon: Icons.groups_outlined,
              label: 'Tổng người dùng',
              value: stats.users.totalUsers,
              color: CareNestColors.forest,
            ),
            _MetricCard(
              icon: Icons.family_restroom_outlined,
              label: 'Tài khoản Gia đình',
              value: stats.users.totalFamilies,
              color: const Color(0xFF3577A5),
            ),
            _MetricCard(
              icon: Icons.volunteer_activism_outlined,
              label: 'Người chăm sóc',
              value: stats.users.totalCaregivers,
              color: const Color(0xFF8B6AB5),
            ),
            _MetricCard(
              icon: Icons.event_available_outlined,
              label: 'Bài đăng đang hiển thị',
              value: stats.platformHealth.activeCareRequests,
              color: const Color(0xFF2F8A78),
            ),
            _MetricCard(
              icon: Icons.description_outlined,
              label: 'Tổng hợp đồng',
              value: stats.platformHealth.totalContracts,
              color: const Color(0xFF916942),
            ),
            _MetricCard(
              icon: Icons.person_outline_rounded,
              label: 'Người dùng hoạt động',
              value: stats.users.activeUsers,
              color: const Color(0xFFB55A75),
            ),
          ],
        ),
        const SizedBox(height: 24),
        _GrowthPanel(
          points: stats.userGrowth.forPeriod(_period),
          period: _period,
        ),
        const SizedBox(height: 24),
        _QuickActionsPanel(
          onOpenVerifications: widget.onOpenVerifications,
          onOpenCareRequests: widget.onOpenCareRequests,
          onOpenReports: widget.onOpenReports,
          onOpenBlogs: widget.onOpenBlogs,
          onOpenCategories: widget.onOpenCategories,
          onOpenFaqs: widget.onOpenFaqs,
        ),
      ],
    );
  }

  Widget _buildTrendControls() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final title = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            Text(
              'Xu hướng kiểm duyệt',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            SizedBox(height: 4),
            Text(
              'Theo dõi kết quả và lượng việc trong hàng chờ.',
              style: TextStyle(color: CareNestColors.muted),
            ),
          ],
        );
        final picker = SegmentedButton<ModeratorDashboardPeriod>(
          segments: const [
            ButtonSegment(
              value: ModeratorDashboardPeriod.last7Days,
              label: Text('7 ngày'),
            ),
            ButtonSegment(
              value: ModeratorDashboardPeriod.last30Days,
              label: Text('30 ngày'),
            ),
            ButtonSegment(
              value: ModeratorDashboardPeriod.last12Months,
              label: Text('12 tháng'),
            ),
          ],
          selected: {_period},
          onSelectionChanged: (value) => setState(() => _period = value.first),
          showSelectedIcon: false,
        );
        if (constraints.maxWidth < 640) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [title, const SizedBox(height: 14), picker],
          );
        }
        return Row(
          children: [
            Expanded(child: title),
            picker,
          ],
        );
      },
    );
  }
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
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
      ),
      const SizedBox(height: 4),
      Text(subtitle, style: const TextStyle(color: CareNestColors.muted)),
    ],
  );
}

class _MetricsGrid extends StatelessWidget {
  const _MetricsGrid({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = constraints.maxWidth;
      final columns = width >= 1120
          ? 3
          : width >= 700
          ? 2
          : 1;
      final gap = 14.0;
      final cardWidth = (width - gap * (columns - 1)) / columns;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: children
            .map((child) => SizedBox(width: cardWidth, child: child))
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
    this.onTap,
  });

  final IconData icon;
  final String label;
  final int value;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: onTap != null,
    label: onTap == null ? null : 'Mở $label',
    child: GestureDetector(
      onTap: onTap,
      child: ModeratorPanel(
        padding: const EdgeInsets.all(17),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: CareNestColors.muted,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$value',
                    style: const TextStyle(
                      fontSize: 27,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _ResultsPanel extends StatelessWidget {
  const _ResultsPanel({required this.points, required this.period});

  final List<ModeratorDashboardResultPoint> points;
  final ModeratorDashboardPeriod period;

  @override
  Widget build(BuildContext context) => _ChartPanel(
    title: 'Kết quả kiểm duyệt',
    subtitle: 'Đã duyệt và từ chối trong ${_periodLabel(period)}.',
    legend: const [
      _ChartLegend('Đã duyệt', CareNestColors.forest),
      _ChartLegend('Từ chối', CareNestColors.danger),
    ],
    points: points
        .map(
          (item) => _ChartPoint(
            label: item.label,
            values: [item.approved, item.rejected],
          ),
        )
        .toList(),
    colors: const [CareNestColors.forest, CareNestColors.danger],
  );
}

class _QueuePanel extends StatelessWidget {
  const _QueuePanel({required this.points, required this.period});

  final List<ModeratorDashboardQueuePoint> points;
  final ModeratorDashboardPeriod period;

  @override
  Widget build(BuildContext context) => _ChartPanel(
    title: 'Hàng chờ kiểm duyệt',
    subtitle: 'Số yêu cầu tồn theo ${_periodLabel(period)}.',
    legend: const [
      _ChartLegend('Xác minh', Color(0xFFE77B43)),
      _ChartLegend('Bài đăng', Color(0xFF2C7DA0)),
      _ChartLegend('Báo cáo', CareNestColors.danger),
    ],
    points: points
        .map(
          (item) => _ChartPoint(
            label: item.label,
            values: [
              item.pendingVerifications,
              item.pendingCareRequests,
              item.pendingReports,
            ],
          ),
        )
        .toList(),
    colors: const [Color(0xFFE77B43), Color(0xFF2C7DA0), CareNestColors.danger],
  );
}

class _GrowthPanel extends StatelessWidget {
  const _GrowthPanel({required this.points, required this.period});

  final List<ModeratorDashboardUserGrowthPoint> points;
  final ModeratorDashboardPeriod period;

  @override
  Widget build(BuildContext context) => _ChartPanel(
    title: 'Tăng trưởng người dùng',
    subtitle: 'Tài khoản mới được tạo trong ${_periodLabel(period)}.',
    legend: const [_ChartLegend('Người dùng mới', Color(0xFF8B6AB5))],
    points: points
        .map((item) => _ChartPoint(label: item.label, values: [item.newUsers]))
        .toList(),
    colors: const [Color(0xFF8B6AB5)],
  );
}

class _ChartPanel extends StatelessWidget {
  const _ChartPanel({
    required this.title,
    required this.subtitle,
    required this.legend,
    required this.points,
    required this.colors,
  });

  final String title;
  final String subtitle;
  final List<_ChartLegend> legend;
  final List<_ChartPoint> points;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) => ModeratorPanel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: const TextStyle(color: CareNestColors.muted, fontSize: 12),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 13,
          runSpacing: 7,
          children: legend
              .map(
                (item) => Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 9,
                      height: 9,
                      decoration: BoxDecoration(
                        color: item.color,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(item.label, style: const TextStyle(fontSize: 11)),
                  ],
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 16),
        _BarChart(points: points, colors: colors),
      ],
    ),
  );
}

class _BarChart extends StatelessWidget {
  const _BarChart({required this.points, required this.colors});

  final List<_ChartPoint> points;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    if (points.isEmpty) {
      return const SizedBox(
        height: 150,
        child: Center(
          child: Text(
            'Chưa có dữ liệu trong khoảng thời gian này.',
            style: TextStyle(color: CareNestColors.muted),
          ),
        ),
      );
    }
    final maximum = math.max(
      1,
      points.expand((point) => point.values).fold(0, math.max),
    );
    final labelStep = points.length <= 8
        ? 1
        : points.length <= 16
        ? 2
        : 4;
    return SizedBox(
      height: 174,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SizedBox(
          width: math.max(500, points.length * 42).toDouble(),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var index = 0; index < points.length; index++)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                for (
                                  var series = 0;
                                  series < points[index].values.length;
                                  series++
                                )
                                  Container(
                                    width: 7,
                                    height:
                                        112 *
                                        points[index].values[series] /
                                        maximum,
                                    margin: const EdgeInsets.symmetric(
                                      horizontal: 1.5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: colors[series],
                                      borderRadius: const BorderRadius.vertical(
                                        top: Radius.circular(4),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          height: 16,
                          child: Text(
                            index % labelStep == 0 ? points[index].label : '',
                            maxLines: 1,
                            overflow: TextOverflow.clip,
                            style: const TextStyle(
                              color: CareNestColors.muted,
                              fontSize: 10,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChartLegend {
  const _ChartLegend(this.label, this.color);

  final String label;
  final Color color;
}

class _ChartPoint {
  const _ChartPoint({required this.label, required this.values});

  final String label;
  final List<int> values;
}

class _QuickActionsPanel extends StatelessWidget {
  const _QuickActionsPanel({
    required this.onOpenCareRequests,
    required this.onOpenVerifications,
    required this.onOpenReports,
    required this.onOpenBlogs,
    required this.onOpenCategories,
    required this.onOpenFaqs,
  });

  final VoidCallback onOpenCareRequests;
  final VoidCallback onOpenVerifications;
  final VoidCallback onOpenReports;
  final VoidCallback onOpenBlogs;
  final VoidCallback onOpenCategories;
  final VoidCallback onOpenFaqs;

  @override
  Widget build(BuildContext context) => ModeratorPanel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Lối tắt nội dung',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 5),
        const Text(
          'Quản lý nhanh nội dung hiển thị cho người dùng.',
          style: TextStyle(color: CareNestColors.muted),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            OutlinedButton.icon(
              onPressed: onOpenCareRequests,
              icon: const Icon(Icons.assignment_turned_in_outlined, size: 18),
              label: const Text('Duyệt bài đăng'),
            ),
            OutlinedButton.icon(
              onPressed: onOpenVerifications,
              icon: const Icon(Icons.verified_user_outlined, size: 18),
              label: const Text('Xác minh Caregiver'),
            ),
            OutlinedButton.icon(
              onPressed: onOpenReports,
              icon: const Icon(Icons.flag_outlined, size: 18),
              label: const Text('Xử lý khiếu nại'),
            ),
            OutlinedButton.icon(
              onPressed: onOpenBlogs,
              icon: const Icon(Icons.article_outlined, size: 18),
              label: const Text('Quản lý blog'),
            ),
            OutlinedButton.icon(
              onPressed: onOpenCategories,
              icon: const Icon(Icons.category_outlined, size: 18),
              label: const Text('Danh mục blog'),
            ),
            OutlinedButton.icon(
              onPressed: onOpenFaqs,
              icon: const Icon(Icons.help_outline_rounded, size: 18),
              label: const Text('Quản lý hỏi đáp'),
            ),
          ],
        ),
      ],
    ),
  );
}

String _periodLabel(ModeratorDashboardPeriod period) => switch (period) {
  ModeratorDashboardPeriod.last7Days => '7 ngày qua',
  ModeratorDashboardPeriod.last30Days => '30 ngày qua',
  ModeratorDashboardPeriod.last12Months => '12 tháng qua',
};
