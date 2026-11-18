import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/carenest_account_trigger.dart';
import '../../../shared/widgets/site_chrome.dart';
import '../../auth/models/authenticated_user.dart';
import '../data/verification_service.dart';
import 'verification_components.dart';
import 'verification_editor.dart';
import 'verification_formatting.dart';

class VerificationRequestsScreen extends StatefulWidget {
  const VerificationRequestsScreen({
    super.key,
    required this.user,
    this.service,
    this.initialRequestId,
  });
  final AuthenticatedUser user;
  final VerificationService? service;
  final String? initialRequestId;

  @override
  State<VerificationRequestsScreen> createState() =>
      _VerificationRequestsScreenState();
}

class _VerificationRequestsScreenState
    extends State<VerificationRequestsScreen> {
  late final service = widget.service ?? VerificationService();
  int page = 1;
  int? status;
  late Future<Map<String, dynamic>> result;

  @override
  void initState() {
    super.initState();
    reload();
    if (widget.initialRequestId?.isNotEmpty == true) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) open(request: {'id': widget.initialRequestId});
      });
    }
  }

  void reload() {
    result = widget.user.hasRole('caregiver')
        ? service.page(page, status)
        : Future.value({});
  }

  Future<void> open({Map<String, dynamic>? request}) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => VerificationEditor(
          user: widget.user,
          service: service,
          requestId: request?['id'] as String?,
        ),
      ),
    );
    if (mounted) setState(reload);
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.user.hasRole('caregiver')) {
      return const Scaffold(
        body: Center(child: Text('Bạn không có quyền truy cập Verification.')),
      );
    }
    return CareNestSiteFrame(
      backgroundColor: CareNestColors.mist,
      trailing: CareNestAccountTrigger(user: widget.user),
      onBack: () => Navigator.of(context).maybePop(),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 720;
          final condensed = constraints.maxHeight < 720;
          return SingleChildScrollView(
            child: Column(
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    compact ? 16 : 40,
                    compact ? 24 : (condensed ? 16 : 40),
                    compact ? 16 : 40,
                    48,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1200),
                      child: FutureBuilder<Map<String, dynamic>>(
                        future: result,
                        builder: (context, snapshot) {
                          final ready =
                              snapshot.connectionState == ConnectionState.done;
                          final data = ready && !snapshot.hasError
                              ? snapshot.data
                              : null;
                          final items = (data?['items'] as List? ?? [])
                              .cast<Map<String, dynamic>>();
                          final total = data?['totalCount'] as int?;
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _header(total),
                              const SizedBox(height: 26),
                              _filters(),
                              const SizedBox(height: 20),
                              VerificationSurface(
                                child: !ready
                                    ? const Padding(
                                        padding: EdgeInsets.all(52),
                                        child: Center(
                                          child: CircularProgressIndicator(),
                                        ),
                                      )
                                    : snapshot.hasError
                                    ? _error(snapshot.error!)
                                    : _results(items, total ?? 0),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                ),
                const CareNestSiteFooter(),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _header(int? total) => LayoutBuilder(
    builder: (context, constraints) {
      final actions = Wrap(
        spacing: 12,
        runSpacing: 12,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          if (total != null)
            VerificationPill(
              label: 'Tổng cộng $total',
              background: CareNestColors.forest.withValues(alpha: .09),
            ),
          FilledButton.icon(
            key: const ValueKey('verification-new-request'),
            style: FilledButton.styleFrom(
              backgroundColor: CareNestColors.forest,
              foregroundColor: Colors.white,
              minimumSize: const Size(150, 48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              textStyle: Theme.of(context).textTheme.labelLarge
                  ?.copyWith(fontSize: 13, fontWeight: FontWeight.w700),
            ),
            onPressed: () => open(),
            icon: const Icon(Icons.note_add_outlined, size: 18),
            label: const Text('Yêu cầu mới'),
          ),
        ],
      );
      final title = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .6),
              border: Border.all(
                color: CareNestColors.forest.withValues(alpha: .3),
              ),
              borderRadius: BorderRadius.circular(30),
            ),
            child: const Text(
              'LỊCH SỬ XÁC MINH',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 1,
                color: CareNestColors.forest,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text.rich(
            const TextSpan(
              text: 'Các ',
              children: [
                TextSpan(
                  text: 'yêu cầu xác minh',
                  style: TextStyle(color: CareNestColors.forest),
                ),
                TextSpan(text: ' của tôi'),
              ],
            ),
            style: TextStyle(
              fontSize: constraints.maxWidth < 600 ? 23 : 26,
              fontWeight: FontWeight.w700,
              color: CareNestColors.ink,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Theo dõi mọi lượt gửi, trạng thái đánh giá và phản hồi của kiểm duyệt viên tại một nơi.',
            style: TextStyle(
              fontSize: 13,
              color: CareNestColors.muted,
              height: 1.6,
            ),
          ),
        ],
      );
      if (constraints.maxWidth < 960) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [title, const SizedBox(height: 20), actions],
        );
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(child: title),
          const SizedBox(width: 28),
          actions,
        ],
      );
    },
  );

  Widget _filters() => VerificationSurface(
    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
    child: Row(
      children: [
        Flexible(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 240),
            child: InputDecorator(
              decoration: InputDecoration(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 2,
                ),
                fillColor: Colors.white,
                filled: true,
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: CareNestColors.border),
                ),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<int>(
                  value: status ?? -1,
                  isExpanded: true,
                  borderRadius: BorderRadius.circular(14),
                  dropdownColor: Colors.white,
                  icon: const Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 21,
                    color: CareNestColors.forest,
                  ),
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: CareNestColors.muted,
                  ),
                  items: [
                    const DropdownMenuItem(
                      value: -1,
                      child: Text('Tất cả trạng thái'),
                    ),
                    ...verificationStatuses.entries.map(
                      (entry) => DropdownMenuItem(
                        value: entry.key,
                        child: Text(entry.value),
                      ),
                    ),
                  ],
                  onChanged: (value) => setState(() {
                    status = value == -1 ? null : value;
                    page = 1;
                    reload();
                  }),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        IconButton(
          onPressed: () => setState(reload),
          tooltip: 'Tải lại',
          color: CareNestColors.forest,
          iconSize: 20,
          icon: const Icon(Icons.refresh_rounded),
        ),
      ],
    ),
  );

  Widget _results(List<Map<String, dynamic>> items, int total) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
        child: Text.rich(
          TextSpan(
            text: 'Đang hiển thị ',
            children: [
              TextSpan(
                text: '${items.length}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const TextSpan(text: ' trong tổng số '),
              TextSpan(
                text: '$total',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const TextSpan(text: ' yêu cầu'),
            ],
          ),
          style: const TextStyle(fontSize: 12, color: CareNestColors.muted),
        ),
      ),
      if (items.isEmpty)
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 24, vertical: 44),
          child: Column(
            children: [
              Icon(
                Icons.folder_open_outlined,
                size: 38,
                color: CareNestColors.leaf,
              ),
              SizedBox(height: 14),
              Text(
                'Chưa có yêu cầu xác minh phù hợp.',
                textAlign: TextAlign.center,
                style: TextStyle(color: CareNestColors.muted),
              ),
            ],
          ),
        )
      else
        _RequestTable(
          items: items,
          page: page,
          onOpen: (item) => open(request: item),
        ),
      Container(height: 1, color: CareNestColors.border.withValues(alpha: .5)),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
        child: Row(
          children: [
            Expanded(
              child: Text(
                'Trang $page / ${math.max(1, (total + 9) ~/ 10)}',
                style: const TextStyle(
                  fontSize: 12,
                  color: CareNestColors.muted,
                ),
              ),
            ),
            _pageButton(
              Icons.chevron_left,
              page > 1
                  ? () => setState(() {
                      page--;
                      reload();
                    })
                  : null,
              'Trang trước',
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Container(
                constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  color: CareNestColors.forest,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Text(
                  '$page',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            _pageButton(
              Icons.chevron_right,
              page * 10 < total
                  ? () => setState(() {
                      page++;
                      reload();
                    })
                  : null,
              'Trang sau',
            ),
          ],
        ),
      ),
    ],
  );

  Widget _pageButton(IconData icon, VoidCallback? onPressed, String tooltip) =>
      IconButton(
        onPressed: onPressed,
        tooltip: tooltip,
        icon: Icon(icon, size: 19),
        style: IconButton.styleFrom(
          foregroundColor: CareNestColors.forest,
          disabledForegroundColor: CareNestColors.border,
          minimumSize: const Size(34, 34),
          padding: EdgeInsets.zero,
          side: BorderSide(color: CareNestColors.border.withValues(alpha: .6)),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
        ),
      );

  Widget _error(Object error) => Padding(
    padding: const EdgeInsets.all(36),
    child: Column(
      children: [
        const Icon(
          Icons.cloud_off_outlined,
          size: 32,
          color: CareNestColors.muted,
        ),
        const SizedBox(height: 14),
        Text('$error', textAlign: TextAlign.center),
        const SizedBox(height: 16),
        OutlinedButton(
          onPressed: () => setState(reload),
          child: const Text('Thử lại'),
        ),
      ],
    ),
  );
}

