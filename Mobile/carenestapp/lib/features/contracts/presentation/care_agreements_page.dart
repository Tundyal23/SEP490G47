import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/carenest_account_trigger.dart';
import '../../../shared/widgets/site_chrome.dart';
import '../../auth/models/authenticated_user.dart';
import '../data/care_agreement_document_exporter.dart';
import '../data/care_agreement_service.dart';
import '../models/care_agreement_models.dart';
import '../../reviews/data/review_service.dart';

class CareAgreementsPage extends StatefulWidget {
  const CareAgreementsPage({
    super.key,
    required this.user,
    this.service,
    this.reviewService,
    this.initialBookingId,
  });

  final AuthenticatedUser user;
  final CareAgreementService? service;
  final ReviewService? reviewService;
  final String? initialBookingId;

  @override
  State<CareAgreementsPage> createState() => _CareAgreementsPageState();
}

class _CareAgreementsPageState extends State<CareAgreementsPage> {
  late final CareAgreementService _service =
      widget.service ?? CareAgreementService();
  final _searchController = TextEditingController();
  late final ReviewService _reviewService =
      widget.reviewService ?? ReviewService();
  CareAgreementPageResult? _result;
  int? _status;
  String? _error;
  var _loading = true;
  var _submittingReview = false;
  bool _initialBookingOpened = false;

  bool get _isFamily => widget.user.hasRole('family');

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

