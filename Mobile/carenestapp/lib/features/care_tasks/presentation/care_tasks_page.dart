import 'package:flutter/material.dart';
import 'package:file_selector/file_selector.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/carenest_account_trigger.dart';
import '../../../shared/widgets/site_chrome.dart';
import '../../auth/models/authenticated_user.dart';
import '../../profile/data/profile_service.dart';
import '../data/care_task_service.dart';
import '../models/care_task_models.dart';

class CareTasksPage extends StatefulWidget {
  const CareTasksPage({
    super.key,
    required this.user,
    this.initialOccurrenceId,
    this.service,
    this.profileService,
  });

  final AuthenticatedUser user;
  final String? initialOccurrenceId;
  final CareTaskService? service;
  final ProfileService? profileService;

  @override
  State<CareTasksPage> createState() => _CareTasksPageState();
}

class _CareTasksPageState extends State<CareTasksPage> {
  late final CareTaskService _service = widget.service ?? CareTaskService();
  late final ProfileService _profileService =
      widget.profileService ?? ProfileService();
  final DateTime _today = _dateAtMidnight(DateTime.now());
  DateTime _selectedDate = _dateAtMidnight(DateTime.now());
  bool _hasDateFilter = false;
  List<CareTaskContract> _contracts = const [];
  List<Map<String, dynamic>> _elders = const [];
  List<CareTaskOccurrence> _occurrences = const [];
  String? _selectedContractId;
  String? _error;
  bool _loading = true;
  bool _openingReminder = false;
  int _occurrenceLoadVersion = 0;

