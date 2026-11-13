import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/carenest_account_trigger.dart';
import '../../../shared/widgets/site_chrome.dart';
import '../data/review_service.dart';

class FamilyReviewsPage extends StatefulWidget {
  const FamilyReviewsPage({super.key, this.service});

  final ReviewService? service;

  @override
  State<FamilyReviewsPage> createState() => _FamilyReviewsPageState();
}

class _FamilyReviewsPageState extends State<FamilyReviewsPage> {
  late final ReviewService _service = widget.service ?? ReviewService();
  final List<Map<String, dynamic>> _bookings = [];
  final List<Map<String, dynamic>> _reviews = [];
  int _tab = 0;
  int _page = 0;
  int _total = 0;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load(reset: true);
  }

  Future<void> _load({required bool reset}) async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _error = null;
      if (reset) {
        _page = 0;
        _total = 0;
        (_tab == 0 ? _bookings : _reviews).clear();
      }
    });
    try {
      final nextPage = _page + 1;
      final data = _tab == 0
          ? await _service.eligibleBookings(page: nextPage)
          : await _service.myReviews(page: nextPage);
      final items = (data['items'] as List? ?? const [])
          .map((item) => Map<String, dynamic>.from(item as Map))
          .toList();
      if (!mounted) return;
      setState(() {
        (_tab == 0 ? _bookings : _reviews).addAll(items);
        _page = nextPage;
        _total = (data['total'] as num?)?.toInt() ?? 0;
      });
    } catch (error) {
      if (mounted) setState(() => _error = _message(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _switchTab(int tab) async {
    if (tab == _tab || _loading) return;
    setState(() => _tab = tab);
    await _load(reset: true);
  }

  Future<void> _edit(
    Map<String, dynamic> item, {
    required bool existing,
  }) async {
    final reviewId = existing
        ? (item['id'] ?? item['reviewId'])?.toString()
        : null;
    Map<String, dynamic>? review;
    if (reviewId != null && reviewId.isNotEmpty) {
      try {
        review = existing && item['rating'] != null
            ? item
            : await _service.review(reviewId);
      } catch (error) {
        _notice(_message(error));
        return;
      }
    }
    if (!mounted) return;
    final draft = await showDialog<({int rating, String? comment})>(
      context: context,
      builder: (_) => _ReviewDialog(review: review),
    );
    if (draft == null) return;
    try {
      if (reviewId != null && reviewId.isNotEmpty) {
        await _service.update(
          reviewId,
          rating: draft.rating,
          comment: draft.comment,
        );
      } else {
        await _service.create(
          bookingRecordId: item['bookingRecordId'].toString(),
          rating: draft.rating,
          comment: draft.comment,
        );
      }
      _notice('Đã lưu đánh giá.');
      await _load(reset: true);
    } catch (error) {
      _notice(_message(error));
    }
  }

  Future<void> _delete(Map<String, dynamic> review) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xóa đánh giá?'),
        content: const Text('Điểm trung bình của Caregiver sẽ được tính lại.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await _service.delete(review['id'].toString());
      _notice('Đã xóa đánh giá.');
      await _load(reset: true);
    } catch (error) {
      _notice(_message(error));
    }
  }

  void _notice(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  String _message(Object error) => error is ApiException
      ? error.message
      : 'Không thể tải dữ liệu. Vui lòng thử lại.';

  String _date(dynamic value) {
    final date = DateTime.tryParse(value?.toString() ?? '');
    if (date == null) return '—';
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    final items = _tab == 0 ? _bookings : _reviews;
    return Scaffold(
      backgroundColor: CareNestColors.mist,
      body: SafeArea(
        child: Column(
          children: [
            CareNestSiteHeader(
              onBack: () => Navigator.of(context).maybePop(),
              trailing: const CareNestSessionAccountTrigger(),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => _load(reset: true),
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    SliverToBoxAdapter(
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1120),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(20, 34, 20, 52),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildIntro(),
                                const SizedBox(height: 24),
                                _buildTabs(),
                                const SizedBox(height: 22),
                                if (_error != null)
                                  _buildMessage(
                                    Icons.error_outline_rounded,
                                    'Không tải được đánh giá',
                                    _error!,
                                    retry: true,
                                  ),
                                if (!_loading &&
                                    _error == null &&
                                    items.isEmpty)
                                  _buildMessage(
                                    _tab == 0
                                        ? Icons.handshake_outlined
                                        : Icons.star_border_rounded,
                                    _tab == 0
                                        ? 'Chưa có hợp đồng hoàn tất'
                                        : 'Bạn chưa gửi đánh giá nào',
                                    _tab == 0
                                        ? 'Các hợp đồng đủ điều kiện đánh giá sẽ xuất hiện ở đây.'
                                        : 'Đánh giá của bạn sẽ xuất hiện sau khi gửi cho người chăm sóc.',
                                  ),
                                for (final item in items)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 14),
                                    child: _buildReviewCard(item),
                                  ),
                                if (_loading)
                                  const Padding(
                                    padding: EdgeInsets.symmetric(vertical: 60),
                                    child: Center(
                                      child: CircularProgressIndicator(),
                                    ),
                                  ),
                                if (!_loading && items.length < _total)
                                  Center(
                                    child: OutlinedButton.icon(
                                      onPressed: () => _load(reset: false),
                                      icon: const Icon(
                                        Icons.expand_more_rounded,
                                      ),
                                      label: const Text('Xem thêm'),
                                    ),
                                  ),
                              ],
                            ),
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
  }

  Widget _buildIntro() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: CareNestColors.forest.withValues(alpha: .1),
          borderRadius: BorderRadius.circular(999),
        ),
        child: const Text(
          'DÀNH CHO GIA ĐÌNH',
          style: TextStyle(
            color: CareNestColors.forest,
            fontSize: 11,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      const SizedBox(height: 12),
      const Text(
        'Đánh giá của tôi',
        style: TextStyle(
          color: CareNestColors.ink,
          fontSize: 32,
          fontWeight: FontWeight.w800,
        ),
      ),
      const SizedBox(height: 7),
      const Text(
        'Chia sẻ trải nghiệm chăm sóc sau khi hợp đồng hoàn tất.',
        style: TextStyle(color: CareNestColors.muted, fontSize: 15),
      ),
    ],
  );

  Widget _buildTabs() => Container(
    padding: const EdgeInsets.all(6),
    decoration: _panelDecoration(),
    child: Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        _tabButton(0, 'Hợp đồng hoàn tất', Icons.handshake_outlined),
        _tabButton(1, 'Đã đánh giá', Icons.star_outline_rounded),
      ],
    ),
  );

  Widget _tabButton(int value, String label, IconData icon) => TextButton.icon(
    onPressed: _loading ? null : () => _switchTab(value),
    icon: Icon(icon, size: 19),
    label: Text(label),
    style: TextButton.styleFrom(
      foregroundColor: _tab == value ? Colors.white : CareNestColors.forestDark,
      backgroundColor: _tab == value
          ? CareNestColors.forest
          : Colors.transparent,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
  );

  Widget _buildReviewCard(Map<String, dynamic> item) {
    final completed = _tab == 0;
    final reviewed = completed && item['hasReview'] == true;
    final rating = (item['rating'] as num?)?.toInt() ?? 0;
    final comment = item['comment']?.toString().trim() ?? '';
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: _panelDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 14,
            runSpacing: 10,
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: CareNestColors.forest.withValues(alpha: .1),
                child: const Icon(
                  Icons.person_outline_rounded,
                  color: CareNestColors.forest,
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item['caregiverName']?.toString() ?? 'Người chăm sóc',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: CareNestColors.ink,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    completed
                        ? 'Hợp đồng ${_date(item['startDate'])} – ${_date(item['endDate'])}'
                        : 'Đánh giá ngày ${_date(item['createdAt'])}',
                    style: const TextStyle(
                      color: CareNestColors.muted,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
              if (reviewed)
                _badge('Đã đánh giá hợp đồng này')
              else if (completed)
                _badge('Có thể đánh giá'),
            ],
          ),
          if (!completed) ...[
            const SizedBox(height: 16),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 1; i <= 5; i++)
                  Icon(
                    Icons.star_rounded,
                    size: 21,
                    color: i <= rating
                        ? const Color(0xFFF4A44D)
                        : CareNestColors.border,
                  ),
              ],
            ),
            if (comment.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                comment,
                style: const TextStyle(color: CareNestColors.ink, height: 1.5),
              ),
            ],
          ],
          const SizedBox(height: 16),
          const Divider(color: CareNestColors.border, height: 1),
          const SizedBox(height: 14),
          if (completed)
            reviewed
                ? TextButton.icon(
                    onPressed: () => _switchTab(1),
                    icon: const Icon(Icons.rate_review_outlined),
                    label: const Text('Xem đánh giá'),
                  )
                : FilledButton.icon(
                    onPressed: () => _edit(item, existing: false),
                    icon: const Icon(Icons.star_outline_rounded),
                    label: const Text('Viết đánh giá'),
                  )
          else
            Wrap(
              spacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: () => _edit(item, existing: true),
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Sửa đánh giá'),
                ),
                TextButton.icon(
                  onPressed: () => _delete(item),
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Xóa'),
                  style: TextButton.styleFrom(
                    foregroundColor: CareNestColors.danger,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _badge(String label) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
    decoration: BoxDecoration(
      color: CareNestColors.forest.withValues(alpha: .08),
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(
      label,
      style: const TextStyle(
        color: CareNestColors.forest,
        fontSize: 12,
        fontWeight: FontWeight.w700,
      ),
    ),
  );

  Widget _buildMessage(
    IconData icon,
    String title,
    String detail, {
    bool retry = false,
  }) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 52),
    decoration: _panelDecoration(),
    child: Column(
      children: [
        Icon(icon, size: 36, color: CareNestColors.forest),
        const SizedBox(height: 12),
        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: CareNestColors.ink,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          detail,
          textAlign: TextAlign.center,
          style: const TextStyle(color: CareNestColors.muted),
        ),
        if (retry) ...[
          const SizedBox(height: 14),
          OutlinedButton(
            onPressed: () => _load(reset: false),
            child: const Text('Thử lại'),
          ),
        ],
      ],
    ),
  );

  BoxDecoration _panelDecoration() => BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(20),
    border: Border.all(color: CareNestColors.border),
    boxShadow: [
      BoxShadow(
        color: CareNestColors.ink.withValues(alpha: .035),
        blurRadius: 24,
        offset: const Offset(0, 12),
      ),
    ],
  );
}

