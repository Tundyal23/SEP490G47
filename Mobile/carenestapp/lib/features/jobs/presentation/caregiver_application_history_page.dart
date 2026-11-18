import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/carenest_account_trigger.dart';
import '../../../shared/widgets/site_chrome.dart';
import '../../auth/models/authenticated_user.dart';
import '../../home/presentation/screen/profile_screen.dart';
import '../../messages/data/message_service.dart';
import '../data/care_request_service.dart';
import '../models/caregiver_application_history_models.dart';
import '../models/care_request_models.dart';
import 'jobs_page.dart';

class CaregiverApplicationHistoryPage extends StatefulWidget {
  const CaregiverApplicationHistoryPage({
    super.key,
    required this.user,
    this.service,
    this.initialApplicationId,
  });

  final AuthenticatedUser user;
  final CareRequestService? service;
  final String? initialApplicationId;

  @override
  State<CaregiverApplicationHistoryPage> createState() =>
      _CaregiverApplicationHistoryPageState();
}

class _CaregiverApplicationHistoryPageState
    extends State<CaregiverApplicationHistoryPage> {
  late final CareRequestService _service =
      widget.service ?? CareRequestService();
  final _searchController = TextEditingController();
  CaregiverApplicationHistoryResult? _result;
  int? _status;
  String? _error;
  String? _busyId;
  String? _messagingId;
  var _loading = true;
  bool _initialApplicationOpened = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    if (widget.service == null) _service.dispose();
    super.dispose();
  }

  Future<void> _load({int page = 1}) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await _service.applicationHistory(
        page: page,
        status: _status,
        search: _searchController.text.trim(),
      );
      if (!mounted) return;
      setState(() => _result = result);
      if (!_initialApplicationOpened && widget.initialApplicationId != null) {
        _initialApplicationOpened = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _openInitialApplication(result);
        });
      }
    } on CareRequestApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openInitialApplication(
    CaregiverApplicationHistoryResult firstPage,
  ) async {
    final targetId = widget.initialApplicationId;
    if (targetId == null) return;
    var items = firstPage.items;
    if (!items.any((item) => item.id == targetId)) {
      try {
        var page = 1;
        var totalPages = 1;
        do {
          final result = await _service.applicationHistory(
            page: page,
            pageSize: 100,
          );
          items = result.items;
          totalPages = result.totalPages;
          if (items.any((item) => item.id == targetId)) break;
          page++;
        } while (page <= totalPages && mounted);
      } on CareRequestApiException catch (error) {
        if (mounted) _showError(error.message);
        return;
      }
    }
    if (!mounted) return;
    for (final item in items) {
      if (item.id == targetId) {
        await _openDetail(item);
        return;
      }
    }
    _showError('Đơn ứng tuyển không còn trong lịch sử của bạn.');
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: CareNestColors.danger),
    );
  }

  Future<void> _withdraw(CaregiverApplicationHistoryItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Rút đơn ứng tuyển?'),
        content: Text(
          'Bạn sẽ rút đơn cho công việc "${item.careRequestTitle}". Bạn vẫn có thể ứng tuyển lại nếu công việc còn mở.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Quay lại'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: CareNestColors.danger,
            ),
            child: const Text('Rút đơn'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _busyId = item.id);
    final action = await _service.withdrawApplication(item.id);
    if (!mounted) return;
    setState(() => _busyId = null);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(action.message),
        backgroundColor: action.success
            ? CareNestColors.forest
            : CareNestColors.danger,
      ),
    );
    if (action.success) await _load(page: _result?.page ?? 1);
  }

  Future<void> _openConversation(CaregiverApplicationHistoryItem item) async {
    if (item.familyUserId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Không xác định được tài khoản Family của công việc này.',
          ),
          backgroundColor: CareNestColors.danger,
        ),
      );
      return;
    }

    setState(() => _messagingId = item.id);
    try {
      final conversation = await MessageService().getOrCreateConversation(
        item.familyUserId,
      );
      if (!mounted) return;
      await Navigator.of(context).pushNamed(
        '/messages?conversationId=${Uri.encodeComponent(conversation.id)}',
        arguments: widget.user,
      );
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
      if (mounted) setState(() => _messagingId = null);
    }
  }

  Future<void> _showFamilyProfile(CareRequestItem item) async {
    final name = item.posterName?.trim().isNotEmpty == true
        ? item.posterName!.trim()
        : 'Gia đình CareNest';
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProfileScreen(
          fullName: name,
          email: '',
          role: 'Family',
          initialProfileData: {
            'userId': item.posterUserId,
            'firstName': name,
            'lastName': '',
            'avatarUrl': item.posterAvatarUrl,
            'familyDescription': item.posterDescription,
            'numberOfElders': item.numberOfElders,
            'address': item.posterAddress,
            'district': item.district,
            'city': item.city,
          },
          readOnly: true,
        ),
      ),
    );
  }

  Future<void> _openDetail(CaregiverApplicationHistoryItem application) async {
    try {
      final item = await _service.detail(application.careRequestId);
      if (!mounted) return;
      final actions = <CareRequestDetailAction>[
        CareRequestDetailAction(
          label: 'Xem hồ sơ người đăng',
          icon: Icons.person_search_outlined,
          onPressed: () {
            Navigator.pop(context);
            _showFamilyProfile(item);
          },
        ),
        if (application.canWithdraw)
          CareRequestDetailAction(
            label: 'Rút đơn',
            icon: Icons.undo_rounded,
            danger: true,
            onPressed: () {
              Navigator.pop(context);
              _withdraw(application);
            },
          ),
      ];
      final sheet = CareRequestDetailSheet(
        item: item,
        isCaregiver: true,
        centered: MediaQuery.sizeOf(context).width >= 700,
        onViewPoster: () {},
        actions: actions,
      );
      if (MediaQuery.sizeOf(context).width >= 700) {
        await showDialog<void>(
          context: context,
          builder: (_) =>
              Dialog(backgroundColor: Colors.transparent, child: sheet),
        );
      } else {
        await showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (_) => sheet,
        );
      }
    } on CareRequestApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.message),
            backgroundColor: CareNestColors.danger,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: CareNestColors.mist,
    body: SafeArea(
      child: Column(
        children: [
          CareNestSiteHeader(
            onBack: () => Navigator.of(context).maybePop(),
            trailing: CareNestAccountTrigger(user: widget.user),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _load,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1180),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 34, 20, 48),
                          child: _buildContent(),
                        ),
                      ),
                    ),
                  ),
                  const SliverToBoxAdapter(child: CareNestSiteFooter()),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _buildContent() {
    final result = _result;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _PageIntro(),
        const SizedBox(height: 22),
        _FilterBar(
          controller: _searchController,
          status: _status,
          loading: _loading,
          onSearch: () => _load(),
          onStatusChanged: (value) async {
            setState(() => _status = value);
            await _load();
          },
        ),
        const SizedBox(height: 20),
        if (_loading && result == null)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 110),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_error != null && result == null)
          _ErrorState(message: _error!, onRetry: _load)
        else ...[
          _HistorySummary(total: result!.total, loading: _loading),
          const SizedBox(height: 14),
          if (result.items.isEmpty)
            const _EmptyState()
          else
            ...result.items.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _ApplicationCard(
                  item: item,
                  withdrawing: _busyId == item.id,
                  openingConversation: _messagingId == item.id,
                  onWithdraw: item.canWithdraw ? () => _withdraw(item) : null,
                  onMessage: item.isApproved
                      ? () => _openConversation(item)
                      : null,
                  onViewDetail: () => _openDetail(item),
                ),
              ),
            ),
          if (result.items.isNotEmpty) ...[
            const SizedBox(height: 8),
            _Pagination(
              page: result.page,
              totalPages: result.totalPages,
              disabled: _loading,
              onPageChanged: (page) => _load(page: page),
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 14),
            Text(_error!, style: const TextStyle(color: CareNestColors.danger)),
          ],
        ],
      ],
    );
  }
}