  bool get _isFamily => widget.user.hasRole('family');

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final version = ++_occurrenceLoadVersion;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      if (_isFamily) {
        final values = await Future.wait<dynamic>([
          _service.familyContracts(),
          _profileService.profile(),
        ]);
        final contracts = values[0] as List<CareTaskContract>;
        final profile = values[1] as Map<String, dynamic>;
        final elders = _readElders(profile);
        String? contractId = _selectedContractId;
        if (!contracts.any((contract) => contract.id == contractId)) {
          contractId = contracts.isEmpty ? null : contracts.first.id;
        }
        final occurrences = contractId == null
            ? const <CareTaskOccurrence>[]
            : await _service.familyOccurrences(
                contractId: contractId,
                date: _selectedDate,
              );
        if (!mounted || version != _occurrenceLoadVersion) return;
        setState(() {
          _contracts = contracts;
          _elders = elders;
          _selectedContractId = contractId;
          _occurrences = occurrences;
        });
        await _openReminderOccurrenceIfNeeded();
      } else {
        final occurrences = await _service.caregiverOccurrences(
          fromDate: _selectedDate,
          toDate: _hasDateFilter
              ? _selectedDate
              : _selectedDate.add(const Duration(days: 6)),
        );
        if (!mounted || version != _occurrenceLoadVersion) return;
        setState(() => _occurrences = occurrences);
        await _openReminderOccurrenceIfNeeded();
      }
    } on ApiException catch (error) {
      if (mounted && version == _occurrenceLoadVersion) {
        setState(() => _error = error.message);
      }
    } finally {
      if (mounted && version == _occurrenceLoadVersion) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _openReminderOccurrenceIfNeeded() async {
    final id = widget.initialOccurrenceId;
    if (_openingReminder || id == null || id.isEmpty) return;
    _openingReminder = true;
    try {
      final occurrence = await _service.occurrence(id);
      if (!mounted) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showOccurrence(occurrence);
      });
    } on ApiException {
      // The regular list remains useful if an old notification is opened.
    }
  }

  Future<void> _changeDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: _today.subtract(const Duration(days: 365)),
      lastDate: _today.add(const Duration(days: 730)),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _selectedDate = _dateAtMidnight(picked);
      _hasDateFilter = true;
    });
    await _loadOccurrences();
  }

  Future<void> _clearDateFilter() async {
    setState(() {
      _selectedDate = _dateAtMidnight(DateTime.now());
      _hasDateFilter = false;
    });
    await _loadOccurrences();
  }

  Future<void> _changeContract(String? contractId) async {
    if (contractId == null || contractId == _selectedContractId) return;
    setState(() => _selectedContractId = contractId);
    await _loadOccurrences();
  }

  Future<void> _createTask() async {
    final contractId = _selectedContractId;
    if (contractId == null) return;
    final contract = _contracts.firstWhere((item) => item.id == contractId);
    if (_elders.isEmpty) {
      _showMessage(
        'Hãy thêm người cao tuổi vào hồ sơ gia đình trước khi tạo nhiệm vụ.',
      );
      return;
    }
    final created = await showDialog<bool>(
      context: context,
      builder: (_) => _CreateTaskDialog(
        contract: contract,
        selectedDate: _selectedDate,
        elders: _elders,
        service: _service,
      ),
    );
    if (created == true && mounted) {
      _showMessage('Đã tạo nhiệm vụ chăm sóc và lịch nhắc.');
      await _loadOccurrences();
    }
  }

  Future<void> _loadOccurrences() async {
    final contractId = _selectedContractId;
    if (_isFamily && contractId == null) return;
    final version = ++_occurrenceLoadVersion;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final occurrences = _isFamily
          ? await _service.familyOccurrences(
              contractId: contractId!,
              date: _selectedDate,
            )
          : await _service.caregiverOccurrences(
              fromDate: _selectedDate,
              toDate: _hasDateFilter
                  ? _selectedDate
                  : _selectedDate.add(const Duration(days: 6)),
            );
      if (!mounted || version != _occurrenceLoadVersion) return;
      setState(() => _occurrences = occurrences);
    } on ApiException catch (error) {
      if (mounted && version == _occurrenceLoadVersion) {
        setState(() => _error = error.message);
      }
    } finally {
      if (mounted && version == _occurrenceLoadVersion) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _complete(
    CareTaskOccurrence occurrence, {
    bool dismissDetails = false,
  }) async {
    final note = await showDialog<String>(
      context: context,
      builder: (_) =>
          _CompletionDialog(occurrenceId: occurrence.id, service: _service),
    );
    if (note == null) return;
    try {
      await _service.completeOccurrence(occurrence.id, note: note);
      if (!mounted) return;
      if (dismissDetails) {
        Navigator.of(context).pop();
      }
      _showMessage('Đã ghi nhận nhiệm vụ hoàn thành.');
      await _load();
    } on ApiException catch (error) {
      if (mounted) _showMessage(error.message, isError: true);
    }
  }

  Future<void> _deleteTemplate(CareTaskOccurrence occurrence) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xóa nhiệm vụ?'),
        content: const Text(
          'Toàn bộ lần lặp chưa hoàn thành của nhiệm vụ này sẽ không còn được giao.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Quay lại'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: CareNestColors.danger,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Xóa nhiệm vụ'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await _service.deleteTemplate(occurrence.templateId);
      if (!mounted) return;
      Navigator.of(context).maybePop();
      _showMessage('Đã xóa nhiệm vụ chăm sóc.');
      await _load();
    } on ApiException catch (error) {
      if (mounted) _showMessage(error.message, isError: true);
    }
  }

  Future<void> _showOccurrence(CareTaskOccurrence occurrence) async {
    CareTaskOccurrence current;
    try {
      current = await _service.occurrence(occurrence.id);
    } on ApiException catch (error) {
      if (mounted) _showMessage(error.message, isError: true);
      return;
    }
    if (!mounted) return;
    showDialog<void>(
      context: context,
      builder: (_) => _OccurrenceDetailDialog(
        occurrence: current,
        isFamily: _isFamily,
        onComplete: current.canComplete && !_isFamily
            ? () => _complete(current, dismissDetails: true)
            : null,
        onDelete: _isFamily ? () => _deleteTemplate(current) : null,
      ),
    );
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError
            ? CareNestColors.danger
            : CareNestColors.forest,
      ),
    );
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
                        constraints: const BoxConstraints(maxWidth: 1120),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 32, 20, 50),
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

  Widget _buildContent() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _Intro(isFamily: _isFamily),
      const SizedBox(height: 22),
      _ControlPanel(
        isFamily: _isFamily,
        date: _selectedDate,
        hasDateFilter: _hasDateFilter,
        contracts: _contracts,
        selectedContractId: _selectedContractId,
        onChangeDate: _changeDate,
        onClearDate: _clearDateFilter,
        onChangeContract: _changeContract,
        onCreate: _loading ? null : _createTask,
      ),
      const SizedBox(height: 20),
      if (_loading)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 90),
          child: Center(child: CircularProgressIndicator()),
        )
      else if (_error != null)
        _ErrorPanel(message: _error!, onRetry: _load)
      else if (_isFamily && _contracts.isEmpty)
        const _EmptyPanel(
          icon: Icons.handshake_outlined,
          title: 'Chưa có hợp đồng đang hiệu lực',
          message: 'Nhiệm vụ chăm sóc được tạo sau khi hợp đồng của hai bên đã hoàn tất ký kết.',
        )
      else if (_occurrences.isEmpty)
        _EmptyPanel(
          icon: Icons.event_available_outlined,
          title: _isFamily
              ? 'Chưa có nhiệm vụ trong ngày này'
              : _hasDateFilter
              ? 'Không có nhiệm vụ trong ngày này'
              : 'Không có nhiệm vụ sắp tới',
          message: _isFamily
              ? 'Dùng nút “Tạo nhiệm vụ” để giao công việc và đặt thời gian nhắc.'
              : 'Những nhiệm vụ được gia đình giao sẽ hiển thị tại đây.',
        )
      else ...[
        Text(
          _isFamily
              ? '${_occurrences.length} nhiệm vụ ngày ${_dateLabel(_selectedDate)}'
              : _hasDateFilter
              ? '${_occurrences.length} nhiệm vụ ngày ${_dateLabel(_selectedDate)}'
              : '${_occurrences.length} nhiệm vụ trong 7 ngày tới',
          style: const TextStyle(
            color: CareNestColors.muted,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 12),
        ..._occurrences.map(
          (occurrence) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Align(
              alignment: Alignment.center,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: SizedBox(
                  width: double.infinity,
                  child: _OccurrenceCard(
                    occurrence: occurrence,
                    isFamily: _isFamily,
                    onTap: () => _showOccurrence(occurrence),
                    onComplete: !_isFamily && occurrence.canComplete
                        ? () => _complete(occurrence)
                        : null,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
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
      const SizedBox(height: 12),
      const Text(
        'Nhiệm vụ chăm sóc',
        style: TextStyle(fontSize: 32, fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 7),
      Text(
        isFamily
            ? 'Giao việc, đặt lịch thực hiện và nhắc người chăm sóc đúng thời điểm.'
            : 'Theo dõi công việc được giao, nhận nhắc việc và cập nhật kết quả thực hiện.',
        style: const TextStyle(color: CareNestColors.muted, fontSize: 15),
      ),
    ],
  );
}

class _ControlPanel extends StatelessWidget {
  const _ControlPanel({
    required this.isFamily,
    required this.date,
    required this.hasDateFilter,
    required this.contracts,
    required this.selectedContractId,
    required this.onChangeDate,
    required this.onClearDate,
    required this.onChangeContract,
    required this.onCreate,
  });
  final bool isFamily;
  final DateTime date;
  final bool hasDateFilter;
  final List<CareTaskContract> contracts;
  final String? selectedContractId;
  final VoidCallback onChangeDate;
  final VoidCallback onClearDate;
  final ValueChanged<String?> onChangeContract;
  final VoidCallback? onCreate;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: _panelDecoration(),
    child: LayoutBuilder(
      builder: (context, constraints) {
        final narrow = constraints.maxWidth < 680;
        final dateButton = OutlinedButton.icon(
          onPressed: onChangeDate,
          icon: const Icon(Icons.calendar_month_outlined),
          label: Text(
            hasDateFilter
                ? 'Ngày ${_dateLabel(date)}'
                : isFamily
                ? 'Hôm nay: ${_dateLabel(date)}'
                : '7 ngày từ ${_dateLabel(date)}',
          ),
        );
        final clearDateButton = hasDateFilter
            ? TextButton.icon(
                onPressed: onClearDate,
                icon: const Icon(Icons.close_rounded),
                label: const Text('Xóa lọc ngày'),
              )
            : null;
        final contractField = isFamily
            ? DropdownButtonFormField<String>(
                key: ValueKey(selectedContractId),
                initialValue: selectedContractId,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Hợp đồng chăm sóc',
                  prefixIcon: Icon(Icons.description_outlined),
                ),
                items: contracts
                    .map(
                      (contract) => DropdownMenuItem(
                        value: contract.id,
                        child: Text(
                          'Hợp đồng từ ${_dateLabel(contract.startDate)}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: contracts.isEmpty ? null : onChangeContract,
              )
            : const SizedBox.shrink();
        final createButton = isFamily
            ? FilledButton.icon(
                onPressed: selectedContractId == null ? null : onCreate,
                icon: const Icon(Icons.add_task_outlined),
                label: const Text('Tạo nhiệm vụ'),
              )
            : null;

        if (narrow) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (isFamily) contractField,
              if (isFamily) const SizedBox(height: 12),
              dateButton,
              if (clearDateButton != null) ...[
                const SizedBox(height: 8),
                clearDateButton,
              ],
              if (createButton != null) ...[
                const SizedBox(height: 12),
                createButton,
              ],
            ],
          );
        }
        return Row(
          children: [
            if (isFamily) Expanded(child: contractField),
            if (isFamily) const SizedBox(width: 12),
            dateButton,
            if (clearDateButton != null) ...[
              const SizedBox(width: 8),
              clearDateButton,
            ],
            if (createButton != null) ...[
              const SizedBox(width: 12),
              createButton,
            ],
          ],
        );
      },
    ),
  );
}

class _OccurrenceCard extends StatelessWidget {
  const _OccurrenceCard({
    required this.occurrence,
    required this.isFamily,
    required this.onTap,
    this.onComplete,
  });
  final CareTaskOccurrence occurrence;
  final bool isFamily;
  final VoidCallback onTap;
  final VoidCallback? onComplete;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: const BorderSide(color: CareNestColors.border),
    ),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.all(17),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final narrow = constraints.maxWidth < 580;
            final status = _StatusChip(status: occurrence.status);
            final action = onComplete == null
                ? null
                : FilledButton.icon(
                    onPressed: onComplete,
                    icon: const Icon(Icons.check_circle_outline_rounded),
                    label: const Text('Hoàn thành'),
                  );
            final info = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  occurrence.title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (occurrence.description != null &&
                    occurrence.description!.isNotEmpty) ...[
                  const SizedBox(height: 5),
                  Text(
                    occurrence.description!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: CareNestColors.muted),
                  ),
                ],
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    _Meta(
                      icon: Icons.schedule_outlined,
                      text: _dateTimeRange(occurrence),
                    ),
                    if (occurrence.evidenceCount > 0)
                      _Meta(
                        icon: Icons.attach_file_rounded,
                        text: '${occurrence.evidenceCount} minh chứng',
                      ),
                  ],
                ),
              ],
            );
            if (narrow) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  status,
                  const SizedBox(height: 12),
                  info,
                  if (action != null) ...[
                    const SizedBox(height: 14),
                    SizedBox(width: double.infinity, child: action),
                  ],
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: info),
                const SizedBox(width: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    status,
                    if (action != null) ...[const SizedBox(height: 18), action],
                  ],
                ),
              ],
            );
          },
        ),
      ),
    ),
  );
}

