import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../moderator/presentation/widgets/moderator_widgets.dart';
import '../data/manager_dashboard_service.dart';
import '../models/manager_dashboard_models.dart';

class ManagerDashboardPage extends StatefulWidget {
  const ManagerDashboardPage({super.key, this.onOpenPage});
  final ValueChanged<int>? onOpenPage;

  @override
  State<ManagerDashboardPage> createState() => _ManagerDashboardPageState();
}

class _ManagerDashboardPageState extends State<ManagerDashboardPage> {
  final _service = ManagerDashboardService();
  ManagerDashboardStats? _stats;
  String? _error;
  var _loading = true;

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
      if (mounted) setState(() => _stats = stats);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Không thể tải dữ liệu bảng điều khiển.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading && _stats == null) {
      return const Padding(
        padding: EdgeInsets.only(top: 120),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_error != null && _stats == null) {
      return ModeratorErrorPanel(message: _error!, onRetry: _load);
    }

    final stats = _stats!;
    final operations = stats.careOperations;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ModeratorPageHeader(
          title: 'Bảng điều hành',
          highlight: 'Manager',
          subtitle: 'Theo dõi tiến độ vận hành dịch vụ chăm sóc mỗi ngày.',
          actionLabel: _loading ? 'Đang làm mới' : 'Làm mới',
          actionIcon: Icons.refresh_rounded,
          onAction: _loading ? () {} : _load,
        ),
        const SizedBox(height: 26),
        const _SectionHeading(
          title: 'Việc cần theo dõi',
          subtitle: 'Những hạng mục cần được xử lý hoặc ra quyết định.',
        ),
        const SizedBox(height: 12),
        _MetricGrid(
          children: [
            _MetricCard(
              icon: Icons.assignment_late_outlined,
              label: 'Bài đăng chờ duyệt',
              value: operations.pendingModerationCareRequests,
              color: const Color(0xFFE77B43),
            ),
            _MetricCard(
              icon: Icons.person_search_outlined,
              label: 'Đơn ứng tuyển chờ xử lý',
              value: operations.pendingApplications,
              color: const Color(0xFF3577A5),
              onTap: widget.onOpenPage == null ? null : () => widget.onOpenPage!(9),
            ),
            _MetricCard(
              icon: Icons.event_available_outlined,
              label: 'Lịch chăm sóc sắp tới',
              value: operations.upcomingBookings,
              color: CareNestColors.forest,
              onTap: widget.onOpenPage == null ? null : () => widget.onOpenPage!(10),
            ),
            _MetricCard(
              icon: Icons.flag_outlined,
              label: 'Báo cáo cần quyết định',
              value: stats.seriousReports.pendingManagerDecisions,
              color: CareNestColors.danger,
              onTap: widget.onOpenPage == null ? null : () => widget.onOpenPage!(12),
            ),
          ],
        ),
        const SizedBox(height: 24),
        const _SectionHeading(
          title: 'Vận hành dịch vụ',
          subtitle: 'Tình trạng bài đăng chăm sóc và đơn ứng tuyển.',
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            final careRequests = _CareRequestPanel(data: operations);
            final applications = _ApplicationPanel(data: operations);
            if (constraints.maxWidth < 940) {
              return Column(
                children: [
                  careRequests,
                  const SizedBox(height: 16),
                  applications,
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: careRequests),
                const SizedBox(width: 16),
                Expanded(child: applications),
              ],
            );
          },
        ),
        const SizedBox(height: 24),
        const _SectionHeading(
          title: 'Hợp đồng và lịch chăm sóc',
          subtitle: 'Theo dõi cam kết dịch vụ và các lịch đang diễn ra.',
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            final contracts = _ContractPanel(data: stats.contracts);
            final bookings = _BookingPanel(data: operations);
            if (constraints.maxWidth < 940) {
              return Column(
                children: [contracts, const SizedBox(height: 16), bookings],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: contracts),
                const SizedBox(width: 16),
                Expanded(child: bookings),
              ],
            );
          },
        ),
        const SizedBox(height: 24),
        _ActivityPanel(data: stats.activities),
      ],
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

class _MetricGrid extends StatelessWidget {
  const _MetricGrid({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final count = constraints.maxWidth >= 1120
          ? 4
          : constraints.maxWidth >= 640
          ? 2
          : 1;
      return GridView.count(
        crossAxisCount: count,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: count == 1 ? 3.35 : 2.25,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        children: children,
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
  Widget build(BuildContext context) => InkWell(onTap: onTap, child: ModeratorPanel(
    padding: const EdgeInsets.all(16),
    child: Row(
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: color.withValues(alpha: .12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color),
        ),
        const SizedBox(width: 13),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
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
                '$value',
                style: const TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  ));
}

class _CareRequestPanel extends StatelessWidget {
  const _CareRequestPanel({required this.data});
  final ManagerCareOperations data;

  @override
  Widget build(BuildContext context) => ModeratorPanel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Bài đăng chăm sóc',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 16),
        _SummaryRow(
          label: 'Tổng bài đăng',
          value: data.totalCareRequests,
          color: CareNestColors.forest,
        ),
        _SummaryRow(
          label: 'Đang công khai',
          value: data.publicCareRequests,
          color: const Color(0xFF3577A5),
        ),
        _SummaryRow(
          label: 'Đang chờ duyệt',
          value: data.pendingModerationCareRequests,
          color: const Color(0xFFE77B43),
        ),
        _SummaryRow(
          label: 'Đang ẩn',
          value: data.hiddenCareRequests,
          color: CareNestColors.muted,
        ),
        _SummaryRow(
          label: 'Đã hết hạn',
          value: data.expiredCareRequests,
          color: const Color(0xFF916942),
        ),
        _SummaryRow(
          label: 'Bị từ chối',
          value: data.rejectedCareRequests,
          color: CareNestColors.danger,
        ),
      ],
    ),
  );
}

