import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../home/presentation/screen/profile_screen.dart';
import '../../jobs/models/care_request_models.dart';
import '../../jobs/presentation/jobs_page.dart';
import '../data/moderator_care_request_service.dart';
import '../data/moderator_report_service.dart';
import '../models/moderator_care_request_models.dart';
import '../models/moderator_report_models.dart';
import 'widgets/moderator_widgets.dart';

class ReportManagementPage extends StatefulWidget {
  const ReportManagementPage({
    super.key,
    this.service,
    this.careRequestService,
    this.initialReportId,
  });

  final ModeratorReportService? service;
  final ModeratorCareRequestService? careRequestService;
  final String? initialReportId;

  @override
  State<ReportManagementPage> createState() => _ReportManagementPageState();
}

class _ReportManagementPageState extends State<ReportManagementPage> {
  late final _service = widget.service ?? ModeratorReportService();
  final _searchController = TextEditingController();
  ModeratorReportPageResult? _result;
  int? _status = 0;
  String? _entityType;
  int _page = 1;
  bool _loading = true;
  String? _error;
  String? _detailId;

  @override
  void initState() {
    super.initState();
    _detailId = widget.initialReportId;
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
      final value = await _service.getReports(
        status: _status,
        entityType: _entityType,
        search: _searchController.text,
        page: _page,
      );
      if (!mounted) return;
      setState(() => _result = value);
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
      return _ReportDetailPage(
        reportId: _detailId!,
        service: _service,
        careRequestService:
            widget.careRequestService ?? ModeratorCareRequestService(),
        onBack: () => setState(() => _detailId = null),
        onChanged: _load,
      );
    }
    final result = _result;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ModeratorPageHeader(
          title: 'Xử lý',
          highlight: 'khiếu nại',
          subtitle:
              'Tiếp nhận, đối chiếu bằng chứng và phản hồi báo cáo người dùng.',
          actionLabel: _loading ? 'Đang tải...' : 'Làm mới',
          actionIcon: Icons.refresh_rounded,
          onAction: _loading ? () {} : _load,
        ),
        const SizedBox(height: 22),
        _ReportFilters(
          searchController: _searchController,
          status: _status,
          entityType: _entityType,
          loading: _loading,
          onStatusChanged: (value) {
            setState(() => _status = value);
            _applyFilters();
          },
          onEntityTypeChanged: (value) {
            setState(() => _entityType = value);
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
          _ReportList(
            result:
                result ??
                const ModeratorReportPageResult(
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

class _ReportFilters extends StatelessWidget {
  const _ReportFilters({
    required this.searchController,
    required this.status,
    required this.entityType,
    required this.loading,
    required this.onStatusChanged,
    required this.onEntityTypeChanged,
    required this.onSubmitted,
  });

  final TextEditingController searchController;
  final int? status;
  final String? entityType;
  final bool loading;
  final ValueChanged<int?> onStatusChanged;
  final ValueChanged<String?> onEntityTypeChanged;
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
            hintText: 'Tìm theo người gửi, email hoặc nội dung...',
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
            DropdownMenuItem(value: 0, child: Text('Chờ xử lý')),
            DropdownMenuItem(value: 1, child: Text('Đã xử lý')),
            DropdownMenuItem(value: 2, child: Text('Chờ Manager')),
            DropdownMenuItem(value: 3, child: Text('Đã đóng bởi Manager')),
          ],
          onChanged: onStatusChanged,
        );
        final typePicker = DropdownButtonFormField<String?>(
          initialValue: entityType,
          isExpanded: true,
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.category_outlined),
            isDense: true,
          ),
          items: const [
            DropdownMenuItem(value: null, child: Text('Tất cả đối tượng')),
            DropdownMenuItem(value: 'Profile', child: Text('Hồ sơ người dùng')),
            DropdownMenuItem(
              value: 'CareRequest',
              child: Text('Bài đăng chăm sóc'),
            ),
            DropdownMenuItem(value: 'Message', child: Text('Tin nhắn')),
          ],
          onChanged: onEntityTypeChanged,
        );
        final submit = FilledButton.icon(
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
              submit,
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
            submit,
          ],
        );
      },
    ),
  );
}

class _ReportList extends StatelessWidget {
  const _ReportList({
    required this.result,
    required this.loading,
    required this.onOpen,
    required this.onPageChanged,
  });