class _CreateTaskDialog extends StatefulWidget {
  const _CreateTaskDialog({
    required this.contract,
    required this.selectedDate,
    required this.elders,
    required this.service,
  });
  final CareTaskContract contract;
  final DateTime selectedDate;
  final List<Map<String, dynamic>> elders;
  final CareTaskService service;

  @override
  State<_CreateTaskDialog> createState() => _CreateTaskDialogState();
}

class _CreateTaskDialogState extends State<_CreateTaskDialog> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _description = TextEditingController();
  late String _elderId = widget.elders.first['id']?.toString() ?? '';
  CareTaskRepeatPattern _repeat = CareTaskRepeatPattern.once;
  late DateTime _startDate;
  late DateTime _endDate;
  Duration _startTime = const Duration(hours: 9);
  Duration _endTime = const Duration(hours: 10);
  int _selectedSlot = 0;
  int _weeklyDaysMask = 0;
  int _reminder = 30;
  bool _saving = false;
  String? _error;

  CareTaskSchedulePolicy get _policy => CareTaskSchedulePolicy(widget.contract);

  @override
  void initState() {
    super.initState();
    final today = _dateAtMidnight(DateTime.now());
    final initial = widget.selectedDate.isAfter(today)
        ? widget.selectedDate
        : today;
    var next = _policy.nextDate(initial, _startTime, _endTime);
    if (next == null && widget.contract.scheduleSlots.isNotEmpty) {
      final slot = widget.contract.scheduleSlots.first;
      _selectedSlot = slot.timeSlot;
      _startTime = switch (slot.timeSlot) {
        0 => const Duration(hours: 9),
        1 => const Duration(hours: 13),
        2 => const Duration(hours: 19),
        _ => const Duration(hours: 22),
      };
      _endTime = _startTime + const Duration(hours: 1);
      next = _policy.nextDate(initial, _startTime, _endTime);
    }
    _startDate = next ?? initial;
    _endDate = _startDate;
    _weeklyDaysMask = 1 << CareTaskSchedulePolicy.dayOfWeek(_startDate);
    if (next == null) {
      _error =
          'Hợp đồng không còn ca làm phù hợp. Vui lòng kiểm tra lịch hợp đồng.';
    }
  }

  void _changeSlot(int slot) {
    final start = switch (slot) {
      0 => const Duration(hours: 9),
      1 => const Duration(hours: 13),
      2 => const Duration(hours: 19),
      _ => const Duration(hours: 22),
    };
    final end = start + const Duration(hours: 1);
    final next = _policy.nextDate(_startDate, start, end);
    if (next == null) {
      setState(
        () => _error =
            'Không còn ngày làm việc phù hợp với ca này trong hợp đồng.',
      );
      return;
    }
    setState(() {
      _selectedSlot = slot;
      _startTime = start;
      _endTime = end;
      _startDate = next;
      if (_endDate.isBefore(next)) _endDate = next;
      _weeklyDaysMask = 1 << CareTaskSchedulePolicy.dayOfWeek(next);
      _error = null;
    });
  }

  void _changeNightPart(bool afterMidnight) {
    final start = afterMidnight
        ? const Duration(hours: 1)
        : const Duration(hours: 22);
    final end = start + const Duration(hours: 1);
    final next = _policy.nextDate(_startDate, start, end);
    if (next == null) {
      setState(
        () => _error =
            'Không còn ngày làm việc phù hợp với ca đêm trong hợp đồng.',
      );
      return;
    }
    setState(() {
      _startTime = start;
      _endTime = end;
      _startDate = next;
      if (_endDate.isBefore(next)) _endDate = next;
      _weeklyDaysMask = 1 << CareTaskSchedulePolicy.dayOfWeek(next);
      _error = null;
    });
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _pickTime({required bool start}) async {
    final selected = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: (start ? _startTime : _endTime).inHours,
        minute: (start ? _startTime : _endTime).inMinutes % 60,
      ),
    );
    if (selected == null || !mounted) return;
    final value = Duration(hours: selected.hour, minutes: selected.minute);
    final proposedStart = start ? value : _startTime;
    final proposedEnd = start ? _endTime : value;
    if (!CareTaskSchedulePolicy.fitsSlot(
      _selectedSlot,
      proposedStart,
      proposedEnd,
    )) {
      setState(
        () => _error = 'Giờ nhiệm vụ phải nằm trọn trong một ca của hợp đồng.',
      );
      return;
    }
    final nextDate = _policy.allows(_startDate, proposedStart, proposedEnd)
        ? _startDate
        : _policy.nextDate(_startDate, proposedStart, proposedEnd);
    if (nextDate == null) {
      setState(
        () =>
            _error = 'Không còn ngày làm việc phù hợp trong thời hạn hợp đồng.',
      );
      return;
    }
    setState(() {
      _error = null;
      if (start) {
        _startTime = value;
      } else {
        _endTime = value;
      }
      _startDate = nextDate;
      if (_endDate.isBefore(_startDate)) _endDate = _startDate;
      final validMask = _policy
          .eligibleDays(_startTime, _endTime)
          .fold<int>(0, (mask, day) => mask | (1 << day));
      _weeklyDaysMask &= validMask;
      if (_weeklyDaysMask == 0) {
        _weeklyDaysMask = 1 << CareTaskSchedulePolicy.dayOfWeek(_startDate);
      }
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_elderId.isEmpty) {
      setState(() => _error = 'Chọn người cao tuổi cần nhận nhiệm vụ.');
      return;
    }
    if (_endDate.isBefore(_startDate)) {
      setState(() => _error = 'Ngày kết thúc phải sau hoặc bằng ngày bắt đầu.');
      return;
    }
    if (_endTime <= _startTime) {
      setState(() => _error = 'Thời gian kết thúc phải sau thời gian bắt đầu.');
      return;
    }
    if (!_policy.allows(_startDate, _startTime, _endTime) ||
        !_policy.withinContract(_endDate)) {
      setState(
        () => _error = 'Ngày hoặc giờ nhiệm vụ nằm ngoài lịch hợp đồng.',
      );
      return;
    }
    if (_repeat == CareTaskRepeatPattern.weekly && _weeklyDaysMask == 0) {
      setState(() => _error = 'Chọn ít nhất một ngày làm việc trong tuần.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.service.createTemplate(
        CareTaskTemplateDraft(
          contractId: widget.contract.id,
          elderProfileId: _elderId,
          title: _title.text.trim(),
          description: _description.text,
          repeatPattern: _repeat,
          startDate: _startDate,
          endDate: _repeat == CareTaskRepeatPattern.once
              ? _startDate
              : _endDate,
          startTime: _startTime,
          endTime: _endTime,
          daysOfWeekMask: _repeat == CareTaskRepeatPattern.weekly
              ? _weeklyDaysMask
              : null,
          reminderOffsetMinutes: _reminder,
        ),
      );
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Tạo nhiệm vụ chăm sóc'),
    content: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 540),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _title,
                decoration: const InputDecoration(
                  labelText: 'Tên nhiệm vụ',
                  prefixIcon: Icon(Icons.task_alt_outlined),
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Nhập tên nhiệm vụ.'
                    : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _elderId,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Người cao tuổi',
                  prefixIcon: Icon(Icons.elderly_outlined),
                ),
                items: widget.elders.map((elder) {
                  final id = elder['id']?.toString() ?? '';
                  return DropdownMenuItem(
                    value: id,
                    child: Text(
                      _elderLabel(elder),
                      overflow: TextOverflow.ellipsis,
                    ),
                  );
                }).toList(),
                onChanged: (value) => setState(() => _elderId = value ?? ''),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _description,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Mô tả (không bắt buộc)',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<CareTaskRepeatPattern>(
                initialValue: _repeat,
                decoration: const InputDecoration(labelText: 'Lặp lại'),
                items: CareTaskRepeatPattern.values
                    .map(
                      (repeat) => DropdownMenuItem(
                        value: repeat,
                        child: Text(repeat.label),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) setState(() => _repeat = value);
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                initialValue: _selectedSlot,
                decoration: const InputDecoration(
                  labelText: 'Ca làm việc theo hợp đồng',
                ),
                items: widget.contract.scheduleSlots
                    .map((slot) => slot.timeSlot)
                    .toSet()
                    .map(
                      (slot) => DropdownMenuItem(
                        value: slot,
                        child: Text(switch (slot) {
                          0 => 'Sáng (06:00–12:00)',
                          1 => 'Chiều (12:00–18:00)',
                          2 => 'Tối (18:00–22:00)',
                          _ => 'Đêm (22:00–06:00)',
                        }),
                      ),
                    )
                    .toList(),
                onChanged: (slot) {
                  if (slot != null) _changeSlot(slot);
                },
              ),
              if (_selectedSlot == 3) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('22:00–24:00'),
                      selected: _startTime >= const Duration(hours: 22),
                      onSelected: (_) => _changeNightPart(false),
                    ),
                    ChoiceChip(
                      label: const Text('00:00–06:00 (ngày kế tiếp)'),
                      selected: _endTime <= const Duration(hours: 6),
                      onSelected: (_) => _changeNightPart(true),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              _DateAndTimeFields(
                contract: widget.contract,
                startDate: _startDate,
                endDate: _endDate,
                startTime: _startTime,
                endTime: _endTime,
                showEndDate: _repeat != CareTaskRepeatPattern.once,
                onStartDate: (value) => setState(() {
                  _startDate = value;
                  if (_endDate.isBefore(value)) _endDate = value;
                }),
                onEndDate: (value) => setState(() => _endDate = value),
                onStartTime: () => _pickTime(start: true),
                onEndTime: () => _pickTime(start: false),
              ),
              if (_repeat == CareTaskRepeatPattern.daily) ...[
                const SizedBox(height: 8),
                const Text(
                  'Hằng ngày chỉ tạo nhiệm vụ vào các ngày có ca phù hợp trong hợp đồng.',
                  style: TextStyle(color: CareNestColors.muted, fontSize: 12),
                ),
              ],
              if (_repeat == CareTaskRepeatPattern.weekly) ...[
                const SizedBox(height: 12),
                const Text('Ngày lặp theo lịch hợp đồng'),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final day in const [1, 2, 3, 4, 5, 6, 0])
                      if (_policy
                          .eligibleDays(_startTime, _endTime)
                          .contains(day))
                        FilterChip(
                          label: Text(day == 0 ? 'CN' : 'T${day + 1}'),
                          selected: (_weeklyDaysMask & (1 << day)) != 0,
                          onSelected: (selected) => setState(() {
                            if (selected) {
                              _weeklyDaysMask |= 1 << day;
                            } else {
                              _weeklyDaysMask &= ~(1 << day);
                            }
                          }),
                        ),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                initialValue: _reminder,
                decoration: const InputDecoration(
                  labelText: 'Nhắc trước',
                  prefixIcon: Icon(Icons.notifications_active_outlined),
                ),
                items: const [0, 10, 15, 30, 60, 120]
                    .map(
                      (minutes) => DropdownMenuItem(
                        value: minutes,
                        child: Text(
                          minutes == 0 ? 'Không nhắc' : '$minutes phút',
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (value) => setState(() => _reminder = value ?? 30),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: const TextStyle(color: CareNestColors.danger),
                ),
              ],
            ],
          ),
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: _saving ? null : () => Navigator.of(context).pop(false),
        child: const Text('Hủy'),
      ),
      FilledButton.icon(
        onPressed: _saving ? null : _submit,
        icon: _saving
            ? const SizedBox(
                width: 17,
                height: 17,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.add_task_outlined),
        label: const Text('Tạo nhiệm vụ'),
      ),
    ],
  );
}

