import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../moderator/presentation/widgets/moderator_widgets.dart';
import '../data/admin_audit_log_service.dart';
import '../models/admin_audit_log_models.dart';
import 'widgets/admin_full_width_table.dart';

class AdminAuditLogPage extends StatefulWidget {
  const AdminAuditLogPage({super.key});

  @override
  State<AdminAuditLogPage> createState() => _AdminAuditLogPageState();
}

class _AdminAuditLogPageState extends State<AdminAuditLogPage> {
  final _service = AdminAuditLogService();
  final _search = TextEditingController();
  final _actorId = TextEditingController();
  final _entityId = TextEditingController();
  AdminAuditLogResult? _result;
  AdminAuditFilterOptions? _options;
  String? _roleGroup;
  String? _action;
  String? _entityType;
  DateTimeRange? _dates;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadOptions();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    _actorId.dispose();
    _entityId.dispose();
    super.dispose();
  }

  Future<void> _loadOptions() async {
    try {
      final options = await _service.getFilterOptions();
      if (mounted) setState(() => _options = options);
    } catch (_) {
      // The list remains usable if optional filter values cannot be loaded.
    }
  }

  Future<void> _load({int page = 1}) async {
    if (_actorId.text.trim().isNotEmpty && !_isGuid(_actorId.text.trim()) ||
        _entityId.text.trim().isNotEmpty && !_isGuid(_entityId.text.trim())) {
      setState(
        () =>
            _error = 'Mã người thực hiện và mã đối tượng phải là UUID hợp lệ.',
      );
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await _service.getLogs(
        roleGroup: _roleGroup,
        action: _action,
        entityType: _entityType,
        actorUserId: _actorId.text.trim(),
        entityId: _entityId.text.trim(),
        fromDateUtc: _dates?.start,
        toDateUtc: _dates == null
            ? null
            : DateTime(
                _dates!.end.year,
                _dates!.end.month,
                _dates!.end.day + 1,
              ).subtract(const Duration(microseconds: 1)),
        search: _search.text,
        page: page,
      );
      if (mounted) setState(() => _result = result);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Không thể tải nhật ký quản trị.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  bool _isGuid(String value) => RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  ).hasMatch(value);

  void _clear() {
    _search.clear();
    _actorId.clear();
    _entityId.clear();
    setState(() {
      _roleGroup = null;
      _action = null;
      _entityType = null;
      _dates = null;
    });
    _load();
  }

  Future<void> _pickDates() async {
    final now = DateTime.now();
    final dates = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 1, 12, 31),
      initialDateRange: _dates,
    );
    if (dates != null && mounted) setState(() => _dates = dates);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading && _result == null) {
      return const Padding(
        padding: EdgeInsets.only(top: 120),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    final result = _result;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ModeratorPageHeader(
          title: 'Nhật ký',
          highlight: 'quản trị',
          subtitle: 'Tra cứu các thay đổi và thao tác đã được ghi nhận trong hệ thống.',
          actionLabel: 'Làm mới',
          actionIcon: Icons.refresh_rounded,
          onAction: () => _load(page: _result?.page ?? 1),
        ),
        const SizedBox(height: 24),
        ModeratorPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _search,
                maxLength: 100,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _load(),
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search_rounded),
                  hintText: 'Tìm theo hành động, đối tượng, tên hoặc email...',
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _filter(
                    'Nhóm vai trò',
                    _roleGroup,
                    _options?.roleGroups ?? const [],
                    (value) => setState(() => _roleGroup = value),
                  ),
                  _filter(
                    'Hành động',
                    _action,
                    _options?.actions ?? const [],
                    (value) => setState(() => _action = value),
                  ),
                  _filter(
                    'Loại đối tượng',
                    _entityType,
                    _options?.entityTypes ?? const [],
                    (value) => setState(() => _entityType = value),
                  ),
                  OutlinedButton.icon(
                    onPressed: _pickDates,
                    icon: const Icon(Icons.date_range_outlined),
                    label: Text(
                      _dates == null
                          ? 'Khoảng thời gian'
                          : '${_day(_dates!.start)} – ${_day(_dates!.end)}',
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: _loading ? null : () => _load(),
                    icon: const Icon(Icons.search_rounded),
                    label: const Text('Tìm kiếm'),
                  ),
                  TextButton(
                    onPressed: _loading ? null : _clear,
                    child: const Text('Xóa bộ lọc'),
                  ),
                ],
              ),
              ExpansionTile(
                title: const Text('Lọc nâng cao theo mã'),
                tilePadding: EdgeInsets.zero,
                childrenPadding: const EdgeInsets.only(bottom: 12),
                children: [
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      SizedBox(
                        width: 330,
                        child: TextField(
                          controller: _actorId,
                          decoration: const InputDecoration(
                            labelText: 'Mã người thực hiện (UUID)',
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 330,
                        child: TextField(
                          controller: _entityId,
                          decoration: const InputDecoration(
                            labelText: 'Mã đối tượng (UUID)',
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: ModeratorErrorPanel(
              message: _error!,
              onRetry: () => _load(page: result?.page ?? 1),
            ),
          ),
        if (result != null)
          ModeratorPanel(
            padding: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 17, 16, 14),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.history_rounded,
                        color: CareNestColors.forest,
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'Danh sách hoạt động',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Text(
                        '${result.totalCount} bản ghi',
                        style: const TextStyle(color: CareNestColors.muted),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                if (result.items.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(42),
                    child: Center(
                      child: Text('Không tìm thấy hoạt động phù hợp.'),
                    ),
                  )
                else
                  AdminFullWidthTable(
                    table: DataTable(
                      columns: const [
                        DataColumn(label: Text('THỜI GIAN')),
                        DataColumn(label: Text('NGƯỜI THỰC HIỆN')),
                        DataColumn(label: Text('VAI TRÒ')),
                        DataColumn(label: Text('HÀNH ĐỘNG')),
                        DataColumn(label: Text('ĐỐI TƯỢNG')),
                        DataColumn(label: Text('THAO TÁC')),
                      ],
                      rows: result.items
                          .map(
                            (item) => DataRow(
                              cells: [
                                DataCell(Text(_dateTime(item.createdAt))),
                                DataCell(
                                  SizedBox(
                                    width: 200,
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          item.actorName,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        Text(
                                          item.actorEmail,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: CareNestColors.muted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                DataCell(Text(item.roleGroup)),
                                DataCell(
                                  SizedBox(
                                    width: 230,
                                    child: Text(
                                      item.actionLabel.isEmpty
                                          ? item.action
                                          : item.actionLabel,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ),
                                DataCell(
                                  SizedBox(
                                    width: 180,
                                    child: Text(
                                      item.entityType,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ),
                                DataCell(
                                  IconButton(
                                    tooltip: 'Xem chi tiết',
                                    icon: const Icon(Icons.visibility_outlined),
                                    onPressed: () => _showDetail(item.id),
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
                  padding: const EdgeInsets.all(12),
                  child: ModeratorPagination(
                    page: result.page,
                    totalPages: result.totalPages,
                    onPageChanged: _loading
                        ? (_) {}
                        : (page) => _load(page: page),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _filter(
    String label,
    String? value,
    List<String> values,
    ValueChanged<String?> changed,
  ) => SizedBox(
    width: 190,
    child: DropdownButtonFormField<String>(
      key: ValueKey('$label:$value'),
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      items: [
        const DropdownMenuItem<String>(value: '', child: Text('Tất cả')),
        ...values.map(
          (v) => DropdownMenuItem(
            value: v,
            child: Text(v, overflow: TextOverflow.ellipsis),
          ),
        ),
      ],
      onChanged: (v) => changed(v == null || v.isEmpty ? null : v),
    ),
  );

  Future<void> _showDetail(String id) async {
    try {
      final item = await _service.getDetail(id);
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Chi tiết nhật ký'),
          content: SizedBox(
            width: MediaQuery.sizeOf(context).width < 800
                ? MediaQuery.sizeOf(context).width - 80
                : 720,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  _detailLine('Thời gian', _dateTime(item.createdAt)),
                  _detailLine(
                    'Người thực hiện',
                    '${item.actorName} (${item.actorEmail})',
                  ),
                  _detailLine(
                    'Mã người thực hiện',
                    item.actorUserId ?? 'Không có',
                  ),
                  _detailLine('Nhóm vai trò', item.roleGroup),
                  _detailLine(
                    'Hành động',
                    '${item.actionLabel} (${item.action})',
                  ),
                  _detailLine(
                    'Đối tượng',
                    '${item.entityType} · ${item.entityId ?? 'Không có mã'}',
                  ),
                  _detailLine('Mô tả', item.summary),
                  const Divider(height: 28),
                  const Text(
                    'Dữ liệu trước thay đổi',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  SelectableText(_payload(item.oldValue)),
                  const SizedBox(height: 16),
                  const Text(
                    'Dữ liệu sau thay đổi',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  SelectableText(_payload(item.newValue)),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Đóng'),
            ),
          ],
        ),
      );
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Không thể tải chi tiết nhật ký.')),
        );
      }
    }
  }

  Widget _detailLine(String label, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: CareNestColors.muted, fontSize: 12),
        ),
        SelectableText(value),
      ],
    ),
  );

  String _payload(AdminAuditPayload? payload) {
    if (payload == null) return 'Không có dữ liệu.';
    if (payload.isUnavailable) return 'Dữ liệu không thể hiển thị.';
    if (payload.value == null) return 'Không có dữ liệu.';
    return const JsonEncoder.withIndent('  ').convert(payload.value);
  }

  String _day(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  String _dateTime(DateTime? value) {
    if (value == null) return 'Không xác định';
    final local = value.toLocal();
    return '${_day(local)} ${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
  }
}