  final ModeratorReportPageResult result;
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
              Text.rich(
                TextSpan(
                  children: [
                    const TextSpan(text: 'Hiển thị '),
                    TextSpan(
                      text: '${result.items.length}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    TextSpan(text: ' trên ${result.totalCount} khiếu nại'),
                  ],
                ),
                style: const TextStyle(color: CareNestColors.muted),
              ),
              const Spacer(),
              const Wrap(
                spacing: 12,
                children: [
                  _ListLegend(color: Color(0xFF3577A5), label: 'Chờ xử lý'),
                  _ListLegend(color: CareNestColors.forest, label: 'Đã xử lý'),
                ],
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
                  Icons.task_alt_outlined,
                  size: 42,
                  color: CareNestColors.muted,
                ),
                SizedBox(height: 12),
                Text('Không có khiếu nại phù hợp.'),
              ],
            ),
          )
        else
          LayoutBuilder(
            builder: (context, constraints) => constraints.maxWidth >= 880
                ? _ReportTable(items: result.items, onOpen: onOpen)
                : _ReportCards(items: result.items, onOpen: onOpen),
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

class _ReportTable extends StatelessWidget {
  const _ReportTable({required this.items, required this.onOpen});
  final List<ModeratorReportListItem> items;
  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: ConstrainedBox(
        constraints: BoxConstraints(minWidth: constraints.maxWidth),
        child: DataTable(
          headingRowHeight: 48,
          columnSpacing: 24,
          columns: const [
            DataColumn(label: Text('#')),
            DataColumn(label: Text('NGƯỜI GỬI')),
            DataColumn(label: Text('LOẠI')),
            DataColumn(label: Text('LÝ DO')),
            DataColumn(label: Text('NGÀY TẠO')),
            DataColumn(label: Text('TRẠNG THÁI')),
            DataColumn(label: Text('HOẠT ĐỘNG')),
            DataColumn(label: Text('HÀNH ĐỘNG')),
          ],
          rows: items.asMap().entries.map((entry) {
            final item = entry.value;
            return DataRow(
              cells: [
                DataCell(Text('${entry.key + 1}')),
                DataCell(_ReporterCell(item: item)),
                DataCell(_EntityChip(type: item.reportedEntityType)),
                DataCell(
                  SizedBox(
                    width: 180,
                    child: Text(
                      item.reason,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                DataCell(Text(_formatDateTime(item.createdAt))),
                DataCell(
                  _ReportStatusChip(status: item.status, disabled: false),
                ),
                DataCell(_ActiveChip(isActive: !item.isDeleted)),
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

class _ReportCards extends StatelessWidget {
  const _ReportCards({required this.items, required this.onOpen});
  final List<ModeratorReportListItem> items;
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
                      CircleAvatar(
                        backgroundColor: _severityColor(item.severity)
                            .withValues(alpha: 0.12),
                        foregroundColor: _severityColor(item.severity),
                        child: const Icon(Icons.flag_outlined),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.reporterName,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              item.reason,
                              maxLines: 2,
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
                                _EntityChip(type: item.reportedEntityType),
                                _ReportStatusChip(
                                  status: item.status,
                                  disabled: item.isDeleted,
                                ),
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

class _ReporterCell extends StatelessWidget {
  const _ReporterCell({required this.item});
  final ModeratorReportListItem item;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 176,
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          item.reporterName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 2),
        Text(
          item.reporterEmail,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: CareNestColors.muted, fontSize: 12),
        ),
      ],
    ),
  );
}

class _ListLegend extends StatelessWidget {
  const _ListLegend({required this.color, required this.label});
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

class _ActiveChip extends StatelessWidget {
  const _ActiveChip({required this.isActive});
  final bool isActive;

  @override
  Widget build(BuildContext context) => ModeratorStatusChip(
    label: isActive ? 'Hoạt động' : 'Đã vô hiệu',
    color: isActive ? const Color(0xFF2F9D78) : CareNestColors.muted,
    icon: isActive ? Icons.check_circle_outline_rounded : Icons.block_rounded,
  );
}

class _ReportDetailPage extends StatefulWidget {
  const _ReportDetailPage({
    required this.reportId,
    required this.service,
    required this.careRequestService,
    required this.onBack,
    required this.onChanged,
  });
  final String reportId;
  final ModeratorReportService service;
  final ModeratorCareRequestService careRequestService;
  final VoidCallback onBack;
  final Future<void> Function() onChanged;

  @override
  State<_ReportDetailPage> createState() => _ReportDetailPageState();
}

class _ReportDetailPageState extends State<_ReportDetailPage> {
  ModeratorReportDetail? _detail;
  String? _error;
  bool _loading = true;
  bool _toggling = false;
  bool _openingProfile = false;
  bool _openingCareRequest = false;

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
      final detail = await widget.service.getDetail(widget.reportId);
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

  Future<void> _openReportedProfile() async {
    final detail = _detail;
    if (detail == null || detail.reportedEntityType != 'Profile') return;
    final userId = detail.reportedEntityId.trim();
    if (userId.isEmpty) {
      _message('Không tìm thấy ID của hồ sơ bị báo cáo.', error: true);
      return;
    }

    setState(() => _openingProfile = true);
    try {
      final profile = await widget.service.getReportedProfile(userId);
      if (!mounted) return;
      final roles =
          (profile['roles'] as List?)
              ?.map((role) => role.toString().toLowerCase())
              .toSet() ??
          const <String>{};
      final firstName = profile['firstName']?.toString().trim() ?? '';
      final lastName = profile['lastName']?.toString().trim() ?? '';
      final name = '$lastName $firstName'.trim().isNotEmpty
          ? '$lastName $firstName'.trim()
          : (detail.offenderName ?? 'Người dùng');
      final email = profile['email']?.toString() ?? '';
      final role = roles.length != 1
          ? null
          : roles.contains('caregiver')
          ? 'Caregiver'
          : roles.contains('family')
          ? 'Family'
          : null;

      if (role == null) {
        await showDialog<void>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Hồ sơ người dùng bị báo cáo'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Họ tên: $name'),
                if (email.isNotEmpty) Text('Email: $email'),
                Text('Mã người dùng: $userId'),
                if (roles.isNotEmpty) Text('Vai trò: ${roles.join(', ')}'),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Đóng'),
              ),
            ],
          ),
        );
        return;
      }

      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => ProfileScreen(
            fullName: name,
            email: email,
            role: role,
            readOnly: true,
            showSiteChrome: false,
            initialProfileData: profile,
            headerAction: detail.offenderStatus == 1
                ? Builder(
                    builder: (profileContext) => OutlinedButton.icon(
                      onPressed: () =>
                          _lockReportedAccount(userId, name, profileContext),
                      icon: const Icon(Icons.lock_outline_rounded),
                      label: const Text('Khóa tài khoản'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: CareNestColors.danger,
                      ),
                    ),
                  )
                : null,
          ),
        ),
      );
    } on ApiException catch (error) {
      if (mounted) _message(error.message, error: true);
    } catch (_) {
      if (mounted) {
        _message(
          'Không thể mở hồ sơ bị báo cáo. Vui lòng thử lại.',
          error: true,
        );
      }
    } finally {
      if (mounted) setState(() => _openingProfile = false);
    }
  }

  Future<void> _lockReportedAccount(
    String userId,
    String name,
    BuildContext profileContext,
  ) async {
    final completed = await _confirmReasonedAction(
      dialogContext: profileContext,
      title: 'Khóa tài khoản bị báo cáo',
      subject: 'Tài khoản: $name',
      description: 'Người dùng sẽ không thể tiếp tục đăng nhập. Lý do sẽ được gửi trong thông báo cho họ.',
      reasonLabel: 'Lý do khóa tài khoản *',
      confirmLabel: 'Xác nhận khóa',
      fallbackError: 'Không thể khóa tài khoản. Vui lòng thử lại.',
      submit: (reason) =>
          widget.service.lockReportedAccount(userId: userId, reason: reason),
    );
    if (!completed || !mounted) return;
    if (profileContext.mounted) Navigator.of(profileContext).pop();
    _message('Đã khóa tài khoản và thông báo lý do cho người dùng.');
    await _load();
  }

  Future<void> _openReportedCareRequest() async {
    final detail = _detail;
    if (detail == null || detail.reportedEntityType != 'CareRequest') return;
    final requestId = detail.reportedEntityId.trim();
    if (requestId.isEmpty) return;

    setState(() => _openingCareRequest = true);
    try {
      final request = await widget.careRequestService.getDetail(requestId);
      if (!mounted) return;
      final item = _asCareRequestItem(request);
      setState(() => _openingCareRequest = false);
      await showDialog<void>(
        context: context,
        builder: (sheetContext) => Dialog(
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 28,
            vertical: 28,
          ),
          backgroundColor: Colors.transparent,
          elevation: 0,
          child: CareRequestDetailSheet(
            item: item,
            isCaregiver: false,
            centered: true,
            onViewPoster: () {},
            actions: [
              if (!request.isDeleted && request.moderationStatus == 2)
                CareRequestDetailAction(
                  label: request.status == 1
                      ? 'Ẩn bài đăng'
                      : 'Buộc ẩn bài đăng',
                  icon: Icons.visibility_off_outlined,
                  onPressed: () => _restrictFromSheet(request, 1, sheetContext),
                ),
              if (!request.isDeleted)
                CareRequestDetailAction(
                  label: 'Khóa bài đăng',
                  icon: Icons.lock_outline_rounded,
                  danger: true,
                  onPressed: () => _restrictFromSheet(request, 2, sheetContext),
                ),
            ],
          ),
        ),
      );
    } on ApiException catch (error) {
      if (mounted) _message(error.message, error: true);
    } catch (_) {
      if (mounted) {
        _message(
          'Không thể tải chi tiết bài đăng. Vui lòng thử lại.',
          error: true,
        );
      }
    } finally {
      if (mounted) setState(() => _openingCareRequest = false);
    }
  }

  Future<void> _restrictFromSheet(
    ModeratorCareRequest request,
    int action,
    BuildContext sheetContext,
  ) async {
    final completed = await _confirmRestriction(request, action);
    if (!completed || !mounted) return;
    if (sheetContext.mounted) Navigator.of(sheetContext).pop();
    _message(
      action == 1
          ? 'Đã ẩn bài đăng và thông báo lý do cho chủ bài.'
          : 'Đã khóa bài đăng và thông báo lý do cho chủ bài.',
    );
    await _load();
  }

  Future<bool> _confirmRestriction(ModeratorCareRequest request, int action) =>
      _confirmReasonedAction(
        dialogContext: context,
        title: action == 2 ? 'Khóa bài đăng chăm sóc' : 'Ẩn bài đăng chăm sóc',
        subject: 'Bài đăng: ${request.title}',
        description: action == 2
            ? 'Chủ bài sẽ không thể chỉnh sửa hoặc hiện lại bài đăng.'
            : 'Bài đăng sẽ ngừng hiển thị; chủ bài có thể chỉnh sửa để gửi duyệt lại.',
        reasonLabel: 'Lý do gửi cho chủ bài *',
        confirmLabel: action == 2 ? 'Xác nhận khóa' : 'Xác nhận ẩn',
        fallbackError: 'Không thể xử lý bài đăng. Vui lòng thử lại.',
        submit: (reason) => widget.careRequestService.restrictReported(
          id: request.id,
          action: action,
          reason: reason,
        ),
      );

  Future<bool> _confirmReasonedAction({
    required BuildContext dialogContext,
    required String title,
    required String subject,
    required String description,
    required String reasonLabel,
    required String confirmLabel,
    required String fallbackError,
    required Future<void> Function(String reason) submit,
  }) async {
    var reason = '';
    final formKey = GlobalKey<FormState>();
    var saving = false;
    String? error;
    final result = await showDialog<bool>(
      context: dialogContext,
      barrierDismissible: false,
      builder: (actionContext) => StatefulBuilder(
        builder: (actionContext, updateDialog) {
          return AlertDialog(
            title: Text(title),
            content: SizedBox(
              width: 460,
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(subject),
                    const SizedBox(height: 10),
                    Text(description),
                    const SizedBox(height: 14),
                    TextFormField(
                      onChanged: (value) => reason = value,
                      maxLines: 3,
                      maxLength: 500,
                      decoration: InputDecoration(
                        labelText: reasonLabel,
                        alignLabelWithHint: true,
                      ),
                      validator: (value) {
                        final length = value?.trim().length ?? 0;
                        return length < 5 || length > 500
                            ? 'Lý do phải từ 5 đến 500 ký tự.'
                            : null;
                      },
                    ),
                    if (error != null)
                      Text(
                        error!,
                        style: const TextStyle(color: CareNestColors.danger),
                      ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: saving
                    ? null
                    : () => Navigator.of(actionContext).pop(false),
                child: const Text('Hủy'),
              ),
              FilledButton(
                onPressed: saving
                    ? null
                    : () async {
                        if (!formKey.currentState!.validate()) return;
                        updateDialog(() => saving = true);
                        var succeeded = false;
                        try {
                          await submit(reason.trim());
                          succeeded = true;
                          if (actionContext.mounted) {
                            Navigator.of(actionContext).pop(true);
                          }
                        } on ApiException catch (exception) {
                          if (actionContext.mounted) {
                            updateDialog(() => error = exception.message);
                          }
                        } catch (_) {
                          if (actionContext.mounted) {
                            updateDialog(() => error = fallbackError);
                          }
                        } finally {
                          if (!succeeded && actionContext.mounted) {
                            updateDialog(() => saving = false);
                          }
                        }
                      },
                child: Text(confirmLabel),
              ),
            ],
          );
        },
      ),
    );
    return result == true;
  }

  Future<void> _toggleActive() async {
    final detail = _detail;
    if (detail == null) return;
    final activate = detail.isDeleted;
    final confirmed =
        await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(
              activate ? 'Kích hoạt lại báo cáo?' : 'Vô hiệu hóa báo cáo?',
            ),
            content: Text(
              activate
                  ? 'Báo cáo sẽ xuất hiện trở lại trong danh sách xử lý.'
                  : 'Báo cáo sẽ được ẩn khỏi luồng xử lý thông thường.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Hủy'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(activate ? 'Kích hoạt' : 'Vô hiệu hóa'),
              ),
            ],
          ),
        ) ??
        false;
    if (!confirmed) return;
    setState(() => _toggling = true);
    try {
      await widget.service.setActive(id: detail.id, isActive: activate);
      await widget.onChanged();
      await _load();
      if (mounted) {
        _message(
          activate ? 'Đã kích hoạt lại báo cáo.' : 'Đã vô hiệu hóa báo cáo.',
        );
      }
    } on ApiException catch (error) {
      if (mounted) _message(error.message, error: true);
    } finally {
      if (mounted) setState(() => _toggling = false);
    }
  }

  Future<void> _escalate() async {
    final detail = _detail;
    if (detail == null) return;
    final reason = TextEditingController();
    final recommendation = TextEditingController();
    var severity = 1;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Chuyển báo cáo cho Manager'),
          content: SizedBox(
            width: 460,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<int>(
                  initialValue: severity,
                  decoration: const InputDecoration(labelText: 'Mức độ'),
                  items: const [
                    DropdownMenuItem(value: 1, child: Text('Cao')),
                    DropdownMenuItem(value: 2, child: Text('Nghiêm trọng')),
                  ],
                  onChanged: (value) =>
                      setDialogState(() => severity = value ?? 1),
                ),
                TextField(
                  controller: reason,
                  maxLength: 1000,
                  decoration: const InputDecoration(
                    labelText: 'Lý do chuyển Manager *',
                  ),
                ),
                TextField(
                  controller: recommendation,
                  maxLength: 1000,
                  decoration: const InputDecoration(labelText: 'Đề xuất xử lý'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Chuyển Manager'),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true) {
      reason.dispose();
      recommendation.dispose();
      return;
    }
    try {
      await widget.service.escalate(
        id: detail.id,
        severity: severity,
        reason: reason.text,
        recommendation: recommendation.text,
      );
      await widget.onChanged();
      await _load();
      if (mounted) _message('Đã chuyển báo cáo cho Manager.');
    } on ApiException catch (error) {
      if (mounted) _message(error.message, error: true);
    } finally {
      reason.dispose();
      recommendation.dispose();
    }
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
    final canResolve = !detail.isDeleted && detail.status == 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ModeratorPageHeader(
          title: 'Chi tiết',
          highlight: 'khiếu nại',
          subtitle: 'Đối chiếu nội dung và bằng chứng trước khi đưa ra kết quả xử lý.',
          actionLabel: 'Quay lại danh sách',
          actionIcon: Icons.arrow_back_rounded,
          onAction: widget.onBack,
        ),
        const SizedBox(height: 22),
        LayoutBuilder(
          builder: (context, constraints) {
            final mainColumn = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _ReportSummary(detail: detail),
                const SizedBox(height: 16),
                _ReportEvidencePanel(detail: detail),
                const SizedBox(height: 16),
                _ReportedContext(
                  detail: detail,
                  openingProfile: _openingProfile,
                  onViewProfile: _openReportedProfile,
                  openingCareRequest: _openingCareRequest,
                  onViewCareRequest: _openReportedCareRequest,
                ),
                if (canResolve) ...[
                  const SizedBox(height: 16),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: OutlinedButton.icon(
                      onPressed: _escalate,
                      icon: const Icon(Icons.priority_high_rounded),
                      label: const Text('Chuyển Manager xử lý'),
                    ),
                  ),
                ],
                if (detail.status == 1 || detail.status == 3) ...[
                  const SizedBox(height: 16),
                  _ResolutionPanel(detail: detail),
                ],
                if (canResolve) ...[
                  const SizedBox(height: 16),
                  _ResolveReportPanel(
                    detail: detail,
                    service: widget.service,
                    onSaved: () async {
                      await widget.onChanged();
                      await _load();
                    },
                  ),
                ],
              ],
            );
            final sideColumn = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _ReporterProfilePanel(detail: detail),
                const SizedBox(height: 16),
                _HandlingOverviewPanel(detail: detail),
                const SizedBox(height: 16),
                _ToggleReportPanel(
                  disabled: detail.isDeleted,
                  loading: _toggling,
                  onToggle: _toggleActive,
                ),
              ],
            );
            if (constraints.maxWidth < 1040) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [mainColumn, const SizedBox(height: 16), sideColumn],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 2, child: mainColumn),
                const SizedBox(width: 18),
                SizedBox(width: 350, child: sideColumn),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _ReportSummary extends StatelessWidget {
  const _ReportSummary({required this.detail});
  final ModeratorReportDetail detail;

  @override
  Widget build(BuildContext context) => ModeratorPanel(
    child: LayoutBuilder(
      builder: (context, constraints) {
        final items = [
          _DetailItem('Mã khiếu nại', detail.id, Icons.tag_rounded),
          _DetailItem(
            'Loại khiếu nại',
            _entityLabel(detail.reportedEntityType),
            Icons.category_outlined,
          ),
          _DetailItem(
            'Đối tượng bị báo cáo',
            detail.careRequestTitle ??
                detail.offenderName ??
                'Theo thông tin chi tiết',
            Icons.person_search_outlined,
          ),
          _DetailItem(
            'Ngày tạo',
            _formatDateTime(detail.createdAt),
            Icons.schedule_outlined,
          ),
        ];
        final columns = constraints.maxWidth >= 700 ? 2 : 1;
        final width = (constraints.maxWidth - (columns - 1) * 12) / columns;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text(
                  'Thông tin khiếu nại',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                ),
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
            const SizedBox(height: 14),
            _ReadOnlyContent(label: 'Lý do', value: detail.reason),
          ],
        );
      },
    ),
  );
}