class _DateAndTimeFields extends StatelessWidget {
  const _DateAndTimeFields({
    required this.contract,
    required this.startDate,
    required this.endDate,
    required this.startTime,
    required this.endTime,
    required this.showEndDate,
    required this.onStartDate,
    required this.onEndDate,
    required this.onStartTime,
    required this.onEndTime,
  });
  final CareTaskContract contract;
  final DateTime startDate;
  final DateTime endDate;
  final Duration startTime;
  final Duration endTime;
  final bool showEndDate;
  final ValueChanged<DateTime> onStartDate;
  final ValueChanged<DateTime> onEndDate;
  final VoidCallback onStartTime;
  final VoidCallback onEndTime;

  Future<void> _selectDate(BuildContext context, bool start) async {
    final policy = CareTaskSchedulePolicy(contract);
    final today = _dateAtMidnight(DateTime.now());
    final first = start
        ? (contract.startDate.isAfter(today) ? contract.startDate : today)
        : startDate;
    final templateLimit = startDate.add(const Duration(days: 365));
    final contractLimit = contract.endDate;
    final last = start
        ? (contractLimit ?? first.add(const Duration(days: 366)))
        : (contractLimit != null && contractLimit.isBefore(templateLimit)
              ? contractLimit
              : templateLimit);
    if (last.isBefore(first)) return;
    final initial = start
        ? policy.nextDate(
            startDate.isBefore(first) ? first : startDate,
            startTime,
            endTime,
          )
        : endDate;
    if (initial == null || initial.isAfter(last)) return;
    final chosen = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: last,
      selectableDayPredicate: start
          ? (date) => policy.allows(date, startTime, endTime)
          : null,
    );
    if (chosen != null) {
      (start ? onStartDate : onEndDate)(_dateAtMidnight(chosen));
    }
  }

  @override
  Widget build(BuildContext context) {
    // AlertDialog measures intrinsic dimensions before laying out content.
    // LayoutBuilder cannot answer that measurement, so use the viewport.
    final wide = MediaQuery.sizeOf(context).width >= 620;
    final startDateField = OutlinedButton.icon(
      onPressed: () => _selectDate(context, true),
      icon: const Icon(Icons.calendar_today_outlined),
      label: Text('Bắt đầu: ${_dateLabel(startDate)}'),
    );
    final endDateField = OutlinedButton.icon(
      onPressed: () => _selectDate(context, false),
      icon: const Icon(Icons.event_available_outlined),
      label: Text('Kết thúc: ${_dateLabel(endDate)}'),
    );
    final startTimeField = OutlinedButton.icon(
      onPressed: onStartTime,
      icon: const Icon(Icons.schedule_outlined),
      label: Text('Từ ${_durationLabel(startTime)}'),
    );
    final endTimeField = OutlinedButton.icon(
      onPressed: onEndTime,
      icon: const Icon(Icons.schedule_outlined),
      label: Text('Đến ${_durationLabel(endTime)}'),
    );
    final rows = <Widget>[
      if (wide)
        Row(
          children: [
            Expanded(child: startDateField),
            if (showEndDate) ...[
              const SizedBox(width: 10),
              Expanded(child: endDateField),
            ],
          ],
        )
      else ...[
        startDateField,
        if (showEndDate) ...[const SizedBox(height: 10), endDateField],
      ],
      const SizedBox(height: 10),
      if (wide)
        Row(
          children: [
            Expanded(child: startTimeField),
            const SizedBox(width: 10),
            Expanded(child: endTimeField),
          ],
        )
      else ...[
        startTimeField,
        const SizedBox(height: 10),
        endTimeField,
      ],
    ];
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: rows,
    );
  }
}

