import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../data/moderator_care_request_service.dart';
import '../models/moderator_care_request_models.dart';
import 'widgets/moderator_widgets.dart';

class CareRequestModerationPage extends StatefulWidget {
  const CareRequestModerationPage({super.key, this.initialRequestId});

  final String? initialRequestId;

  @override
  State<CareRequestModerationPage> createState() =>
      _CareRequestModerationPageState();
}

class _CareRequestModerationPageState extends State<CareRequestModerationPage> {
  final _service = ModeratorCareRequestService();
  final _searchController = TextEditingController();
  ModeratorCareRequestPageResult? _result;
  int? _moderationStatus = 0;
  int? _status;
  int _page = 1;
  bool _loading = true;
  String? _error;
  String? _detailId;

  @override
  void initState() {
    super.initState();
    _detailId = widget.initialRequestId;
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await _service.getRequests(
        moderationStatus: _moderationStatus,
        status: _status,
        search: _searchController.text,
        page: _page,
      );
      if (!mounted) return;
      setState(() => _result = result);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _applyFilters() {
    _page = 1;
    _load();
  }

  @override
  Widget build(BuildContext context) {
    if (_detailId != null) {
      return _CareRequestDetailPage(
        requestId: _detailId!,
        service: _service,
        onBack: () => setState(() => _detailId = null),
        onChanged: _load,
      );
    }
    final result = _result;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ModeratorPageHeader(
          title: 'Duyệt',
          highlight: 'bài đăng',
          subtitle:
              'Kiểm tra yêu cầu chăm sóc trước khi hiển thị cho Caregiver.',
          actionLabel: _loading ? 'Đang tải...' : 'Làm mới',
          actionIcon: Icons.refresh_rounded,
          onAction: _loading ? () {} : _load,
        ),
        const SizedBox(height: 22),
        _CareFilters(
          searchController: _searchController,
          moderationStatus: _moderationStatus,
          status: _status,
          loading: _loading,
          onModerationChanged: (value) {
            setState(() => _moderationStatus = value);
            _applyFilters();
          },
          onStatusChanged: (value) {
            setState(() => _status = value);
            _applyFilters();
          },
          onSubmitted: _applyFilters,
        ),
        const SizedBox(height: 18),
        if (_loading && result == null)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 88),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_error != null && result == null)
          ModeratorErrorPanel(message: _error!, onRetry: _load)
        else
          _CareRequestList(
            result:
                result ??
                const ModeratorCareRequestPageResult(
                  items: [],
                  totalCount: 0,
                  page: 1,
                  pageSize: 10,
                ),
            loading: _loading,
            onOpen: (id) => setState(() => _detailId = id),
            onPageChanged: (page) {
              _page = page;
              _load();
            },
          ),
      ],
    );
  }
}

class _CareFilters extends StatelessWidget {
  const _CareFilters({
    required this.searchController,
    required this.moderationStatus,
    required this.status,
    required this.loading,
    required this.onModerationChanged,
    required this.onStatusChanged,
    required this.onSubmitted,
  });
  final TextEditingController searchController;
  final int? moderationStatus;
  final int? status;
  final bool loading;
  final ValueChanged<int?> onModerationChanged;
  final ValueChanged<int?> onStatusChanged;
  final VoidCallback onSubmitted;

