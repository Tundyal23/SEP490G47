import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../moderator/presentation/widgets/moderator_widgets.dart';
import '../data/admin_dashboard_service.dart';
import '../models/admin_dashboard_models.dart';

class AdminDashboardPage extends StatefulWidget {
  const AdminDashboardPage({super.key, this.onOpenAuditLogs});

  final VoidCallback? onOpenAuditLogs;

  @override
  State<AdminDashboardPage> createState() => _AdminDashboardPageState();
}

class _AdminDashboardPageState extends State<AdminDashboardPage> {
  final _service = AdminDashboardService();
  AdminDashboardStats? _stats;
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ModeratorPageHeader(
          title: 'Bảng điều khiển',
          highlight: 'Admin',
          subtitle: 'Theo dõi tài khoản, dữ liệu nền và hoạt động quản trị.',
          actionLabel: _loading ? 'Đang làm mới' : 'Làm mới',
          actionIcon: Icons.refresh_rounded,
          onAction: _loading ? () {} : _load,
        ),
        const SizedBox(height: 26),
        const _SectionHeading(
          title: 'Tổng quan tài khoản',
          subtitle: 'Các trạng thái cần được quản trị viên theo dõi hàng ngày.',
        ),
        const SizedBox(height: 12),
        _MetricGrid(
          children: [
            _MetricCard(
              icon: Icons.groups_rounded,
              label: 'Tổng tài khoản',
              value: stats.accounts.totalUsers,
              color: CareNestColors.forest,
            ),
            _MetricCard(
              icon: Icons.verified_user_outlined,
              label: 'Đang hoạt động',
              value: stats.accounts.activeUsers,
              color: const Color(0xFF287B69),
            ),
            _MetricCard(
              icon: Icons.hourglass_top_rounded,
              label: 'Chờ kích hoạt',
              value: stats.accounts.pendingUsers,
              color: const Color(0xFFE77B43),
            ),
            _MetricCard(
              icon: Icons.person_add_alt_1_rounded,
              label: 'Mới trong 7 ngày',
              value: stats.accounts.newUsersLast7Days,
              color: const Color(0xFF3577A5),
            ),
          ],
        ),
        const SizedBox(height: 24),
        LayoutBuilder(
          builder: (context, constraints) {
            final accounts = _AccountsPanel(accounts: stats.accounts);
            final masterData = _MasterDataPanel(data: stats.masterData);
            if (constraints.maxWidth < 940) {
              return Column(
                children: [accounts, const SizedBox(height: 16), masterData],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: accounts),
                const SizedBox(width: 16),
                Expanded(child: masterData),
              ],
            );
          },
        ),
        const SizedBox(height: 24),
        const _SectionHeading(
          title: 'Thông báo và nhật ký',
          subtitle: 'Nắm nhanh thông báo hệ thống và những thay đổi mới nhất.',
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            final announcements = _AnnouncementsPanel(
              data: stats.announcements,
            );
            final audit = _AuditPanel(
              data: stats.audit,
              onOpenAll: widget.onOpenAuditLogs,
            );
            if (constraints.maxWidth < 940) {
              return Column(
                children: [announcements, const SizedBox(height: 16), audit],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(width: 330, child: announcements),
                const SizedBox(width: 16),
                Expanded(child: audit),
              ],
            );
          },
        ),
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
        childAspectRatio: count == 1 ? 3.4 : 2.25,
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
  });
  final IconData icon;
  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) => ModeratorPanel(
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
  );
}

class _AccountsPanel extends StatelessWidget {
  const _AccountsPanel({required this.accounts});
  final AdminAccountOverview accounts;

  @override
  Widget build(BuildContext context) => ModeratorPanel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Phân bố tài khoản',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 14),
        _SummaryRow(
          label: 'Gia đình',
          value: accounts.families,
          color: const Color(0xFF3577A5),
        ),
        _SummaryRow(
          label: 'Người chăm sóc',
          value: accounts.caregivers,
          color: const Color(0xFF8B6AB5),
        ),
        _SummaryRow(
          label: 'Quản trị viên',
          value: accounts.admins,
          color: CareNestColors.forest,
        ),
        _SummaryRow(
          label: 'Quản lý',
          value: accounts.managers,
          color: const Color(0xFF916942),
        ),
        _SummaryRow(
          label: 'Kiểm duyệt viên',
          value: accounts.moderators,
          color: const Color(0xFFE77B43),
        ),
        _SummaryRow(
          label: 'Nhân sự tài chính',
          value: accounts.financeStaff,
          color: const Color(0xFF2E789C),
        ),
        const Divider(height: 24),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ModeratorStatusChip(
              label: '${accounts.inactiveUsers} vô hiệu hóa',
              color: CareNestColors.muted,
            ),
            ModeratorStatusChip(
              label: '${accounts.bannedUsers} bị khóa',
              color: CareNestColors.danger,
            ),
          ],
        ),
      ],
    ),
  );
}