class _DetailItem extends StatelessWidget {
  const _DetailItem(this.label, this.value, this.icon);
  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: CareNestColors.mist,
      border: Border.all(color: CareNestColors.border),
      borderRadius: BorderRadius.circular(12),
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

class _ReporterProfilePanel extends StatelessWidget {
  const _ReporterProfilePanel({required this.detail});
  final ModeratorReportDetail detail;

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
          child: const Icon(Icons.flag_outlined, color: Colors.white, size: 29),
        ),
        const SizedBox(height: 16),
        const Text(
          'TÊN NGƯỜI PHẢN ÁNH',
          style: TextStyle(fontSize: 11, color: CareNestColors.muted),
        ),
        const SizedBox(height: 5),
        Text(
          detail.reporterName,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 16),
        const Text(
          'EMAIL NGƯỜI KHIẾU NẠI',
          style: TextStyle(fontSize: 11, color: CareNestColors.muted),
        ),
        const SizedBox(height: 5),
        Text(
          detail.reporterEmail,
          textAlign: TextAlign.center,
          style: const TextStyle(color: CareNestColors.muted),
        ),
        const SizedBox(height: 18),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            _ReportStatusChip(status: detail.status, disabled: false),
            _ActiveChip(isActive: !detail.isDeleted),
          ],
        ),
      ],
    ),
  );
}

