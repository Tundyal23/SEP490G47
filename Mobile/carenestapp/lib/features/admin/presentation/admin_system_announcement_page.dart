import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../moderator/presentation/widgets/moderator_widgets.dart';
import '../data/admin_system_announcement_service.dart';
import '../models/admin_system_announcement_models.dart';
import 'widgets/admin_full_width_table.dart';

class AdminSystemAnnouncementPage extends StatefulWidget {
  const AdminSystemAnnouncementPage({super.key});

  @override
  State<AdminSystemAnnouncementPage> createState() =>
      _AdminSystemAnnouncementPageState();
}

class _AdminSystemAnnouncementPageState
    extends State<AdminSystemAnnouncementPage> {
  final _service = AdminSystemAnnouncementService();
  final _searchController = TextEditingController();

  AdminSystemAnnouncementListPage? _result;
  List<String> _roles = const [];
  bool? _isArchived;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load({int page = 1}) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final values = await Future.wait([
        _service.getAnnouncements(
          search: _searchController.text,
          isArchived: _isArchived,
          page: page,
        ),
        if (_roles.isEmpty) _service.getTargetRoles() else Future.value(_roles),
      ]);
      if (!mounted) return;
      setState(() {
        _result = values[0] as AdminSystemAnnouncementListPage;
        _roles = List<String>.from(values[1] as List);
      });
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Không thể tải thông báo hệ thống.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _notify(String message, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error ? CareNestColors.danger : CareNestColors.forest,
      ),
    );
  }

  Future<void> _run(
    Future<void> Function() action,
    String successMessage,
  ) async {
    try {
      await action();
      if (!mounted) return;
      _notify(successMessage);
      await _load(page: _result?.page ?? 1);
    } on ApiException catch (error) {
      if (mounted) _notify(error.message, error: true);
    } catch (_) {
      if (mounted) _notify('Không thể hoàn tất thao tác.', error: true);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      ModeratorPageHeader(
        title: 'Quản lý',
        highlight: 'thông báo hệ thống',
        subtitle: 'Gửi thông tin chung đến các nhóm tài khoản và theo dõi mức độ đã đọc.',
        actionLabel: 'Tạo thông báo',
        actionIcon: Icons.campaign_outlined,
        onAction: _showComposer,
      ),
      const SizedBox(height: 22),
      _buildFilters(),
      const SizedBox(height: 18),
      if (_loading && _result == null)
        const _LoadingPanel()
      else if (_error != null && _result == null)
        ModeratorErrorPanel(message: _error!, onRetry: _load)
      else ...[
        _buildSummary(),
        const SizedBox(height: 18),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: ModeratorErrorPanel(message: _error!, onRetry: _load),
          ),
        _buildTable(),
      ],
    ],
  );

  Widget _buildFilters() => ModeratorPanel(
    child: LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 760;
        final search = TextField(
          controller: _searchController,
          onSubmitted: (_) => _load(),
          textInputAction: TextInputAction.search,
          decoration: const InputDecoration(
            hintText: 'Tìm theo tiêu đề hoặc nội dung thông báo...',
            prefixIcon: Icon(Icons.search_rounded),
          ),
        );
        final status = DropdownButtonFormField<bool?>(
          initialValue: _isArchived,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'Trạng thái',
            prefixIcon: Icon(Icons.filter_list_rounded),
          ),
          items: const [
            DropdownMenuItem<bool?>(
              value: null,
              child: Text('Tất cả trạng thái'),
            ),
            DropdownMenuItem(value: false, child: Text('Đang hiển thị')),
            DropdownMenuItem(value: true, child: Text('Đã lưu trữ')),
          ],
          onChanged: (value) => setState(() => _isArchived = value),
        );
        final action = FilledButton.icon(
          onPressed: _loading ? null : _load,
          icon: const Icon(Icons.search_rounded, size: 19),
          label: const Text('Tìm kiếm'),
        );
        if (compact) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              search,
              const SizedBox(height: 12),
              status,
              const SizedBox(height: 14),
              action,
            ],
          );
        }
        return Row(
          children: [
            Expanded(child: search),
            const SizedBox(width: 12),
            SizedBox(width: 230, child: status),
            const SizedBox(width: 12),
            action,
          ],
        );
      },
    ),
  );

  Widget _buildSummary() {
    final announcements = _result?.items ?? const <AdminSystemAnnouncement>[];
    final active = announcements.where((item) => !item.isArchived).length;
    final archived = announcements.where((item) => item.isArchived).length;
    final recipients = announcements.fold<int>(
      0,
      (total, item) => total + item.recipientCount,
    );
    final unread = announcements.fold<int>(
      0,
      (total, item) => total + item.unreadCount,
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final cards = [
          _SummaryCard(
            icon: Icons.campaign_outlined,
            label: 'Đang hiển thị',
            value: '$active',
            color: CareNestColors.forest,
          ),
          _SummaryCard(
            icon: Icons.archive_outlined,
            label: 'Đã lưu trữ',
            value: '$archived',
            color: CareNestColors.muted,
          ),
          _SummaryCard(
            icon: Icons.groups_rounded,
            label: 'Người nhận',
            value: '$recipients',
            color: const Color(0xFF3577A5),
          ),
          _SummaryCard(
            icon: Icons.mark_email_unread_outlined,
            label: 'Chưa đọc',
            value: '$unread',
            color: CareNestColors.peach,
          ),
        ];
        final columns = constraints.maxWidth >= 1080
            ? 4
            : constraints.maxWidth >= 620
            ? 2
            : 1;
        final gap = 12.0;
        final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final card in cards) SizedBox(width: width, child: card),
          ],
        );
      },
    );
  }

  Widget _buildTable() {
    final result = _result;
    if (result == null) return const SizedBox.shrink();
    return ModeratorPanel(
      padding: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
            child: Row(
              children: [
                const Icon(
                  Icons.notifications_active_outlined,
                  color: CareNestColors.forest,
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Danh sách thông báo',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                  ),
                ),
                Text(
                  '${result.total} thông báo',
                  style: const TextStyle(color: CareNestColors.muted),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          if (result.items.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 54, horizontal: 24),
              child: Column(
                children: [
                  Icon(
                    Icons.notifications_off_outlined,
                    size: 42,
                    color: CareNestColors.muted,
                  ),
                  SizedBox(height: 12),
                  Text('Chưa có thông báo phù hợp.'),
                ],
              ),
            )
          else ...[
            AdminFullWidthTable(
              table: DataTable(
                headingRowColor: const WidgetStatePropertyAll(
                  CareNestColors.mist,
                ),
                columns: const [
                  DataColumn(label: Text('THÔNG BÁO')),
                  DataColumn(label: Text('ĐỐI TƯỢNG')),
                  DataColumn(label: Text('PHÁT HÀNH')),
                  DataColumn(label: Text('ĐÃ ĐỌC')),
                  DataColumn(label: Text('TRẠNG THÁI')),
                  DataColumn(label: Text('THAO TÁC')),
                ],
                rows: result.items.map(_row).toList(),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
              child: ModeratorPagination(
                page: result.page,
                totalPages: result.totalPages,
                onPageChanged: (page) => _load(page: page),
              ),
            ),
          ],
        ],
      ),
    );
  }

  DataRow _row(AdminSystemAnnouncement item) => DataRow(
    cells: [
      DataCell(
        SizedBox(
          width: 310,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 2),
              Text(
                item.contentPreview,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  color: CareNestColors.muted,
                ),
              ),
            ],
          ),
        ),
      ),
      DataCell(
        SizedBox(
          width: 180,
          child: Text(
            item.audienceLabel,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
      DataCell(
        SizedBox(
          width: 145,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${item.recipientCount} người nhận'),
              Text(
                _date(item.createdAt),
                style: const TextStyle(
                  fontSize: 12,
                  color: CareNestColors.muted,
                ),
              ),
            ],
          ),
        ),
      ),
      DataCell(
        ModeratorStatusChip(
          label: '${item.readCount} đọc • ${item.unreadCount} chưa đọc',
          color: item.unreadCount == 0
              ? CareNestColors.forest
              : CareNestColors.peach,
          icon: Icons.visibility_outlined,
        ),
      ),
      DataCell(
        ModeratorStatusChip(
          label: item.isArchived ? 'Đã lưu trữ' : 'Đang hiển thị',
          color: item.isArchived ? CareNestColors.muted : CareNestColors.forest,
          icon: item.isArchived
              ? Icons.archive_outlined
              : Icons.check_circle_outline,
        ),
      ),
      DataCell(
        PopupMenuButton<String>(
          tooltip: 'Thao tác',
          onSelected: (action) {
            switch (action) {
              case 'detail':
                _showDetail(item);
              case 'edit':
                _showComposer(item);
              case 'status':
                _showStatusDialog(item);
            }
          },
          itemBuilder: (context) => [
            const PopupMenuItem(
              value: 'detail',
              child: _ActionMenuItem(Icons.visibility_outlined, 'Xem chi tiết'),
            ),
            if (!item.isArchived)
              const PopupMenuItem(
                value: 'edit',
                child: _ActionMenuItem(Icons.edit_outlined, 'Chỉnh sửa'),
              ),
            PopupMenuItem(
              value: 'status',
              child: _ActionMenuItem(
                item.isArchived
                    ? Icons.unarchive_outlined
                    : Icons.archive_outlined,
                item.isArchived ? 'Khôi phục' : 'Lưu trữ',
                danger: !item.isArchived,
              ),
            ),
          ],
        ),
      ),
    ],
  );

  Future<void> _showDetail(AdminSystemAnnouncement item) async {
    try {
      final detail = await _service.getDetail(item.id);
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Row(
            children: [
              const Icon(Icons.campaign_outlined, color: CareNestColors.forest),
              const SizedBox(width: 10),
              Expanded(child: Text(detail.title)),
            ],
          ),
          content: SizedBox(
            width: 560,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _detailLine('Đối tượng nhận', detail.audienceLabel),
                  _detailLine('Thời điểm gửi', _date(detail.createdAt)),
                  _detailLine(
                    'Trạng thái',
                    detail.isArchived ? 'Đã lưu trữ' : 'Đang hiển thị',
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Nội dung',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 7),
                  Text(detail.content, style: const TextStyle(height: 1.55)),
                  const SizedBox(height: 20),
                  _DeliverySummary(detail: detail),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Đóng'),
            ),
          ],
        ),
      );
    } on ApiException catch (error) {
      if (mounted) _notify(error.message, error: true);
    }
  }

  Widget _detailLine(String label, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 9),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 130,
          child: Text(
            label,
            style: const TextStyle(color: CareNestColors.muted),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    ),
  );

  Future<void> _showComposer([AdminSystemAnnouncement? existing]) async {
    final title = TextEditingController(text: existing?.title);
    final content = TextEditingController();
    var targetType = 'All';
    String? targetRole;
    var submitting = false;
    if (existing != null) {
      try {
        final detail = await _service.getDetail(existing.id);
        content.text = detail.content;
      } on ApiException catch (error) {
        if (mounted) _notify(error.message, error: true);
        title.dispose();
        content.dispose();
        return;
      }
    }
    if (!mounted) {
      title.dispose();
      content.dispose();
      return;
    }
    await showDialog<void>(
      context: context,
      barrierDismissible: !submitting,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(
            existing == null ? 'Tạo thông báo hệ thống' : 'Chỉnh sửa thông báo',
          ),
          content: SizedBox(
            width: 580,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: title,
                    maxLength: 200,
                    decoration: const InputDecoration(
                      labelText: 'Tiêu đề',
                      prefixIcon: Icon(Icons.title_rounded),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: content,
                    maxLength: 1000,
                    minLines: 5,
                    maxLines: 8,
                    decoration: const InputDecoration(
                      labelText: 'Nội dung',
                      alignLabelWithHint: true,
                      prefixIcon: Icon(Icons.subject_rounded),
                    ),
                  ),
                  if (existing == null) ...[
                    const SizedBox(height: 8),
                    const Text(
                      'Đối tượng nhận',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 8),
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(
                          value: 'All',
                          icon: Icon(Icons.groups_rounded),
                          label: Text('Tất cả'),
                        ),
                        ButtonSegment(
                          value: 'Role',
                          icon: Icon(Icons.group_outlined),
                          label: Text('Theo role'),
                        ),
                      ],
                      selected: {targetType},
                      onSelectionChanged: (value) => setDialogState(() {
                        targetType = value.first;
                        if (targetType == 'All') targetRole = null;
                      }),
                    ),
                    if (targetType == 'Role') ...[
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: targetRole,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Role nhận thông báo',
                          prefixIcon: Icon(Icons.badge_outlined),
                        ),
                        items: _roles
                            .map(
                              (role) => DropdownMenuItem(
                                value: role,
                                child: Text(roleLabel(role)),
                              ),
                            )
                            .toList(),
                        onChanged: (value) =>
                            setDialogState(() => targetRole = value),
                      ),
                    ],
                    const SizedBox(height: 10),
                    const Text(
                      'Thông báo sẽ được gửi ngay sau khi xác nhận.',
                      style: TextStyle(
                        color: CareNestColors.muted,
                        fontSize: 12,
                      ),
                    ),
                  ] else
                    const Padding(
                      padding: EdgeInsets.only(top: 10),
                      child: Text(
                        'Việc lưu sẽ cập nhật nội dung bản thông báo đã gửi và được ghi vào audit log.',
                        style: TextStyle(
                          color: CareNestColors.muted,
                          fontSize: 12,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: submitting
                  ? null
                  : () => Navigator.of(dialogContext).pop(),
              child: const Text('Hủy'),
            ),
            FilledButton.icon(
              onPressed: submitting
                  ? null
                  : () async {
                      final titleValue = title.text.trim();
                      final contentValue = content.text.trim();
                      if (titleValue.length < 2 || contentValue.length < 2) {
                        _notify(
                          'Tiêu đề và nội dung phải có ít nhất 2 ký tự.',
                          error: true,
                        );
                        return;
                      }
                      if (targetType == 'Role' && targetRole == null) {
                        _notify('Hãy chọn role nhận thông báo.', error: true);
                        return;
                      }
                      setDialogState(() => submitting = true);
                      try {
                        if (existing == null) {
                          await _service.create(
                            title: titleValue,
                            content: contentValue,
                            targetType: targetType,
                            targetRole: targetRole,
                          );
                        } else {
                          await _service.update(
                            existing.id,
                            title: titleValue,
                            content: contentValue,
                          );
                        }
                        if (!mounted || !dialogContext.mounted) return;
                        Navigator.of(dialogContext).pop();
                        _notify(
                          existing == null
                              ? 'Đã gửi thông báo hệ thống.'
                              : 'Đã cập nhật thông báo.',
                        );
                        await _load(page: _result?.page ?? 1);
                      } on ApiException catch (error) {
                        if (mounted) _notify(error.message, error: true);
                        if (dialogContext.mounted) {
                          setDialogState(() => submitting = false);
                        }
                      } catch (_) {
                        if (mounted) {
                          _notify('Không thể hoàn tất thao tác.', error: true);
                        }
                        if (dialogContext.mounted) {
                          setDialogState(() => submitting = false);
                        }
                      }
                    },
              icon: Icon(
                existing == null ? Icons.send_rounded : Icons.save_outlined,
              ),
              label: Text(existing == null ? 'Gửi thông báo' : 'Lưu thay đổi'),
            ),
          ],
        ),
      ),
    );
    title.dispose();
    content.dispose();
  }

  Future<void> _showStatusDialog(AdminSystemAnnouncement item) async {
    final reason = TextEditingController();
    final willArchive = !item.isArchived;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(willArchive ? 'Lưu trữ thông báo' : 'Khôi phục thông báo'),
        content: SizedBox(
          width: 480,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                willArchive
                    ? 'Thông báo sẽ không còn hiển thị trong trung tâm thông báo của người nhận.'
                    : 'Thông báo sẽ được hiển thị trở lại với các người nhận ban đầu.',
              ),
              const SizedBox(height: 16),
              TextField(
                controller: reason,
                maxLength: 500,
                minLines: 3,
                maxLines: 5,
                decoration: const InputDecoration(
                  labelText: 'Lý do',
                  alignLabelWithHint: true,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Hủy'),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: willArchive
                  ? CareNestColors.danger
                  : CareNestColors.forest,
            ),
            onPressed: () async {
              if (reason.text.trim().isEmpty) {
                _notify('Hãy nhập lý do thực hiện thao tác.', error: true);
                return;
              }
              Navigator.of(dialogContext).pop();
              await _run(
                () => _service.updateStatus(
                  item.id,
                  isArchived: willArchive,
                  reason: reason.text.trim(),
                ),
                willArchive
                    ? 'Đã lưu trữ thông báo.'
                    : 'Đã khôi phục thông báo.',
              );
            },
            icon: Icon(
              willArchive ? Icons.archive_outlined : Icons.unarchive_outlined,
            ),
            label: Text(willArchive ? 'Lưu trữ' : 'Khôi phục'),
          ),
        ],
      ),
    );
    reason.dispose();
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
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
        const SizedBox(width: 13),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(color: CareNestColors.muted)),
              const SizedBox(height: 3),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 24,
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