class _PageIntro extends StatelessWidget {
  const _PageIntro();

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: CareNestColors.forest.withValues(alpha: .1),
          borderRadius: BorderRadius.circular(999),
        ),
        child: const Text(
          'DÀNH CHO NGƯỜI CHĂM SÓC',
          style: TextStyle(
            color: CareNestColors.forest,
            fontSize: 11,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      const SizedBox(height: 13),
      const Text(
        'Lịch sử ứng tuyển',
        style: TextStyle(
          color: CareNestColors.ink,
          fontSize: 32,
          fontWeight: FontWeight.w800,
        ),
      ),
      const SizedBox(height: 7),
      const Text(
        'Theo dõi các công việc bạn đã ứng tuyển và phản hồi từ gia đình.',
        style: TextStyle(color: CareNestColors.muted, fontSize: 15),
      ),
    ],
  );
}

class _FilterBar extends StatelessWidget {
  const _FilterBar({
    required this.controller,
    required this.status,
    required this.loading,
    required this.onSearch,
    required this.onStatusChanged,
  });

  final TextEditingController controller;
  final int? status;
  final bool loading;
  final VoidCallback onSearch;
  final ValueChanged<int?> onStatusChanged;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: _panelDecoration(),
    child: LayoutBuilder(
      builder: (context, constraints) {
        final search = TextField(
          controller: controller,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => onSearch(),
          decoration: InputDecoration(
            hintText: 'Tìm công việc, gia đình hoặc khu vực...',
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: controller.text.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Xóa tìm kiếm',
                    icon: const Icon(Icons.close_rounded),
                    onPressed: loading
                        ? null
                        : () {
                            controller.clear();
                            onSearch();
                          },
                  ),
          ),
        );
        final filter = DropdownButtonFormField<int?>(
          initialValue: status,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'Trạng thái',
            prefixIcon: Icon(Icons.tune_rounded),
          ),
          items: const [
            DropdownMenuItem(value: null, child: Text('Tất cả trạng thái')),
            DropdownMenuItem(value: 0, child: Text('Đang chờ duyệt')),
            DropdownMenuItem(value: 1, child: Text('Đã được chấp nhận')),
            DropdownMenuItem(value: 2, child: Text('Đã bị từ chối')),
            DropdownMenuItem(value: 3, child: Text('Đã hủy')),
          ],
          selectedItemBuilder: (context) => const [
            Text('Tất cả trạng thái', overflow: TextOverflow.ellipsis),
            Text('Đang chờ duyệt', overflow: TextOverflow.ellipsis),
            Text('Đã được chấp nhận', overflow: TextOverflow.ellipsis),
            Text('Đã bị từ chối', overflow: TextOverflow.ellipsis),
            Text('Đã hủy', overflow: TextOverflow.ellipsis),
          ],
          onChanged: loading ? null : onStatusChanged,
        );
        final searchButton = FilledButton.icon(
          onPressed: loading ? null : onSearch,
          icon: const Icon(Icons.search_rounded, size: 18),
          label: const Text('Tìm kiếm'),
        );
        if (constraints.maxWidth < 720) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              search,
              const SizedBox(height: 10),
              filter,
              const SizedBox(height: 10),
              searchButton,
            ],
          );
        }
        return Row(
          children: [
            Expanded(flex: 5, child: search),
            const SizedBox(width: 12),
            SizedBox(width: 260, child: filter),
            const SizedBox(width: 12),
            searchButton,
          ],
        );
      },
    ),
  );
}

