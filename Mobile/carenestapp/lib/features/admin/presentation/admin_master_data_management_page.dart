import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../moderator/presentation/widgets/moderator_widgets.dart';
import '../data/admin_master_data_service.dart';
import '../models/admin_master_data_models.dart';
import 'widgets/admin_full_width_table.dart';

enum _MasterSection { skills, contractTemplates }

class AdminMasterDataManagementPage extends StatefulWidget {
  const AdminMasterDataManagementPage({super.key});

  @override
  State<AdminMasterDataManagementPage> createState() =>
      _AdminMasterDataManagementPageState();
}

class _AdminMasterDataManagementPageState
    extends State<AdminMasterDataManagementPage> {
  final _service = AdminMasterDataService();
  final _searchController = TextEditingController();

  _MasterSection _section = _MasterSection.skills;
  AdminMasterDataPage<AdminSkill>? _skills;
  AdminMasterDataPage<AdminContractTemplate>? _templates;
  bool? _isActive;
  var _loading = true;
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

  String get _sectionLabel =>
      _section == _MasterSection.skills ? 'Kỹ năng chăm sóc' : 'Mẫu hợp đồng';

  int get _total => _section == _MasterSection.skills
      ? _skills?.total ?? 0
      : _templates?.total ?? 0;

  Future<void> _load({int page = 1}) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      if (_section == _MasterSection.skills) {
        final result = await _service.getSkills(
          search: _searchController.text,
          isActive: _isActive,
          page: page,
        );
        if (!mounted) return;
        setState(() => _skills = result);
      } else {
        final result = await _service.getContractTemplates(
          search: _searchController.text,
          isActive: _isActive,
          page: page,
        );
        if (!mounted) return;
        setState(() => _templates = result);
      }
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Không thể tải dữ liệu nền.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _changeSection(_MasterSection section) {
    if (_section == section) return;
    setState(() {
      _section = section;
      _isActive = null;
      _searchController.clear();
    });
    _load();
  }

  void _applyFilters() => _load();

  void _notify(String message, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error ? CareNestColors.danger : CareNestColors.forest,
      ),
    );
  }

  Future<void> _runAction(
    Future<void> Function() action,
    String message,
  ) async {
    try {
      await action();
      if (!mounted) return;
      _notify(message);
      final page = _section == _MasterSection.skills
          ? _skills?.page ?? 1
          : _templates?.page ?? 1;
      await _load(page: page);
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
        highlight: 'dữ liệu nền',
        subtitle: 'Cấu hình kỹ năng chăm sóc và mẫu hợp đồng dùng trên toàn hệ thống.',
        actionLabel: _section == _MasterSection.skills
            ? 'Thêm kỹ năng'
            : 'Thêm mẫu hợp đồng',
        actionIcon: Icons.add_rounded,
        onAction: _section == _MasterSection.skills
            ? _showSkillEditor
            : _showTemplateEditor,
      ),
      const SizedBox(height: 22),
      _buildSectionSwitcher(),
      const SizedBox(height: 18),
      _buildFilters(),
      const SizedBox(height: 18),
      if (_loading)
        const _LoadingPanel()
      else if (_error != null)
        ModeratorErrorPanel(message: _error!, onRetry: _load)
      else
        _buildTable(),
    ],
  );

  Widget _buildSectionSwitcher() => Wrap(
    spacing: 10,
    runSpacing: 10,
    children: [
      _sectionChoice(
        _MasterSection.skills,
        Icons.psychology_alt_outlined,
        'Kỹ năng chăm sóc',
      ),
      _sectionChoice(
        _MasterSection.contractTemplates,
        Icons.description_outlined,
        'Mẫu hợp đồng',
      ),
    ],
  );

  Widget _sectionChoice(_MasterSection section, IconData icon, String label) {
    final selected = _section == section;
    return ChoiceChip(
      avatar: Icon(
        icon,
        size: 18,
        color: selected ? Colors.white : CareNestColors.forest,
      ),
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      selectedColor: CareNestColors.forest,
      labelStyle: TextStyle(
        color: selected ? Colors.white : CareNestColors.ink,
        fontWeight: FontWeight.w700,
      ),
      side: BorderSide(color: CareNestColors.forest.withValues(alpha: .18)),
      onSelected: (_) => _changeSection(section),
    );
  }

  Widget _buildFilters() => ModeratorPanel(
    child: LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 760;
        final search = TextField(
          controller: _searchController,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => _applyFilters(),
          decoration: InputDecoration(
            hintText: _section == _MasterSection.skills
                ? 'Tìm theo tên hoặc nhóm kỹ năng...'
                : 'Tìm theo tên hoặc phiên bản mẫu...',
            prefixIcon: const Icon(Icons.search_rounded),
          ),
        );
        final status = DropdownButtonFormField<bool?>(
          initialValue: _isActive,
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
            DropdownMenuItem(value: true, child: Text('Đang hoạt động')),
            DropdownMenuItem(value: false, child: Text('Đã vô hiệu hóa')),
          ],
          onChanged: (value) => setState(() => _isActive = value),
        );
        final action = FilledButton.icon(
          onPressed: _applyFilters,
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

  Widget _buildTable() => ModeratorPanel(
    padding: EdgeInsets.zero,
    clipBehavior: Clip.antiAlias,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
          child: Row(
            children: [
              Icon(
                _section == _MasterSection.skills
                    ? Icons.psychology_alt_outlined
                    : Icons.description_outlined,
                color: CareNestColors.forest,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _sectionLabel,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(
                '$_total bản ghi',
                style: const TextStyle(color: CareNestColors.muted),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        _section == _MasterSection.skills
            ? _buildSkillsTable()
            : _buildTemplateTable(),
      ],
    ),
  );

  Widget _buildSkillsTable() {
    final result = _skills;
    if (result == null || result.items.isEmpty) {
      return _empty('Chưa có kỹ năng phù hợp với bộ lọc.');
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdminFullWidthTable(
          table: DataTable(
            headingRowColor: WidgetStatePropertyAll(CareNestColors.mist),
            columns: const [
              DataColumn(label: Text('KỸ NĂNG')),
              DataColumn(label: Text('NHÓM')),
              DataColumn(label: Text('THỨ TỰ'), numeric: true),
              DataColumn(label: Text('ĐANG DÙNG'), numeric: true),
              DataColumn(label: Text('TRẠNG THÁI')),
              DataColumn(label: Text('CẬP NHẬT')),
              DataColumn(label: Text('THAO TÁC')),
            ],
            rows: result.items.map(_skillRow).toList(),
          ),
        ),
        _pagination(result.page, result.totalPages),
      ],
    );
  }

  DataRow _skillRow(AdminSkill item) => DataRow(
    cells: [
      DataCell(
        SizedBox(
          width: 235,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.name,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              if (item.description != null)
                Text(
                  item.description!,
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
      DataCell(Text(item.category)),
      DataCell(Text('${item.sortOrder}')),
      DataCell(_usageChip(item.usageCount)),
      DataCell(_statusChip(item.isActive)),
      DataCell(Text(_date(item.updatedAt ?? item.createdAt))),
      DataCell(_skillActions(item)),
    ],
  );

  Widget _buildTemplateTable() {
    final result = _templates;
    if (result == null || result.items.isEmpty) {
      return _empty('Chưa có mẫu hợp đồng phù hợp với bộ lọc.');
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdminFullWidthTable(
          table: DataTable(
            headingRowColor: WidgetStatePropertyAll(CareNestColors.mist),
            dataRowMinHeight: 76,
            dataRowMaxHeight: 88,
            columns: const [
              DataColumn(label: Text('MẪU HỢP ĐỒNG')),
              DataColumn(label: Text('PHIÊN BẢN')),
              DataColumn(label: Text('ĐANG DÙNG'), numeric: true),
              DataColumn(label: Text('TRẠNG THÁI')),
              DataColumn(label: Text('CẬP NHẬT')),
              DataColumn(label: Text('THAO TÁC')),
            ],
            rows: result.items.map(_templateRow).toList(),
          ),
        ),
        _pagination(result.page, result.totalPages),
      ],
    );
  }

  DataRow _templateRow(AdminContractTemplate item) => DataRow(
    cells: [
      DataCell(
        SizedBox(
          width: 280,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              Text(
                item.content.replaceAll(RegExp(r'\s+'), ' '),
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
      DataCell(Text(item.version)),
      DataCell(_usageChip(item.usageCount)),
      DataCell(_statusChip(item.isActive)),
      DataCell(Text(_date(item.updatedAt ?? item.createdAt))),
      DataCell(_templateActions(item)),
    ],
  );

  Widget _usageChip(int count) => ModeratorStatusChip(
    label: count == 0 ? 'Chưa dùng' : '$count lần',
    color: count == 0 ? CareNestColors.muted : CareNestColors.leaf,
    icon: Icons.link_rounded,
  );

  Widget _statusChip(bool isActive) => ModeratorStatusChip(
    label: isActive ? 'Hoạt động' : 'Vô hiệu hóa',
    color: isActive ? CareNestColors.forest : CareNestColors.danger,
    icon: isActive ? Icons.check_circle_outline_rounded : Icons.block_rounded,
  );

  Widget _skillActions(AdminSkill item) => PopupMenuButton<String>(
    tooltip: 'Thao tác',
    onSelected: (action) {
      if (action == 'edit') {
        _showSkillEditor(item);
      } else {
        _showSkillStatusDialog(item);
      }
    },
    itemBuilder: (context) => [
      const PopupMenuItem(
        value: 'edit',
        child: _ActionMenuItem(Icons.edit_outlined, 'Chỉnh sửa'),
      ),
      PopupMenuItem(
        value: 'status',
        child: _ActionMenuItem(
          item.isActive ? Icons.block_rounded : Icons.check_circle_outline,
          item.isActive ? 'Vô hiệu hóa' : 'Kích hoạt',
          danger: item.isActive,
        ),
      ),
    ],
  );

  Widget _templateActions(AdminContractTemplate item) =>
      PopupMenuButton<String>(
        tooltip: 'Thao tác',
        onSelected: (action) {
          if (action == 'edit') {
            _showTemplateEditor(item);
          } else {
            _showTemplateStatusDialog(item);
          }
        },
        itemBuilder: (context) => [
          const PopupMenuItem(
            value: 'edit',
            child: _ActionMenuItem(Icons.edit_outlined, 'Chỉnh sửa'),
          ),
          if (!item.isActive)
            const PopupMenuItem(
              value: 'status',
              child: _ActionMenuItem(Icons.check_circle_outline, 'Kích hoạt'),
            ),
        ],
      );

  Widget _pagination(int page, int totalPages) => Padding(
    padding: const EdgeInsets.fromLTRB(18, 10, 18, 14),
    child: ModeratorPagination(
      page: page,
      totalPages: totalPages,
      onPageChanged: (newPage) => _load(page: newPage),
    ),
  );

  Widget _empty(String message) => Padding(
    padding: const EdgeInsets.all(42),
    child: Column(
      children: [
        const Icon(
          Icons.inventory_2_outlined,
          size: 44,
          color: CareNestColors.muted,
        ),
        const SizedBox(height: 12),
        Text(message, style: const TextStyle(color: CareNestColors.muted)),
      ],
    ),
  );

  Future<void> _showSkillEditor([AdminSkill? item]) async {
    final formKey = GlobalKey<FormState>();
    final name = TextEditingController(text: item?.name ?? '');
    final category = TextEditingController(text: item?.category ?? '');
    final description = TextEditingController(text: item?.description ?? '');
    final sortOrder = TextEditingController(text: '${item?.sortOrder ?? 0}');
    var saving = false;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(item == null ? 'Thêm kỹ năng' : 'Chỉnh sửa kỹ năng'),
          content: SizedBox(
            width: 520,
            child: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: name,
                      decoration: const InputDecoration(
                        labelText: 'Tên kỹ năng',
                      ),
                      validator: _required('Tên kỹ năng'),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: category,
                      decoration: const InputDecoration(
                        labelText: 'Nhóm kỹ năng',
                      ),
                      validator: _required('Nhóm kỹ năng'),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: description,
                      maxLines: 3,
                      maxLength: 500,
                      decoration: const InputDecoration(
                        labelText: 'Mô tả (không bắt buộc)',
                        alignLabelWithHint: true,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: sortOrder,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Thứ tự hiển thị',
                      ),
                      validator: (value) =>
                          int.tryParse(value ?? '') == null ||
                              int.parse(value!) < 0
                          ? 'Nhập số nguyên từ 0 trở lên.'
                          : null,
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(dialogContext),
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: saving
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      setDialogState(() => saving = true);
                      final request = <String, dynamic>{
                        'name': name.text.trim(),
                        'category': category.text.trim(),
                        'description': description.text.trim(),
                        'sortOrder': int.parse(sortOrder.text.trim()),
                      };
                      try {
                        if (item == null) {
                          await _service.createSkill(request);
                        } else {
                          await _service.updateSkill(item.id, request);
                        }
                        if (!context.mounted) return;
                        Navigator.pop(dialogContext);
                        _notify(
                          item == null
                              ? 'Đã tạo kỹ năng.'
                              : 'Đã cập nhật kỹ năng.',
                        );
                        await _load(page: _skills?.page ?? 1);
                      } on ApiException catch (error) {
                        if (context.mounted) {
                          _notify(error.message, error: true);
                        }
                      } finally {
                        if (context.mounted) {
                          setDialogState(() => saving = false);
                        }
                      }
                    },
              child: Text(item == null ? 'Tạo kỹ năng' : 'Lưu thay đổi'),
            ),
          ],
        ),
      ),
    );
    name.dispose();
    category.dispose();
    description.dispose();
    sortOrder.dispose();
  }

  Future<void> _showTemplateEditor([AdminContractTemplate? item]) async {
    final formKey = GlobalKey<FormState>();
    final name = TextEditingController(text: item?.name ?? '');
    final version = TextEditingController(text: item?.version ?? '');
    final content = TextEditingController(text: item?.content ?? '');
    var saving = false;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(
            item == null ? 'Thêm mẫu hợp đồng' : 'Chỉnh sửa mẫu hợp đồng',
          ),
          content: SizedBox(
            width: 680,
            child: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: name,
                      maxLength: 200,
                      decoration: const InputDecoration(
                        labelText: 'Tên mẫu hợp đồng',
                      ),
                      validator: _required('Tên mẫu hợp đồng'),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: version,
                      maxLength: 50,
                      decoration: const InputDecoration(labelText: 'Phiên bản'),
                      validator: _required('Phiên bản'),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: content,
                      minLines: 10,
                      maxLines: 16,
                      maxLength: 100000,
                      decoration: const InputDecoration(
                        labelText: 'Nội dung mẫu',
                        alignLabelWithHint: true,
                        helperText: 'Nhập điều khoản chung (ít nhất 60 ký tự). Tên, ngày và mức lương được hệ thống tự điền.',
                        helperMaxLines: 2,
                      ),
                      validator: _required('Nội dung mẫu'),
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(dialogContext),
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: saving
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      setDialogState(() => saving = true);
                      final request = <String, dynamic>{
                        'name': name.text.trim(),
                        'version': version.text.trim(),
                        'content': content.text.trim(),
                      };
                      try {
                        if (item == null) {
                          await _service.createContractTemplate(request);
                        } else {
                          await _service.updateContractTemplate(
                            item.id,
                            request,
                          );
                        }
                        if (!context.mounted) return;
                        Navigator.pop(dialogContext);
                        _notify(
                          item == null
                              ? 'Đã tạo mẫu hợp đồng.'
                              : 'Đã cập nhật mẫu hợp đồng.',
                        );
                        await _load(page: _templates?.page ?? 1);
                      } on ApiException catch (error) {
                        if (context.mounted) {
                          _notify(error.message, error: true);
                        }
                      } finally {
                        if (context.mounted) {
                          setDialogState(() => saving = false);
                        }
                      }
                    },
              child: Text(item == null ? 'Tạo mẫu' : 'Lưu thay đổi'),
            ),
          ],
        ),
      ),
    );
    name.dispose();
    version.dispose();
    content.dispose();
  }

  Future<void> _showSkillStatusDialog(AdminSkill item) => _showStatusDialog(
    isActive: item.isActive,
    usageCount: item.usageCount,
    label: item.name,
    onSubmit: (isActive, reason) => _runAction(
      () async => _service.updateSkillStatus(item.id, isActive, reason),
      isActive ? 'Đã kích hoạt kỹ năng.' : 'Đã vô hiệu hóa kỹ năng.',
    ),
  );

  Future<void> _showTemplateStatusDialog(AdminContractTemplate item) =>
      _showStatusDialog(
        isActive: item.isActive,
        usageCount: item.usageCount,
        label: '${item.name} ${item.version}',
        note: 'Mẫu hợp đồng đang hoạt động sẽ được tự động vô hiệu hóa.',
        onSubmit: (isActive, reason) => _runAction(
          () async =>
              _service.updateContractTemplateStatus(item.id, isActive, reason),
          'Đã kích hoạt mẫu hợp đồng và thay thế mẫu trước đó.',
        ),
      );

  Future<void> _showStatusDialog({
    required bool isActive,
    required int usageCount,
    required String label,
    String? note,
    required Future<void> Function(bool isActive, String reason) onSubmit,
  }) async {
    final reason = TextEditingController();
    final nextStatus = !isActive;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(nextStatus ? 'Kích hoạt dữ liệu' : 'Vô hiệu hóa dữ liệu'),
        content: SizedBox(
          width: 500,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Bạn sắp ${nextStatus ? 'kích hoạt' : 'vô hiệu hóa'} “$label”.',
              ),
              if (nextStatus && note != null) ...[
                const SizedBox(height: 12),
                Text(note),
              ],
              if (!nextStatus && usageCount > 0) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: CareNestColors.peach.withValues(alpha: .26),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Dữ liệu này đang được $usageCount bản ghi sử dụng. '
                    'Dữ liệu cũ được giữ nguyên, nhưng dữ liệu mới sẽ không thể chọn mục này.',
                  ),
                ),
              ],
              const SizedBox(height: 16),
              TextField(
                controller: reason,
                maxLength: 500,
                minLines: 3,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Lý do thay đổi',
                  alignLabelWithHint: true,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Hủy'),
          ),
          FilledButton(
            style: nextStatus
                ? null
                : FilledButton.styleFrom(
                    backgroundColor: CareNestColors.danger,
                  ),
            onPressed: () async {
              if (reason.text.trim().isEmpty) {
                _notify('Vui lòng nhập lý do thay đổi.', error: true);
                return;
              }
              Navigator.pop(dialogContext);
              await onSubmit(nextStatus, reason.text.trim());
            },
            child: Text(nextStatus ? 'Kích hoạt' : 'Vô hiệu hóa'),
          ),
        ],
      ),
    );
    reason.dispose();
  }

  String? Function(String?) _required(String label) => (value) {
    if (value == null || value.trim().isEmpty) return '$label là bắt buộc.';
    return null;
  };

  String _date(DateTime? value) {
    if (value == null) return 'Chưa cập nhật';
    return formatModeratorDate(value.toLocal());
  }
}

class _ActionMenuItem extends StatelessWidget {
  const _ActionMenuItem(this.icon, this.label, {this.danger = false});

  final IconData icon;
  final String label;
  final bool danger;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, size: 18, color: danger ? CareNestColors.danger : null),
      const SizedBox(width: 10),
      Text(
        label,
        style: TextStyle(color: danger ? CareNestColors.danger : null),
      ),
    ],
  );
}

class _LoadingPanel extends StatelessWidget {
  const _LoadingPanel();

  @override
  Widget build(BuildContext context) => const ModeratorPanel(
    child: Padding(
      padding: EdgeInsets.all(48),
      child: Center(child: CircularProgressIndicator()),
    ),
  );
}