class _HandlingOverviewPanel extends StatelessWidget {
  const _HandlingOverviewPanel({required this.detail});
  final ModeratorReportDetail detail;

  @override
  Widget build(BuildContext context) => ModeratorPanel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Lịch sử xử lý',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 14),
        if (detail.handledByName == null && detail.managerDecidedByName == null)
          const Text(
            'Chưa có kết quả xử lý.',
            style: TextStyle(color: CareNestColors.muted),
          )
        else ...[
          if (detail.handledByName != null) ...[
            const _SideLabel('NGƯỜI XỬ LÝ'),
            Text(detail.handledByName!),
          ],
          if (detail.handledAt != null) ...[
            const SizedBox(height: 13),
            const _SideLabel('THỜI GIAN XỬ LÝ'),
            Text(_formatDateTime(detail.handledAt!)),
          ],
          if (detail.managerDecidedByName != null) ...[
            const SizedBox(height: 13),
            const _SideLabel('MANAGER QUYẾT ĐỊNH'),
            Text(detail.managerDecidedByName!),
          ],
        ],
      ],
    ),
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

class _ReportEvidencePanel extends StatelessWidget {
  const _ReportEvidencePanel({required this.detail});
  final ModeratorReportDetail detail;

  Future<void> _open(BuildContext context, String rawUrl) async {
    final uri = Uri.tryParse(rawUrl);
    if (uri == null ||
        !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Không thể mở bằng chứng này.'),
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
        Row(
          children: [
            const Text(
              'Bằng chứng',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            const Spacer(),
            _SeverityChip(severity: detail.severity),
          ],
        ),
        if (detail.evidenceText ?? detail.evidence case final text?) ...[
          const SizedBox(height: 14),
          _ReadOnlyContent(label: 'Mô tả bằng chứng', value: text),
        ],
        if (detail.evidenceMedia.isNotEmpty) ...[
          const SizedBox(height: 16),
          const Text(
            'Tệp đính kèm',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: detail.evidenceMedia
                .map(
                  (media) => _EvidenceFile(
                    media: media,
                    onOpen: () => _open(context, media.url),
                  ),
                )
                .toList(),
          ),
        ],
      ],
    ),
  );
}