class _MasterDataPanel extends StatelessWidget {
  const _MasterDataPanel({required this.data});
  final AdminMasterDataOverview data;

  @override
  Widget build(BuildContext context) => ModeratorPanel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Dữ liệu nền',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        const Text(
          'Theo dõi trạng thái kỹ năng và mẫu hợp đồng.',
          style: TextStyle(color: CareNestColors.muted, fontSize: 12),
        ),
        const SizedBox(height: 18),
        _MasterDataRow(
          icon: Icons.auto_awesome_outlined,
          label: 'Kỹ năng chăm sóc',
          total: data.totalSkills,
          active: data.activeSkills,
          inactive: data.inactiveSkills,
        ),
        const Divider(height: 26),
        _MasterDataRow(
          icon: Icons.description_outlined,
          label: 'Mẫu hợp đồng',
          total: data.totalContractTemplates,
          active: data.activeContractTemplates,
          inactive: data.inactiveContractTemplates,
        ),
      ],
    ),
  );
}

class _MasterDataRow extends StatelessWidget {
  const _MasterDataRow({
    required this.icon,
    required this.label,
    required this.total,
    required this.active,
    required this.inactive,
  });
  final IconData icon;
  final String label;
  final int total;
  final int active;
  final int inactive;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: CareNestColors.mist,
          borderRadius: BorderRadius.circular(11),
        ),
        child: Icon(icon, color: CareNestColors.forest),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
      ),
      Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            '$total',
            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
          ),
          Text(
            '$active hoạt động · $inactive ẩn',
            style: const TextStyle(color: CareNestColors.muted, fontSize: 11),
          ),
        ],
      ),
    ],
  );
}

class _AnnouncementsPanel extends StatelessWidget {
  const _AnnouncementsPanel({required this.data});
  final AdminAnnouncementOverview data;

  @override
  Widget build(BuildContext context) => ModeratorPanel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Thông báo hệ thống',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 20),
        _AnnouncementValue(
          label: 'Đang hiển thị',
          value: data.activeAnnouncements,
          color: CareNestColors.forest,
        ),
        const SizedBox(height: 15),
        _AnnouncementValue(
          label: 'Đã lưu trữ',
          value: data.archivedAnnouncements,
          color: CareNestColors.muted,
        ),
        const SizedBox(height: 15),
        _AnnouncementValue(
          label: 'Tạo trong 7 ngày',
          value: data.createdLast7Days,
          color: const Color(0xFF3577A5),
        ),
      ],
    ),
  );
}

class _AnnouncementValue extends StatelessWidget {
  const _AnnouncementValue({
    required this.label,
    required this.value,
    required this.color,
  });
  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
      const SizedBox(width: 9),
      Expanded(child: Text(label)),
      Text(
        '$value',
        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
      ),
    ],
  );
}

class _AuditPanel extends StatelessWidget {
  const _AuditPanel({required this.data, this.onOpenAll});
  final AdminAuditOverview data;
  final VoidCallback? onOpenAll;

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
                  title: 'Nhật ký hoạt động',
                  subtitle: 'Các thay đổi hệ thống gần đây.',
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
              if (onOpenAll != null)
                IconButton(
                  tooltip: 'Xem tất cả nhật ký',
                  onPressed: onOpenAll,
                  icon: const Icon(Icons.arrow_forward_rounded),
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
                _auditLabel(activity.action),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
              subtitle: Text(
                _auditSubtitle(activity),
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

String _auditLabel(String action) {
  final parts = action.split('.');
  return parts.isEmpty
      ? 'Hoạt động hệ thống'
      : parts.last.replaceAllMapped(
          RegExp(r'([a-z])([A-Z])'),
          (match) => '${match.group(1)} ${match.group(2)}',
        );
}

String _auditSubtitle(AdminAuditActivity activity) {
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