class _ApplicationPanel extends StatelessWidget {
  const _ApplicationPanel({required this.data});
  final ManagerCareOperations data;

  @override
  Widget build(BuildContext context) => ModeratorPanel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Đơn ứng tuyển',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 16),
        _SummaryRow(
          label: 'Tổng đơn',
          value: data.totalApplications,
          color: CareNestColors.forest,
        ),
        _SummaryRow(
          label: 'Chờ xử lý',
          value: data.pendingApplications,
          color: const Color(0xFFE77B43),
        ),
        _SummaryRow(
          label: 'Đã duyệt',
          value: data.approvedApplications,
          color: const Color(0xFF287B69),
        ),
        _SummaryRow(
          label: 'Từ chối',
          value: data.rejectedApplications,
          color: CareNestColors.danger,
        ),
        _SummaryRow(
          label: 'Đã rút',
          value: data.withdrawnApplications,
          color: CareNestColors.muted,
        ),
      ],
    ),
  );
}

class _ContractPanel extends StatelessWidget {
  const _ContractPanel({required this.data});
  final ManagerContractOverview data;

  @override
  Widget build(BuildContext context) => ModeratorPanel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Hợp đồng dịch vụ',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 16),
        _SummaryRow(
          label: 'Tổng hợp đồng',
          value: data.totalContracts,
          color: CareNestColors.forest,
        ),
        _SummaryRow(
          label: 'Đã ký đủ',
          value: data.fullySignedContracts,
          color: const Color(0xFF287B69),
        ),
        _SummaryRow(
          label: 'Chờ ký',
          value: data.pendingSignatureContracts,
          color: const Color(0xFFE77B43),
        ),
        _SummaryRow(
          label: 'Đang hiệu lực',
          value: data.activeContracts,
          color: const Color(0xFF3577A5),
        ),
        _SummaryRow(
          label: 'Đã hoàn tất',
          value: data.completedContracts,
          color: CareNestColors.muted,
        ),
      ],
    ),
  );
}

class _BookingPanel extends StatelessWidget {
  const _BookingPanel({required this.data});
  final ManagerCareOperations data;

  @override
  Widget build(BuildContext context) => ModeratorPanel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Lịch chăm sóc',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 16),
        _SummaryRow(
          label: 'Tổng lịch',
          value: data.totalBookings,
          color: CareNestColors.forest,
        ),
        _SummaryRow(
          label: 'Đã xác nhận',
          value: data.confirmedBookings,
          color: const Color(0xFF287B69),
        ),
        _SummaryRow(
          label: 'Sắp diễn ra',
          value: data.upcomingBookings,
          color: const Color(0xFFE77B43),
        ),
        _SummaryRow(
          label: 'Đang thực hiện',
          value: data.activeBookings,
          color: const Color(0xFF3577A5),
        ),
      ],
    ),
  );
}

class _ActivityPanel extends StatelessWidget {
  const _ActivityPanel({required this.data});
  final ManagerActivityOverview data;

  @override
  Widget build(BuildContext context) => ModeratorPanel(
    padding: EdgeInsets.zero,
    clipBehavior: Clip.antiAlias,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 17, 18, 14),
          child: Row(
            children: [
              const Expanded(
                child: _SectionHeading(
                  title: 'Hoạt động gần đây',
                  subtitle: 'Những thay đổi mới nhất trong hệ thống.',
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${data.activitiesLast24Hours} hôm nay',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  Text(
                    '${data.activitiesLast7Days} trong 7 ngày',
                    style: const TextStyle(
                      color: CareNestColors.muted,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        if (data.recentActivities.isEmpty)
          const Padding(
            padding: EdgeInsets.all(28),
            child: Center(
              child: Text(
                'Chưa có hoạt động được ghi nhận.',
                style: TextStyle(color: CareNestColors.muted),
              ),
            ),
          )
        else
          ...data.recentActivities.map(
            (activity) => ListTile(
              leading: const Icon(
                Icons.history_rounded,
                color: CareNestColors.forest,
              ),
              title: Text(
                _activityLabel(activity.action),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
              subtitle: Text(
                _activitySubtitle(activity),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: Text(
                _dateTime(activity.createdAt),
                style: const TextStyle(
                  color: CareNestColors.muted,
                  fontSize: 11,
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    required this.color,
  });
  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 9),
        Expanded(child: Text(label)),
        Text('$value', style: const TextStyle(fontWeight: FontWeight.w800)),
      ],
    ),
  );
}

String _activityLabel(String action) {
  final parts = action.split('.');
  return parts.isEmpty
      ? 'Hoạt động hệ thống'
      : parts.last.replaceAllMapped(
          RegExp(r'([a-z])([A-Z])'),
          (match) => '${match.group(1)} ${match.group(2)}',
        );
}

String _activitySubtitle(ManagerRecentActivity activity) {
  final actor = activity.actorName?.trim();
  final entity = activity.entityType?.trim();
  if (actor != null &&
      actor.isNotEmpty &&
      entity != null &&
      entity.isNotEmpty) {
    return '$actor · $entity';
  }
  if (actor != null && actor.isNotEmpty) return actor;
  return entity == null || entity.isEmpty ? 'Hệ thống CareNest' : entity;
}

String _dateTime(DateTime? value) {
  if (value == null) return '---';
  String two(int number) => number.toString().padLeft(2, '0');
  return '${two(value.day)}/${two(value.month)} ${two(value.hour)}:${two(value.minute)}';
}