  Future<void> _load({int page = 1}) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await _service.list(
        isFamily: _isFamily,
        status: _status,
        search: _searchController.text,
        page: page,
      );
      if (!mounted) return;
      setState(() => _result = result);
      if (!_initialBookingOpened && widget.initialBookingId != null) {
        _initialBookingOpened = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _openInitialBooking(result);
        });
      }
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openInitialBooking(CareAgreementPageResult firstPage) async {
    final bookingId = widget.initialBookingId;
    if (bookingId == null) return;
    var items = firstPage.items;
    if (!items.any((item) => item.bookingId == bookingId)) {
      try {
        var page = 1;
        var totalPages = 1;
        do {
          final result = await _service.list(
            isFamily: _isFamily,
            page: page,
            pageSize: 100,
          );
          items = result.items;
          totalPages = result.totalPages;
          if (items.any((item) => item.bookingId == bookingId)) break;
          page++;
        } while (page <= totalPages && mounted);
      } on ApiException catch (error) {
        if (mounted) _showLinkError(error.message);
        return;
      }
    }
    if (!mounted) return;
    for (final item in items) {
      if (item.bookingId == bookingId) {
        await _openDetail(item);
        return;
      }
    }
    _showLinkError('Không tìm thấy hợp đồng của lịch chăm sóc này.');
  }

  void _showLinkError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: CareNestColors.danger),
    );
  }

  Future<void> _openDetail(CareAgreementSummary item) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => CareAgreementDetailPage(
          user: widget.user,
          contractId: item.id,
          service: _service,
          reviewService: _reviewService,
        ),
      ),
    );
    if (changed == true && mounted) await _load(page: _result?.page ?? 1);
  }

  Future<void> _sendReview(CareAgreementSummary item) async {
    if (_submittingReview) return;
    final draft = await showDialog<({int rating, String? comment})>(
      context: context,
      builder: (_) =>
          _CareAgreementReviewDialog(caregiverName: item.counterparty.fullName),
    );
    if (draft == null || !mounted) return;
    setState(() => _submittingReview = true);
    try {
      await _reviewService.create(
        bookingRecordId: item.bookingId,
        rating: draft.rating,
        comment: draft.comment,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã gửi đánh giá người chăm sóc.')),
      );
      await _load(page: _result?.page ?? 1);
    } on ApiException catch (error) {
      if (mounted) _showLinkError(error.message);
    } finally {
      if (mounted) setState(() => _submittingReview = false);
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
                  const CareNestSiteFooterSliver(),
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
        _Intro(isFamily: _isFamily),
        const SizedBox(height: 22),
        _FilterBar(
          controller: _searchController,
          status: _status,
          loading: _loading,
          onSearch: _load,
          onStatusChanged: (value) async {
            setState(() => _status = value);
            await _load();
          },
        ),
        const SizedBox(height: 20),
        if (_loading && result == null)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 100),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_error != null && result == null)
          _ErrorState(message: _error!, onRetry: _load)
        else ...[
          _Summary(total: result!.total, loading: _loading),
          const SizedBox(height: 14),
          if (result.items.isEmpty)
            _EmptyState(isFamily: _isFamily)
          else
            ...result.items.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _AgreementCard(
                  item: item,
                  isFamily: _isFamily,
                  onTap: () => _openDetail(item),
                  onReview: item.canReviewCaregiver && !_submittingReview
                      ? () => _sendReview(item)
                      : null,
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

class CareAgreementDetailPage extends StatefulWidget {
  const CareAgreementDetailPage({
    super.key,
    required this.user,
    required this.contractId,
    this.service,
    this.reviewService,
  });

  final AuthenticatedUser user;
  final String contractId;
  final CareAgreementService? service;
  final ReviewService? reviewService;

  @override
  State<CareAgreementDetailPage> createState() =>
      _CareAgreementDetailPageState();
}

class _CareAgreementDetailPageState extends State<CareAgreementDetailPage> {
  late final CareAgreementService _service =
      widget.service ?? CareAgreementService();
  late final ReviewService _reviewService =
      widget.reviewService ?? ReviewService();
  CareAgreementDetail? _agreement;
  String? _error;
  var _loading = true;
  var _busy = false;
  var _changed = false;

  bool get _isFamily => widget.user.hasRole('family');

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
      final detail = await _service.detail(
        isFamily: _isFamily,
        contractId: widget.contractId,
      );
      if (mounted) setState(() => _agreement = detail);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _sign() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xác nhận ký hợp đồng?'),
        content: const Text(
          'Sau khi xác nhận, hệ thống sẽ ghi nhận chữ ký điện tử của bạn cho hợp đồng này.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Quay lại'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Xác nhận ký'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _busy = true);
    try {
      await _service.sign(widget.contractId);
      if (!mounted) return;
      setState(() => _changed = true);
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã ghi nhận chữ ký của bạn.')),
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
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _download() async {
    setState(() => _busy = true);
    try {
      final document = await _service.download(widget.contractId);
      final saved = await saveCareAgreementDocument(
        bytes: document.bytes,
        filename: document.filename,
        mimeType: document.mimeType,
      );
      if (!mounted || !saved) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Đã tải hợp đồng PDF.')));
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
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _sendReview(CareAgreementDetail agreement) async {
    final draft = await showDialog<({int rating, String? comment})>(
      context: context,
      builder: (_) => _CareAgreementReviewDialog(
        caregiverName: agreement.caregiver.fullName,
      ),
    );
    if (draft == null || !mounted) return;
    setState(() => _busy = true);
    try {
      await _reviewService.create(
        bookingRecordId: agreement.bookingId,
        rating: draft.rating,
        comment: draft.comment,
      );
      if (!mounted) return;
      setState(() => _changed = true);
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã gửi đánh giá người chăm sóc.')),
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
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: CareNestColors.mist,
    body: SafeArea(
      child: Column(
        children: [
          CareNestSiteHeader(
            onBack: () => Navigator.of(context).pop(_changed),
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
                        constraints: const BoxConstraints(maxWidth: 1040),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 30, 20, 48),
                          child: _buildBody(),
                        ),
                      ),
                    ),
                  ),
                  const CareNestSiteFooterSliver(),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _buildBody() {
    if (_loading && _agreement == null) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 140),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_error != null && _agreement == null) {
      return _ErrorState(message: _error!, onRetry: _load);
    }
    final agreement = _agreement!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'HỢP ĐỒNG CHĂM SÓC',
                    style: TextStyle(
                      color: CareNestColors.forest,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    agreement.careRequestTitle,
                    style: const TextStyle(
                      fontSize: 29,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    'Xem điều khoản và tiến trình ký hợp đồng của hai bên.',
                    style: const TextStyle(color: CareNestColors.muted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            _StatusChip(status: agreement.status, label: agreement.statusLabel),
          ],
        ),
        const SizedBox(height: 22),
        _AgreementOverview(agreement: agreement),
        const SizedBox(height: 14),
        _SigningProgress(agreement: agreement),
        const SizedBox(height: 14),
        if (agreement.scheduleSlots.isNotEmpty) ...[
          _SchedulePanel(slots: agreement.scheduleSlots),
          const SizedBox(height: 14),
        ],
        if (agreement.contractContent.isNotEmpty) ...[
          _ContentPanel(content: agreement.contractContent),
          const SizedBox(height: 18),
        ],
        LayoutBuilder(
          builder: (context, constraints) {
            final vertical = constraints.maxWidth < 540;
            final signButton = agreement.canCurrentUserSign
                ? FilledButton.icon(
                    onPressed: _busy ? null : _sign,
                    icon: _busy
                        ? const SizedBox(
                            width: 17,
                            height: 17,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.draw_outlined),
                    label: const Text('Ký hợp đồng'),
                  )
                : const SizedBox.shrink();
            final downloadButton = agreement.canDownloadPdf
                ? OutlinedButton.icon(
                    onPressed: _busy ? null : _download,
                    icon: const Icon(Icons.download_outlined),
                    label: const Text('Tải PDF'),
                  )
                : const SizedBox.shrink();
            final reviewButton = agreement.canReviewCaregiver && _isFamily
                ? FilledButton.icon(
                    onPressed: _busy ? null : () => _sendReview(agreement),
                    icon: const Icon(Icons.star_outline_rounded),
                    label: const Text('Gửi đánh giá người chăm sóc'),
                  )
                : const SizedBox.shrink();
            if (vertical) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (agreement.canCurrentUserSign) signButton,
                  if (agreement.canCurrentUserSign && agreement.canDownloadPdf)
                    const SizedBox(height: 10),
                  if (agreement.canDownloadPdf) downloadButton,
                  if (agreement.canReviewCaregiver && _isFamily) ...[
                    const SizedBox(height: 10),
                    reviewButton,
                  ],
                  if (agreement.reviewId != null && _isFamily)
                    const Text('Đã đánh giá người chăm sóc.'),
                ],
              );
            }
            return Row(
              children: [
                signButton,
                if (agreement.canCurrentUserSign && agreement.canDownloadPdf)
                  const SizedBox(width: 12),
                downloadButton,
                if (agreement.canReviewCaregiver && _isFamily) ...[
                  const SizedBox(width: 12),
                  reviewButton,
                ],
                if (agreement.reviewId != null && _isFamily)
                  const Text('Đã đánh giá người chăm sóc.'),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _CareAgreementReviewDialog extends StatefulWidget {
  const _CareAgreementReviewDialog({required this.caregiverName});

  final String caregiverName;

  @override
  State<_CareAgreementReviewDialog> createState() =>
      _CareAgreementReviewDialogState();
}

class _CareAgreementReviewDialogState
    extends State<_CareAgreementReviewDialog> {
  final _comment = TextEditingController();
  var _rating = 0;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text('Đánh giá ${widget.caregiverName}'),
    content: SizedBox(
      width: 420,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Chọn từ 1 đến 5 sao cho trải nghiệm chăm sóc.'),
          const SizedBox(height: 12),
          Row(
            children: [
              for (var star = 1; star <= 5; star++)
                Expanded(
                  child: IconButton(
                    tooltip: '$star sao',
                    onPressed: () => setState(() => _rating = star),
                    icon: Icon(
                      Icons.star_rounded,
                      color: star <= _rating ? Colors.amber : Colors.black26,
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
        child: const Text('Gửi đánh giá'),
      ),
    ],
  );
}

class _Intro extends StatelessWidget {
  const _Intro({required this.isFamily});
  final bool isFamily;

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
        child: Text(
          isFamily ? 'DÀNH CHO GIA ĐÌNH' : 'DÀNH CHO NGƯỜI CHĂM SÓC',
          style: const TextStyle(
            color: CareNestColors.forest,
            fontSize: 11,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      const SizedBox(height: 13),
      const Text(
        'Quản lý hợp đồng',
        style: TextStyle(fontSize: 32, fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 7),
      Text(
        isFamily
            ? 'Theo dõi thỏa thuận chăm sóc với từng người chăm sóc.'
            : 'Theo dõi thỏa thuận chăm sóc với từng gia đình.',
        style: const TextStyle(color: CareNestColors.muted, fontSize: 15),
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
          decoration: const InputDecoration(
            hintText: 'Tìm công việc hoặc đối tác...',
            prefixIcon: Icon(Icons.search_rounded),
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
            DropdownMenuItem(value: 0, child: Text('Chờ ký')),
            DropdownMenuItem(value: 1, child: Text('Đã ký đầy đủ')),
            DropdownMenuItem(value: 2, child: Text('Đã hủy')),
          ],
          onChanged: loading ? null : onStatusChanged,
        );
        final button = FilledButton.icon(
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
              button,
            ],
          );
        }
        return Row(
          children: [
            Expanded(flex: 5, child: search),
            const SizedBox(width: 12),
            SizedBox(width: 250, child: filter),
            const SizedBox(width: 12),
            button,
          ],
        );
      },
    ),
  );
}

class _Summary extends StatelessWidget {
  const _Summary({required this.total, required this.loading});
  final int total;
  final bool loading;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Text(
        '$total hợp đồng',
        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
      ),
      if (loading) ...[
        const SizedBox(width: 8),
        const SizedBox(
          width: 16,
          height: 16,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      ],
      const Spacer(),
      const Text(
        'Mới nhất trước',
        style: TextStyle(color: CareNestColors.muted, fontSize: 12),
      ),
    ],
  );
}

class _AgreementCard extends StatelessWidget {
  const _AgreementCard({
    required this.item,
    required this.isFamily,
    required this.onTap,
    required this.onReview,
  });
  final CareAgreementSummary item;
  final bool isFamily;
  final VoidCallback onTap;
  final VoidCallback? onReview;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: _panelDecoration(),
        child: LayoutBuilder(
          builder: (context, constraints) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (constraints.maxWidth < 610) ...[
                _CardDetails(item: item, isFamily: isFamily),
                const SizedBox(height: 14),
                _CardState(item: item),
              ] else
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _CardDetails(item: item, isFamily: isFamily),
                    ),
                    _CardState(item: item),
                  ],
                ),
              const SizedBox(height: 15),
              const Divider(height: 1),
              const SizedBox(height: 12),
              Wrap(
                spacing: 18,
                runSpacing: 8,
                children: [
                  _Meta(
                    icon: Icons.calendar_month_outlined,
                    text: _dateRange(item.startDate, item.endDate),
                  ),
                  if (item.agreedRate != null)
                    _Meta(
                      icon: Icons.payments_outlined,
                      text: '${_money(item.agreedRate!)} đ ${item.rateUnit}',
                    ),
                  _Meta(
                    icon: Icons.draw_outlined,
                    text:
                        '${item.signedByFamily ? 'Gia đình đã ký' : 'Gia đình chưa ký'} · ${item.signedByCaregiver ? 'Người chăm sóc đã ký' : 'Người chăm sóc chưa ký'}',
                  ),
                ],
              ),
              if (isFamily &&
                  (item.canReviewCaregiver || item.reviewId != null)) ...[
                const SizedBox(height: 14),
                if (item.reviewId != null)
                  const _Meta(
                    icon: Icons.star_rounded,
                    text: 'Đã đánh giá người chăm sóc',
                  )
                else
                  FilledButton.icon(
                    onPressed: onReview,
                    icon: const Icon(Icons.star_outline_rounded),
                    label: const Text('Gửi đánh giá người chăm sóc'),
                  ),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}

class _CardDetails extends StatelessWidget {
  const _CardDetails({required this.item, required this.isFamily});
  final CareAgreementSummary item;
  final bool isFamily;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        item.careRequestTitle,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 8),
      Row(
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: CareNestColors.mist,
            backgroundImage: item.counterparty.avatarUrl == null
                ? null
                : NetworkImage(item.counterparty.avatarUrl!),
            child: item.counterparty.avatarUrl == null
                ? Text(
                    item.counterparty.fullName.isEmpty
                        ? '?'
                        : item.counterparty.fullName[0].toUpperCase(),
                    style: const TextStyle(
                      color: CareNestColors.forest,
                      fontWeight: FontWeight.w800,
                    ),
                  )
                : null,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '${isFamily ? 'Người chăm sóc' : 'Gia đình'}: ${item.counterparty.fullName}',
              style: const TextStyle(
                color: CareNestColors.muted,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    ],
  );
}

class _CardState extends StatelessWidget {
  const _CardState({required this.item});
  final CareAgreementSummary item;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.end,
    children: [
      _StatusChip(status: item.status, label: item.statusLabel),
      if (item.canCurrentUserSign) ...[
        const SizedBox(height: 9),
        const Text(
          'Cần chữ ký của bạn',
          style: TextStyle(
            color: CareNestColors.peach,
            fontSize: 12,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    ],
  );
}

class _AgreementOverview extends StatelessWidget {
  const _AgreementOverview({required this.agreement});
  final CareAgreementDetail agreement;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(18),
    decoration: _panelDecoration(),
    child: LayoutBuilder(
      builder: (context, constraints) {
        final info = [
          _OverviewValue(
            label: 'Gia đình',
            value: agreement.family.fullName,
            icon: Icons.home_outlined,
          ),
          _OverviewValue(
            label: 'Người chăm sóc',
            value: agreement.caregiver.fullName,
            icon: Icons.volunteer_activism_outlined,
          ),
          _OverviewValue(
            label: 'Thời hạn',
            value: _dateRange(agreement.startDate, agreement.endDate),
            icon: Icons.calendar_month_outlined,
          ),
          _OverviewValue(
            label: 'Mức thỏa thuận',
            value: agreement.agreedRate == null
                ? 'Chưa xác định'
                : '${_money(agreement.agreedRate!)} đ ${agreement.rateUnit}',
            icon: Icons.payments_outlined,
          ),
        ];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Thông tin thỏa thuận',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: info
                  .map(
                    (item) => SizedBox(
                      width: constraints.maxWidth < 560
                          ? constraints.maxWidth
                          : (constraints.maxWidth - 12) / 2,
                      child: item,
                    ),
                  )
                  .toList(),
            ),
          ],
        );
      },
    ),
  );
}

class _OverviewValue extends StatelessWidget {
  const _OverviewValue({
    required this.label,
    required this.value,
    required this.icon,
  });
  final String label;
  final String value;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(
      color: CareNestColors.mist.withValues(alpha: .55),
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
                label.toUpperCase(),
                style: const TextStyle(
                  color: CareNestColors.muted,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(value, style: const TextStyle(fontWeight: FontWeight.w800)),
            ],
          ),
        ),
      ],
    ),
  );
}

class _SigningProgress extends StatelessWidget {
  const _SigningProgress({required this.agreement});
  final CareAgreementDetail agreement;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(18),
    decoration: _panelDecoration(),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Tiến trình ký',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 15),
        _SignatureLine(
          label: 'Gia đình',
          signed: agreement.signedByFamily,
          signedAt: agreement.familySignedAt,
        ),
        const SizedBox(height: 10),
        _SignatureLine(
          label: 'Người chăm sóc',
          signed: agreement.signedByCaregiver,
          signedAt: agreement.caregiverSignedAt,
        ),
      ],
    ),
  );
}

