import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/utils/money_input.dart';
import '../../jobs/data/care_request_service.dart';
import '../../jobs/models/care_request_models.dart';
import '../data/booking_service.dart';
import '../models/booking_models.dart';
import 'create_booking_dialog.dart';

class CreateDirectHireBookingDialog extends StatefulWidget {
  const CreateDirectHireBookingDialog({
    super.key,
    required this.contactRequestId,
    required this.caregiverName,
    this.bookingService,
    this.careRequestService,
  });

  final String contactRequestId;
  final String caregiverName;
  final BookingService? bookingService;
  final CareRequestService? careRequestService;

  @override
  State<CreateDirectHireBookingDialog> createState() =>
      _CreateDirectHireBookingDialogState();
}

class _CreateDirectHireBookingDialogState
    extends State<CreateDirectHireBookingDialog> {
  static const _days = <({int value, String label})>[
    (value: 1, label: 'T2'),
    (value: 2, label: 'T3'),
    (value: 3, label: 'T4'),
    (value: 4, label: 'T5'),
    (value: 5, label: 'T6'),
    (value: 6, label: 'T7'),
    (value: 0, label: 'CN'),
  ];
  static const _timeSlots = <String>['Sáng', 'Chiều', 'Tối', 'Đêm'];
  static const _careTypes = <({int value, String label})>[
    (value: 1, label: 'Chăm sóc tại nhà'),
    (value: 2, label: 'Chăm sóc ban ngày'),
    (value: 3, label: 'Chăm sóc ban đêm'),
    (value: 4, label: 'Chăm sóc theo giờ'),
    (value: 5, label: 'Đồng hành bệnh viện'),
    (value: 6, label: 'Phục hồi chức năng'),
    (value: 7, label: 'Hỗ trợ sinh hoạt'),
    (value: 8, label: 'Chăm sóc sa sút trí tuệ'),
    (value: 9, label: 'Chăm sóc sau điều trị'),
    (value: 10, label: 'Khác'),
  ];

  final _formKey = GlobalKey<FormState>();
  final _rateController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _selectedSlots = <String>{};
  late final BookingService _bookingService;
  late final CareRequestService _careRequestService;
  late DateTime _startDate;
  late DateTime _endDate;
  List<CareRequestElder> _elders = const [];
  String? _elderProfileId;
  String? _elderLoadError;
  var _careType = 1;
  var _loadingElders = true;
  var _submitting = false;

  @override
  void initState() {
    super.initState();
    _bookingService = widget.bookingService ?? BookingService();
    _careRequestService = widget.careRequestService ?? CareRequestService();
    final today = DateUtils.dateOnly(DateTime.now());
    _startDate = today.add(const Duration(days: 1));
    _endDate = _startDate.add(const Duration(days: 30));
    _loadElders();
  }

  @override
  void dispose() {
    _rateController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _loadElders() async {
    try {
      final prefill = await _careRequestService.prefill();
      if (!mounted) return;
      setState(() {
        _elders = prefill.elders;
        _elderProfileId = _elders.isEmpty ? null : _elders.first.id;
      });
    } on ApiException catch (error) {
      if (mounted) _elderLoadError = error.message;
    } finally {
      if (mounted) setState(() => _loadingElders = false);
    }
  }

  String _slotKey(int dayOfWeek, int timeSlot) => '$dayOfWeek:$timeSlot';

  String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

  Future<void> _pickDate({required bool isStartDate}) async {
    final initialDate = isStartDate ? _startDate : _endDate;
    final firstDate = isStartDate
        ? DateUtils.dateOnly(DateTime.now())
        : _startDate;
    final selected = await showDatePicker(
      context: context,
      initialDate: initialDate.isBefore(firstDate) ? firstDate : initialDate,
      firstDate: firstDate,
      lastDate: DateTime(DateTime.now().year + 5),
      helpText: isStartDate ? 'Chọn ngày bắt đầu' : 'Chọn ngày kết thúc',
    );
    if (selected == null || !mounted) return;
    setState(() {
      if (isStartDate) {
        _startDate = selected;
        if (_endDate.isBefore(selected)) {
          _endDate = selected.add(const Duration(days: 30));
        }
      } else {
        _endDate = selected;
      }
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_elderProfileId == null) {
      _showError('Hãy chọn người cao tuổi cần chăm sóc.');
      return;
    }
    if (_selectedSlots.isEmpty) {
      _showError('Vui lòng chọn ít nhất một ca làm việc.');
      return;
    }
    final rate = MoneyInput.parse(_rateController.text);
    if (rate == null || rate <= 0) {
      _showError('Mức giá thỏa thuận chưa hợp lệ.');
      return;
    }

    setState(() => _submitting = true);
    try {
      final slots = _selectedSlots
          .map((value) {
            final parts = value.split(':');
            return BookingScheduleSlot(
              dayOfWeek: int.parse(parts[0]),
              timeSlot: int.parse(parts[1]),
            );
          })
          .toList(growable: false);
      await _bookingService.createDirectHire(
        CreateDirectHireBookingInput(
          contactRequestId: widget.contactRequestId,
          elderProfileId: _elderProfileId!,
          careType: _careType,
          description: _descriptionController.text,
          startDate: _startDate,
          endDate: _endDate,
          agreedRate: rate,
          scheduleSlots: slots,
        ),
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on ApiException catch (error) {
      _showError(error.message);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: CareNestColors.danger),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680, maxHeight: 780),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 18, 10, 14),
              child: Row(
                children: [
                  const Icon(
                    Icons.handshake_outlined,
                    color: CareNestColors.forest,
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Tạo hợp đồng thuê trực tiếp',
                      style: TextStyle(
                        color: CareNestColors.ink,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: _submitting
                        ? null
                        : () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: Form(
                key: _formKey,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _Summary(
                        label: 'Người chăm sóc',
                        value: widget.caregiverName,
                        icon: Icons.person_outline_rounded,
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'Nhu cầu chăm sóc',
                        style: TextStyle(
                          color: CareNestColors.ink,
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (_loadingElders)
                        const Center(
                          child: Padding(
                            padding: EdgeInsets.all(18),
                            child: CircularProgressIndicator(),
                          ),
                        )
                      else if (_elders.isEmpty)
                        _ElderHelp(
                          message: _elderLoadError ?? 'Bạn cần tạo hồ sơ người cao tuổi trước khi lập hợp đồng.',
                        )
                      else
                        DropdownButtonFormField<String>(
                          initialValue: _elderProfileId,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Người cao tuổi cần chăm sóc',
                            prefixIcon: Icon(Icons.elderly_outlined),
                          ),
                          items: _elders
                              .map(
                                (elder) => DropdownMenuItem(
                                  value: elder.id,
                                  child: Text(
                                    elder.label,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(growable: false),
                          onChanged: _submitting
                              ? null
                              : (value) =>
                                    setState(() => _elderProfileId = value),
                          validator: (value) => value == null || value.isEmpty
                              ? 'Vui lòng chọn người cao tuổi.'
                              : null,
                        ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<int>(
                        initialValue: _careType,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Loại chăm sóc',
                          prefixIcon: Icon(Icons.volunteer_activism_outlined),
                        ),
                        items: _careTypes
                            .map(
                              (type) => DropdownMenuItem(
                                value: type.value,
                                child: Text(type.label),
                              ),
                            )
                            .toList(growable: false),
                        onChanged: _submitting
                            ? null
                            : (value) => setState(() => _careType = value ?? 1),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _descriptionController,
                        minLines: 2,
                        maxLines: 4,
                        decoration: const InputDecoration(
                          labelText: 'Mô tả hoặc ghi chú',
                          alignLabelWithHint: true,
                          prefixIcon: Icon(Icons.notes_rounded),
                        ),
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'Thời hạn và thỏa thuận',
                        style: TextStyle(
                          color: CareNestColors.ink,
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 10),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final compact = constraints.maxWidth < 430;
                          final start = BookingDateField(
                            label: 'Ngày bắt đầu',
                            value: _formatDate(_startDate),
                            onTap: () => _pickDate(isStartDate: true),
                          );
                          final end = BookingDateField(
                            label: 'Ngày kết thúc',
                            value: _formatDate(_endDate),
                            onTap: () => _pickDate(isStartDate: false),
                          );
                          if (compact) {
                            return Column(
                              children: [
                                start,
                                const SizedBox(height: 10),
                                end,
                              ],
                            );
                          }
                          return Row(
                            children: [
                              Expanded(child: start),
                              const SizedBox(width: 12),
                              Expanded(child: end),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _rateController,
                        keyboardType: TextInputType.number,
                        inputFormatters: [MoneyInput.digitsOnly],
                        onChanged: (_) =>
                            MoneyInput.formatController(_rateController),
                        decoration: const InputDecoration(
                          labelText: 'Mức giá đã thỏa thuận (VND)',
                          prefixIcon: Icon(Icons.payments_outlined),
                          suffixText: 'đ',
                        ),
                        validator: (value) =>
                            value == null || value.trim().isEmpty
                            ? 'Vui lòng nhập mức giá.'
                            : null,
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'Lịch làm việc',
                        style: TextStyle(
                          color: CareNestColors.ink,
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 5),
                      const Text(
                        'Chọn các ca người chăm sóc thực hiện hằng tuần.',
                        style: TextStyle(
                          color: CareNestColors.muted,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 12),
                      BookingSchedulePicker(
                        days: _days,
                        timeSlots: _timeSlots,
                        selectedSlots: _selectedSlots,
                        slotKey: _slotKey,
                        onToggle: (day, timeSlot) {
                          setState(() {
                            final key = _slotKey(day, timeSlot);
                            if (!_selectedSlots.add(key)) {
                              _selectedSlots.remove(key);
                            }
                          });
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: _submitting
                        ? null
                        : () => Navigator.of(context).pop(),
                    child: const Text('Hủy'),
                  ),
                  const SizedBox(width: 10),
                  FilledButton.icon(
                    onPressed: _submitting || _loadingElders || _elders.isEmpty
                        ? null
                        : _submit,
                    icon: _submitting
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.send_outlined),
                    label: Text(_submitting ? 'Đang tạo...' : 'Gửi hợp đồng'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: CareNestColors.mist.withValues(alpha: .55),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: CareNestColors.border),
    ),
    child: Row(
      children: [
        Icon(icon, size: 18, color: CareNestColors.forest),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: CareNestColors.muted,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  color: CareNestColors.ink,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _ElderHelp extends StatelessWidget {
  const _ElderHelp({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: CareNestColors.peach.withValues(alpha: .15),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: CareNestColors.peach.withValues(alpha: .6)),
    ),
    child: Row(
      children: [
        const Icon(Icons.info_outline_rounded, color: CareNestColors.peach),
        const SizedBox(width: 10),
        Expanded(child: Text(message)),
      ],
    ),
  );
}