  @override
  Widget build(BuildContext context) => ModeratorPanel(
    padding: const EdgeInsets.all(14),
    child: LayoutBuilder(
      builder: (context, constraints) {
        final narrow = constraints.maxWidth < 780;
        final search = TextField(
          controller: searchController,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => onSubmitted(),
          decoration: const InputDecoration(
            hintText: 'Tìm theo tiêu đề hoặc Gia đình đăng...',
            prefixIcon: Icon(Icons.search_rounded),
            isDense: true,
          ),
        );
        final moderation = DropdownButtonFormField<int?>(
          initialValue: moderationStatus,
          isExpanded: true,
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.fact_check_outlined),
            isDense: true,
          ),
          items: const [
            DropdownMenuItem(value: null, child: Text('Tất cả kiểm duyệt')),
            DropdownMenuItem(value: 0, child: Text('Chờ duyệt')),
            DropdownMenuItem(value: 2, child: Text('Đã duyệt')),
            DropdownMenuItem(value: 1, child: Text('Bị từ chối')),
          ],
          onChanged: onModerationChanged,
        );
        final visibility = DropdownButtonFormField<int?>(
          initialValue: status,
          isExpanded: true,
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.visibility_outlined),
            isDense: true,
          ),
          items: const [
            DropdownMenuItem(value: null, child: Text('Tất cả hiển thị')),
            DropdownMenuItem(value: 1, child: Text('Công khai')),
            DropdownMenuItem(value: 2, child: Text('Đã ẩn')),
            DropdownMenuItem(value: 3, child: Text('Hết hạn')),
          ],
          onChanged: onStatusChanged,
        );
        final button = FilledButton.icon(
          onPressed: loading ? null : onSubmitted,
          icon: const Icon(Icons.search_rounded, size: 18),
          label: const Text('Tìm kiếm'),
        );
        if (narrow) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              search,
              const SizedBox(height: 10),
              moderation,
              const SizedBox(height: 10),
              visibility,
              const SizedBox(height: 10),
              button,
            ],
          );
        }
        return Row(
          children: [
            Expanded(flex: 3, child: search),
            const SizedBox(width: 10),
            Expanded(flex: 2, child: moderation),
            const SizedBox(width: 10),
            Expanded(flex: 2, child: visibility),
            const SizedBox(width: 10),
            button,
          ],
        );
      },
    ),
  );
}

class _CareRequestList extends StatelessWidget {
  const _CareRequestList({
    required this.result,
    required this.loading,
    required this.onOpen,
    required this.onPageChanged,
  });
  final ModeratorCareRequestPageResult result;
  final bool loading;
  final ValueChanged<String> onOpen;
  final ValueChanged<int> onPageChanged;

  @override
  Widget build(BuildContext context) => ModeratorPanel(
    padding: EdgeInsets.zero,
    clipBehavior: Clip.antiAlias,
    child: Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
          child: Row(
            children: [
              Text(
                'Hiển thị ${result.items.length} trên ${result.totalCount} bài đăng',
                style: const TextStyle(color: CareNestColors.muted),
              ),
              const Spacer(),
              const _Legend(color: Color(0xFFE77B43), label: 'Chờ duyệt'),
              const SizedBox(width: 12),
              const _Legend(color: CareNestColors.forest, label: 'Đã duyệt'),
            ],
          ),
        ),
        const Divider(height: 1),
        if (loading)
          const LinearProgressIndicator(minHeight: 2)
        else
          const SizedBox(height: 2),
        if (result.items.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 66),
            child: Column(
              children: [
                Icon(
                  Icons.assignment_turned_in_outlined,
                  size: 42,
                  color: CareNestColors.muted,
                ),
                SizedBox(height: 12),
                Text('Không có bài đăng phù hợp.'),
              ],
            ),
          )
        else
          LayoutBuilder(
            builder: (context, constraints) => constraints.maxWidth >= 880
                ? _CareRequestTable(items: result.items, onOpen: onOpen)
                : _CareRequestCards(items: result.items, onOpen: onOpen),
          ),
        if (result.totalCount > 0) ...[
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 10),
            child: ModeratorPagination(
              page: result.page,
              totalPages: result.totalPages,
              onPageChanged: onPageChanged,
            ),
          ),
        ],
      ],
    ),
  );
}

