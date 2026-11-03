import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../data/moderator_content_service.dart';
import '../models/moderator_content_models.dart';
import 'widgets/moderator_widgets.dart';

class FaqManagementPage extends StatefulWidget {
  const FaqManagementPage({super.key});

  @override
  State<FaqManagementPage> createState() => _FaqManagementPageState();
}

class _FaqManagementPageState extends State<FaqManagementPage> {
  final _service = ModeratorContentService();
  final _searchController = TextEditingController();

  FaqPageResult? _result;
  List<String> _categories = const [];
  String? _category;
  bool? _isActive;
  bool _loading = true;
  String? _error;
  int _page = 1;
  FaqItem? _editingItem;
  bool _creating = false;

  @override
  void initState() {
    super.initState();
    _load(initial: true);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load({bool initial = false}) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final futures = <Future<dynamic>>[
        _service.getFaqs(
          search: _searchController.text.trim(),
          category: _category,
          isActive: _isActive,
          page: _page,
        ),
        if (initial || _categories.isEmpty) _service.getFaqCategories(),
      ];
      final values = await Future.wait(futures);
      if (!mounted) return;
      setState(() {
        _result = values.first as FaqPageResult;
        if (values.length > 1) {
          _categories = List<String>.from(values[1] as List);
        }
      });
    } on ModeratorApiException catch (error) {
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

  void _showFaqForm([FaqItem? item]) {
    setState(() {
      _editingItem = item;
      _creating = item == null;
    });
  }

  void _closeForm() {
    setState(() {
      _editingItem = null;
      _creating = false;
    });
  }

  void _formSaved() {
    final message = _creating ? 'Đã tạo câu hỏi mới.' : 'Đã cập nhật FAQ.';
    _closeForm();
    _showMessage(message);
    _load(initial: true);
  }

  Future<void> _toggle(FaqItem item) async {
    final confirmed = await _confirm(
      title: item.isActive ? 'Ẩn câu hỏi này?' : 'Kích hoạt câu hỏi này?',
      message: item.isActive
          ? 'Câu hỏi sẽ không còn xuất hiện ở khu vực hỏi đáp công khai.'
          : 'Câu hỏi sẽ được hiển thị trở lại cho người dùng.',
    );
    if (!confirmed) return;
    final result = await _service.toggleFaq(item.id);
    if (!mounted) return;
    _showMessage(result.message, error: !result.success);
    if (result.success) _load();
  }

  Future<bool> _confirm({
    required String title,
    required String message,
  }) async {
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(title),
            content: Text(message),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Hủy'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Xác nhận'),
              ),
            ],
          ),
        ) ??
        false;
  }

  void _showMessage(String message, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error ? CareNestColors.danger : CareNestColors.forest,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_creating || _editingItem != null) {
      return _FaqEditorPage(
        item: _editingItem,
        service: _service,
        onCancel: _closeForm,
        onSaved: _formSaved,
      );
    }
    final result = _result;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ModeratorPageHeader(
          title: 'Quản lý',
          highlight: 'hỏi đáp',
          subtitle: 'Tạo mới, cập nhật hoặc quản lý các câu hỏi thường gặp.',
          actionLabel: 'Thêm câu hỏi',
          actionIcon: Icons.add_circle_outline_rounded,
          onAction: () => _showFaqForm(),
        ),
        const SizedBox(height: 22),
        _buildFilters(),
        const SizedBox(height: 18),
        if (_loading && result == null)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 80),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_error != null && result == null)
          ModeratorErrorPanel(message: _error!, onRetry: () => _load())
        else
          _buildContent(
            result ??
                const FaqPageResult(
                  items: [],
                  totalCount: 0,
                  page: 1,
                  pageSize: 10,
                ),
          ),
      ],
    );
  }

  Widget _buildFilters() {
    return ModeratorPanel(
      padding: const EdgeInsets.all(14),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final narrow = constraints.maxWidth < 760;
          final search = TextField(
            controller: _searchController,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _applyFilters(),
            decoration: const InputDecoration(
              hintText: 'Tìm theo câu hỏi, câu trả lời hoặc danh mục...',
              prefixIcon: Icon(Icons.search_rounded),
              isDense: true,
            ),
          );
          final category = DropdownButtonFormField<String?>(
            initialValue: _category,
            isExpanded: true,
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.label_outline_rounded),
              isDense: true,
            ),
            items: [
              const DropdownMenuItem<String?>(
                value: null,
                child: Text('Tất cả danh mục'),
              ),
              ..._categories.map(
                (value) => DropdownMenuItem<String?>(
                  value: value,
                  child: Text(value, overflow: TextOverflow.ellipsis),
                ),
              ),
            ],
            onChanged: (value) {
              setState(() => _category = value);
              _applyFilters();
            },
          );
          final status = DropdownButtonFormField<bool?>(
            initialValue: _isActive,
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.toggle_on_outlined),
              isDense: true,
            ),
            items: const [
              DropdownMenuItem<bool?>(
                value: null,
                child: Text('Tất cả trạng thái'),
              ),
              DropdownMenuItem<bool?>(value: true, child: Text('Hoạt động')),
              DropdownMenuItem<bool?>(value: false, child: Text('Đã ẩn')),
            ],
            onChanged: (value) {
              setState(() => _isActive = value);
              _applyFilters();
            },
          );
          final button = FilledButton.icon(
            onPressed: _loading ? null : _applyFilters,
            icon: const Icon(Icons.search_rounded, size: 18),
            label: const Text('Tìm kiếm'),
          );

          if (narrow) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                search,
                const SizedBox(height: 10),
                category,
                const SizedBox(height: 10),
                status,
                const SizedBox(height: 10),
                button,
              ],
            );
          }
          return Row(
            children: [
              Expanded(flex: 3, child: search),
              const SizedBox(width: 10),
              Expanded(flex: 2, child: category),
              const SizedBox(width: 10),
              Expanded(flex: 2, child: status),
              const SizedBox(width: 10),
              button,
            ],
          );
        },
      ),
    );
  }

  Widget _buildContent(FaqPageResult result) {
    return ModeratorPanel(
      padding: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Row(
              children: [
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      text: 'Hiển thị ',
                      children: [
                        TextSpan(
                          text: '${result.items.length}',
                          style: const TextStyle(
                            color: CareNestColors.ink,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        TextSpan(text: ' trên ${result.totalCount} câu hỏi'),
                      ],
                    ),
                    style: const TextStyle(color: CareNestColors.muted),
                  ),
                ),
                if (_loading)
                  const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
              ],
            ),
          ),
          const Divider(height: 1),
          if (result.items.isEmpty)
            const _EmptyFaqState()
          else
            LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxWidth < 760) {
                  return Column(
                    children: result.items
                        .map(
                          (item) => _FaqMobileCard(
                            item: item,
                            onEdit: () => _showFaqForm(item),
                            onToggle: () => _toggle(item),
                          ),
                        )
                        .toList(),
                  );
                }
                return _FaqTable(
                  items: result.items,
                  onEdit: _showFaqForm,
                  onToggle: _toggle,
                );
              },
            ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
            child: ModeratorPagination(
              page: result.page,
              totalPages: result.totalPages,
              onPageChanged: (page) {
                setState(() => _page = page);
                _load();
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _FaqTable extends StatelessWidget {
  const _FaqTable({
    required this.items,
    required this.onEdit,
    required this.onToggle,
  });

  final List<FaqItem> items;
  final ValueChanged<FaqItem> onEdit;
  final ValueChanged<FaqItem> onToggle;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: ConstrainedBox(
          constraints: BoxConstraints(minWidth: constraints.maxWidth),
          child: DataTable(
            columnSpacing: 24,
            horizontalMargin: 20,
            dataRowMinHeight: 60,
            dataRowMaxHeight: 68,
            headingRowColor: WidgetStatePropertyAll(
              CareNestColors.mist.withValues(alpha: 0.7),
            ),
            columns: const [
              DataColumn(label: Text('#')),
              DataColumn(label: Text('Câu hỏi')),
              DataColumn(label: Text('Danh mục')),
              DataColumn(label: Text('Thứ tự')),
              DataColumn(label: Text('Lượt xem')),
              DataColumn(label: Text('Ngày tạo')),
              DataColumn(label: Text('Trạng thái')),
              DataColumn(label: Text('Hành động')),
            ],
            rows: [
              for (var index = 0; index < items.length; index++)
                DataRow(
                  cells: [
                    DataCell(Text('${index + 1}')),
                    DataCell(
                      SizedBox(
                        width: 280,
                        child: Row(
                          children: [
                            Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: CareNestColors.peach.withValues(
                                  alpha: 0.13,
                                ),
                                borderRadius: BorderRadius.circular(11),
                              ),
                              child: const Icon(
                                Icons.help_outline_rounded,
                                size: 18,
                                color: CareNestColors.peach,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                items[index].question,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    DataCell(_CategoryChip(label: items[index].category)),
                    DataCell(Text('${items[index].sortOrder}')),
                    DataCell(
                      Row(
                        children: [
                          const Icon(
                            Icons.visibility_outlined,
                            size: 16,
                            color: CareNestColors.muted,
                          ),
                          const SizedBox(width: 5),
                          Text('${items[index].viewCount}'),
                        ],
                      ),
                    ),
                    DataCell(Text(formatModeratorDate(items[index].createdAt))),
                    DataCell(
                      ModeratorStatusChip(
                        label: items[index].isActive ? 'Hoạt động' : 'Đã ẩn',
                        color: items[index].isActive
                            ? CareNestColors.forest
                            : CareNestColors.danger,
                      ),
                    ),
                    DataCell(
                      Row(
                        children: [
                          IconButton.outlined(
                            tooltip: 'Xem và sửa',
                            onPressed: () => onEdit(items[index]),
                            icon: const Icon(Icons.edit_outlined, size: 18),
                          ),
                          const SizedBox(width: 7),
                          IconButton.outlined(
                            tooltip: items[index].isActive ? 'Ẩn' : 'Kích hoạt',
                            onPressed: () => onToggle(items[index]),
                            icon: Icon(
                              items[index].isActive
                                  ? Icons.block_rounded
                                  : Icons.check_circle_outline_rounded,
                              size: 18,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FaqMobileCard extends StatelessWidget {
  const _FaqMobileCard({
    required this.item,
    required this.onEdit,
    required this.onToggle,
  });

  final FaqItem item;
  final VoidCallback onEdit;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: CareNestColors.mist.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: CareNestColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.help_outline_rounded,
                  color: CareNestColors.peach,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    item.question,
                    style: const TextStyle(
                      color: CareNestColors.ink,
                      fontWeight: FontWeight.w700,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 13),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _CategoryChip(label: item.category),
                ModeratorStatusChip(
                  label: item.isActive ? 'Hoạt động' : 'Đã ẩn',
                  color: item.isActive
                      ? CareNestColors.forest
                      : CareNestColors.danger,
                ),
              ],
            ),
            const SizedBox(height: 13),
            Row(
              children: [
                Text(
                  '${item.viewCount} lượt xem • ${formatModeratorDate(item.createdAt)}',
                  style: const TextStyle(
                    color: CareNestColors.muted,
                    fontSize: 12,
                  ),
                ),
                const Spacer(),
                IconButton(onPressed: onEdit, icon: const Icon(Icons.edit)),
                IconButton(
                  onPressed: onToggle,
                  icon: Icon(
                    item.isActive
                        ? Icons.block_rounded
                        : Icons.check_circle_outline_rounded,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    if (label.isEmpty) return const Text('—');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xFFEAF2FF),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Color(0xFF315B9D),
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _EmptyFaqState extends StatelessWidget {
  const _EmptyFaqState();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 58),
      child: Column(
        children: [
          Icon(
            Icons.help_outline_rounded,
            size: 48,
            color: CareNestColors.border,
          ),
          SizedBox(height: 12),
          Text(
            'Không tìm thấy câu hỏi thường gặp nào.',
            style: TextStyle(
              color: CareNestColors.muted,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _FaqFormDialog extends StatefulWidget {
  const _FaqFormDialog({required this.item, required this.service});

  final FaqItem? item;
  final ModeratorContentService service;

  @override
  State<_FaqFormDialog> createState() => _FaqFormDialogState();
}

class _FaqFormDialogState extends State<_FaqFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _questionController;
  late final TextEditingController _answerController;
  late final TextEditingController _categoryController;
  late bool _isActive;
  bool _saving = false;
  String? _error;

  bool get _editing => widget.item != null;

  @override
  void initState() {
    super.initState();
    _questionController = TextEditingController(text: widget.item?.question);
    _answerController = TextEditingController(text: widget.item?.answer);
    _categoryController = TextEditingController(text: widget.item?.category);
    _isActive = widget.item?.isActive ?? true;
  }

  @override
  void dispose() {
    _questionController.dispose();
    _answerController.dispose();
    _categoryController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final result = _editing
        ? await widget.service.updateFaq(
            id: widget.item!.id,
            question: _questionController.text.trim(),
            answer: _answerController.text.trim(),
            isActive: _isActive,
          )
        : await widget.service.createFaq(
            question: _questionController.text.trim(),
            answer: _answerController.text.trim(),
            category: _categoryController.text.trim(),
            isActive: _isActive,
          );
    if (!mounted) return;
    if (result.success) {
      Navigator.pop(context, true);
      return;
    }
    setState(() {
      _saving = false;
      _error = result.message;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.all(18),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720, maxHeight: 760),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 45,
                        height: 45,
                        decoration: BoxDecoration(
                          color: CareNestColors.peach.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.help_outline_rounded,
                          color: CareNestColors.peach,
                        ),
                      ),
                      const SizedBox(width: 13),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _editing ? 'Cập nhật FAQ' : 'Thêm câu hỏi mới',
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            const SizedBox(height: 3),
                            Text(
                              _editing
                                  ? 'Chỉnh sửa câu hỏi và nội dung trả lời.'
                                  : 'Bổ sung câu hỏi thường gặp cho CareNest.',
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: _saving
                            ? null
                            : () => Navigator.pop(context),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  if (_error != null) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF1F1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        _error!,
                        style: const TextStyle(color: CareNestColors.danger),
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],
                  TextFormField(
                    controller: _questionController,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Câu hỏi',
                      alignLabelWithHint: true,
                    ),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Vui lòng nhập câu hỏi.'
                        : null,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _answerController,
                    minLines: 5,
                    maxLines: 9,
                    decoration: const InputDecoration(
                      labelText: 'Câu trả lời',
                      alignLabelWithHint: true,
                    ),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Vui lòng nhập câu trả lời.'
                        : null,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _categoryController,
                    enabled: !_editing,
                    decoration: InputDecoration(
                      labelText: 'Danh mục',
                      helperText: _editing
                          ? 'Danh mục được giữ nguyên khi cập nhật.'
                          : 'Ví dụ: Thanh toán, Tài khoản, Chăm sóc',
                    ),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Vui lòng nhập danh mục.'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  SwitchListTile.adaptive(
                    value: _isActive,
                    onChanged: _saving
                        ? null
                        : (value) => setState(() => _isActive = value),
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Hiển thị câu hỏi',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: const Text(
                      'Cho phép câu hỏi xuất hiện trên trang hỏi đáp công khai.',
                    ),
                    activeTrackColor: CareNestColors.forest,
                  ),
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: _saving
                            ? null
                            : () => Navigator.pop(context),
                        child: const Text('Hủy'),
                      ),
                      const SizedBox(width: 10),
                      FilledButton.icon(
                        onPressed: _saving ? null : _save,
                        icon: _saving
                            ? const SizedBox(
                                width: 17,
                                height: 17,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.save_outlined, size: 18),
                        label: Text(_editing ? 'Lưu thay đổi' : 'Tạo câu hỏi'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FaqEditorPage extends StatefulWidget {
  const _FaqEditorPage({
    required this.item,
    required this.service,
    required this.onCancel,
    required this.onSaved,
  });

  final FaqItem? item;
  final ModeratorContentService service;
  final VoidCallback onCancel;
  final VoidCallback onSaved;

  @override
  State<_FaqEditorPage> createState() => _FaqEditorPageState();
}

class _FaqEditorPageState extends State<_FaqEditorPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _question;
  late final TextEditingController _answer;
  late final TextEditingController _category;
  late bool _isActive;
  bool _saving = false;
  String? _error;

  bool get _editing => widget.item != null;

  @override
  void initState() {
    super.initState();
    _question = TextEditingController(text: widget.item?.question);
    _answer = TextEditingController(text: widget.item?.answer);
    _category = TextEditingController(text: widget.item?.category);
    _isActive = widget.item?.isActive ?? true;
  }

  @override
  void dispose() {
    _question.dispose();
    _answer.dispose();
    _category.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final result = _editing
        ? await widget.service.updateFaq(
            id: widget.item!.id,
            question: _question.text.trim(),
            answer: _answer.text.trim(),
            isActive: _isActive,
          )
        : await widget.service.createFaq(
            question: _question.text.trim(),
            answer: _answer.text.trim(),
            category: _category.text.trim(),
            isActive: _isActive,
          );
    if (!mounted) return;
    if (result.success) {
      widget.onSaved();
    } else {
      setState(() {
        _saving = false;
        _error = result.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _EditorHeader(
            title: _editing ? 'Hỏi đáp' : 'Thêm',
            highlight: _editing ? 'Chi tiết & sửa' : 'câu hỏi mới',
            subtitle: _editing
                ? 'Xem thông tin chi tiết và cập nhật câu hỏi, câu trả lời.'
                : 'Tạo câu hỏi thường gặp mới cho người dùng CareNest.',
            onBack: widget.onCancel,
          ),
          if (_error != null) ...[
            const SizedBox(height: 16),
            _EditorError(message: _error!),
          ],
          const SizedBox(height: 20),
          LayoutBuilder(
            builder: (context, constraints) {
              final main = Column(
                children: [
                  if (_editing) ...[
                    ModeratorPanel(
                      padding: EdgeInsets.zero,
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const _EditorSectionTitle(
                            icon: Icons.info_outline_rounded,
                            title: 'Thông tin mục',
                            note: '(chỉ xem)',
                          ),
                          Padding(
                            padding: const EdgeInsets.all(18),
                            child: LayoutBuilder(
                              builder: (context, infoConstraints) {
                                final compact = infoConstraints.maxWidth < 700;
                                final fields = [
                                  _ReadOnlyField(
                                    label: 'Mã định danh',
                                    value: item!.id,
                                    icon: Icons.key_rounded,
                                  ),
                                  _ReadOnlyField(
                                    label: 'Danh mục',
                                    value: item.category.isEmpty
                                        ? '—'
                                        : item.category,
                                    icon: Icons.label_outline_rounded,
                                  ),
                                  _ReadOnlyField(
                                    label: 'Thứ tự hiển thị',
                                    value: '${item.sortOrder}',
                                    icon: Icons.sort_rounded,
                                  ),
                                  _ReadOnlyField(
                                    label: 'Lượt xem',
                                    value: '${item.viewCount}',
                                    icon: Icons.visibility_outlined,
                                  ),
                                  _ReadOnlyField(
                                    label: 'Ngày tạo',
                                    value: formatModeratorDate(item.createdAt),
                                    icon: Icons.calendar_today_outlined,
                                  ),
                                  _ReadOnlyField(
                                    label: 'Cập nhật lần cuối',
                                    value: item.updatedAt == null
                                        ? 'Chưa từng'
                                        : formatModeratorDate(item.updatedAt!),
                                    icon: Icons.update_rounded,
                                  ),
                                ];
                                if (compact) {
                                  return Column(
                                    children: [
                                      for (final field in fields) ...[
                                        field,
                                        const SizedBox(height: 12),
                                      ],
                                    ],
                                  );
                                }
                                return GridView.count(
                                  crossAxisCount: 3,
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  mainAxisSpacing: 12,
                                  crossAxisSpacing: 12,
                                  childAspectRatio: 3.4,
                                  children: fields,
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                  ],
                  ModeratorPanel(
                    padding: EdgeInsets.zero,
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const _EditorSectionTitle(
                          icon: Icons.edit_outlined,
                          title: 'Sửa đổi nội dung',
                          note: 'có thể sửa',
                        ),
                        Padding(
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (!_editing) ...[
                                _EditorLabel(text: 'Danh mục', required: true),
                                const SizedBox(height: 7),
                                TextFormField(
                                  controller: _category,
                                  decoration: const InputDecoration(
                                    hintText: 'Ví dụ: Tài khoản, Thanh toán...',
                                    prefixIcon: Icon(
                                      Icons.label_outline_rounded,
                                    ),
                                  ),
                                  validator: _required(
                                    'Vui lòng nhập danh mục.',
                                  ),
                                ),
                                const SizedBox(height: 17),
                              ],
                              _EditorLabel(text: 'Câu hỏi', required: true),
                              const SizedBox(height: 7),
                              TextFormField(
                                controller: _question,
                                minLines: 3,
                                maxLines: 5,
                                onChanged: (_) => setState(() {}),
                                decoration: const InputDecoration(
                                  hintText: 'Hãy nhập câu hỏi...',
                                  prefixIcon: Padding(
                                    padding: EdgeInsets.only(bottom: 52),
                                    child: Icon(Icons.help_outline_rounded),
                                  ),
                                ),
                                validator: _required(
                                  'Câu hỏi không được để trống.',
                                ),
                              ),
                              const SizedBox(height: 17),
                              _EditorLabel(text: 'Câu trả lời', required: true),
                              const SizedBox(height: 7),
                              TextFormField(
                                controller: _answer,
                                minLines: 7,
                                maxLines: 12,
                                decoration: const InputDecoration(
                                  hintText: 'Hãy nhập nội dung trả lời...',
                                  prefixIcon: Padding(
                                    padding: EdgeInsets.only(bottom: 142),
                                    child: Icon(
                                      Icons.chat_bubble_outline_rounded,
                                    ),
                                  ),
                                ),
                                validator: _required(
                                  'Câu trả lời không được để trống.',
                                ),
                              ),
                              const SizedBox(height: 17),
                              const _EditorLabel(text: 'Trạng thái'),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 12,
                                runSpacing: 10,
                                children: [
                                  _StatusChoice(
                                    label: 'Hoạt động',
                                    color: CareNestColors.forest,
                                    selected: _isActive,
                                    onTap: () =>
                                        setState(() => _isActive = true),
                                  ),
                                  _StatusChoice(
                                    label: 'Đã ẩn',
                                    color: const Color(0xFF7C8582),
                                    selected: !_isActive,
                                    onTap: () =>
                                        setState(() => _isActive = false),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );

              final side = Column(
                children: [
                  ModeratorPanel(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Column(
                        children: [
                          Container(
                            width: 76,
                            height: 76,
                            decoration: BoxDecoration(
                              color: CareNestColors.cream,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: CareNestColors.peach.withValues(
                                  alpha: 0.25,
                                ),
                                width: 4,
                              ),
                            ),
                            child: const Icon(
                              Icons.help_outline_rounded,
                              size: 32,
                              color: CareNestColors.peach,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            _question.text.trim().isEmpty
                                ? 'Câu hỏi chưa có tiêu đề'
                                : _question.text.trim(),
                            textAlign: TextAlign.center,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: CareNestColors.ink,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            alignment: WrapAlignment.center,
                            spacing: 7,
                            runSpacing: 7,
                            children: [
                              if (_category.text.trim().isNotEmpty)
                                _CategoryChip(label: _category.text.trim()),
                              if (item != null)
                                ModeratorStatusChip(
                                  label: 'Thứ tự #${item.sortOrder}',
                                  color: CareNestColors.muted,
                                ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          const Divider(),
                          const SizedBox(height: 10),
                          ModeratorStatusChip(
                            label: _isActive ? 'Hoạt động' : 'Đã ẩn',
                            color: _isActive
                                ? CareNestColors.forest
                                : CareNestColors.danger,
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (item != null) ...[
                    const SizedBox(height: 18),
                    ModeratorPanel(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _Metric(
                            label: 'Lượt xem',
                            value: '${item.viewCount}',
                          ),
                          const SizedBox(height: 14),
                          _Metric(
                            label: 'Thứ tự ưu tiên hiển thị',
                            value: '${item.sortOrder} (không thể sửa)',
                          ),
                          const SizedBox(height: 14),
                          _Metric(
                            label: 'Ngày tạo',
                            value: formatModeratorDate(item.createdAt),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  ModeratorPanel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        FilledButton.icon(
                          onPressed: _saving ? null : _save,
                          icon: _saving
                              ? const SizedBox(
                                  width: 17,
                                  height: 17,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.save_rounded),
                          label: Text(
                            _editing ? 'Lưu thay đổi' : 'Thêm câu hỏi',
                          ),
                        ),
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          onPressed: _saving ? null : widget.onCancel,
                          icon: const Icon(Icons.close_rounded),
                          label: const Text('Hủy'),
                        ),
                      ],
                    ),
                  ),
                ],
              );

              if (constraints.maxWidth < 980) {
                return Column(
                  children: [main, const SizedBox(height: 18), side],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 2, child: main),
                  const SizedBox(width: 18),
                  SizedBox(width: 340, child: side),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  String? Function(String?) _required(String message) =>
      (value) => value == null || value.trim().isEmpty ? message : null;
}

class _EditorHeader extends StatelessWidget {
  const _EditorHeader({
    required this.title,
    required this.highlight,
    required this.subtitle,
    required this.onBack,
  });

  final String title;
  final String highlight;
  final String subtitle;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final heading = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: CareNestColors.cream,
                borderRadius: BorderRadius.circular(999),
              ),
              child: const Text(
                'QUẢN LÝ NỘI DUNG',
                style: TextStyle(
                  color: CareNestColors.peach,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text.rich(
              TextSpan(
                text: '$title ',
                children: [
                  TextSpan(
                    text: highlight,
                    style: const TextStyle(color: CareNestColors.forest),
                  ),
                ],
              ),
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 5),
            Text(subtitle, style: Theme.of(context).textTheme.bodyMedium),
          ],
        );
        final back = OutlinedButton.icon(
          onPressed: onBack,
          icon: const Icon(Icons.arrow_back_rounded),
          label: const Text('Quay lại danh sách'),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(0, 48),
            padding: const EdgeInsets.symmetric(horizontal: 18),
          ),
        );
        if (constraints.maxWidth < 620) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [heading, const SizedBox(height: 14), back],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(child: heading),
            back,
          ],
        );
      },
    );
  }
}

class _EditorSectionTitle extends StatelessWidget {
  const _EditorSectionTitle({
    required this.icon,
    required this.title,
    this.note,
  });

  final IconData icon;
  final String title;
  final String? note;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      color: CareNestColors.mist.withValues(alpha: 0.45),
      child: Row(
        children: [
          Icon(icon, color: CareNestColors.peach, size: 19),
          const SizedBox(width: 8),
          Text(
            title,
            style: const TextStyle(
              color: CareNestColors.ink,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (note != null) ...[
            const SizedBox(width: 7),
            Text(
              note!,
              style: const TextStyle(
                color: CareNestColors.leaf,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ReadOnlyField extends StatelessWidget {
  const _ReadOnlyField({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _EditorLabel(text: label),
        const SizedBox(height: 6),
        Container(
          width: double.infinity,
          height: 42,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAF9),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: CareNestColors.border),
          ),
          child: Row(
            children: [
              Icon(icon, size: 17, color: CareNestColors.muted),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _EditorLabel extends StatelessWidget {
  const _EditorLabel({required this.text, this.required = false});

  final String text;
  final bool required;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        text: text.toUpperCase(),
        children: [
          if (required)
            const TextSpan(
              text: '  *',
              style: TextStyle(color: CareNestColors.danger),
            ),
        ],
      ),
      style: const TextStyle(
        color: CareNestColors.muted,
        fontSize: 10,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.7,
      ),
    );
  }
}

class _StatusChoice extends StatelessWidget {
  const _StatusChoice({
    required this.label,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.08) : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? color : CareNestColors.border,
            width: selected ? 1.8 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              selected ? Icons.radio_button_checked : Icons.radio_button_off,
              size: 18,
              color: color,
            ),
            const SizedBox(width: 7),
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 7),
            Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: const TextStyle(
            color: CareNestColors.muted,
            fontSize: 10,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.6,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            color: CareNestColors.ink,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _EditorError extends StatelessWidget {
  const _EditorError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF1F1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFF2C9CD)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded, color: CareNestColors.danger),
          const SizedBox(width: 9),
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
}