class _ReadOnlyContent extends StatelessWidget {
  const _ReadOnlyContent({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(14),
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
            fontSize: 12,
            color: CareNestColors.muted,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        SelectableText(value),
      ],
    ),
  );
}

class _EvidenceFile extends StatelessWidget {
  const _EvidenceFile({required this.media, required this.onOpen});
  final ReportEvidenceMedia media;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 175,
    child: OutlinedButton(
      onPressed: onOpen,
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.all(12),
        alignment: Alignment.centerLeft,
      ),
      child: Row(
        children: [
          Icon(
            media.isImage ? Icons.image_outlined : Icons.attach_file_rounded,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              media.isImage ? 'Mở hình ảnh' : 'Mở tệp đính kèm',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    ),
  );
}

CareRequestItem _asCareRequestItem(ModeratorCareRequest request) =>
    CareRequestItem(
      id: request.id,
      title: request.title,
      description: request.description,
      careType: request.careType,
      rateMin: request.rateMin,
      rateMax: request.rateMax,
      rateType: request.rateType,
      rateNegotiable: request.rateNegotiable,
      numberOfElders: request.numberOfElders ?? 1,
      city: request.city,
      district: request.district,
      location: request.location,
      minCaregiverAge: request.minCaregiverAge,
      maxCaregiverAge: request.maxCaregiverAge,
      publishedAt: request.publishedAt,
      expiresAt: request.expiresAt,
      status: request.status,
      moderationStatus: request.moderationStatus,
      moderationNote: request.moderationNote,
      posterName: request.familyName,
      requirements: request.requirements
          .map(
            (skill) => CareRequestSkill(
              id: '',
              name: skill.skillName,
              isRequired: skill.isRequired,
            ),
          )
          .toList(),
      schedule: request.scheduleSlots
          .map(
            (slot) => CareRequestSchedule(
              dayOfWeek: slot.dayOfWeek,
              timeSlot: slot.timeSlot,
              isRequired: slot.isRequired,
            ),
          )
          .toList(),
    );

class _ReportedContext extends StatelessWidget {
  const _ReportedContext({
    required this.detail,
    required this.openingProfile,
    required this.onViewProfile,
    required this.openingCareRequest,
    required this.onViewCareRequest,
  });
  final ModeratorReportDetail detail;
  final bool openingProfile;
  final VoidCallback onViewProfile;
  final bool openingCareRequest;
  final VoidCallback onViewCareRequest;