class _CareRequestTable extends StatelessWidget {
  const _CareRequestTable({required this.items, required this.onOpen});
  final List<ModeratorCareRequest> items;
  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: ConstrainedBox(
        constraints: BoxConstraints(minWidth: constraints.maxWidth),
        child: DataTable(
          headingRowHeight: 48,
          columnSpacing: 22,
          columns: const [
            DataColumn(label: Text('#')),
            DataColumn(label: Text('BÀI ĐĂNG')),
            DataColumn(label: Text('GIA ĐÌNH ĐĂNG')),
            DataColumn(label: Text('KHU VỰC')),
            DataColumn(label: Text('MỨC LƯƠNG')),
            DataColumn(label: Text('NGÀY TẠO')),
            DataColumn(label: Text('KIỂM DUYỆT')),
            DataColumn(label: Text('HIỂN THỊ')),
            DataColumn(label: Text('HÀNH ĐỘNG')),
          ],
          rows: items.asMap().entries.map((entry) {
            final item = entry.value;
            return DataRow(
              cells: [
                DataCell(Text('${entry.key + 1}')),
                DataCell(
                  SizedBox(
                    width: 170,
                    child: Text(
                      item.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                DataCell(
                  SizedBox(
                    width: 150,
                    child: Text(
                      item.familyName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                DataCell(
                  SizedBox(
                    width: 150,
                    child: Text(
                      item.locationLabel.isEmpty
                          ? 'Chưa cập nhật'
                          : item.locationLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                DataCell(Text(_rateLabel(item))),
                DataCell(Text(_dateTime(item.createdAt))),
                DataCell(_ModerationChip(status: item.moderationStatus)),
                DataCell(_VisibilityChip(status: item.status)),
                DataCell(
                  IconButton(
                    tooltip: 'Xem chi tiết',
                    onPressed: () => onOpen(item.id),
                    icon: const Icon(Icons.visibility_outlined),
                  ),
                ),
              ],
            );
          }).toList(),
        ),
      ),
    ),
  );
}

class _CareRequestCards extends StatelessWidget {
  const _CareRequestCards({required this.items, required this.onOpen});
  final List<ModeratorCareRequest> items;
  final ValueChanged<String> onOpen;
  @override
  Widget build(BuildContext context) => Column(
    children:
        items
            .map(
              (item) => InkWell(
                onTap: () => onOpen(item.id),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const CircleAvatar(
                        backgroundColor: Color(0xFFE3F1EC),
                        foregroundColor: CareNestColors.forest,
                        child: Icon(Icons.assignment_outlined),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.title,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${item.familyName} • ${item.locationLabel.isEmpty ? 'Chưa cập nhật khu vực' : item.locationLabel}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: CareNestColors.muted,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                _ModerationChip(status: item.moderationStatus),
                                _VisibilityChip(status: item.status),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded),
                    ],
                  ),
                ),
              ),
            )
            .expand((item) => [item, const Divider(height: 1)])
            .toList()
          ..removeLast(),
  );
}

class _CareRequestDetailPage extends StatefulWidget {
  const _CareRequestDetailPage({
    required this.requestId,
    required this.service,
    required this.onBack,
    required this.onChanged,
  });
  final String requestId;
  final ModeratorCareRequestService service;
  final VoidCallback onBack;
  final Future<void> Function() onChanged;
  @override
  State<_CareRequestDetailPage> createState() => _CareRequestDetailPageState();
}

class _CareRequestDetailPageState extends State<_CareRequestDetailPage> {
  ModeratorCareRequest? _item;
  String? _error;
  bool _loading = true;
  bool _deactivating = false;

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
      final value = await widget.service.getDetail(widget.requestId);
      if (mounted) setState(() => _item = value);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _deactivate() async {
    final confirmed =
        await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Vô hiệu hóa bài đăng?'),
            content: const Text(
              'Bài đăng sẽ bị ẩn khỏi danh sách công khai và Gia đình sẽ nhận thông báo.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Hủy'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Vô hiệu hóa'),
              ),
            ],
          ),
        ) ??
        false;
    if (!confirmed) return;
    setState(() => _deactivating = true);
    try {
      await widget.service.deactivate(widget.requestId);
      await widget.onChanged();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Đã vô hiệu hóa bài đăng.'),
          backgroundColor: CareNestColors.forest,
        ),
      );
      widget.onBack();
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.message),
            backgroundColor: CareNestColors.danger,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _deactivating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading && _item == null) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 100),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_error != null && _item == null) {
      return ModeratorErrorPanel(message: _error!, onRetry: _load);
    }
    final item = _item;
    if (item == null) return const SizedBox.shrink();
    final reviewable = item.moderationStatus == 0;
    final main = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _CareInfoPanel(item: item),
        const SizedBox(height: 16),
        _JobRequirementsPanel(item: item),
        const SizedBox(height: 16),
        _SchedulePanel(slots: item.scheduleSlots),
        if (item.moderationStatus != 0) ...[
          const SizedBox(height: 16),
          _ModerationHistoryPanel(item: item),
        ],
        if (reviewable) ...[
          const SizedBox(height: 16),
          _ReviewActionsPanel(
            item: item,
            service: widget.service,
            onSaved: () async {
              await widget.onChanged();
              await _load();
            },
          ),
        ],
      ],
    );
    final side = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _FamilyPanel(item: item),
        const SizedBox(height: 16),
        _PublicationPanel(item: item),
        if (item.moderationStatus == 2 && item.status == 1) ...[
          const SizedBox(height: 16),
          _DeactivatePanel(loading: _deactivating, onDeactivate: _deactivate),
        ],
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ModeratorPageHeader(
          title: 'Kiểm duyệt',
          highlight: 'bài đăng',
          subtitle:
              'Đối chiếu thông tin trước khi quyết định hiển thị bài đăng.',
          actionLabel: 'Quay lại danh sách',
          actionIcon: Icons.arrow_back_rounded,
          onAction: widget.onBack,
        ),
        const SizedBox(height: 22),
        LayoutBuilder(
          builder: (context, constraints) => constraints.maxWidth < 1040
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [main, const SizedBox(height: 16), side],
                )
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 2, child: main),
                    const SizedBox(width: 18),
                    SizedBox(width: 350, child: side),
                  ],
                ),
        ),
      ],
    );
  }
}