class _OccurrenceDetailDialog extends StatelessWidget {
  const _OccurrenceDetailDialog({
    required this.occurrence,
    required this.isFamily,
    this.onComplete,
    this.onDelete,
  });
  final CareTaskOccurrence occurrence;
  final bool isFamily;
  final VoidCallback? onComplete;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Row(
      children: [
        Expanded(child: Text(occurrence.title)),
        _StatusChip(status: occurrence.status),
      ],
    ),
    content: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 470),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _DetailLine(label: 'Thời gian', value: _dateTimeRange(occurrence)),
            if (occurrence.description != null &&
                occurrence.description!.isNotEmpty) ...[
              const SizedBox(height: 14),
              const Text(
                'Nội dung',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 5),
              Text(occurrence.description!),
            ],
            if (occurrence.completedAt != null) ...[
              const SizedBox(height: 14),
              _DetailLine(
                label: 'Hoàn thành lúc',
                value: _dateTime(occurrence.completedAt!),
              ),
            ],
            if (occurrence.completionNote != null &&
                occurrence.completionNote!.isNotEmpty) ...[
              const SizedBox(height: 14),
              const Text(
                'Ghi chú hoàn thành',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 5),
              Text(occurrence.completionNote!),
            ],
            if (occurrence.evidences.isNotEmpty) ...[
              const SizedBox(height: 14),
              const Text(
                'Ảnh và video minh chứng',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              _EvidenceList(evidences: occurrence.evidences),
            ],
          ],
        ),
      ),
    ),
    actions: [
      if (onDelete != null)
        TextButton.icon(
          onPressed: onDelete,
          icon: const Icon(Icons.delete_outline_rounded),
          label: const Text('Xóa chuỗi nhiệm vụ'),
          style: TextButton.styleFrom(foregroundColor: CareNestColors.danger),
        ),
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Đóng'),
      ),
      if (onComplete != null)
        FilledButton.icon(
          onPressed: onComplete,
          icon: const Icon(Icons.check_circle_outline_rounded),
          label: const Text('Hoàn thành'),
        ),
    ],
  );
}