  @override
  Widget build(BuildContext context) {
    final content = switch (detail.reportedEntityType) {
      'Message' => detail.reportedMessageContent,
      'CareRequest' => detail.careRequestTitle,
      _ => detail.offenderName,
    };
    return ModeratorPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Ngữ cảnh đối tượng bị báo cáo',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Text(
            _entityLabel(detail.reportedEntityType),
            style: const TextStyle(
              color: CareNestColors.forest,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            content ?? 'Không còn dữ liệu chi tiết của đối tượng này.',
            style: const TextStyle(color: CareNestColors.muted),
          ),
          if (detail.reportedEntityType == 'Profile' &&
              detail.reportedEntityId.trim().isNotEmpty) ...[
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: openingProfile ? null : onViewProfile,
              icon: openingProfile
                  ? const SizedBox.square(
                      dimension: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.person_search_outlined),
              label: Text(
                openingProfile ? 'Đang mở hồ sơ...' : 'Xem hồ sơ bị báo cáo',
              ),
            ),
          ],
          if (detail.reportedEntityType == 'CareRequest' &&
              detail.reportedEntityId.trim().isNotEmpty) ...[
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: openingCareRequest ? null : onViewCareRequest,
              icon: openingCareRequest
                  ? const SizedBox.square(
                      dimension: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.article_outlined),
              label: Text(
                openingCareRequest
                    ? 'Đang mở bài đăng...'
                    : 'Xem chi tiết bài đăng bị báo cáo',
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ResolutionPanel extends StatelessWidget {
  const _ResolutionPanel({required this.detail});
  final ModeratorReportDetail detail;

  @override
  Widget build(BuildContext context) => ModeratorPanel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Kết quả xử lý',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 14),
        if (detail.handledByName != null)
          Text('Người xử lý: ${detail.handledByName}'),
        if (detail.handledAt != null) ...[
          const SizedBox(height: 5),
          Text('Thời gian: ${formatModeratorDate(detail.handledAt!)}'),
        ],
        if (detail.resolution != null) ...[
          const SizedBox(height: 14),
          _ReadOnlyContent(label: 'Kết quả', value: detail.resolution!),
        ],
        if (detail.actionTaken != null) ...[
          const SizedBox(height: 12),
          _ReadOnlyContent(
            label: 'Hành động đã thực hiện',
            value: detail.actionTaken!,
          ),
        ],
        if (detail.managerDecision != null) ...[
          const SizedBox(height: 12),
          _ReadOnlyContent(
            label: 'Quyết định của Manager',
            value:
                '${detail.managerDecision}${detail.managerDecisionNote == null ? '' : ': ${detail.managerDecisionNote}'}',
          ),
        ],
      ],
    ),
  );
}

class _ToggleReportPanel extends StatelessWidget {
  const _ToggleReportPanel({
    required this.disabled,
    required this.loading,
    required this.onToggle,
  });
  final bool disabled;
  final bool loading;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) => ModeratorPanel(
    child: LayoutBuilder(
      builder: (context, constraints) {
        final text = disabled
            ? 'Báo cáo này đang bị vô hiệu hóa và không xuất hiện trong luồng xử lý thông thường.'
            : 'Báo cáo đang hoạt động trong luồng xử lý của moderator.';
        final button = OutlinedButton.icon(
          onPressed: loading ? null : onToggle,
          icon: Icon(
            disabled
                ? Icons.restart_alt_rounded
                : Icons.visibility_off_outlined,
          ),
          label: Text(disabled ? 'Kích hoạt lại' : 'Vô hiệu hóa'),
          style: OutlinedButton.styleFrom(
            foregroundColor: disabled
                ? CareNestColors.forest
                : CareNestColors.danger,
          ),
        );
        if (constraints.maxWidth < 560) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(text, style: const TextStyle(color: CareNestColors.muted)),
              const SizedBox(height: 12),
              button,
            ],
          );
        }
        return Row(
          children: [
            Expanded(
              child: Text(
                text,
                style: const TextStyle(color: CareNestColors.muted),
              ),
            ),
            const SizedBox(width: 12),
            button,
          ],
        );
      },
    ),
  );
}