class _CareInfoPanel extends StatelessWidget {
  const _CareInfoPanel({required this.item});
  final ModeratorCareRequest item;
  @override
  Widget build(BuildContext context) => ModeratorPanel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.article_outlined, color: CareNestColors.forest),
            const SizedBox(width: 9),
            const Text(
              'Thông tin bài đăng',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            const Spacer(),
            _ModerationChip(status: item.moderationStatus),
          ],
        ),
        const SizedBox(height: 16),
        _Field(label: 'Tiêu đề', value: item.title),
        const SizedBox(height: 12),
        _Field(label: 'Mô tả công việc', value: item.description),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth >= 620
                ? (constraints.maxWidth - 12) / 2
                : constraints.maxWidth;
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                SizedBox(
                  width: width,
                  child: _Field(
                    label: 'Khu vực',
                    value: item.locationLabel.isEmpty
                        ? 'Chưa cập nhật'
                        : item.locationLabel,
                  ),
                ),
                SizedBox(
                  width: width,
                  child: _Field(
                    label: 'Ngày tạo',
                    value: _dateTime(item.createdAt),
                  ),
                ),
              ],
            );
          },
        ),
      ],
    ),
  );
}

class _JobRequirementsPanel extends StatelessWidget {
  const _JobRequirementsPanel({required this.item});
  final ModeratorCareRequest item;
  @override
  Widget build(BuildContext context) => ModeratorPanel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Chi phí và yêu cầu',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _InfoPill(
              icon: Icons.payments_outlined,
              label: 'Mức lương',
              value: _rateLabel(item),
            ),
            _InfoPill(
              icon: Icons.elderly_outlined,
              label: 'Người cao tuổi',
              value: item.numberOfElders == null
                  ? 'Chưa cập nhật'
                  : '${item.numberOfElders} người',
            ),
            _InfoPill(
              icon: Icons.person_outline_rounded,
              label: 'Độ tuổi Caregiver',
              value: _ageLabel(item),
            ),
            _InfoPill(
              icon: Icons.volunteer_activism_outlined,
              label: 'Loại chăm sóc',
              value: _careTypeLabel(item.careType),
            ),
          ],
        ),
        if (item.elderCharacteristic != null ||
            item.elderSpecialNeeds != null ||
            item.elderNotes != null) ...[
          const SizedBox(height: 16),
          const Text(
            'Thông tin người cao tuổi',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          if (item.elderCharacteristic != null)
            _Field(label: 'Đặc điểm', value: item.elderCharacteristic!),
          if (item.elderSpecialNeeds != null) ...[
            const SizedBox(height: 8),
            _Field(label: 'Nhu cầu đặc biệt', value: item.elderSpecialNeeds!),
          ],
          if (item.elderNotes != null) ...[
            const SizedBox(height: 8),
            _Field(label: 'Ghi chú', value: item.elderNotes!),
          ],
        ],
        const SizedBox(height: 16),
        const Text(
          'Kỹ năng yêu cầu',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 9),
        if (item.requirements.isEmpty)
          const Text(
            'Chưa chọn kỹ năng.',
            style: TextStyle(color: CareNestColors.muted),
          )
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: item.requirements
                .map(
                  (skill) => ModeratorStatusChip(
                    label: skill.skillName,
                    color: skill.isRequired
                        ? CareNestColors.forest
                        : CareNestColors.muted,
                    icon: skill.isRequired ? Icons.check_rounded : null,
                  ),
                )
                .toList(),
          ),
      ],
    ),
  );
}