class _RequestTable extends StatelessWidget {
  const _RequestTable({
    required this.items,
    required this.page,
    required this.onOpen,
  });
  final List<Map<String, dynamic>> items;
  final int page;
  final ValueChanged<Map<String, dynamic>> onOpen;

  Widget _cell(Widget child, {bool centered = false}) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 15),
    child: Align(
      alignment: centered ? Alignment.center : Alignment.centerLeft,
      child: child,
    ),
  );

  Widget _text(String text) => Text(
    text,
    maxLines: 2,
    overflow: TextOverflow.ellipsis,
    style: const TextStyle(fontSize: 12, color: CareNestColors.ink),
  );

  Widget _date(dynamic value) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _text(verificationDate(value)),
      if (verificationTime(value).isNotEmpty) ...[
        const SizedBox(height: 3),
        Text(
          verificationTime(value),
          style: const TextStyle(fontSize: 10.5, color: CareNestColors.muted),
        ),
      ],
    ],
  );

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SizedBox(
          width: math.max(1080, constraints.maxWidth),
          child: Table(
            defaultVerticalAlignment: TableCellVerticalAlignment.middle,
            columnWidths: const {
              0: FixedColumnWidth(48),
              1: FixedColumnWidth(124),
              2: FixedColumnWidth(166),
              3: FixedColumnWidth(88),
              4: FixedColumnWidth(112),
              5: FlexColumnWidth(1.1),
              6: FixedColumnWidth(130),
              7: FlexColumnWidth(),
              8: FixedColumnWidth(84),
            },
            border: TableBorder(
              horizontalInside: BorderSide(
                color: CareNestColors.border.withValues(alpha: .4),
              ),
            ),
            children: [
              TableRow(
                decoration: const BoxDecoration(color: CareNestColors.mist),
                children: [
                  for (final label in [
                    '#',
                    'NGÀY NỘP / TẠO',
                    'LOẠI HỒ SƠ',
                    'NGÀY CẤP',
                    'TRẠNG THÁI',
                    'NGƯỜI DUYỆT',
                    'NGÀY DUYỆT',
                    'PHẢN HỒI',
                    'THAO TÁC',
                  ])
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 13,
                      ),
                      child: Text(
                        label,
                        textAlign: label == '#' || label == 'THAO TÁC'
                            ? TextAlign.center
                            : TextAlign.start,
                        style: const TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: .5,
                          color: CareNestColors.muted,
                        ),
                      ),
                    ),
                ],
              ),
              for (var i = 0; i < items.length; i++)
                TableRow(
                  children: [
                    _cell(_text('${(page - 1) * 10 + i + 1}'), centered: true),
                    _cell(
                      items[i]['status'] == 0
                          ? _text('Chưa gửi')
                          : _date(items[i]['createdAt']),
                    ),
                    _cell(
                      VerificationPill(
                        label:
                            verificationTypes[items[i]['requestType']] ??
                            'Không rõ',
                        background: CareNestColors.cream,
                        foreground: CareNestColors.forestDark,
                      ),
                    ),
                    _cell(
                      const Tooltip(
                        message: 'Ngày cấp chưa được cung cấp trong hồ sơ này.',
                        child: Text(
                          '—',
                          style: TextStyle(
                            color: CareNestColors.muted,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                    _cell(statusBadge(items[i]['status'])),
                    _cell(_text(items[i]['reviewerName'] as String? ?? '—')),
                    _cell(_date(items[i]['reviewedAt'])),
                    _cell(
                      Tooltip(
                        message:
                            items[i]['rejectionReason'] as String? ??
                            'Chưa có phản hồi',
                        child: _text(
                          items[i]['rejectionReason'] as String? ?? '—',
                        ),
                      ),
                    ),
                    _cell(
                      IconButton(
                        onPressed: () => onOpen(items[i]),
                        tooltip: 'Xem chi tiết',
                        style: IconButton.styleFrom(
                          backgroundColor: CareNestColors.mist,
                          foregroundColor: CareNestColors.forest,
                          side: BorderSide(
                            color: CareNestColors.forest.withValues(alpha: .22),
                          ),
                          minimumSize: const Size(36, 36),
                        ),
                        icon: const Icon(Icons.visibility_outlined, size: 18),
                      ),
                      centered: true,
                    ),
                  ],
                ),
            ],
          ),
        ),
      );
    },
  );
}
