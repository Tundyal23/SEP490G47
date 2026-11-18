import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../data/moderator_verification_service.dart';
import '../models/moderator_verification_models.dart';
import 'widgets/moderator_widgets.dart';

class CaregiverVerificationManagementPage extends StatefulWidget {
  const CaregiverVerificationManagementPage({super.key, this.initialRequestId});

  final String? initialRequestId;

  @override
  State<CaregiverVerificationManagementPage> createState() =>
      _CaregiverVerificationManagementPageState();
}

class _CaregiverVerificationManagementPageState
    extends State<CaregiverVerificationManagementPage> {
  final _service = ModeratorVerificationService();
  final _searchController = TextEditingController();

  ModeratorVerificationPageResult? _result;
  int? _status = 1;
  int? _requestType;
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
        status: _status,
        requestType: _requestType,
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
      return _VerificationDetailPage(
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
          title: 'Xác minh',
          highlight: 'Caregiver',
          subtitle: 'Kiểm tra danh tính, chứng chỉ và giấy khám sức khỏe.',
          actionLabel: _loading ? 'Đang tải...' : 'Làm mới',
          actionIcon: Icons.refresh_rounded,
          onAction: _loading ? () {} : _load,
        ),
        const SizedBox(height: 22),
        _VerificationFilters(
          searchController: _searchController,
          status: _status,
          requestType: _requestType,
          loading: _loading,
          onStatusChanged: (value) {
            setState(() => _status = value);
            _applyFilters();
          },
          onRequestTypeChanged: (value) {
            setState(() => _requestType = value);
            _applyFilters();
          },
          onSubmitted: _applyFilters,
        ),
        const SizedBox(height: 18),
        if (_loading && result == null)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 86),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_error != null && result == null)
          ModeratorErrorPanel(message: _error!, onRetry: _load)
        else
          _VerificationList(
            result:
                result ??
                const ModeratorVerificationPageResult(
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

class _VerificationFilters extends StatelessWidget {
  const _VerificationFilters({
    required this.searchController,
    required this.status,
    required this.requestType,
    required this.loading,
    required this.onStatusChanged,
    required this.onRequestTypeChanged,
    required this.onSubmitted,
  });

  final TextEditingController searchController;
  final int? status;
  final int? requestType;
  final bool loading;
  final ValueChanged<int?> onStatusChanged;
  final ValueChanged<int?> onRequestTypeChanged;
  final VoidCallback onSubmitted;

  @override
  Widget build(BuildContext context) => ModeratorPanel(
    padding: const EdgeInsets.all(14),
    child: LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 780;
        final search = TextField(
          controller: searchController,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => onSubmitted(),
          decoration: const InputDecoration(
            hintText: 'Tìm theo tên hoặc email caregiver...',
            prefixIcon: Icon(Icons.search_rounded),
            isDense: true,
          ),
        );
        final statusPicker = DropdownButtonFormField<int?>(
          initialValue: status,
          isExpanded: true,
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.pending_actions_rounded),
            isDense: true,
          ),
          items: const [
            DropdownMenuItem(value: null, child: Text('Tất cả trạng thái')),
            DropdownMenuItem(value: 1, child: Text('Chờ duyệt')),
            DropdownMenuItem(value: 2, child: Text('Đã duyệt')),
            DropdownMenuItem(value: 3, child: Text('Từ chối')),
          ],
          onChanged: onStatusChanged,
        );
        final typePicker = DropdownButtonFormField<int?>(
          initialValue: requestType,
          isExpanded: true,
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.badge_outlined),
            isDense: true,
          ),
          items: const [
            DropdownMenuItem(value: null, child: Text('Tất cả loại yêu cầu')),
            DropdownMenuItem(value: 1, child: Text('Xác minh danh tính')),
            DropdownMenuItem(value: 2, child: Text('Chứng chỉ chuyên môn')),
            DropdownMenuItem(value: 3, child: Text('Giấy khám sức khỏe')),
          ],
          onChanged: onRequestTypeChanged,
        );
        final button = FilledButton.icon(
          onPressed: loading ? null : onSubmitted,
          icon: const Icon(Icons.search_rounded, size: 18),
          label: const Text('Tìm kiếm'),
        );
        if (compact) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              search,
              const SizedBox(height: 10),
              statusPicker,
              const SizedBox(height: 10),
              typePicker,
              const SizedBox(height: 10),
              button,
            ],
          );
        }
        return Row(
          children: [
            Expanded(flex: 3, child: search),
            const SizedBox(width: 10),
            Expanded(flex: 2, child: statusPicker),
            const SizedBox(width: 10),
            Expanded(flex: 2, child: typePicker),
            const SizedBox(width: 10),
            button,
          ],
        );
      },
    ),
  );
}