class _CompletionDialog extends StatefulWidget {
  const _CompletionDialog({required this.occurrenceId, required this.service});
  final String occurrenceId;
  final CareTaskService service;

  @override
  State<_CompletionDialog> createState() => _CompletionDialogState();
}

class _CompletionDialogState extends State<_CompletionDialog> {
  final _note = TextEditingController();
  List<CareTaskEvidence> _evidences = const [];
  String? _error;
  bool _busy = true;

  @override
  void initState() {
    super.initState();
    _loadEvidence();
  }

  Future<void> _loadEvidence() async {
    try {
      final occurrence = await widget.service.occurrence(widget.occurrenceId);
      if (mounted) setState(() => _evidences = occurrence.evidences);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pickAndUpload({required bool video}) async {
    if (_busy) return;
    final count = _evidences.where((item) => item.isVideo == video).length;
    if (count >= (video ? 1 : 5)) {
      setState(
        () => _error = video
            ? 'Mỗi nhiệm vụ chỉ được tải 1 video.'
            : 'Mỗi nhiệm vụ chỉ được tải tối đa 5 ảnh.',
      );
      return;
    }
    try {
      final file = await openFile(
        acceptedTypeGroups: [
          XTypeGroup(
            label: video ? 'Video minh chứng' : 'Ảnh minh chứng',
            extensions: video ? ['mp4'] : ['jpg', 'jpeg', 'png', 'webp'],
            mimeTypes: video
                ? ['video/mp4']
                : ['image/jpeg', 'image/png', 'image/webp'],
          ),
        ],
      );
      if (file == null || !mounted) return;
      final size = await file.length();
      if (size == 0 || size > (video ? 25 : 5) * 1024 * 1024) {
        setState(
          () => _error = video
              ? 'Video MP4 phải nhỏ hơn hoặc bằng 25 MB.'
              : 'Ảnh phải nhỏ hơn hoặc bằng 5 MB.',
        );
        return;
      }
      final extension = file.name.split('.').last.toLowerCase();
      final mimeType = switch (extension) {
        'jpg' || 'jpeg' => 'image/jpeg',
        'png' => 'image/png',
        'webp' => 'image/webp',
        'mp4' => 'video/mp4',
        _ => null,
      };
      if (mimeType == null) {
        setState(() => _error = 'Định dạng tệp không được hỗ trợ.');
        return;
      }
      setState(() {
        _busy = true;
        _error = null;
      });
      await widget.service.uploadEvidence(
        widget.occurrenceId,
        ApiFile(
          bytes: await file.readAsBytes(),
          filename: file.name,
          mimeType: mimeType,
        ),
      );
      final updated = await widget.service.occurrence(widget.occurrenceId);
      if (mounted) setState(() => _evidences = updated.evidences);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Không thể chọn hoặc tải tệp minh chứng.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _deleteEvidence(CareTaskEvidence evidence) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.service.deleteEvidence(widget.occurrenceId, evidence.id);
      final updated = await widget.service.occurrence(widget.occurrenceId);
      if (mounted) setState(() => _evidences = updated.evidences);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Hoàn thành nhiệm vụ'),
    content: SizedBox(
      width: 470,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _note,
              minLines: 2,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Ghi chú kết quả (không bắt buộc)',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Minh chứng',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
            const Text('Tải ảnh hoặc video trước khi xác nhận hoàn thành.'),
            Wrap(
              spacing: 8,
              children: [
                TextButton.icon(
                  onPressed: _busy ? null : () => _pickAndUpload(video: false),
                  icon: const Icon(Icons.add_photo_alternate_outlined),
                  label: const Text('Thêm ảnh'),
                ),
                TextButton.icon(
                  onPressed: _busy ? null : () => _pickAndUpload(video: true),
                  icon: const Icon(Icons.video_call_outlined),
                  label: const Text('Thêm video'),
                ),
              ],
            ),
            if (_busy) const LinearProgressIndicator(),
            if (_error != null)
              Text(
                _error!,
                style: const TextStyle(color: CareNestColors.danger),
              ),
            _EvidenceList(
              evidences: _evidences,
              onDelete: _busy ? null : _deleteEvidence,
            ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: _busy ? null : () => Navigator.of(context).pop(),
        child: const Text('Hủy'),
      ),
      FilledButton(
        onPressed: _busy ? null : () => Navigator.of(context).pop(_note.text),
        child: const Text('Xác nhận hoàn thành'),
      ),
    ],
  );
}

class _EvidenceList extends StatelessWidget {
  const _EvidenceList({required this.evidences, this.onDelete});
  final List<CareTaskEvidence> evidences;
  final ValueChanged<CareTaskEvidence>? onDelete;

  Future<void> _open(BuildContext context, CareTaskEvidence evidence) async {
    final uri = Uri.tryParse(evidence.url);
    if (uri == null ||
        !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Không thể mở tệp minh chứng.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: evidences
        .map(
          (evidence) => ListTile(
            contentPadding: EdgeInsets.zero,
            leading: evidence.isVideo
                ? const Icon(Icons.videocam_outlined)
                : Image.network(
                    evidence.url,
                    width: 48,
                    height: 48,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const Icon(Icons.image_outlined),
                  ),
            title: Text(
              evidence.fileName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(evidence.isVideo ? 'Video · Xem' : 'Ảnh · Xem'),
            onTap: () => _open(context, evidence),
            trailing: onDelete == null
                ? null
                : IconButton(
                    tooltip: 'Xóa minh chứng',
                    onPressed: () => onDelete!(evidence),
                    icon: const Icon(Icons.delete_outline),
                  ),
          ),
        )
        .toList(),
  );
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});
  final CareTaskOccurrenceStatus status;

  @override
  Widget build(BuildContext context) {
    final (color, background) = switch (status) {
      CareTaskOccurrenceStatus.completed => (
        CareNestColors.forest,
        const Color(0xFFE8F5EF),
      ),
      CareTaskOccurrenceStatus.overdue => (
        CareNestColors.danger,
        const Color(0xFFFFEEEE),
      ),
      CareTaskOccurrenceStatus.missed => (
        CareNestColors.muted,
        const Color(0xFFF0F2F1),
      ),
      CareTaskOccurrenceStatus.pending => (
        const Color(0xFF9A5A00),
        const Color(0xFFFFF3DD),
      ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        status.label,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w800,
        ),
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
      Icon(icon, size: 16, color: CareNestColors.forest),
      const SizedBox(width: 5),
      Text(
        text,
        style: const TextStyle(color: CareNestColors.muted, fontSize: 13),
      ),
    ],
  );
}

class _DetailLine extends StatelessWidget {
  const _DetailLine({required this.label, required this.value});
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label.toUpperCase(),
        style: const TextStyle(
          color: CareNestColors.muted,
          fontSize: 11,
          fontWeight: FontWeight.w800,
        ),
      ),
      const SizedBox(height: 3),
      Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
    ],
  );
}