class _HistorySummary extends StatelessWidget {
  const _HistorySummary({required this.total, required this.loading});
  final int total;
  final bool loading;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Text(
        '$total đơn ứng tuyển',
        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
      ),
      const SizedBox(width: 8),
      if (loading)
        const SizedBox(
          width: 16,
          height: 16,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      const Spacer(),
      const Text(
        'Mới nhất trước',
        style: TextStyle(color: CareNestColors.muted, fontSize: 12),
      ),
    ],
  );
}

class _ApplicationCard extends StatelessWidget {
  const _ApplicationCard({
    required this.item,
    required this.withdrawing,
    required this.openingConversation,
    required this.onWithdraw,
    required this.onMessage,
    required this.onViewDetail,
  });

  final CaregiverApplicationHistoryItem item;
  final bool withdrawing;
  final bool openingConversation;
  final VoidCallback? onWithdraw;
  final VoidCallback? onMessage;
  final VoidCallback onViewDetail;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(18),
    decoration: _panelDecoration(),
    child: LayoutBuilder(
      builder: (context, constraints) {
        final details = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              item.careRequestTitle,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 7),
            Row(
              children: [
                const Icon(
                  Icons.home_work_outlined,
                  size: 17,
                  color: CareNestColors.forest,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    item.familyName,
                    style: const TextStyle(
                      color: CareNestColors.muted,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            if (item.area.isNotEmpty) ...[
              const SizedBox(height: 7),
              Row(
                children: [
                  const Icon(
                    Icons.location_on_outlined,
                    size: 17,
                    color: CareNestColors.forest,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      item.area,
                      style: const TextStyle(color: CareNestColors.muted),
                    ),
                  ),
                ],
              ),
            ],
          ],
        );
        final actions = Column(
          crossAxisAlignment: constraints.maxWidth < 620
              ? CrossAxisAlignment.start
              : CrossAxisAlignment.end,
          children: [
            _StatusChip(status: item.status, label: item.statusLabel),
            const SizedBox(height: 12),
            if (onMessage != null)
              FilledButton.icon(
                onPressed: openingConversation ? null : onMessage,
                icon: openingConversation
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.chat_bubble_outline_rounded, size: 18),
                label: Text(openingConversation ? 'Đang mở...' : 'Nhắn tin'),
              ),
            if (onMessage != null && onWithdraw != null)
              const SizedBox(height: 8),
            if (onWithdraw != null)
              OutlinedButton.icon(
                onPressed: withdrawing ? null : onWithdraw,
                icon: withdrawing
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.undo_rounded, size: 18),
                label: const Text('Rút đơn'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: CareNestColors.danger,
                ),
              ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: onViewDetail,
              icon: const Icon(Icons.visibility_outlined, size: 18),
              label: const Text('Xem chi tiết'),
            ),
          ],
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (constraints.maxWidth < 620) ...[
              details,
              const SizedBox(height: 14),
              actions,
            ] else
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: details),
                  actions,
                ],
              ),
            const SizedBox(height: 15),
            const Divider(height: 1),
            const SizedBox(height: 13),
            Wrap(
              spacing: 18,
              runSpacing: 8,
              children: [
                _DateInfo(
                  icon: Icons.send_outlined,
                  label: 'Ứng tuyển',
                  value: _formatDateTime(item.appliedAt),
                ),
                if (item.reviewedAt != null)
                  _DateInfo(
                    icon: Icons.fact_check_outlined,
                    label: 'Phản hồi',
                    value: _formatDateTime(item.reviewedAt),
                  ),
                if (item.withdrawnAt != null)
                  _DateInfo(
                    icon: Icons.undo_rounded,
                    label: 'Đã hủy',
                    value: _formatDateTime(item.withdrawnAt),
                  ),
              ],
            ),
            if (item.rejectionReason != null) ...[
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF4F2),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: CareNestColors.danger.withValues(alpha: .22),
                  ),
                ),
                child: Text(
                  'Lý do từ chối: ${item.rejectionReason}',
                  style: const TextStyle(
                    color: CareNestColors.ink,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ],
        );
      },
    ),
  );
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status, required this.label});
  final int status;
  final String label;

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      1 => const Color(0xFF177764),
      2 => CareNestColors.danger,
      3 => CareNestColors.muted,
      _ => const Color(0xFFE77B43),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .1),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: .22)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _DateInfo extends StatelessWidget {
  const _DateInfo({
    required this.icon,
    required this.label,
    required this.value,
  });
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 15, color: CareNestColors.muted),
      const SizedBox(width: 5),
      Text(
        '$label: ',
        style: const TextStyle(color: CareNestColors.muted, fontSize: 12),
      ),
      Text(
        value,
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
      ),
    ],
  );
}