class _VerificationList extends StatelessWidget {
  const _VerificationList({
    required this.result,
    required this.loading,
    required this.onOpen,
    required this.onPageChanged,
  });

  final ModeratorVerificationPageResult result;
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
              const Icon(
                Icons.fact_check_outlined,
                color: CareNestColors.forest,
              ),
              const SizedBox(width: 9),
              const Text(
                'Danh sách yêu cầu',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
              const Spacer(),
              Text(
                '${result.totalCount} yêu cầu',
                style: const TextStyle(color: CareNestColors.muted),
              ),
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
            padding: EdgeInsets.symmetric(vertical: 66, horizontal: 24),
            child: Column(
              children: [
                Icon(
                  Icons.verified_user_outlined,
                  size: 42,
                  color: CareNestColors.muted,
                ),
                SizedBox(height: 12),
                Text('Không có yêu cầu xác minh phù hợp.'),
              ],
            ),
          )
        else
          LayoutBuilder(
            builder: (context, constraints) => constraints.maxWidth >= 820
                ? _VerificationTable(items: result.items, onOpen: onOpen)
                : _VerificationCards(items: result.items, onOpen: onOpen),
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

class _VerificationTable extends StatelessWidget {
  const _VerificationTable({required this.items, required this.onOpen});

  final List<ModeratorVerificationListItem> items;
  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: ConstrainedBox(
        constraints: BoxConstraints(minWidth: constraints.maxWidth),
        child: DataTable(
          columnSpacing: 26,
          headingRowHeight: 48,
          columns: const [
            DataColumn(label: Text('CAREGIVER')),
            DataColumn(label: Text('LOẠI YÊU CẦU')),
            DataColumn(label: Text('GIẤY TỜ')),
            DataColumn(label: Text('GỬI LÚC')),
            DataColumn(label: Text('TRẠNG THÁI')),
            DataColumn(label: Text('')),
          ],
          rows: items
              .map(
                (item) => DataRow(
                  cells: [
                    DataCell(_CaregiverCell(item: item)),
                    DataCell(_TypeChip(type: item.requestType)),
                    DataCell(
                      SizedBox(
                        width: 160,
                        child: Text(
                          item.certificateName ?? 'Theo hồ sơ đính kèm',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    DataCell(Text(formatModeratorDate(item.createdAt))),
                    DataCell(_StatusChip(status: item.status)),
                    DataCell(
                      IconButton(
                        tooltip: 'Xem chi tiết',
                        onPressed: () => onOpen(item.id),
                        icon: const Icon(Icons.arrow_forward_rounded),
                      ),
                    ),
                  ],
                ),
              )
              .toList(),
        ),
      ),
    ),
  );
}

class _VerificationCards extends StatelessWidget {
  const _VerificationCards({required this.items, required this.onOpen});

  final List<ModeratorVerificationListItem> items;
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
                        child: Icon(Icons.person_outline_rounded),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.caregiverName,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              item.caregiverEmail,
                              style: const TextStyle(
                                color: CareNestColors.muted,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                _TypeChip(type: item.requestType),
                                _StatusChip(status: item.status),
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

class _CaregiverCell extends StatelessWidget {
  const _CaregiverCell({required this.item});
  final ModeratorVerificationListItem item;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 180,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          item.caregiverName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 2),
        Text(
          item.caregiverEmail,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: CareNestColors.muted, fontSize: 12),
        ),
      ],
    ),
  );
}

class _VerificationDetailPage extends StatefulWidget {
  const _VerificationDetailPage({
    required this.requestId,
    required this.service,
    required this.onBack,
    required this.onChanged,
  });