class _ResolveReportPanel extends StatefulWidget {
  const _ResolveReportPanel({
    required this.detail,
    required this.service,
    required this.onSaved,
  });
  final ModeratorReportDetail detail;
  final ModeratorReportService service;
  final Future<void> Function() onSaved;

  @override
  State<_ResolveReportPanel> createState() => _ResolveReportPanelState();
}

class _ResolveReportPanelState extends State<_ResolveReportPanel> {
  final _formKey = GlobalKey<FormState>();
  final _resolutionController = TextEditingController();
  final _actionController = TextEditingController();
  final _noticeController = TextEditingController();
  int _severity = 0;
  bool _saving = false;

  @override
  void dispose() {
    _resolutionController.dispose();
    _actionController.dispose();
    _noticeController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await widget.service.resolve(
        id: widget.detail.id,
        severity: _severity,
        resolution: _resolutionController.text,
        actionTaken: _actionController.text,
        offenderNotificationMessage: _noticeController.text,
      );
      await widget.onSaved();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Đã lưu kết quả xử lý khiếu nại.'),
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

  @override
  Widget build(BuildContext context) => ModeratorPanel(
    child: Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Ghi nhận xử lý',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 5),
          const Text(
            'Các trường có dấu * là bắt buộc.',
            style: TextStyle(color: CareNestColors.muted),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<int>(
            initialValue: _severity,
            decoration: const InputDecoration(
              labelText: 'Mức độ báo cáo *',
              prefixIcon: Icon(Icons.priority_high_rounded),
            ),
            items: const [
              DropdownMenuItem(value: 0, child: Text('Bình thường')),
              DropdownMenuItem(value: 1, child: Text('Cao')),
              DropdownMenuItem(value: 2, child: Text('Nghiêm trọng')),
            ],
            onChanged: (value) => setState(() => _severity = value ?? 0),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _resolutionController,
            minLines: 3,
            maxLines: 5,
            maxLength: 1000,
            decoration: const InputDecoration(
              labelText: 'Kết quả xử lý *',
              alignLabelWithHint: true,
            ),
            validator: (value) => value == null || value.trim().isEmpty
                ? 'Vui lòng nhập kết quả xử lý.'
                : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _actionController,
            maxLength: 200,
            decoration: const InputDecoration(
              labelText: 'Hành động đã thực hiện *',
            ),
            validator: (value) => value == null || value.trim().isEmpty
                ? 'Vui lòng nhập hành động đã thực hiện.'
                : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _noticeController,
            minLines: 2,
            maxLines: 4,
            maxLength: 1000,
            decoration: const InputDecoration(
              labelText: 'Thông báo cho người bị báo cáo',
              alignLabelWithHint: true,
              helperText: 'Để trống nếu không cần gửi thông báo riêng.',
            ),
          ),
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox.square(
                      dimension: 17,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.save_outlined),
              label: const Text('Lưu kết quả xử lý'),
            ),
          ),
        ],
      ),
    ),
  );
}