class _DeliverySummary extends StatelessWidget {
  const _DeliverySummary({required this.detail});

  final AdminSystemAnnouncementDetail detail;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: CareNestColors.mist,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: CareNestColors.border),
    ),
    child: Row(
      children: [
        Expanded(
          child: _count(
            'Người nhận',
            detail.recipientCount,
            CareNestColors.forest,
          ),
        ),
        Expanded(
          child: _count('Đã đọc', detail.readCount, const Color(0xFF3577A5)),
        ),
        Expanded(
          child: _count('Chưa đọc', detail.unreadCount, CareNestColors.peach),
        ),
      ],
    ),
  );

  Widget _count(String label, int value, Color color) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: const TextStyle(fontSize: 12, color: CareNestColors.muted),
      ),
      const SizedBox(height: 2),
      Text(
        '$value',
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w800,
          fontSize: 20,
        ),
      ),
    ],
  );
}

class _ActionMenuItem extends StatelessWidget {
  const _ActionMenuItem(this.icon, this.label, {this.danger = false});

  final IconData icon;
  final String label;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final color = danger ? CareNestColors.danger : CareNestColors.ink;
    return Row(
      children: [
        Icon(icon, size: 19, color: color),
        const SizedBox(width: 10),
        Text(label, style: TextStyle(color: color)),
      ],
    );
  }
}

class _LoadingPanel extends StatelessWidget {
  const _LoadingPanel();

  @override
  Widget build(BuildContext context) => const ModeratorPanel(
    child: Padding(
      padding: EdgeInsets.symmetric(vertical: 74),
      child: Center(child: CircularProgressIndicator()),
    ),
  );
}

String _date(DateTime? value) {
  if (value == null) return 'Chưa cập nhật';
  String two(int number) => number.toString().padLeft(2, '0');
  final local = value.toLocal();
  return '${two(local.day)}/${two(local.month)}/${local.year} ${two(local.hour)}:${two(local.minute)}';
}