  final String requestId;
  final ModeratorVerificationService service;
  final VoidCallback onBack;
  final Future<void> Function() onChanged;

  @override
  State<_VerificationDetailPage> createState() =>
      _VerificationDetailPageState();
}

class _VerificationDetailPageState extends State<_VerificationDetailPage> {
  ModeratorVerificationDetail? _detail;
  String? _error;
  bool _loading = true;
  bool _submitting = false;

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
      final detail = await widget.service.getDetail(widget.requestId);
      if (!mounted) return;
      setState(() => _detail = detail);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _message(String text, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        backgroundColor: error ? CareNestColors.danger : CareNestColors.forest,
      ),
    );
  }

  Future<void> _approve() async {
    final confirmed =
        await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Duyệt yêu cầu xác minh?'),
            content: const Text(
              'Caregiver sẽ được cập nhật trạng thái xác minh cho loại giấy tờ này.',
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
    if (!confirmed) return;
    setState(() => _submitting = true);
    try {
      await widget.service.approve(widget.requestId);
      await widget.onChanged();
      await _load();
      if (mounted) _message('Đã duyệt yêu cầu xác minh.');
    } on ApiException catch (error) {
      if (mounted) _message(error.message, error: true);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _reject() async {
    final reason = await _showRejectDialog();
    if (reason == null) return;
    setState(() => _submitting = true);
    try {
      await widget.service.reject(id: widget.requestId, reason: reason);
      await widget.onChanged();
      await _load();
      if (mounted) _message('Đã từ chối yêu cầu và gửi lý do cho caregiver.');
    } on ApiException catch (error) {
      if (mounted) _message(error.message, error: true);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<String?> _showRejectDialog() async {
    final controller = TextEditingController();
    String? validation;
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Từ chối yêu cầu'),
          content: TextField(
            controller: controller,
            maxLength: 1000,
            minLines: 3,
            maxLines: 5,
            autofocus: true,
            decoration: InputDecoration(
              hintText: 'Nhập lý do để caregiver có thể bổ sung hồ sơ...',
              errorText: validation,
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
                  setDialogState(
                    () => validation = 'Vui lòng nhập lý do từ chối.',
                  );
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
    return result;
  }

  @override
  Widget build(BuildContext context) {
    if (_loading && _detail == null) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 100),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_error != null && _detail == null) {
      return ModeratorErrorPanel(message: _error!, onRetry: _load);
    }
    final detail = _detail;
    if (detail == null) return const SizedBox.shrink();
    final expiredHealthDocument =
        detail.requestType == 3 &&
        detail.documents.any(
          (document) => document.documentType == 5 && document.isExpired,
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ModeratorPageHeader(
          title: 'Xem xét',
          highlight: 'xác minh',
          subtitle:
              'Đối chiếu giấy tờ trước khi cập nhật trạng thái caregiver.',
          actionLabel: 'Quay lại danh sách',
          actionIcon: Icons.arrow_back_rounded,
          onAction: widget.onBack,
        ),
        const SizedBox(height: 22),
        _DetailSummary(detail: detail),
        if (expiredHealthDocument) ...[
          const SizedBox(height: 16),
          _WarningBanner(
            message:
                'Giấy khám sức khỏe đã hết hạn. Không thể duyệt yêu cầu này.',
          ),
        ],
        const SizedBox(height: 16),
        _DocumentsPanel(documents: detail.documents),
        const SizedBox(height: 16),
        if (detail.status != 1) _ReviewPanel(detail: detail),
        if (detail.status != 1) const SizedBox(height: 16),
        if (detail.status == 1)
          _ReviewActions(
            loading: _submitting,
            canApprove: !expiredHealthDocument,
            onApprove: _approve,
            onReject: _reject,
          ),
      ],
    );
  }
}

class _DetailSummary extends StatelessWidget {
  const _DetailSummary({required this.detail});
  final ModeratorVerificationDetail detail;

  @override
  Widget build(BuildContext context) => ModeratorPanel(
    child: LayoutBuilder(
      builder: (context, constraints) {
        final items = [
          _InfoItem(
            'Caregiver',
            detail.caregiverName,
            Icons.person_outline_rounded,
          ),
          _InfoItem('Email', detail.caregiverEmail, Icons.email_outlined),
          if (detail.caregiverPhoneNumber != null)
            _InfoItem(
              'Số điện thoại',
              detail.caregiverPhoneNumber!,
              Icons.phone_outlined,
            ),
          _InfoItem(
            'Loại yêu cầu',
            _typeLabel(detail.requestType),
            _typeIcon(detail.requestType),
          ),
          if (detail.certificateName != null)
            _InfoItem(
              'Tên chứng chỉ',
              detail.certificateName!,
              Icons.workspace_premium_outlined,
            ),
          _InfoItem(
            'Gửi lúc',
            formatModeratorDate(detail.createdAt),
            Icons.schedule_outlined,
          ),
        ];
        final columnCount = constraints.maxWidth >= 900
            ? 3
            : constraints.maxWidth >= 560
            ? 2
            : 1;
        final width =
            (constraints.maxWidth - (columnCount - 1) * 12) / columnCount;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text(
                  'Thông tin yêu cầu',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                ),
                const Spacer(),
                _StatusChip(status: detail.status),
              ],
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: items
                  .map((item) => SizedBox(width: width, child: item))
                  .toList(),
            ),
          ],
        );
      },
    ),
  );
}