class _SchedulePanel extends StatelessWidget {
  const _SchedulePanel({required this.slots});

  static const _visualDays = [1, 2, 3, 4, 5, 6, 0];
  static const _dayLabels = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];
  static const _timeLabels = ['Sáng', 'Chiều', 'Tối', 'Đêm'];

  final List<ModeratorCareScheduleSlot> slots;

  @override
  Widget build(BuildContext context) {
    final selectedSlots = slots
        .where((slot) => slot.isRequired)
        .map((slot) => '${slot.dayOfWeek}-${slot.timeSlot}')
        .toSet();

    return ModeratorPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Lịch ngày muốn tuyển',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          if (slots.isEmpty)
            const Text(
              'Chưa chọn lịch làm việc.',
              style: TextStyle(color: CareNestColors.muted),
            )
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final compact = constraints.maxWidth < 520;
                final labelWidth = compact ? 46.0 : 70.0;
                final dayWidth =
                    ((constraints.maxWidth - labelWidth - 24) /
                            _dayLabels.length)
                        .clamp(compact ? 33.0 : 44.0, compact ? 54.0 : 70.0)
                        .toDouble();
                final markerSize = (dayWidth - 7).clamp(24.0, 32.0).toDouble();
                return Container(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: CareNestColors.forest.withValues(alpha: .28),
                    ),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          SizedBox(width: labelWidth),
                          ..._dayLabels.map(
                            (label) => SizedBox(
                              width: dayWidth,
                              child: Center(
                                child: Text(
                                  label,
                                  style: const TextStyle(
                                    color: CareNestColors.ink,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      ...List.generate(_timeLabels.length, (time) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            children: [
                              SizedBox(
                                width: labelWidth,
                                child: Text(
                                  _timeLabels[time],
                                  style: const TextStyle(
                                    color: CareNestColors.ink,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              ..._visualDays.map((day) {
                                final selected = selectedSlots.contains(
                                  '$day-$time',
                                );
                                return SizedBox(
                                  width: dayWidth,
                                  child: Center(
                                    child: Container(
                                      width: markerSize,
                                      height: markerSize,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: selected
                                            ? CareNestColors.forest
                                            : const Color(0xFFFAFCFB),
                                        border: Border.all(
                                          color: selected
                                              ? CareNestColors.forest
                                              : const Color(0xFFD5E2DA),
                                        ),
                                        boxShadow: selected
                                            ? [
                                                BoxShadow(
                                                  color: CareNestColors.forest
                                                      .withValues(alpha: .24),
                                                  blurRadius: 10,
                                                ),
                                              ]
                                            : null,
                                      ),
                                      child: selected
                                          ? const Icon(
                                              Icons.check_rounded,
                                              color: Colors.white,
                                              size: 18,
                                            )
                                          : null,
                                    ),
                                  ),
                                );
                              }),
                            ],
                          ),
                        );
                      }),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

class _FamilyPanel extends StatelessWidget {
  const _FamilyPanel({required this.item});
  final ModeratorCareRequest item;
  @override
  Widget build(BuildContext context) => ModeratorPanel(
    child: Column(
      children: [
        Container(
          width: 62,
          height: 62,
          decoration: const BoxDecoration(
            color: CareNestColors.forest,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.family_restroom_outlined,
            color: Colors.white,
            size: 30,
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'GIA ĐÌNH ĐĂNG BÀI',
          style: TextStyle(fontSize: 11, color: CareNestColors.muted),
        ),
        const SizedBox(height: 5),
        Text(
          item.familyName,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 13),
        const Text(
          'EMAIL',
          style: TextStyle(fontSize: 11, color: CareNestColors.muted),
        ),
        const SizedBox(height: 4),
        Text(
          item.familyEmail,
          textAlign: TextAlign.center,
          style: const TextStyle(color: CareNestColors.muted),
        ),
        if (item.familyPhoneNumber != null) ...[
          const SizedBox(height: 12),
          const Text(
            'SỐ ĐIỆN THOẠI',
            style: TextStyle(fontSize: 11, color: CareNestColors.muted),
          ),
          const SizedBox(height: 4),
          Text(item.familyPhoneNumber!),
        ],
      ],
    ),
  );
}

class _PublicationPanel extends StatelessWidget {
  const _PublicationPanel({required this.item});
  final ModeratorCareRequest item;
  @override
  Widget build(BuildContext context) => ModeratorPanel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Trạng thái hiển thị',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 14),
        _VisibilityChip(status: item.status),
        if (item.publishedAt != null) ...[
          const SizedBox(height: 14),
          const _SideLabel('NGÀY HIỂN THỊ'),
          Text(_dateTime(item.publishedAt!)),
        ],
        if (item.expiresAt != null) ...[
          const SizedBox(height: 13),
          const _SideLabel('NGÀY HẾT HẠN'),
          Text(_dateTime(item.expiresAt!)),
        ],
        const SizedBox(height: 13),
        const _SideLabel('SỐ ĐƠN ỨNG TUYỂN'),
        Text('${item.applicationCount} đơn'),
      ],
    ),
  );
}

class _ModerationHistoryPanel extends StatelessWidget {
  const _ModerationHistoryPanel({required this.item});
  final ModeratorCareRequest item;
  @override
  Widget build(BuildContext context) => ModeratorPanel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Kết quả kiểm duyệt',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 14),
        if (item.moderatedByName != null)
          Text('Người xử lý: ${item.moderatedByName}'),
        if (item.moderatedAt != null) ...[
          const SizedBox(height: 6),
          Text('Thời gian: ${_dateTime(item.moderatedAt!)}'),
        ],
        if (item.moderationNote != null) ...[
          const SizedBox(height: 14),
          _Field(
            label: item.moderationStatus == 1
                ? 'Lý do từ chối'
                : 'Ghi chú kiểm duyệt',
            value: item.moderationNote!,
          ),
        ],
      ],
    ),
  );
}