class _ReviewDialog extends StatefulWidget {
  const _ReviewDialog({this.review});
  final Map<String, dynamic>? review;

  @override
  State<_ReviewDialog> createState() => _ReviewDialogState();
}

class _ReviewDialogState extends State<_ReviewDialog> {
  late int _rating = (widget.review?['rating'] as num?)?.toInt() ?? 0;
  late final TextEditingController _comment = TextEditingController(
    text: widget.review?['comment']?.toString() ?? '',
  );

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    backgroundColor: Colors.white,
    scrollable: true,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
    title: Text(
      widget.review == null ? 'Đánh giá người chăm sóc' : 'Sửa đánh giá',
      style: const TextStyle(
        color: CareNestColors.ink,
        fontWeight: FontWeight.w800,
      ),
    ),
    content: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Bạn cảm thấy trải nghiệm chăm sóc thế nào?',
            textAlign: TextAlign.center,
            style: TextStyle(color: CareNestColors.muted),
          ),
          Row(
            children: [
              for (var i = 1; i <= 5; i++)
                Expanded(
                  child: IconButton(
                    tooltip: '$i sao',
                    constraints: const BoxConstraints(minHeight: 40),
                    padding: EdgeInsets.zero,
                    onPressed: () => setState(() => _rating = i),
                    icon: Icon(
                      Icons.star_rounded,
                      color: i <= _rating ? Colors.amber : Colors.black26,
                    ),
                  ),
                ),
            ],
          ),
          TextField(
            controller: _comment,
            minLines: 3,
            maxLines: 5,
            maxLength: 2000,
            decoration: const InputDecoration(
              labelText: 'Nhận xét (không bắt buộc)',
              hintText: 'Chia sẻ trải nghiệm của gia đình...',
              border: OutlineInputBorder(),
            ),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Hủy'),
      ),
      FilledButton(
        onPressed: _rating == 0
            ? null
            : () => Navigator.pop(context, (
                rating: _rating,
                comment: _comment.text.trim().isEmpty
                    ? null
                    : _comment.text.trim(),
              )),
        child: const Text('Lưu đánh giá'),
      ),
    ],
  );
}