class _InfoItem extends StatelessWidget {
  const _InfoItem(this.label, this.value, this.icon);
  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: CareNestColors.mist,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: CareNestColors.border),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: CareNestColors.forest),
        const SizedBox(width: 9),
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

class _DocumentsPanel extends StatelessWidget {
  const _DocumentsPanel({required this.documents});
  final List<ModeratorVerificationDocument> documents;

  Future<void> _open(BuildContext context, String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null ||
        !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Không thể mở tài liệu này.'),
            backgroundColor: CareNestColors.danger,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => ModeratorPanel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Tài liệu đính kèm',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 5),
        const Text(
          'Mở từng tài liệu để đối chiếu thông tin.',
          style: TextStyle(color: CareNestColors.muted),
        ),
        const SizedBox(height: 14),
        if (documents.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 20),
            child: Center(
              child: Text('Yêu cầu này chưa có tài liệu đính kèm.'),
            ),
          )
        else
          ...documents.map(
            (document) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  border: Border.all(
                    color: document.isExpired
                        ? CareNestColors.danger.withValues(alpha: 0.5)
                        : CareNestColors.border,
                  ),
                  borderRadius: BorderRadius.circular(13),
                  color: document.isExpired
                      ? const Color(0xFFFFF4F2)
                      : Colors.white,
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final info = Row(
                      children: [
                        Icon(
                          document.isExpired
                              ? Icons.warning_amber_rounded
                              : Icons.description_outlined,
                          color: document.isExpired
                              ? CareNestColors.danger
                              : CareNestColors.forest,
                        ),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _documentTypeLabel(document.documentType),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                document.fileName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: CareNestColors.muted,
                                ),
                              ),
                              if (document.fileSize != null ||
                                  document.expiryDate != null) ...[
                                const SizedBox(height: 5),
                                Text(
                                  [
                                    if (document.fileSize != null)
                                      _bytes(document.fileSize!),
                                    if (document.expiryDate != null)
                                      document.isExpired
                                          ? 'Đã hết hạn: ${formatModeratorDate(document.expiryDate!)}'
                                          : 'Hết hạn: ${formatModeratorDate(document.expiryDate!)}',
                                  ].join('  •  '),
                                  style: TextStyle(
                                    color: document.isExpired
                                        ? CareNestColors.danger
                                        : CareNestColors.muted,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    );
                    final button = document.documentUrl == null
                        ? const SizedBox.shrink()
                        : OutlinedButton.icon(
                            onPressed: () =>
                                _open(context, document.documentUrl!),
                            icon: const Icon(
                              Icons.open_in_new_rounded,
                              size: 17,
                            ),
                            label: const Text('Mở tài liệu'),
                          );
                    if (constraints.maxWidth < 580 &&
                        document.documentUrl != null) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [info, const SizedBox(height: 11), button],
                      );
                    }
                    return Row(
                      children: [
                        Expanded(child: info),
                        if (document.documentUrl != null) ...[
                          const SizedBox(width: 12),
                          button,
                        ],
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

class _WarningBanner extends StatelessWidget {
  const _WarningBanner({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: const Color(0xFFFFF4F2),
      border: Border.all(color: CareNestColors.danger.withValues(alpha: 0.45)),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      children: [
        const Icon(Icons.warning_amber_rounded, color: CareNestColors.danger),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            message,
            style: const TextStyle(color: CareNestColors.danger),
          ),
        ),
      ],
    ),
  );
}

class _ReviewPanel extends StatelessWidget {
  const _ReviewPanel({required this.detail});
  final ModeratorVerificationDetail detail;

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
        Wrap(
          spacing: 16,
          runSpacing: 10,
          children: [
            if (detail.reviewedByName != null)
              Text('Người xử lý: ${detail.reviewedByName}'),
            if (detail.reviewedAt != null)
              Text('Thời gian: ${formatModeratorDate(detail.reviewedAt!)}'),
          ],
        ),
        if (detail.rejectionReason != null) ...[
          const SizedBox(height: 14),
          const Text(
            'Lý do từ chối',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(detail.rejectionReason!),
        ],
      ],
    ),
  );
}

