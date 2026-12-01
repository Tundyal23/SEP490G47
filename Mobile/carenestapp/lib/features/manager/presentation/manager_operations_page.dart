import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../moderator/presentation/widgets/moderator_widgets.dart';

enum ManagerOperationKind { applications, bookings, contracts }

class ManagerOperationsPage extends StatefulWidget {
  const ManagerOperationsPage({super.key, required this.kind});
  final ManagerOperationKind kind;

  @override
  State<ManagerOperationsPage> createState() => _ManagerOperationsPageState();
}

class _ManagerOperationsPageState extends State<ManagerOperationsPage> {
  final _search = TextEditingController();
  List<Map<String, dynamic>> _items = const [];
  int _page = 1;
  int _total = 0;
  String? _filter;
  String? _error;
  bool _loading = true;

  String get _title => switch (widget.kind) {
    ManagerOperationKind.applications => 'Đơn ứng tuyển',
    ManagerOperationKind.bookings => 'Lịch chăm sóc',
    ManagerOperationKind.contracts => 'Hợp đồng',
  };

  String get _path => switch (widget.kind) {
    ManagerOperationKind.applications => '/manager/operations/applications',
    ManagerOperationKind.bookings => '/manager/operations/bookings',
    ManagerOperationKind.contracts => '/manager/contracts',
  };