class _DeactivatePanel extends StatelessWidget {
  const _DeactivatePanel({required this.loading, required this.onDeactivate});
  final bool loading;
  final VoidCallback onDeactivate;
  @override
  Widget build(BuildContext context) => ModeratorPanel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Quản lý hiển thị',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 7),
        const Text(
          'Ẩn bài đăng đang công khai khi có lý do cần xử lý.',
          style: TextStyle(color: CareNestColors.muted),
        ),
        const SizedBox(height: 14),
        OutlinedButton.icon(
          onPressed: loading ? null : onDeactivate,
          icon: const Icon(Icons.visibility_off_outlined),
          label: const Text('Vô hiệu hóa bài đăng'),
          style: OutlinedButton.styleFrom(
            foregroundColor: CareNestColors.danger,
          ),
        ),
      ],
    ),
  );
}

class _ReviewActionsPanel extends StatefulWidget {
  const _ReviewActionsPanel({
    required this.item,
    required this.service,
    required this.onSaved,
  });
  final ModeratorCareRequest item;
  final ModeratorCareRequestService service;
  final Future<void> Function() onSaved;
  @override
  State<_ReviewActionsPanel> createState() => _ReviewActionsPanelState();
}

class _ReviewActionsPanelState extends State<_ReviewActionsPanel> {
  bool _saving = false;
  Future<void> _review(int action, {String? note}) async {
    setState(() => _saving = true);
    try {
      await widget.service.review(
        id: widget.item.id,
        action: action,
        note: note,
      );
      await widget.onSaved();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              action == 1 ? 'Đã duyệt bài đăng.' : 'Đã từ chối bài đăng.',
            ),
            backgroundColor: CareNestColors.forest,
          ),
        );
      }
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.message),
            backgroundColor: CareNestColors.danger,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _approve() async {
    final ok =
        await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Duyệt bài đăng?'),
            content: const Text(
              'Bài đăng sẽ được hiển thị cho Caregiver nếu đang ở trạng thái công khai.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Hủy'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Duyệt'),
              ),
            ],
          ),
        ) ??
        false;
    if (ok) await _review(1);
  }

  Future<void> _reject() async {
    final controller = TextEditingController();
    String? error;
    final note = await showDialog<String>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Từ chối bài đăng'),
          content: TextField(
            controller: controller,
            autofocus: true,
            minLines: 3,
            maxLines: 5,
            maxLength: 500,
            decoration: InputDecoration(
              hintText: 'Nhập lý do để Gia đình chỉnh sửa bài đăng...',
              errorText: error,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Hủy'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: CareNestColors.danger,
              ),
              onPressed: () {
                final value = controller.text.trim();
                if (value.isEmpty) {
                  setDialogState(() => error = 'Vui lòng nhập lý do từ chối.');
                  return;
                }
                Navigator.pop(context, value);
              },
              child: const Text('Từ chối'),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
    if (note != null) await _review(2, note: note);
  }

  @override
  Widget build(BuildContext context) => ModeratorPanel(
    child: LayoutBuilder(
      builder: (context, constraints) {
        final approve = FilledButton.icon(
          onPressed: _saving ? null : _approve,
          icon: _saving
              ? const SizedBox.square(
                  dimension: 17,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.check_rounded),
          label: const Text('Duyệt bài đăng'),
        );
        final reject = OutlinedButton.icon(
          onPressed: _saving ? null : _reject,
          icon: const Icon(Icons.close_rounded),
          label: const Text('Từ chối'),
          style: OutlinedButton.styleFrom(
            foregroundColor: CareNestColors.danger,
          ),
        );
        if (constraints.maxWidth < 500) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Quyết định kiểm duyệt',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 14),
              approve,
              const SizedBox(height: 10),
              reject,
            ],
          );
        }
        return Row(
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Quyết định kiểm duyệt',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Gia đình sẽ nhận thông báo về kết quả.',
                    style: TextStyle(color: CareNestColors.muted),
                  ),
                ],
              ),
            ),
            reject,
            const SizedBox(width: 10),
            approve,
          ],
        );
      },
    ),
  );
}

