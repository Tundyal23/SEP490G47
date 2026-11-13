import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../data/moderator_content_service.dart';
import '../models/moderator_content_models.dart';
import 'widgets/moderator_widgets.dart';

class BlogCategoryManagementPage extends StatefulWidget {
  const BlogCategoryManagementPage({super.key});

  @override
  State<BlogCategoryManagementPage> createState() =>
      _BlogCategoryManagementPageState();
}

class _BlogCategoryManagementPageState
    extends State<BlogCategoryManagementPage> {
  final _service = ModeratorContentService();
  final _searchController = TextEditingController();

  BlogCategoryPageResult? _result;
  BlogCategoryItem? _editingItem;
  bool _creating = false;
  bool _loading = true;
  bool? _isDeleted;
  String? _error;
  int _page = 1;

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

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await _service.getBlogCategoryList(
        search: _searchController.text.trim(),
        isDeleted: _isDeleted,
        page: _page,
      );
      if (!mounted) return;
      setState(() => _result = result);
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

  void _openEditor([BlogCategoryItem? item]) {
    setState(() {
      _editingItem = item;
      _creating = item == null;
    });
  }

  void _closeEditor() {
    setState(() {
      _editingItem = null;
      _creating = false;
    });
  }

  void _saved() {
    final message = _creating
        ? 'Đã tạo danh mục blog.'
        : 'Đã cập nhật danh mục blog.';
    _closeEditor();
    _showMessage(message);
    _load();
  }

  Future<void> _toggle(BlogCategoryItem item) async {
    final activate = item.isDeleted;
    final title = activate
        ? 'Kích hoạt danh mục này?'
        : 'Vô hiệu hóa danh mục này?';
    final detail = activate
        ? 'Danh mục sẽ xuất hiện lại trong biểu mẫu bài viết.'
        : item.blogCount > 0
        ? 'Danh mục hiện đang có ${item.blogCount} bài viết. Máy chủ sẽ không cho vô hiệu hóa để tránh ảnh hưởng dữ liệu.'
        : 'Danh mục sẽ không còn xuất hiện khi tạo hoặc chỉnh sửa bài viết.';
    if (!await _confirm(title: title, message: detail)) return;

    final result = await _service.toggleBlogCategory(
      id: item.id,
      activate: activate,
    );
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
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: error
              ? CareNestColors.danger
              : CareNestColors.forest,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    if (_creating || _editingItem != null) {
      return _BlogCategoryEditorPage(
        item: _editingItem,
        service: _service,
        onCancel: _closeEditor,
        onSaved: _saved,
      );
    }

    final result = _result;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ModeratorPageHeader(
          title: 'Danh mục',
          highlight: 'blog',
          subtitle: 'Tổ chức chủ đề để bài viết dễ tìm và nhất quán.',
          actionLabel: 'Thêm danh mục',
          actionIcon: Icons.add_circle_outline_rounded,
          onAction: () => _openEditor(),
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
          ModeratorErrorPanel(message: _error!, onRetry: _load)
        else
          _buildContent(
            result ??
                const BlogCategoryPageResult(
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
          final narrow = constraints.maxWidth < 620;
          final search = TextField(
            controller: _searchController,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _applyFilters(),
            decoration: const InputDecoration(
              hintText: 'Tìm theo tên hoặc đường dẫn...',
              prefixIcon: Icon(Icons.search_rounded),
              isDense: true,
            ),
          );
          final status = DropdownButtonFormField<bool?>(
            initialValue: _isDeleted,
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.toggle_on_outlined),
              isDense: true,
            ),
            items: const [
              DropdownMenuItem(value: null, child: Text('Tất cả trạng thái')),
              DropdownMenuItem(value: false, child: Text('Đang hoạt động')),
              DropdownMenuItem(value: true, child: Text('Đã vô hiệu hóa')),
            ],
            onChanged: (value) {
              setState(() => _isDeleted = value);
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
              Expanded(flex: 2, child: status),
              const SizedBox(width: 10),
              button,
            ],
          );
        },
      ),
    );
  }

  Widget _buildContent(BlogCategoryPageResult result) {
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
                        TextSpan(text: ' trên ${result.totalCount} danh mục'),
                      ],
                    ),
                    style: const TextStyle(color: CareNestColors.muted),
                  ),
                ),
                if (_loading)
                  const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
              ],
            ),
          ),
          const Divider(height: 1),
          if (result.items.isEmpty)
            const _EmptyCategoryState()
          else
            LayoutBuilder(
              builder: (context, constraints) => constraints.maxWidth < 760
                  ? Column(
                      children: result.items
                          .map(
                            (item) => _CategoryMobileRow(
                              item: item,
                              onEdit: () => _openEditor(item),
                              onToggle: () => _toggle(item),
                            ),
                          )
                          .toList(),
                    )
                  : _CategoryTable(
                      items: result.items,
                      onEdit: _openEditor,
                      onToggle: _toggle,
                    ),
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

class _CategoryTable extends StatelessWidget {
  const _CategoryTable({
    required this.items,
    required this.onEdit,
    required this.onToggle,
  });

  final List<BlogCategoryItem> items;
  final ValueChanged<BlogCategoryItem> onEdit;
  final ValueChanged<BlogCategoryItem> onToggle;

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
            dataRowMinHeight: 62,
            dataRowMaxHeight: 68,
            headingRowColor: WidgetStatePropertyAll(
              CareNestColors.mist.withValues(alpha: 0.7),
            ),
            columns: const [
              DataColumn(label: Text('#')),
              DataColumn(label: Text('Tên danh mục')),
              DataColumn(label: Text('Đường dẫn')),
              DataColumn(label: Text('Bài viết')),
              DataColumn(label: Text('Cập nhật')),
              DataColumn(label: Text('Trạng thái')),
              DataColumn(label: Text('Hành động')),
            ],
            rows: [
              for (var index = 0; index < items.length; index++)
                _row(context, items[index], index + 1),
            ],
          ),
        ),
      ),
    );
  }

  DataRow _row(BuildContext context, BlogCategoryItem item, int index) {
    final active = !item.isDeleted;
    return DataRow(
      cells: [
        DataCell(Text('$index')),
        DataCell(
          SizedBox(
            width: 190,
            child: Text(
              item.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ),
        DataCell(
          SizedBox(
            width: 170,
            child: Text('/${item.slug}', overflow: TextOverflow.ellipsis),
          ),
        ),
        DataCell(Text('${item.blogCount}')),
        DataCell(Text(formatModeratorDate(item.updatedAt ?? item.createdAt))),
        DataCell(
          ModeratorStatusChip(
            label: active ? 'Hoạt động' : 'Đã ẩn',
            color: active ? CareNestColors.forest : CareNestColors.muted,
          ),
        ),
        DataCell(
          Row(
            children: [
              IconButton(
                tooltip: 'Chỉnh sửa',
                onPressed: () => onEdit(item),
                icon: const Icon(Icons.edit_outlined),
              ),
              IconButton(
                tooltip: active ? 'Vô hiệu hóa' : 'Kích hoạt',
                onPressed: () => onToggle(item),
                color: active ? CareNestColors.danger : CareNestColors.forest,
                icon: Icon(
                  active ? Icons.visibility_off_outlined : Icons.visibility,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CategoryMobileRow extends StatelessWidget {
  const _CategoryMobileRow({
    required this.item,
    required this.onEdit,
    required this.onToggle,
  });

  final BlogCategoryItem item;
  final VoidCallback onEdit;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final active = !item.isDeleted;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: CareNestColors.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  item.name,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              ModeratorStatusChip(
                label: active ? 'Hoạt động' : 'Đã ẩn',
                color: active ? CareNestColors.forest : CareNestColors.muted,
              ),
            ],
          ),
          const SizedBox(height: 7),
          Text(
            '/${item.slug}',
            style: const TextStyle(color: CareNestColors.muted),
          ),
          const SizedBox(height: 8),
          Text(
            '${item.blogCount} bài viết · Cập nhật ${formatModeratorDate(item.updatedAt ?? item.createdAt)}',
            style: const TextStyle(color: CareNestColors.muted, fontSize: 12),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined, size: 17),
                label: const Text('Chỉnh sửa'),
              ),
              OutlinedButton.icon(
                onPressed: onToggle,
                icon: Icon(
                  active ? Icons.visibility_off_outlined : Icons.visibility,
                  size: 17,
                ),
                label: Text(active ? 'Vô hiệu hóa' : 'Kích hoạt'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EmptyCategoryState extends StatelessWidget {
  const _EmptyCategoryState();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(horizontal: 24, vertical: 58),
    child: Column(
      children: [
        Icon(Icons.category_outlined, size: 42, color: CareNestColors.muted),
        SizedBox(height: 12),
        Text('Chưa có danh mục phù hợp.'),
      ],
    ),
  );
}

class _BlogCategoryEditorPage extends StatefulWidget {
  const _BlogCategoryEditorPage({
    required this.item,
    required this.service,
    required this.onCancel,
    required this.onSaved,
  });

  final BlogCategoryItem? item;
  final ModeratorContentService service;
  final VoidCallback onCancel;
  final VoidCallback onSaved;

  @override
  State<_BlogCategoryEditorPage> createState() =>
      _BlogCategoryEditorPageState();
}

class _BlogCategoryEditorPageState extends State<_BlogCategoryEditorPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _slug;
  bool _slugEdited = false;
  bool _saving = false;

  bool get _editing => widget.item != null;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.item?.name ?? '');
    _slug = TextEditingController(text: widget.item?.slug ?? '');
    _slugEdited = _editing;
  }

  @override
  void dispose() {
    _name.dispose();
    _slug.dispose();
    super.dispose();
  }

  void _updateSlug(String value) {
    if (_slugEdited) return;
    final slug = normalizedSlug(value);
    _slug.value = TextEditingValue(
      text: slug,
      selection: TextSelection.collapsed(offset: slug.length),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final result = _editing
        ? await widget.service.updateBlogCategory(
            id: widget.item!.id,
            name: _name.text,
            slug: _slug.text,
          )
        : await widget.service.createBlogCategory(
            name: _name.text,
            slug: _slug.text,
          );
    if (!mounted) return;
    setState(() => _saving = false);
    if (result.success) {
      widget.onSaved();
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(result.message),
        backgroundColor: CareNestColors.danger,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ModeratorPageHeader(
          title: _editing ? 'Chỉnh sửa' : 'Thêm',
          highlight: 'danh mục blog',
          subtitle: 'Tên và đường dẫn sẽ được dùng để phân loại bài viết.',
          actionLabel: 'Quay lại danh sách',
          actionIcon: Icons.arrow_back_rounded,
          onAction: widget.onCancel,
        ),
        const SizedBox(height: 22),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ModeratorPanel(
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Thông tin danh mục',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 18),
                    TextFormField(
                      controller: _name,
                      autofocus: true,
                      textInputAction: TextInputAction.next,
                      onChanged: _updateSlug,
                      decoration: const InputDecoration(
                        labelText: 'Tên danh mục',
                        prefixIcon: Icon(Icons.category_outlined),
                      ),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Vui lòng nhập tên danh mục.'
                          : null,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _slug,
                      textInputAction: TextInputAction.done,
                      onChanged: (_) => _slugEdited = true,
                      onFieldSubmitted: (_) => _save(),
                      decoration: const InputDecoration(
                        labelText: 'Đường dẫn (slug)',
                        hintText: 'kinh-nghiem-cham-soc',
                        prefixIcon: Icon(Icons.link_rounded),
                      ),
                      validator: (value) {
                        final slug = value?.trim() ?? '';
                        if (slug.isEmpty) return 'Vui lòng nhập đường dẫn.';
                        if (!RegExp(r'^[a-z0-9]+(?:-[a-z0-9]+)*$')
                            .hasMatch(slug)) {
                          return 'Chỉ dùng chữ thường, số và dấu gạch ngang.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Đường dẫn được tự động tạo từ tên; bạn vẫn có thể chỉnh sửa.',
                      style: TextStyle(
                        color: CareNestColors.muted,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: _saving ? null : widget.onCancel,
                          child: const Text('Hủy'),
                        ),
                        const SizedBox(width: 10),
                        FilledButton.icon(
                          onPressed: _saving ? null : _save,
                          icon: _saving
                              ? const SizedBox.square(
                                  dimension: 18,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.save_rounded),
                          label: Text(
                            _editing ? 'Lưu thay đổi' : 'Tạo danh mục',
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
