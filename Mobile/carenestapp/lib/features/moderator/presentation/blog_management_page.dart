import 'dart:convert';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../blog/presentation/widgets/blog_html_content.dart';
import '../data/moderator_content_service.dart';
import '../models/moderator_content_models.dart';
import 'widgets/moderator_widgets.dart';

class BlogManagementPage extends StatefulWidget {
  const BlogManagementPage({super.key});

  @override
  State<BlogManagementPage> createState() => _BlogManagementPageState();
}

class _BlogManagementPageState extends State<BlogManagementPage> {
  final _service = ModeratorContentService();
  final _searchController = TextEditingController();

  BlogPageResult? _result;
  List<BlogCategoryOption> _categories = const [];
  int? _status;
  bool? _isDeleted;
  String? _categoryId;
  int _page = 1;
  bool _loading = true;
  String? _error;
  BlogItem? _editingItem;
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
      final values = await Future.wait<dynamic>([
        _service.getBlogs(
          search: _searchController.text.trim(),
          status: _status,
          isDeleted: _isDeleted,
          categoryId: _categoryId,
          page: _page,
        ),
        if (initial || _categories.isEmpty) _service.getBlogCategories(),
      ]);
      if (!mounted) return;
      setState(() {
        _result = values.first as BlogPageResult;
        if (values.length > 1) {
          _categories = List<BlogCategoryOption>.from(values[1] as List);
        }
      });
    } on ModeratorApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _applyFilters() {
    _page = 1;
    _load();
  }

  void _showForm([BlogItem? item]) {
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
    final message = _creating
        ? 'Đã tạo bài viết mới.'
        : 'Đã cập nhật bài viết.';
    _closeForm();
    _showMessage(message);
    _load(initial: true);
  }

  Future<void> _toggle(BlogItem item) async {
    final activate = item.isDeleted;
    final confirmed =
        await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(activate ? 'Hiển thị lại bài viết?' : 'Ẩn bài viết?'),
            content: Text(
              activate
                  ? 'Bài viết sẽ xuất hiện lại trong danh sách quản lý.'
                  : 'Bài viết sẽ được ẩn khỏi khu vực công khai.',
            ),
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
    if (!confirmed) return;
    final result = await _service.toggleBlog(id: item.id, activate: activate);
    if (!mounted) return;
    _showMessage(result.message, error: !result.success);
    if (result.success) _load();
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
      return _BlogEditorPage(
        item: _editingItem,
        categories: _categories,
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
          highlight: 'blog',
          subtitle: 'Thêm mới, cập nhật hoặc quản lý các bài viết blog.',
          actionLabel: 'Thêm bài viết mới',
          actionIcon: Icons.post_add_rounded,
          onAction: () => _showForm(),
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
                const BlogPageResult(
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
          final narrow = constraints.maxWidth < 900;
          final fields = <Widget>[
            TextField(
              controller: _searchController,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _applyFilters(),
              decoration: const InputDecoration(
                hintText: 'Tìm theo tiêu đề, tóm tắt hoặc tác giả...',
                prefixIcon: Icon(Icons.search_rounded),
                isDense: true,
              ),
            ),
            DropdownButtonFormField<int?>(
              initialValue: _status,
              isExpanded: true,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.flag_outlined),
                isDense: true,
              ),
              items: const [
                DropdownMenuItem(value: null, child: Text('Tất cả trạng thái')),
                DropdownMenuItem(value: 0, child: Text('Bản nháp')),
                DropdownMenuItem(value: 1, child: Text('Đã xuất bản')),
                DropdownMenuItem(value: 2, child: Text('Lưu trữ')),
              ],
              onChanged: (value) {
                setState(() => _status = value);
                _applyFilters();
              },
            ),
            DropdownButtonFormField<String?>(
              initialValue: _categoryId,
              isExpanded: true,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.category_outlined),
                isDense: true,
              ),
              items: [
                const DropdownMenuItem(
                  value: null,
                  child: Text('Tất cả danh mục'),
                ),
                ..._categories.map(
                  (item) => DropdownMenuItem(
                    value: item.id,
                    child: Text(item.name, overflow: TextOverflow.ellipsis),
                  ),
                ),
              ],
              onChanged: (value) {
                setState(() => _categoryId = value);
                _applyFilters();
              },
            ),
            DropdownButtonFormField<bool?>(
              initialValue: _isDeleted,
              isExpanded: true,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.visibility_outlined),
                isDense: true,
              ),
              items: const [
                DropdownMenuItem(value: null, child: Text('Tất cả hiển thị')),
                DropdownMenuItem(value: false, child: Text('Đang hiển thị')),
                DropdownMenuItem(value: true, child: Text('Đã ẩn')),
              ],
              onChanged: (value) {
                setState(() => _isDeleted = value);
                _applyFilters();
              },
            ),
          ];
          final button = FilledButton.icon(
            onPressed: _applyFilters,
            icon: const Icon(Icons.tune_rounded, size: 18),
            label: const Text('Lọc'),
          );
          if (narrow) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final field in fields) ...[
                  field,
                  const SizedBox(height: 10),
                ],
                button,
              ],
            );
          }
          return Row(
            children: [
              Expanded(flex: 2, child: fields[0]),
              const SizedBox(width: 10),
              Expanded(child: fields[1]),
              const SizedBox(width: 10),
              Expanded(child: fields[2]),
              const SizedBox(width: 10),
              Expanded(child: fields[3]),
              const SizedBox(width: 10),
              button,
            ],
          );
        },
      ),
    );
  }

  Widget _buildContent(BlogPageResult result) {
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
                  child: Text(
                    'Hiển thị ${result.items.length} trên ${result.totalCount} bài viết',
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
            const _EmptyBlogState()
          else
            LayoutBuilder(
              builder: (context, constraints) => constraints.maxWidth < 800
                  ? Column(
                      children: result.items
                          .map(
                            (item) => _BlogMobileCard(
                              item: item,
                              onEdit: () => _showForm(item),
                              onToggle: () => _toggle(item),
                            ),
                          )
                          .toList(),
                    )
                  : _BlogTable(
                      items: result.items,
                      onEdit: _showForm,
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

class _BlogTable extends StatelessWidget {
  const _BlogTable({
    required this.items,
    required this.onEdit,
    required this.onToggle,
  });

  final List<BlogItem> items;
  final ValueChanged<BlogItem> onEdit;
  final ValueChanged<BlogItem> onToggle;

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
              DataColumn(label: Text('Bài viết')),
              DataColumn(label: Text('Danh mục')),
              DataColumn(label: Text('Trạng thái')),
              DataColumn(label: Text('Lượt xem')),
              DataColumn(label: Text('Hoạt động')),
              DataColumn(label: Text('Ngày tạo')),
              DataColumn(label: Text('Hành động')),
            ],
            rows: items
                .asMap()
                .entries
                .map(
                  (entry) => DataRow(
                    cells: [
                      DataCell(Text('${entry.key + 1}')),
                      DataCell(
                        SizedBox(
                          width: 300,
                          child: Row(
                            children: [
                              _BlogThumbnail(url: entry.value.thumbnailUrl),
                              const SizedBox(width: 11),
                              Expanded(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      entry.value.title,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      entry.value.authorName.isEmpty
                                          ? 'Chưa rõ tác giả'
                                          : entry.value.authorName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: CareNestColors.muted,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      DataCell(
                        Text(
                          entry.value.categoryName.isEmpty
                              ? '—'
                              : entry.value.categoryName,
                        ),
                      ),
                      DataCell(_BlogStatus(item: entry.value)),
                      DataCell(Text('${entry.value.viewCount}')),
                      DataCell(
                        ModeratorStatusChip(
                          label: entry.value.isDeleted ? 'Đã ẩn' : 'Hoạt động',
                          color: entry.value.isDeleted
                              ? CareNestColors.danger
                              : CareNestColors.forest,
                        ),
                      ),
                      DataCell(
                        Text(formatModeratorDate(entry.value.createdAt)),
                      ),
                      DataCell(
                        Row(
                          children: [
                            IconButton.outlined(
                              tooltip: 'Chỉnh sửa',
                              onPressed: () => onEdit(entry.value),
                              icon: const Icon(Icons.edit_outlined, size: 18),
                            ),
                            const SizedBox(width: 7),
                            IconButton.outlined(
                              tooltip: entry.value.isDeleted
                                  ? 'Hiển thị lại'
                                  : 'Ẩn bài viết',
                              onPressed: () => onToggle(entry.value),
                              icon: Icon(
                                entry.value.isDeleted
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                                size: 18,
                              ),
                            ),
                          ],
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
}

class _BlogMobileCard extends StatelessWidget {
  const _BlogMobileCard({
    required this.item,
    required this.onEdit,
    required this.onToggle,
  });

  final BlogItem item;
  final VoidCallback onEdit;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      child: Container(
        padding: const EdgeInsets.all(15),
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
                _BlogThumbnail(url: item.thumbnailUrl, size: 58),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        style: const TextStyle(
                          color: CareNestColors.ink,
                          fontWeight: FontWeight.w700,
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        item.categoryName.isEmpty
                            ? 'Chưa phân loại'
                            : item.categoryName,
                        style: const TextStyle(
                          color: CareNestColors.muted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 13),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _BlogStatus(item: item),
                ModeratorStatusChip(
                  label: item.isDeleted ? 'Đã ẩn' : 'Hoạt động',
                  color: item.isDeleted
                      ? CareNestColors.danger
                      : CareNestColors.forest,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${item.viewCount} lượt xem • ${formatModeratorDate(item.createdAt)}',
                    style: const TextStyle(
                      color: CareNestColors.muted,
                      fontSize: 12,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined),
                ),
                IconButton(
                  onPressed: onToggle,
                  icon: Icon(
                    item.isDeleted
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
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

class _BlogThumbnail extends StatelessWidget {
  const _BlogThumbnail({required this.url, this.size = 46});

  final String url;
  final double size;

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: CareNestColors.forest.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Icon(Icons.article_outlined, color: CareNestColors.forest),
    );
    if (url.trim().isEmpty) return fallback;
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Image.network(
        url,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => fallback,
      ),
    );
  }
}

class _BlogStatus extends StatelessWidget {
  const _BlogStatus({required this.item});

  final BlogItem item;

  @override
  Widget build(BuildContext context) {
    return switch (item.status) {
      1 => const ModeratorStatusChip(
        label: 'Đã xuất bản',
        color: CareNestColors.forest,
      ),
      2 => const ModeratorStatusChip(
        label: 'Lưu trữ',
        color: Color(0xFF6B7280),
      ),
      _ => const ModeratorStatusChip(
        label: 'Bản nháp',
        color: CareNestColors.peach,
      ),
    };
  }
}

class _EmptyBlogState extends StatelessWidget {
  const _EmptyBlogState();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 58),
      child: Column(
        children: [
          Icon(Icons.article_outlined, size: 48, color: CareNestColors.border),
          SizedBox(height: 12),
          Text(
            'Không tìm thấy bài viết nào.',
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

class _BlogFormDialog extends StatefulWidget {
  const _BlogFormDialog({
    required this.item,
    required this.categories,
    required this.service,
  });

  final BlogItem? item;
  final List<BlogCategoryOption> categories;
  final ModeratorContentService service;

  @override
  State<_BlogFormDialog> createState() => _BlogFormDialogState();
}

class _BlogFormDialogState extends State<_BlogFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _slug;
  late final TextEditingController _summary;
  late final TextEditingController _content;
  late final TextEditingController _thumbnail;
  String? _categoryId;
  late int _status;
  bool _slugEdited = false;
  bool _saving = false;
  String? _error;

  bool get _editing => widget.item != null;

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    _title = TextEditingController(text: item?.title);
    _slug = TextEditingController(text: item?.slug);
    _summary = TextEditingController(text: item?.summary);
    _content = TextEditingController(text: item?.content);
    _thumbnail = TextEditingController(text: item?.thumbnailUrl);
    _categoryId = item?.categoryId;
    _status = item?.status ?? 0;
    _slugEdited = _editing;
    _title.addListener(_syncSlug);
  }

  void _syncSlug() {
    if (!_slugEdited) _slug.text = normalizedSlug(_title.text);
  }

  @override
  void dispose() {
    _title.removeListener(_syncSlug);
    _title.dispose();
    _slug.dispose();
    _summary.dispose();
    _content.dispose();
    _thumbnail.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final result = _editing
        ? await widget.service.updateBlog(
            id: widget.item!.id,
            title: _title.text.trim(),
            slug: _slug.text.trim(),
            content: _content.text.trim(),
            summary: _summary.text.trim(),
            thumbnailUrl: _thumbnail.text.trim(),
            categoryId: _categoryId,
            status: _status,
          )
        : await widget.service.createBlog(
            title: _title.text.trim(),
            slug: _slug.text.trim(),
            content: _content.text.trim(),
            summary: _summary.text.trim(),
            thumbnailUrl: _thumbnail.text.trim(),
            categoryId: _categoryId,
            status: _status,
          );
    if (!mounted) return;
    if (result.success) {
      Navigator.pop(context, true);
    } else {
      setState(() {
        _saving = false;
        _error = result.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 780, maxHeight: 820),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 45,
                        height: 45,
                        decoration: BoxDecoration(
                          color: CareNestColors.forest.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.article_outlined,
                          color: CareNestColors.forest,
                        ),
                      ),
                      const SizedBox(width: 13),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _editing
                                  ? 'Cập nhật bài viết'
                                  : 'Thêm bài viết mới',
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            Text(
                              'Nội dung sẽ được lưu theo trạng thái bạn chọn.',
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
                  const SizedBox(height: 22),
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
                    controller: _title,
                    decoration: const InputDecoration(labelText: 'Tiêu đề'),
                    validator: _required('Vui lòng nhập tiêu đề.'),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _slug,
                    onChanged: (_) => _slugEdited = true,
                    decoration: const InputDecoration(
                      labelText: 'Đường dẫn (slug)',
                      prefixText: '/blog/',
                    ),
                    validator: _required('Vui lòng nhập đường dẫn.'),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _summary,
                    minLines: 2,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      labelText: 'Tóm tắt',
                      alignLabelWithHint: true,
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _content,
                    minLines: 7,
                    maxLines: 14,
                    decoration: const InputDecoration(
                      labelText: 'Nội dung bài viết',
                      alignLabelWithHint: true,
                    ),
                    validator: _required('Vui lòng nhập nội dung bài viết.'),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _thumbnail,
                    keyboardType: TextInputType.url,
                    decoration: const InputDecoration(
                      labelText: 'URL ảnh đại diện',
                      prefixIcon: Icon(Icons.image_outlined),
                    ),
                  ),
                  const SizedBox(height: 14),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final category = DropdownButtonFormField<String?>(
                        initialValue: _categoryId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Danh mục',
                        ),
                        items: [
                          const DropdownMenuItem(
                            value: null,
                            child: Text('Chưa phân loại'),
                          ),
                          ...widget.categories.map(
                            (item) => DropdownMenuItem(
                              value: item.id,
                              child: Text(
                                item.name,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ],
                        onChanged: _saving
                            ? null
                            : (value) => setState(() => _categoryId = value),
                      );
                      final status = DropdownButtonFormField<int>(
                        initialValue: _status,
                        decoration: const InputDecoration(
                          labelText: 'Trạng thái',
                        ),
                        items: const [
                          DropdownMenuItem(value: 0, child: Text('Bản nháp')),
                          DropdownMenuItem(value: 1, child: Text('Xuất bản')),
                          DropdownMenuItem(value: 2, child: Text('Lưu trữ')),
                        ],
                        onChanged: _saving || false
                            ? null
                            : (value) => setState(() => _status = value ?? 0),
                      );
                      if (constraints.maxWidth < 560) {
                        return Column(
                          children: [
                            category,
                            const SizedBox(height: 14),
                            status,
                          ],
                        );
                      }
                      return Row(
                        children: [
                          Expanded(child: category),
                          const SizedBox(width: 14),
                          Expanded(child: status),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 20),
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
                        label: Text(_editing ? 'Lưu thay đổi' : 'Tạo bài viết'),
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

  String? Function(String?) _required(String message) {
    return (value) => value == null || value.trim().isEmpty ? message : null;
  }
}

class _BlogEditorPage extends StatefulWidget {
  const _BlogEditorPage({
    required this.item,
    required this.categories,
    required this.service,
    required this.onCancel,
    required this.onSaved,
  });

  final BlogItem? item;
  final List<BlogCategoryOption> categories;
  final ModeratorContentService service;
  final VoidCallback onCancel;
  final VoidCallback onSaved;

  @override
  State<_BlogEditorPage> createState() => _BlogEditorPageState();
}

class _BlogEditorPageState extends State<_BlogEditorPage> {
  final _formKey = GlobalKey<FormState>();
  final _contentFocusNode = FocusNode();
  late final TextEditingController _title;
  late final TextEditingController _slug;
  late final TextEditingController _summary;
  late final TextEditingController _content;
  late final TextEditingController _thumbnail;
  late int _status;
  String? _categoryId;
  bool _slugEdited = false;
  bool _saving = false;
  bool _uploadingImage = false;
  String? _error;
  String? _imageUploadError;

  bool get _editing => widget.item != null;

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    _title = TextEditingController(text: item?.title);
    _slug = TextEditingController(text: item?.slug);
    _summary = TextEditingController(text: item?.summary);
    _content = TextEditingController(text: item?.content);
    _thumbnail = TextEditingController(text: item?.thumbnailUrl);
    _status = item?.status ?? 0;
    _categoryId = item?.categoryId;
    _slugEdited = _editing;
    _title.addListener(_syncSlug);
  }

  void _syncSlug() {
    if (!_slugEdited) _slug.text = normalizedSlug(_title.text);
  }

  @override
  void dispose() {
    _title.removeListener(_syncSlug);
    _title.dispose();
    _slug.dispose();
    _summary.dispose();
    _content.dispose();
    _thumbnail.dispose();
    _contentFocusNode.dispose();
    super.dispose();
  }

  Future<void> _pickAndInsertImage() async {
    final selection = _content.selection;
    final file = await openFile(
      acceptedTypeGroups: const [
        XTypeGroup(
          label: 'Ảnh bài viết',
          extensions: ['jpg', 'jpeg', 'png', 'webp', 'gif'],
        ),
      ],
    );
    if (file == null || !mounted) return;

    final bytes = await file.readAsBytes();
    if (!mounted) return;
    if (bytes.length > 10 * 1024 * 1024) {
      setState(() => _imageUploadError = 'Ảnh blog không được vượt quá 10 MB.');
      return;
    }

    setState(() {
      _uploadingImage = true;
      _imageUploadError = null;
    });
    try {
      final imageUrl = await widget.service.uploadBlogImage(
        bytes: bytes,
        filename: file.name,
        mimeType: _imageMimeType(file),
      );
      if (!mounted) return;
      _insertImageAtSelection(imageUrl, file.name, selection);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã tải ảnh lên và chèn vào bài viết.')),
      );
    } on ModeratorApiException catch (error) {
      if (mounted) setState(() => _imageUploadError = error.message);
    } finally {
      if (mounted) setState(() => _uploadingImage = false);
    }
  }

  void _insertImageAtSelection(
    String imageUrl,
    String filename,
    TextSelection selection,
  ) {
    final escapedUrl = HtmlEscape(HtmlEscapeMode.attribute).convert(imageUrl);
    final escapedName = HtmlEscape(HtmlEscapeMode.attribute).convert(filename);
    _insertAtSelection(
      '<p><img src="$escapedUrl" alt="$escapedName" /></p>',
      selection,
    );
  }

  void _wrapSelection(
    String openingTag,
    String closingTag,
    String placeholder,
  ) {
    final selection = _content.selection;
    final text = _selectedText(selection);
    _insertAtSelection(
      '$openingTag${text.isEmpty ? placeholder : text}$closingTag',
      selection,
    );
  }

  String _selectedText(TextSelection selection) {
    final content = _content.text;
    if (!selection.isValid || selection.isCollapsed) return '';
    final start = selection.start.clamp(0, content.length).toInt();
    final end = selection.end.clamp(start, content.length).toInt();
    return content.substring(start, end);
  }

  void _insertAtSelection(String insertion, TextSelection selection) {
    final value = _content.value;
    final start = selection.isValid
        ? selection.start.clamp(0, value.text.length).toInt()
        : value.text.length;
    final end = selection.isValid
        ? selection.end.clamp(start, value.text.length).toInt()
        : value.text.length;
    final text =
        '${value.text.substring(0, start)}$insertion${value.text.substring(end)}';
    _content.value = value.copyWith(
      text: text,
      selection: TextSelection.collapsed(offset: start + insertion.length),
      composing: TextRange.empty,
    );
    _contentFocusNode.requestFocus();
    setState(() {});
  }

  String _imageMimeType(XFile file) {
    final declared = file.mimeType?.toLowerCase();
    if (declared != null && declared.startsWith('image/')) return declared;

    final filename = file.name.toLowerCase();
    if (filename.endsWith('.png')) return 'image/png';
    if (filename.endsWith('.webp')) return 'image/webp';
    if (filename.endsWith('.gif')) return 'image/gif';
    return 'image/jpeg';
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final result = _editing
        ? await widget.service.updateBlog(
            id: widget.item!.id,
            title: _title.text.trim(),
            slug: _slug.text.trim(),
            content: _content.text.trim(),
            summary: _summary.text.trim(),
            thumbnailUrl: _thumbnail.text.trim(),
            categoryId: _categoryId,
            status: _status,
          )
        : await widget.service.createBlog(
            title: _title.text.trim(),
            slug: _slug.text.trim(),
            content: _content.text.trim(),
            summary: _summary.text.trim(),
            thumbnailUrl: _thumbnail.text.trim(),
            categoryId: _categoryId,
            status: _status,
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
          _BlogEditorHeader(
            title: _editing ? 'Sửa' : 'Thêm',
            highlight: 'bài viết',
            subtitle: _editing
                ? 'Cập nhật thông tin chi tiết bài viết và nội dung.'
                : 'Nhập thông tin chi tiết để xuất bản bài viết blog mới.',
            onBack: widget.onCancel,
          ),
          if (_error != null) ...[
            const SizedBox(height: 16),
            _BlogEditorError(message: _error!),
          ],
          const SizedBox(height: 20),
          LayoutBuilder(
            builder: (context, constraints) {
              final main = Column(
                children: [
                  ModeratorPanel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const _BlogPanelHeading(
                          icon: Icons.title_rounded,
                          title: 'Thông tin cơ bản',
                        ),
                        const SizedBox(height: 18),
                        const _BlogFieldLabel(text: 'Tiêu đề', required: true),
                        const SizedBox(height: 7),
                        TextFormField(
                          controller: _title,
                          onChanged: (_) => setState(() {}),
                          decoration: const InputDecoration(
                            hintText: 'Nhập tiêu đề bài viết...',
                          ),
                          validator: _required('Tiêu đề không được để trống.'),
                        ),
                        const SizedBox(height: 16),
                        const _BlogFieldLabel(
                          text: 'Đường dẫn (Slug)',
                          required: true,
                        ),
                        const SizedBox(height: 7),
                        TextFormField(
                          controller: _slug,
                          onChanged: (_) => _slugEdited = true,
                          decoration: const InputDecoration(
                            hintText: 'duong-dan-bai-viet',
                            prefixText: '/blog/',
                          ),
                          validator: _required(
                            'Đường dẫn không được để trống.',
                          ),
                        ),
                        const SizedBox(height: 16),
                        const _BlogFieldLabel(text: 'Tóm tắt'),
                        const SizedBox(height: 7),
                        TextFormField(
                          controller: _summary,
                          minLines: 3,
                          maxLines: 5,
                          decoration: const InputDecoration(
                            hintText: 'Mô tả súc tích nội dung bài viết...',
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  ModeratorPanel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: _BlogPanelHeading(
                                icon: Icons.edit_note_rounded,
                                title: 'Nội dung *',
                              ),
                            ),
                            Text(
                              'Soạn HTML và chèn ảnh trực tiếp',
                              style: TextStyle(
                                color: CareNestColors.muted,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        _BlogContentToolbar(
                          uploadingImage: _uploadingImage,
                          onInsertImage: _pickAndInsertImage,
                          onBold: () => _wrapSelection(
                            '<strong>',
                            '</strong>',
                            'Chữ đậm',
                          ),
                          onItalic: () =>
                              _wrapSelection('<em>', '</em>', 'Chữ nghiêng'),
                          onHeading: () =>
                              _wrapSelection('<h2>', '</h2>', 'Tiêu đề'),
                          onQuote: () => _wrapSelection(
                            '<blockquote>',
                            '</blockquote>',
                            'Trích dẫn',
                          ),
                          onList: () => _wrapSelection(
                            '<ul><li>',
                            '</li></ul>',
                            'Nội dung danh sách',
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _content,
                          focusNode: _contentFocusNode,
                          minLines: 15,
                          maxLines: 24,
                          onChanged: (_) => setState(() {}),
                          decoration: const InputDecoration(
                            hintText: 'Nhập nội dung bài viết tại đây...',
                            alignLabelWithHint: true,
                          ),
                          validator: _required(
                            'Nội dung bài viết không được để trống.',
                          ),
                        ),
                        if (_imageUploadError != null) ...[
                          const SizedBox(height: 10),
                          Text(
                            _imageUploadError!,
                            style: const TextStyle(
                              color: CareNestColors.danger,
                              fontSize: 13,
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            border: Border.all(color: CareNestColors.border),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 13,
                                ),
                                decoration: const BoxDecoration(
                                  color: Color(0xFFF8FAF9),
                                  borderRadius: BorderRadius.vertical(
                                    top: Radius.circular(16),
                                  ),
                                ),
                                child: const _BlogPanelHeading(
                                  icon: Icons.preview_outlined,
                                  title: 'Bản xem trước',
                                ),
                              ),
                              ConstrainedBox(
                                constraints: const BoxConstraints(
                                  minHeight: 180,
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: _content.text.trim().isEmpty
                                      ? const Text(
                                          'Bản xem trước của bài viết sẽ hiển thị tại đây.',
                                          style: TextStyle(
                                            color: CareNestColors.muted,
                                            height: 1.6,
                                            fontStyle: FontStyle.italic,
                                          ),
                                        )
                                      : BlogHtmlContent(
                                          html: _content.text.trim(),
                                        ),
                                ),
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
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const _BlogPanelHeading(
                          icon: Icons.settings_outlined,
                          title: 'Tùy chọn',
                        ),
                        const SizedBox(height: 18),
                        const _BlogFieldLabel(text: 'Trạng thái'),
                        const SizedBox(height: 7),
                        DropdownButtonFormField<int>(
                          initialValue: _status,
                          items: const [
                            DropdownMenuItem(value: 0, child: Text('Bản nháp')),
                            DropdownMenuItem(value: 1, child: Text('Xuất bản')),
                            DropdownMenuItem(value: 2, child: Text('Lưu trữ')),
                          ],
                          onChanged: _saving
                              ? null
                              : (value) => setState(() => _status = value ?? 0),
                        ),
                        const SizedBox(height: 16),
                        const _BlogFieldLabel(text: 'Danh mục'),
                        const SizedBox(height: 7),
                        DropdownButtonFormField<String?>(
                          initialValue: _categoryId,
                          isExpanded: true,
                          items: [
                            const DropdownMenuItem(
                              value: null,
                              child: Text('— Không có danh mục —'),
                            ),
                            ...widget.categories.map(
                              (category) => DropdownMenuItem(
                                value: category.id,
                                child: Text(
                                  category.name,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ],
                          onChanged: _saving
                              ? null
                              : (value) => setState(() => _categoryId = value),
                        ),
                        const SizedBox(height: 16),
                        const _BlogFieldLabel(text: 'Ảnh bìa (URL)'),
                        const SizedBox(height: 7),
                        TextFormField(
                          controller: _thumbnail,
                          keyboardType: TextInputType.url,
                          onChanged: (_) => setState(() {}),
                          decoration: const InputDecoration(
                            hintText: 'https://example.com/image.jpg',
                            prefixIcon: Icon(Icons.image_outlined),
                          ),
                        ),
                        if (_thumbnail.text.trim().isNotEmpty) ...[
                          const SizedBox(height: 14),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: Image.network(
                              _thumbnail.text.trim(),
                              height: 150,
                              width: double.infinity,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => Container(
                                height: 110,
                                alignment: Alignment.center,
                                color: CareNestColors.mist,
                                child: const Text(
                                  'Không thể tải ảnh xem trước',
                                  style: TextStyle(color: CareNestColors.muted),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (item != null) ...[
                    const SizedBox(height: 18),
                    ModeratorPanel(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const _BlogPanelHeading(
                            icon: Icons.info_outline_rounded,
                            title: 'Thông tin hệ thống',
                          ),
                          const SizedBox(height: 16),
                          _BlogInfoRow(
                            label: 'Tác giả',
                            value: item.authorName.isEmpty
                                ? '—'
                                : item.authorName,
                          ),
                          _BlogInfoRow(
                            label: 'Lượt xem',
                            value: '${item.viewCount}',
                          ),
                          _BlogInfoRow(
                            label: 'Ngày xuất bản',
                            value: item.publishedAt == null
                                ? '—'
                                : formatModeratorDate(item.publishedAt!),
                          ),
                          _BlogInfoRow(
                            label: 'Ngày tạo',
                            value: formatModeratorDate(item.createdAt),
                          ),
                          _BlogInfoRow(
                            label: 'Cập nhật cuối',
                            value: item.updatedAt == null
                                ? '—'
                                : formatModeratorDate(item.updatedAt!),
                          ),
                          const SizedBox(height: 4),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: _BlogStatus(item: item),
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
                            _editing ? 'Lưu thay đổi' : 'Thêm bài viết',
                          ),
                        ),
                        const SizedBox(height: 10),
                        OutlinedButton(
                          onPressed: _saving ? null : widget.onCancel,
                          child: const Text('Hủy'),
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

class _BlogContentToolbar extends StatelessWidget {
  const _BlogContentToolbar({
    required this.uploadingImage,
    required this.onInsertImage,
    required this.onBold,
    required this.onItalic,
    required this.onHeading,
    required this.onQuote,
    required this.onList,
  });

  final bool uploadingImage;
  final VoidCallback onInsertImage;
  final VoidCallback onBold;
  final VoidCallback onItalic;
  final VoidCallback onHeading;
  final VoidCallback onQuote;
  final VoidCallback onList;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 6,
    runSpacing: 6,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      _BlogToolbarIconButton(
        tooltip: 'In đậm',
        icon: Icons.format_bold_rounded,
        onPressed: onBold,
      ),
      _BlogToolbarIconButton(
        tooltip: 'In nghiêng',
        icon: Icons.format_italic_rounded,
        onPressed: onItalic,
      ),
      _BlogToolbarIconButton(
        tooltip: 'Tiêu đề',
        icon: Icons.title_rounded,
        onPressed: onHeading,
      ),
      _BlogToolbarIconButton(
        tooltip: 'Danh sách',
        icon: Icons.format_list_bulleted_rounded,
        onPressed: onList,
      ),
      _BlogToolbarIconButton(
        tooltip: 'Trích dẫn',
        icon: Icons.format_quote_rounded,
        onPressed: onQuote,
      ),
      const SizedBox(width: 4),
      FilledButton.icon(
        onPressed: uploadingImage ? null : onInsertImage,
        icon: uploadingImage
            ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : const Icon(Icons.image_outlined, size: 19),
        label: Text(uploadingImage ? 'Đang tải ảnh...' : 'Chèn ảnh'),
      ),
    ],
  );
}

class _BlogToolbarIconButton extends StatelessWidget {
  const _BlogToolbarIconButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    child: OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(40, 40),
        padding: EdgeInsets.zero,
      ),
      child: Icon(icon, size: 20),
    ),
  );
}

class _BlogEditorHeader extends StatelessWidget {
  const _BlogEditorHeader({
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

class _BlogPanelHeading extends StatelessWidget {
  const _BlogPanelHeading({required this.icon, required this.title});

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 19, color: CareNestColors.forest),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            color: CareNestColors.ink,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _BlogFieldLabel extends StatelessWidget {
  const _BlogFieldLabel({required this.text, this.required = false});

  final String text;
  final bool required;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        text: text,
        children: [
          if (required)
            const TextSpan(
              text: ' *',
              style: TextStyle(color: CareNestColors.danger),
            ),
        ],
      ),
      style: const TextStyle(
        color: CareNestColors.ink,
        fontSize: 13,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _BlogInfoRow extends StatelessWidget {
  const _BlogInfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(color: CareNestColors.muted, fontSize: 12),
            ),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                color: CareNestColors.ink,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BlogEditorError extends StatelessWidget {
  const _BlogEditorError({required this.message});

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