  List<(String, String?)> get _filters => switch (widget.kind) {
    ManagerOperationKind.applications => const [
      ('Tất cả', null),
      ('Chờ xử lý', '0'),
      ('Đã duyệt', '1'),
      ('Từ chối', '2'),
      ('Đã rút', '3'),
    ],
    ManagerOperationKind.bookings => const [
      ('Tất cả', null),
      ('Chờ xác nhận', 'pending_confirmation'),
      ('Sắp diễn ra', 'upcoming'),
      ('Đang diễn ra', 'active'),
      ('Đã hoàn thành', 'completed'),
      ('Đã từ chối', 'declined'),
    ],
    ManagerOperationKind.contracts => const [
      ('Tất cả', null),
      ('Chờ ký', 'pending_signature'),
      ('Đã ký đủ', 'fully_signed'),
    ],
  };

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant ManagerOperationsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.kind != widget.kind) {
      _search.clear();
      _filter = null;
      _page = 1;
      _items = const [];
      _load();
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
    final query = <String, String>{
      'page': '$_page',
      'pageSize': '20',
      if (_search.text.trim().isNotEmpty) 'search': _search.text.trim(),
      switch (widget.kind) {
        ManagerOperationKind.applications => 'status',
        ManagerOperationKind.bookings => 'lifecycle',
        ManagerOperationKind.contracts => 'signatureState',
      }: ?_filter,
    };
    try {
      final data = await ApiClient.shared.request(
        'GET',
        '$_path?${Uri(queryParameters: query).query}',
      );
      final result = Map<String, dynamic>.from(data as Map);
      if (!mounted) return;
      setState(() {
        _items = (result['items'] as List? ?? const [])
            .whereType<Map>()
            .map((item) => Map<String, dynamic>.from(item))
            .toList();
        _total = result['total'] as int? ?? 0;
      });
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Không thể tải $_title.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Map<String, dynamic> _map(dynamic value) =>
      value is Map ? Map<String, dynamic>.from(value) : const {};

  String _name(Map<String, dynamic> row, String key) =>
      _map(row[key])['fullName']?.toString() ?? 'Chưa có';

  Future<void> _detail(Map<String, dynamic> row) async {
    try {
      final data = await ApiClient.shared.request('GET', '$_path/${row['id']}');
      if (!mounted) return;
      final item = _map(data);
      final request = _map(item['careRequest']);
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => Dialog(
          backgroundColor: const Color(0xFFF3F8F5),
          insetPadding: const EdgeInsets.all(20),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          child: SizedBox(
            width: 860,
            height: MediaQuery.sizeOf(dialogContext).height * .82,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 20, 16, 16),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Chi tiết $_title',
                              style: const TextStyle(
                                fontSize: 23,
                                fontWeight: FontWeight.w700,
                                color: CareNestColors.forest,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              request['title']?.toString() ?? '',
                              style: const TextStyle(color: Color(0xFF637A71)),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Đóng',
                        onPressed: () => Navigator.pop(dialogContext),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: widget.kind == ManagerOperationKind.applications
                          ? _applicationDetails(item, request)
                          : _bookingOrContractDetails(item, request),
                    ),
                  ),
                ),
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => Navigator.pop(dialogContext),
                      child: const Text('Đóng'),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    }
  }

  List<Widget> _bookingOrContractDetails(
    Map<String, dynamic> item,
    Map<String, dynamic> request,
  ) => [
    _section('Thông tin chung'),
    _line('Mã', item['id']),
    _line('Yêu cầu chăm sóc', request['title']),
    _line('Trạng thái', item['statusLabel'] ?? item['signatureStateLabel']),
    if (item['lifecycleLabel'] != null)
      _line('Tiến độ', item['lifecycleLabel']),
    _section('Các bên liên quan'),
    _line('Gia đình', _name(item, 'family')),
    _line('Người chăm sóc', _name(item, 'caregiver')),
    _section('Thời gian chăm sóc'),
    _periodCard(item['startDate'], item['endDate']),
    if (widget.kind == ManagerOperationKind.contracts) ...[
      _line(
        'Mức lương',
        item['agreedRate'] == null
            ? 'Theo thỏa thuận'
            : '${item['agreedRate']} ${switch (item['rateType']) {
                0 => 'đ/giờ',
                1 => 'đ/ngày',
                2 => 'đ/tuần',
                3 => 'đ/tháng',
                _ => 'đ',
              }}',
      ),
      _section('Lịch làm việc trong tuần'),
      if ((item['scheduleSlots'] as List? ?? const []).isEmpty)
        _line('Lịch làm việc', 'Chưa cập nhật')
      else
        _scheduleGrid(
          (item['scheduleSlots'] as List).map(_map).toList(),
          showRequirementLegend: false,
        ),
    ],
    if (item['rejectionReason'] != null)
      _line('Lý do từ chối', item['rejectionReason']),
    if (item['caregiverDeclineReason'] != null)
      _line('Lý do caregiver từ chối', item['caregiverDeclineReason']),
    if (item['contractTemplateName'] != null ||
        item['contractContent'] != null) ...[
      _section('Nội dung hợp đồng'),
      if (item['contractTemplateName'] != null)
        _line('Mẫu hợp đồng', item['contractTemplateName']),
      if (item['contractContent'] != null)
        _line('Nội dung', item['contractContent']),
    ],
  ];

  Widget _line(String label, dynamic value) => Container(
    width: double.infinity,
    margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: const Color(0xFFDCE9E2)),
      borderRadius: BorderRadius.circular(12),
    ),
    child: LayoutBuilder(
      builder: (context, constraints) {
        final labelWidget = Text(
          label,
          style: const TextStyle(
            color: Color(0xFF60796E),
            fontWeight: FontWeight.w600,
          ),
        );
        final valueWidget = Text(
          '${value ?? 'Chưa có'}',
          style: const TextStyle(
            color: Color(0xFF19392F),
            fontWeight: FontWeight.w500,
          ),
        );
        if (constraints.maxWidth < 480) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [labelWidget, const SizedBox(height: 5), valueWidget],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(width: 180, child: labelWidget),
            Expanded(child: valueWidget),
          ],
        );
      },
    ),
  );

  Widget _periodCard(dynamic start, dynamic end) => Row(
    children: [
      Expanded(child: _dateCard('BẮT ĐẦU', start)),
      const Padding(
        padding: EdgeInsets.symmetric(horizontal: 12),
        child: Icon(Icons.arrow_forward_rounded, color: CareNestColors.forest),
      ),
      Expanded(child: _dateCard('KẾT THÚC', end)),
    ],
  );

  Widget _dateCard(String label, dynamic date) => Container(
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: const Color(0xFFDCE9E2)),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: Color(0xFF60796E)),
        ),
        const SizedBox(height: 5),
        Text(
          date == null ? 'Chưa xác định' : _dateOnly(date),
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 16,
            color: CareNestColors.forest,
          ),
        ),
      ],
    ),
  );

  List<Widget> _applicationDetails(
    Map<String, dynamic> item,
    Map<String, dynamic> request,
  ) {
    final details = _map(item['careRequestDetail']);
    final family = _map(item['family']);
    final caregiver = _map(item['caregiver']);
    final schedule = (details['scheduleSlots'] as List? ?? const [])
        .map(_map)
        .toList();
    final skills = (details['requirements'] as List? ?? const [])
        .map(_map)
        .toList();
    final bookings = (item['bookings'] as List? ?? const []).map(_map).toList();
    final location = [
      request['location'],
      request['district'],
      request['city'],
    ].whereType<String>().where((part) => part.trim().isNotEmpty).join(', ');
    final rate = _rateLabel(details);
    final ageMin = details['minCaregiverAge'];
    final ageMax = details['maxCaregiverAge'];

    return [
      _section('Thông tin đơn ứng tuyển'),
      _line('Mã đơn', item['id']),
      _line('Trạng thái', item['statusLabel']),
      _line('Ngày ứng tuyển', _dateTime(item['appliedAt'])),
      if (item['reviewedAt'] != null)
        _line('Ngày xét duyệt', _dateTime(item['reviewedAt'])),
      if (item['withdrawnAt'] != null)
        _line('Ngày rút đơn', _dateTime(item['withdrawnAt'])),
      if (item['rejectionReason'] != null)
        _line('Lý do từ chối', item['rejectionReason']),
      _section('Yêu cầu chăm sóc'),
      _line('Tên yêu cầu', request['title']),
      _line('Mã yêu cầu', request['id']),
      _line('Loại công việc', _careTypeLabel(details['careType'] as int?)),
      _line('Mô tả công việc', details['description']),
      _line('Địa điểm làm việc', location.isEmpty ? null : location),
      _line('Mức thù lao', rate),
      if (details['numberOfElders'] != null)
        _line('Số người cao tuổi', details['numberOfElders']),
      if (ageMin != null || ageMax != null)
        _line(
          'Độ tuổi caregiver',
          '${ageMin ?? 'Không giới hạn'} – ${ageMax ?? 'Không giới hạn'}',
        ),
      if (details['publishedAt'] != null)
        _line('Ngày đăng', _dateTime(details['publishedAt'])),
      if (details['expiresAt'] != null)
        _line('Hạn ứng tuyển', _dateTime(details['expiresAt'])),
      _section('Ngày và ca làm việc'),
      if (schedule.isEmpty)
        _line('Lịch yêu cầu', 'Chưa cập nhật')
      else
        _scheduleGrid(schedule),
      if (skills.isNotEmpty) ...[
        _section('Kỹ năng yêu cầu'),
        for (final skill in skills)
          _line(
            skill['skillName']?.toString() ?? 'Kỹ năng',
            skill['isRequired'] == true ? 'Bắt buộc' : 'Ưu tiên',
          ),
      ],
      if (item['elderSpecialNeeds'] != null ||
          item['elderNotes'] != null ||
          item['elderCharacteristic'] != null ||
          item['elderCareLevel'] != null) ...[
        _section('Người được chăm sóc'),
        if (item['elderCharacteristic'] != null)
          _line('Đặc điểm', item['elderCharacteristic']),
        if (item['elderCareLevel'] != null)
          _line(
            'Mức độ chăm sóc',
            _elderCareLevelLabel(item['elderCareLevel'] as int?),
          ),
        if (item['elderSpecialNeeds'] != null)
          _line('Nhu cầu đặc biệt', item['elderSpecialNeeds']),
        if (item['elderNotes'] != null) _line('Ghi chú', item['elderNotes']),
      ],
      _section('Các bên liên quan'),
      _line('Gia đình', family['fullName']),
      _line('Email gia đình', family['email']),
      _line('Số điện thoại gia đình', family['phoneNumber']),
      _line('Người chăm sóc', caregiver['fullName']),
      _line('Email caregiver', caregiver['email']),
      _line('Số điện thoại caregiver', caregiver['phoneNumber']),
      _line(
        'Xác minh caregiver',
        _verificationLabel(item['caregiverVerificationStatus'] as int?),
      ),
      if (item['caregiverYearsOfExperience'] != null)
        _line('Kinh nghiệm', '${item['caregiverYearsOfExperience']} năm'),
      if (bookings.isNotEmpty) ...[
        _section('Lịch chăm sóc đã tạo'),
        for (final booking in bookings)
          _line(
            _dateOnly(booking['startDate']),
            '${booking['endDate'] == null ? 'Chưa có ngày kết thúc' : 'đến ${_dateOnly(booking['endDate'])}'} · ${booking['statusLabel'] ?? 'Chưa có trạng thái'}',
          ),
      ],
    ];
  }

  Widget _section(String title) => Padding(
    padding: const EdgeInsets.only(top: 18, bottom: 12),
    child: Text(
      title,
      style: const TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w800,
        color: CareNestColors.forest,
      ),
    ),
  );

  Widget _scheduleGrid(
    List<Map<String, dynamic>> schedule, {
    bool showRequirementLegend = true,
  }) {
    const days = [1, 2, 3, 4, 5, 6, 0];
    const slots = [0, 1, 2, 3];
    final selected = <String, bool>{
      for (final entry in schedule)
        if (entry['dayOfWeek'] is int && entry['timeSlot'] is int)
          '${entry['dayOfWeek']}-${entry['timeSlot']}':
              entry['isRequired'] != false,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Container(
            width: 760,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: const Color(0xFFDCE9E2)),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Table(
              columnWidths: const {0: FixedColumnWidth(92)},
              defaultVerticalAlignment: TableCellVerticalAlignment.middle,
              children: [
                TableRow(
                  children: [
                    const SizedBox(height: 30),
                    for (final day in days)
                      Center(
                        child: Text(
                          _dayLabel(day),
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                            color: Color(0xFF60796E),
                          ),
                        ),
                      ),
                  ],
                ),
                for (final slot in slots)
                  TableRow(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Text(
                          _timeSlotLabel(slot),
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      for (final day in days)
                        Center(child: _scheduleCell(selected['$day-$slot'])),
                    ],
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 9),
        Text(
          showRequirementLegend
              ? '● Bắt buộc    ◯ Linh hoạt'
              : '● Ca làm việc trong hợp đồng',
          style: const TextStyle(fontSize: 12, color: Color(0xFF60796E)),
        ),
      ],
    );
  }

  Widget _scheduleCell(bool? required) => Container(
    width: 32,
    height: 32,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: required == true ? CareNestColors.forest : Colors.white,
      border: Border.all(
        color: required == null
            ? const Color(0xFFDCE9E2)
            : CareNestColors.forest,
      ),
    ),
    child: required == null
        ? null
        : Icon(
            required ? Icons.check_rounded : Icons.circle_outlined,
            size: 18,
            color: required ? Colors.white : CareNestColors.forest,
          ),
  );

  String _dateTime(dynamic value) {
    final date = DateTime.tryParse(value?.toString() ?? '')?.toLocal();
    if (date == null) return 'Chưa có';
    return '${_dateOnly(date.toIso8601String())} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }

  String _dateOnly(dynamic value) {
    final date = DateTime.tryParse(value?.toString() ?? '');
    if (date == null) return 'Chưa có';
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  String _rateLabel(Map<String, dynamic> details) {
    final min = (details['rateMin'] as num?)?.toDouble();
    final max = (details['rateMax'] as num?)?.toDouble();
    final type = _rateTypeLabel(details['rateType'] as int?);
    if (min == null && max == null) {
      return details['rateNegotiable'] == true ? 'Thỏa thuận' : 'Chưa cập nhật';
    }
    String amount(double value) {
      final digits = value.toStringAsFixed(0);
      return digits.replaceAllMapped(
        RegExp(r'\B(?=(\d{3})+(?!\d))'),
        (_) => '.',
      );
    }

    final range = min != null && max != null
        ? '${amount(min)} – ${amount(max)}'
        : amount(min ?? max!);
    return '$range đ · $type${details['rateNegotiable'] == true ? ' · Có thể thương lượng' : ''}';
  }

  String _careTypeLabel(int? value) => switch (value) {
    1 => 'Chăm sóc tại nhà',
    2 => 'Chăm sóc ban ngày',
    3 => 'Chăm sóc ban đêm',
    4 => 'Chăm sóc theo giờ',
    5 => 'Đồng hành bệnh viện',
    6 => 'Phục hồi chức năng',
    7 => 'Hỗ trợ sinh hoạt',
    8 => 'Chăm sóc sa sút trí tuệ',
    9 => 'Chăm sóc sau điều trị',
    10 => 'Khác',
    _ => 'Chưa cập nhật',
  };

  String _rateTypeLabel(int? value) => switch (value) {
    0 => 'Theo giờ',
    1 => 'Theo ngày',
    2 => 'Theo tuần',
    3 => 'Theo tháng',
    4 => 'Theo ca',
    5 => 'Thỏa thuận',
    _ => 'Chưa cập nhật',
  };

  String _dayLabel(int value) => switch (value) {
    0 => 'Chủ nhật',
    1 => 'Thứ 2',
    2 => 'Thứ 3',
    3 => 'Thứ 4',
    4 => 'Thứ 5',
    5 => 'Thứ 6',
    6 => 'Thứ 7',
    _ => 'Ngày khác',
  };

  String _timeSlotLabel(int? value) => switch (value) {
    0 => 'Buổi sáng',
    1 => 'Buổi chiều',
    2 => 'Buổi tối',
    3 => 'Qua đêm',
    _ => 'Ca khác',
  };

  String _verificationLabel(int? value) => switch (value) {
    0 => 'Chưa gửi xác minh',
    1 => 'Chờ xác minh',
    2 => 'Đã xác minh',
    3 => 'Bị từ chối',
    _ => 'Chưa cập nhật',
  };

  String _elderCareLevelLabel(int? value) => switch (value) {
    0 => 'Chăm sóc cơ bản',
    1 => 'Chăm sóc trung bình',
    2 => 'Chăm sóc nâng cao',
    3 => 'Chăm sóc đặc biệt',
    _ => 'Chưa cập nhật',
  };

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      ModeratorPageHeader(
        title: _title,
        highlight: 'Manager',
        subtitle: 'Theo dõi danh sách và chi tiết $_title.',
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
                decoration: InputDecoration(
                  labelText: 'Tìm kiếm $_title',
                  prefixIcon: const Icon(Icons.search),
                ),
                onSubmitted: (_) {
                  _page = 1;
                  _load();
                },
              ),
            ),
            SizedBox(
              width: 180,
              child: DropdownButtonFormField<String?>(
                initialValue: _filter,
                decoration: const InputDecoration(labelText: 'Trạng thái'),
                items: _filters
                    .map(
                      (entry) => DropdownMenuItem(
                        value: entry.$2,
                        child: Text(entry.$1),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  _filter = value;
                  _page = 1;
                  _load();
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
      const SizedBox(height: 18),
      if (_error != null) ModeratorErrorPanel(message: _error!, onRetry: _load),
      if (_loading) const LinearProgressIndicator(),
      if (!_loading && _items.isEmpty && _error == null)
        const Padding(
          padding: EdgeInsets.all(32),
          child: Text('Không có dữ liệu phù hợp.'),
        ),
      for (final item in _items)
        Padding(
          padding: const EdgeInsets.only(bottom: 9),
          child: ModeratorPanel(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _map(item['careRequest'])['title']?.toString() ??
                            'Yêu cầu chăm sóc',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        '${_name(item, 'family')} · ${_name(item, 'caregiver')}',
                        style: const TextStyle(color: CareNestColors.muted),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        (item['statusLabel'] ??
                                item['signatureStateLabel'] ??
                                '')
                            .toString(),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () => _detail(item),
                  child: const Text('Chi tiết'),
                ),
              ],
            ),
          ),
        ),
      if (_total > 20)
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Text('Trang $_page · $_total bản ghi'),
            IconButton(
              onPressed: _page > 1
                  ? () {
                      _page--;
                      _load();
                    }
                  : null,
              icon: const Icon(Icons.chevron_left),
            ),
            IconButton(
              onPressed: _page * 20 < _total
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
  );
}