class _SignatureLine extends StatelessWidget {
  const _SignatureLine({
    required this.label,
    required this.signed,
    required this.signedAt,
  });
  final String label;
  final bool signed;
  final DateTime? signedAt;
  @override
  Widget build(BuildContext context) {
    final color = signed ? CareNestColors.forest : CareNestColors.peach;
    return Row(
      children: [
        Icon(
          signed ? Icons.check_circle_rounded : Icons.pending_outlined,
          color: color,
          size: 20,
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        Text(
          signed ? 'Đã ký ${_dateTime(signedAt)}' : 'Chưa ký',
          style: TextStyle(
            color: color,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _SchedulePanel extends StatelessWidget {
  const _SchedulePanel({required this.slots});
  final List<CareAgreementScheduleSlot> slots;
  static const _days = [1, 2, 3, 4, 5, 6, 0];
  static const _dayLabels = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];
  static const _times = ['Sáng', 'Chiều', 'Tối', 'Đêm'];

  @override
  Widget build(BuildContext context) {
    final selected = slots
        .map((slot) => '${slot.dayOfWeek}-${slot.timeSlot}')
        .toSet();
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _panelDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Lịch chăm sóc',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, constraints) {
              final labelWidth = constraints.maxWidth < 430 ? 45.0 : 64.0;
              final dotSize = constraints.maxWidth < 430 ? 25.0 : 30.0;
              return Container(
                padding: const EdgeInsets.fromLTRB(8, 10, 8, 8),
                decoration: BoxDecoration(
                  border: Border.all(color: CareNestColors.border),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        SizedBox(width: labelWidth),
                        ..._dayLabels.map(
                          (label) => Expanded(
                            child: Center(
                              child: Text(
                                label,
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    ...List.generate(
                      _times.length,
                      (time) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Row(
                          children: [
                            SizedBox(
                              width: labelWidth,
                              child: Text(
                                _times[time],
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            ..._days.map((day) {
                              final active = selected.contains('$day-$time');
                              return Expanded(
                                child: Center(
                                  child: Container(
                                    width: dotSize,
                                    height: dotSize,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: active
                                          ? CareNestColors.forest
                                          : Colors.white,
                                      border: Border.all(
                                        color: active
                                            ? CareNestColors.forest
                                            : CareNestColors.border,
                                      ),
                                    ),
                                    child: active
                                        ? const Icon(
                                            Icons.check_rounded,
                                            size: 16,
                                            color: Colors.white,
                                          )
                                        : null,
                                  ),
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ContentPanel extends StatelessWidget {
  const _ContentPanel({required this.content});
  final String content;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(18),
    decoration: _panelDecoration(),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Nội dung hợp đồng',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 12),
        SelectableText(
          content,
          style: const TextStyle(color: CareNestColors.ink, height: 1.55),
        ),
      ],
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
      1 => CareNestColors.forest,
      2 => CareNestColors.danger,
      _ => CareNestColors.peach,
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

class _Meta extends StatelessWidget {
  const _Meta({required this.icon, required this.text});
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 15, color: CareNestColors.muted),
      const SizedBox(width: 5),
      Text(
        text,
        style: const TextStyle(
          color: CareNestColors.muted,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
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
            onPressed: disabled || page <= 1
                ? null
                : () => onPageChanged(page - 1),
            icon: const Icon(Icons.chevron_left_rounded),
          ),
          const SizedBox(width: 8),
          IconButton.outlined(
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
  const _EmptyState({required this.isFamily});
  final bool isFamily;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 60),
    decoration: _panelDecoration(),
    child: Column(
      children: [
        const Icon(
          Icons.description_outlined,
          size: 46,
          color: CareNestColors.muted,
        ),
        const SizedBox(height: 14),
        const Text(
          'Chưa có hợp đồng chăm sóc',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        Text(
          isFamily
              ? 'Hợp đồng sẽ xuất hiện sau khi bạn xác nhận người chăm sóc.'
              : 'Hợp đồng sẽ xuất hiện khi gia đình xác nhận đơn ứng tuyển của bạn.',
          textAlign: TextAlign.center,
          style: const TextStyle(color: CareNestColors.muted),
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
    padding: const EdgeInsets.all(28),
    decoration: _panelDecoration(),
    child: Column(
      children: [
        const Icon(
          Icons.error_outline_rounded,
          size: 42,
          color: CareNestColors.danger,
        ),
        const SizedBox(height: 12),
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(color: CareNestColors.danger),
        ),
        const SizedBox(height: 14),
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
  borderRadius: BorderRadius.circular(18),
  border: Border.all(color: CareNestColors.border),
  boxShadow: [
    BoxShadow(
      color: CareNestColors.ink.withValues(alpha: .035),
      blurRadius: 18,
      offset: const Offset(0, 8),
    ),
  ],
);

String _money(double value) {
  final rounded = value.round();
  final chars = rounded.toString().split('').reversed.toList();
  final buffer = StringBuffer();
  for (var index = 0; index < chars.length; index++) {
    if (index > 0 && index % 3 == 0) buffer.write('.');
    buffer.write(chars[index]);
  }
  return buffer.toString().split('').reversed.join();
}

String _dateRange(DateTime? start, DateTime? end) =>
    '${_date(start)}${end == null ? '' : ' - ${_date(end)}'}';
String _date(DateTime? value) => value == null
    ? 'Chưa xác định'
    : '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}/${value.year}';
String _dateTime(DateTime? value) => value == null
    ? ''
    : '${_date(value)} ${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';