class _Pagination extends StatelessWidget {
  const _Pagination({
    required this.page,
    required this.totalPages,
    required this.disabled,
    required this.onPageChanged,
  });
  final int page;
  final int totalPages;
  final bool disabled;
  final ValueChanged<int> onPageChanged;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Text(
        'Trang $page / $totalPages',
        style: const TextStyle(
          color: CareNestColors.muted,
          fontWeight: FontWeight.w700,
        ),
      ),
      Row(
        children: [
          IconButton.outlined(
            tooltip: 'Trang trước',
            onPressed: disabled || page <= 1
                ? null
                : () => onPageChanged(page - 1),
            icon: const Icon(Icons.chevron_left_rounded),
          ),
          const SizedBox(width: 8),
          IconButton.outlined(
            tooltip: 'Trang sau',
            onPressed: disabled || page >= totalPages
                ? null
                : () => onPageChanged(page + 1),
            icon: const Icon(Icons.chevron_right_rounded),
          ),
        ],
      ),
    ],
  );
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 60),
    decoration: _panelDecoration(),
    child: const Column(
      children: [
        Icon(Icons.work_outline_rounded, size: 46, color: CareNestColors.muted),
        SizedBox(height: 14),
        Text(
          'Chưa có đơn ứng tuyển phù hợp',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        SizedBox(height: 6),
        Text(
          'Hãy thử thay đổi bộ lọc hoặc tìm thêm công việc phù hợp.',
          textAlign: TextAlign.center,
          style: TextStyle(color: CareNestColors.muted),
        ),
      ],
    ),
  );
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 54),
    decoration: _panelDecoration(),
    child: Column(
      children: [
        const Icon(
          Icons.cloud_off_rounded,
          size: 44,
          color: CareNestColors.danger,
        ),
        const SizedBox(height: 12),
        Text(message, textAlign: TextAlign.center),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: onRetry,
          icon: const Icon(Icons.refresh_rounded),
          label: const Text('Thử lại'),
        ),
      ],
    ),
  );
}

BoxDecoration _panelDecoration() => BoxDecoration(
  color: Colors.white,
  borderRadius: BorderRadius.circular(16),
  border: Border.all(color: CareNestColors.border),
  boxShadow: [
    BoxShadow(
      color: CareNestColors.ink.withValues(alpha: .045),
      blurRadius: 20,
      offset: const Offset(0, 8),
    ),
  ],
);

String _formatDateTime(DateTime? value) {
  if (value == null) return '--';
  String pad(int number) => number.toString().padLeft(2, '0');
  return '${pad(value.day)}/${pad(value.month)}/${value.year} ${pad(value.hour)}:${pad(value.minute)}';
}