class _Field extends StatelessWidget {
  const _Field({required this.label, required this.value});
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(
      color: CareNestColors.mist,
      border: Border.all(color: CareNestColors.border),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: CareNestColors.muted,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 5),
        SelectableText(value),
      ],
    ),
  );
}

class _InfoPill extends StatelessWidget {
  const _InfoPill({
    required this.icon,
    required this.label,
    required this.value,
  });
  final IconData icon;
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Container(
    width: 210,
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: CareNestColors.mist,
      border: Border.all(color: CareNestColors.border),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      children: [
        Icon(icon, size: 18, color: CareNestColors.forest),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11,
                  color: CareNestColors.muted,
                ),
              ),
              const SizedBox(height: 3),
              Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
            ],
          ),
        ),
      ],
    ),
  );
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});
  final Color color;
  final String label;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
      const SizedBox(width: 5),
      Text(
        label,
        style: const TextStyle(color: CareNestColors.muted, fontSize: 12),
      ),
    ],
  );
}

class _SideLabel extends StatelessWidget {
  const _SideLabel(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Text(
      text,
      style: const TextStyle(fontSize: 11, color: CareNestColors.muted),
    ),
  );
}

class _ModerationChip extends StatelessWidget {
  const _ModerationChip({required this.status});
  final int status;
  @override
  Widget build(BuildContext context) => ModeratorStatusChip(
    label: _moderationLabel(status),
    color: _moderationColor(status),
  );
}