class _ReviewActions extends StatelessWidget {
  const _ReviewActions({
    required this.loading,
    required this.canApprove,
    required this.onApprove,
    required this.onReject,
  });
  final bool loading;
  final bool canApprove;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) => ModeratorPanel(
    child: LayoutBuilder(
      builder: (context, constraints) {
        final reject = OutlinedButton.icon(
          onPressed: loading ? null : onReject,
          icon: const Icon(Icons.close_rounded),
          label: const Text('Từ chối'),
          style: OutlinedButton.styleFrom(
            foregroundColor: CareNestColors.danger,
          ),
        );
        final approve = FilledButton.icon(
          onPressed: loading || !canApprove ? null : onApprove,
          icon: loading
              ? const SizedBox.square(
                  dimension: 17,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.check_rounded),
          label: const Text('Duyệt yêu cầu'),
        );
        if (constraints.maxWidth < 500) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [approve, const SizedBox(height: 10), reject],
          );
        }
        return Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [reject, const SizedBox(width: 10), approve],
        );
      },
    ),
  );
}

class _TypeChip extends StatelessWidget {
  const _TypeChip({required this.type});
  final int type;

  @override
  Widget build(BuildContext context) => ModeratorStatusChip(
    label: _typeLabel(type),
    color: const Color(0xFF3577A5),
    icon: _typeIcon(type),
  );
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});
  final int status;

  @override
  Widget build(BuildContext context) => ModeratorStatusChip(
    label: _statusLabel(status),
    color: _statusColor(status),
  );
}

String _typeLabel(int type) => switch (type) {
  1 => 'Xác minh danh tính',
  2 => 'Chứng chỉ chuyên môn',
  3 => 'Giấy khám sức khỏe',
  _ => 'Loại chưa xác định',
};

IconData _typeIcon(int type) => switch (type) {
  1 => Icons.badge_outlined,
  2 => Icons.workspace_premium_outlined,
  3 => Icons.health_and_safety_outlined,
  _ => Icons.help_outline_rounded,
};

String _statusLabel(int status) => switch (status) {
  1 => 'Chờ duyệt',
  2 => 'Đã duyệt',
  3 => 'Từ chối',
  _ => 'Chưa gửi',
};

Color _statusColor(int status) => switch (status) {
  1 => const Color(0xFFE77B43),
  2 => CareNestColors.forest,
  3 => CareNestColors.danger,
  _ => CareNestColors.muted,
};

String _documentTypeLabel(int type) => switch (type) {
  1 => 'Mặt trước giấy tờ tùy thân',
  2 => 'Mặt sau giấy tờ tùy thân',
  3 => 'Ảnh chân dung cùng giấy tờ',
  4 => 'Chứng chỉ chuyên môn',
  5 => 'Giấy khám sức khỏe',
  _ => 'Tài liệu xác minh',
};

String _bytes(int value) {
  if (value < 1024) return '$value B';
  if (value < 1024 * 1024) return '${(value / 1024).toStringAsFixed(1)} KB';
  return '${(value / (1024 * 1024)).toStringAsFixed(1)} MB';
}