class _EntityChip extends StatelessWidget {
  const _EntityChip({required this.type});
  final String type;
  @override
  Widget build(BuildContext context) => ModeratorStatusChip(
    label: _entityLabel(type),
    color: const Color(0xFF3577A5),
    icon: switch (type) {
      'Profile' => Icons.person_outline_rounded,
      'CareRequest' => Icons.assignment_outlined,
      'Message' => Icons.chat_bubble_outline_rounded,
      _ => Icons.help_outline_rounded,
    },
  );
}

class _SeverityChip extends StatelessWidget {
  const _SeverityChip({required this.severity});
  final int severity;
  @override
  Widget build(BuildContext context) => ModeratorStatusChip(
    label: _severityLabel(severity),
    color: _severityColor(severity),
    icon: Icons.priority_high_rounded,
  );
}

class _ReportStatusChip extends StatelessWidget {
  const _ReportStatusChip({required this.status, required this.disabled});
  final int status;
  final bool disabled;
  @override
  Widget build(BuildContext context) => ModeratorStatusChip(
    label: disabled ? 'Đã vô hiệu hóa' : _reportStatusLabel(status),
    color: disabled ? CareNestColors.muted : _reportStatusColor(status),
  );
}

String _entityLabel(String type) => switch (type) {
  'Profile' => 'Hồ sơ người dùng',
  'CareRequest' => 'Bài đăng chăm sóc',
  'Message' => 'Tin nhắn',
  _ => type.isEmpty ? 'Chưa xác định' : type,
};

String _severityLabel(int severity) => switch (severity) {
  1 => 'Mức độ cao',
  2 => 'Nghiêm trọng',
  _ => 'Bình thường',
};

Color _severityColor(int severity) => switch (severity) {
  1 => const Color(0xFFE77B43),
  2 => CareNestColors.danger,
  _ => CareNestColors.forest,
};

String _reportStatusLabel(int status) => switch (status) {
  1 => 'Đã xử lý',
  2 => 'Chờ Manager',
  3 => 'Đã đóng',
  _ => 'Chờ xử lý',
};

Color _reportStatusColor(int status) => switch (status) {
  1 => CareNestColors.forest,
  2 => const Color(0xFFE77B43),
  3 => CareNestColors.muted,
  _ => const Color(0xFF3577A5),
};

String _formatDateTime(DateTime value) {
  String two(int number) => number.toString().padLeft(2, '0');
  return '${formatModeratorDate(value)} ${two(value.hour)}:${two(value.minute)}';
}