class _EmptyPanel extends StatelessWidget {
  const _EmptyPanel({
    required this.icon,
    required this.title,
    required this.message,
  });
  final IconData icon;
  final String title;
  final String message;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 54),
    decoration: _panelDecoration(),
    child: Column(
      children: [
        Icon(icon, size: 42, color: CareNestColors.forest),
        const SizedBox(height: 14),
        Text(
          title,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(color: CareNestColors.muted),
        ),
      ],
    ),
  );
}

class _ErrorPanel extends StatelessWidget {
  const _ErrorPanel({required this.message, required this.onRetry});
  final String message;
  final Future<void> Function() onRetry;
  @override
  Widget build(BuildContext context) => _EmptyPanel(
    icon: Icons.error_outline_rounded,
    title: 'Chưa tải được nhiệm vụ',
    message: message,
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

List<Map<String, dynamic>> _readElders(Map<String, dynamic> profile) {
  final values = profile['elders'] ?? profile['elderProfiles'] ?? const [];
  if (values is! List) return const [];
  return values
      .whereType<Map>()
      .map((elder) => Map<String, dynamic>.from(elder))
      .where((elder) => elder['id']?.toString().isNotEmpty == true)
      .toList();
}

String _elderLabel(Map<String, dynamic> elder) {
  final characteristic = elder['characteristic']?.toString().trim();
  final index = elder['displayOrder']?.toString();
  if (characteristic != null && characteristic.isNotEmpty) {
    return characteristic;
  }
  return 'Người cao tuổi${index == null ? '' : ' #$index'}';
}

DateTime _dateAtMidnight(DateTime value) =>
    DateTime(value.year, value.month, value.day);

String _dateLabel(DateTime value) =>
    '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}/${value.year}';

String _durationLabel(Duration value) =>
    '${value.inHours.toString().padLeft(2, '0')}:${(value.inMinutes % 60).toString().padLeft(2, '0')}';

String _dateTime(DateTime value) =>
    '${_dateLabel(value)} ${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';

String _dateTimeRange(CareTaskOccurrence occurrence) {
  final start = occurrence.scheduledStartAt;
  final end = occurrence.scheduledEndAt;
  final startLabel = _dateTime(start);
  if (end == null) return startLabel;
  return _dateAtMidnight(start) == _dateAtMidnight(end)
      ? '$startLabel - ${end.hour.toString().padLeft(2, '0')}:${end.minute.toString().padLeft(2, '0')}'
      : '$startLabel - ${_dateTime(end)}';
}