class _VisibilityChip extends StatelessWidget {
  const _VisibilityChip({required this.status});
  final int status;
  @override
  Widget build(BuildContext context) => ModeratorStatusChip(
    label: _visibilityLabel(status),
    color: status == 1 ? CareNestColors.forest : CareNestColors.muted,
  );
}

String _moderationLabel(int value) => switch (value) {
  1 => 'Bị từ chối',
  2 => 'Đã duyệt',
  _ => 'Chờ duyệt',
};
Color _moderationColor(int value) => switch (value) {
  1 => CareNestColors.danger,
  2 => CareNestColors.forest,
  _ => const Color(0xFFE77B43),
};
String _visibilityLabel(int value) => switch (value) {
  1 => 'Công khai',
  2 => 'Đã ẩn',
  3 => 'Hết hạn',
  _ => 'Chưa xác định',
};
String _careTypeLabel(int value) => switch (value) {
  1 => 'Chăm sóc tại nhà',
  2 => 'Chăm sóc theo giờ',
  _ => 'Chăm sóc người cao tuổi',
};
String _ageLabel(ModeratorCareRequest item) =>
    item.minCaregiverAge == null && item.maxCaregiverAge == null
    ? 'Không giới hạn'
    : '${item.minCaregiverAge ?? 18} - ${item.maxCaregiverAge ?? 80} tuổi';
String _rateLabel(ModeratorCareRequest item) {
  if (item.rateNegotiable) return 'Lương thỏa thuận';
  String money(double? value) {
    if (value == null) return '?';
    final raw = value.round().toString();
    return raw.replaceAllMapped(RegExp(r'(?=(\d{3})+(?!\d))'), (match) => '.');
  }

  final unit = switch (item.rateType) {
    1 => 'giờ',
    2 => 'ca',
    3 => 'ngày',
    4 => 'tuần',
    5 => 'tháng',
    _ => 'lần',
  };
  return '${money(item.rateMin)} - ${money(item.rateMax)} đ/$unit';
}

String _dateTime(DateTime value) {
  String two(int number) => number.toString().padLeft(2, '0');
  return '${two(value.day)}/${two(value.month)}/${value.year} ${two(value.hour)}:${two(value.minute)}';
}
