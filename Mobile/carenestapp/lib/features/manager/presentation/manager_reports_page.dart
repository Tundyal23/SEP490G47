import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';
import '../../moderator/models/moderator_report_models.dart';
import '../../moderator/presentation/widgets/moderator_widgets.dart';

class ManagerReportsPage extends StatefulWidget {
  const ManagerReportsPage({super.key, this.initialReportId});
  final String? initialReportId;
  @override
  State<ManagerReportsPage> createState() => _ManagerReportsPageState();
}

class _ManagerReportsPageState extends State<ManagerReportsPage> {
  final _search = TextEditingController();
  List<ModeratorReportListItem> _items = [];
  int _status = 2;
  int _page = 1;
  int _total = 0;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
    if (widget.initialReportId?.isNotEmpty == true) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _open(widget.initialReportId!);
      });
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final query = Uri(
        queryParameters: {
          'status': '$_status',
          'page': '$_page',
          'pageSize': '10',
          if (_search.text.trim().isNotEmpty) 'search': _search.text.trim(),
        },
      ).query;
      final data = await ApiClient.shared.request(
        'GET',
        '/manager/reports?$query',
      );
      final result = ModeratorReportPageResult.fromJson(
        Map<String, dynamic>.from(data as Map),
      );
      if (mounted)
        setState(() {
          _items = result.items;
          _total = result.totalCount;
        });
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _open(String id) async {
    try {
      final data = await ApiClient.shared.request(
        'GET',
        '/manager/reports/$id',
      );
      final detail = ModeratorReportDetail.fromJson(
        Map<String, dynamic>.from(data as Map),
      );
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => _DecisionDialog(detail: detail, onSaved: _load),
      );
    } on ApiException catch (error) {
      if (mounted)
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      ModeratorPageHeader(
        title: 'Báo cáo',
        highlight: 'cần quyết định',
        subtitle:
            'Xem báo cáo được Moderator chuyển lên và ghi nhận quyết định.',
        actionLabel: 'Làm mới',
        actionIcon: Icons.refresh_rounded,
        onAction: _load,
      ),
      const SizedBox(height: 18),
      ModeratorPanel(
        padding: const EdgeInsets.all(16),
        child: Wrap(
          spacing: 12,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: 320,
              child: TextField(
                controller: _search,
                onSubmitted: (_) {
                  _page = 1;
                  _load();
                },
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: 'Tìm báo cáo...',
                ),
              ),
            ),
            SizedBox(
              width: 200,
              child: DropdownButtonFormField<int>(
                initialValue: _status,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Trạng thái'),
                items: const [
                  DropdownMenuItem(value: 2, child: Text('Chờ quyết định')),
                  DropdownMenuItem(value: 3, child: Text('Đã đóng')),
                ],
                onChanged: (value) {
                  if (value != null) {
                    _status = value;
                    _page = 1;
                    _load();
                  }
                },
              ),
            ),
            FilledButton(
              onPressed: () {
                _page = 1;
                _load();
              },
              child: const Text('Tìm kiếm'),
            ),
          ],
        ),
      ),
      const SizedBox(height: 16),
      if (_loading) const LinearProgressIndicator(),
      if (_error != null) ModeratorErrorPanel(message: _error!, onRetry: _load),
      ModeratorPanel(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Danh sách báo cáo · $_total',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            if (_items.isEmpty && !_loading)
              const Text('Không có báo cáo trong trạng thái này.'),
            for (final item in _items)
              ListTile(
                title: Text(item.reporterName),
                subtitle: Text(
                  '${item.reportedEntityType} · ${item.reason}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _open(item.id),
              ),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                IconButton(
                  onPressed: _page > 1
                      ? () {
                          _page--;
                          _load();
                        }
                      : null,
                  icon: const Icon(Icons.chevron_left),
                ),
                Text('Trang $_page'),
                IconButton(
                  onPressed: _page * 10 < _total
                      ? () {
                          _page++;
                          _load();
                        }
                      : null,
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
          ],
        ),
      ),
    ],
  );
}

class _DecisionDialog extends StatefulWidget {
  const _DecisionDialog({required this.detail, required this.onSaved});
  final ModeratorReportDetail detail;
  final Future<void> Function() onSaved;
  @override
  State<_DecisionDialog> createState() => _DecisionDialogState();
}

class _DecisionDialogState extends State<_DecisionDialog> {
  final _note = TextEditingController();
  String _decision = 'Dismiss';
  bool _saving = false;
  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_note.text.trim().isEmpty) return;
    setState(() => _saving = true);
    try {
      await ApiClient.shared.request(
        'PATCH',
        '/manager/reports/${widget.detail.id}/decision',
        body: {'decision': _decision, 'note': _note.text.trim()},
      );
      await widget.onSaved();
      if (mounted) Navigator.pop(context);
    } on ApiException catch (error) {
      if (mounted)
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Chi tiết báo cáo'),
    content: SizedBox(
      width: 560,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Người gửi: ${widget.detail.reporterName} (${widget.detail.reporterEmail})',
            ),
            Text('Đối tượng: ${widget.detail.reportedEntityType}'),
            const SizedBox(height: 8),
            Text('Lý do: ${widget.detail.reason}'),
            if (widget.detail.evidenceText?.isNotEmpty == true)
              Text('Bằng chứng: ${widget.detail.evidenceText}'),
            if (widget.detail.evidenceMedia.isNotEmpty)
              for (final media in widget.detail.evidenceMedia)
                SelectableText(media.url),
            const Divider(),
            Text('Lý do chuyển: ${widget.detail.escalationReason ?? "—"}'),
            Text('Đề xuất: ${widget.detail.moderatorRecommendation ?? "—"}'),
            if (widget.detail.status == 3) ...[
              const Divider(),
              Text('Quyết định: ${widget.detail.managerDecision ?? "—"}'),
              Text('Ghi chú: ${widget.detail.managerDecisionNote ?? "—"}'),
            ],
            if (widget.detail.status == 2 && !widget.detail.isDeleted) ...[
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                initialValue: _decision,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Quyết định'),
                items: const [
                  DropdownMenuItem(
                    value: 'Dismiss',
                    child: Text('Đóng, không xử lý thêm'),
                  ),
                  DropdownMenuItem(
                    value: 'Warn',
                    child: Text('Cảnh báo người bị báo cáo'),
                  ),
                  DropdownMenuItem(
                    value: 'Suspend',
                    child: Text('Tạm ngừng tài khoản người bị báo cáo'),
                  ),
                ],
                onChanged: (value) =>
                    setState(() => _decision = value ?? 'Dismiss'),
              ),
              TextField(
                controller: _note,
                maxLength: 1000,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Ghi chú quyết định *',
                ),
              ),
            ],
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Đóng'),
      ),
      if (widget.detail.status == 2 && !widget.detail.isDeleted)
        FilledButton(
          onPressed: _saving ? null : _save,
          child: const Text('Lưu quyết định'),
        ),
    ],
  );
}
