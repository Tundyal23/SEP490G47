import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/utils/money_input.dart';
import '../../jobs/models/care_request_models.dart';
import '../data/booking_service.dart';
import '../models/booking_models.dart';

class CreateBookingDialog extends StatefulWidget {
  const CreateBookingDialog({
    super.key,
    required this.request,
    required this.careApplicationId,
    required this.caregiverName,
    this.service,
  });

  final CareRequestItem request;
  final String careApplicationId;
  final String caregiverName;
  final BookingService? service;

  @override
  State<CreateBookingDialog> createState() => _CreateBookingDialogState();
}

class _CreateBookingDialogState extends State<CreateBookingDialog> {
  final _formKey = GlobalKey<FormState>();
  final _rateController = TextEditingController();
  final _selectedSlots = <String>{};
  late final BookingService _service;
  late DateTime _startDate;
  late DateTime _endDate;
  var _submitting = false;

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

  @override
  void initState() {
    super.initState();
    _service = widget.service ?? BookingService();
    final today = DateUtils.dateOnly(DateTime.now());
    _startDate = today.add(const Duration(days: 1));
    _endDate = _startDate.add(const Duration(days: 30));
    final suggestedRate = widget.request.rateMin ?? widget.request.rateMax;
    if (suggestedRate != null && suggestedRate > 0) {
      _rateController.text = MoneyInput.format(suggestedRate);
    }
    for (final slot in widget.request.schedule) {
      _selectedSlots.add(_slotKey(slot.dayOfWeek, slot.timeSlot));
    }
  }

  @override
  void dispose() {
    _rateController.dispose();
    super.dispose();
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
      final slots = _selectedSlots.map((value) {
        final parts = value.split(':');
        return BookingScheduleSlot(
          dayOfWeek: int.parse(parts[0]),
          timeSlot: int.parse(parts[1]),
        );
      }).toList();
      await _service.createForApprovedApplication(
        CreateBookingInput(
          careApplicationId: widget.careApplicationId,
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
        constraints: const BoxConstraints(maxWidth: 680, maxHeight: 760),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 18, 10, 14),
              child: Row(
                children: [
                  const Icon(
                    Icons.description_outlined,
                    color: CareNestColors.forest,
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Tạo hợp đồng chăm sóc',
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
                        : () => Navigator.pop(context),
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
                      _ReadOnlySummary(
                        label: 'Công việc',
                        value: widget.request.title,
                        icon: Icons.work_outline_rounded,
                      ),
                      const SizedBox(height: 10),
                      _ReadOnlySummary(
                        label: 'Người chăm sóc',
                        value: widget.caregiverName,
                        icon: Icons.person_outline_rounded,
                      ),
                      const SizedBox(height: 18),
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
                          final children = [
                            BookingDateField(
                              label: 'Ngày bắt đầu',
                              value: _formatDate(_startDate),
                              onTap: () => _pickDate(isStartDate: true),
                            ),
                            BookingDateField(
                              label: 'Ngày kết thúc',
                              value: _formatDate(_endDate),
                              onTap: () => _pickDate(isStartDate: false),
                            ),
                          ];
                          if (compact) {
                            return Column(
                              children: [
                                children[0],
                                const SizedBox(height: 10),
                                children[1],
                              ],
                            );
                          }
                          return Row(
                            children: [
                              Expanded(child: children[0]),
                              const SizedBox(width: 12),
                              Expanded(child: children[1]),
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
                        : () => Navigator.pop(context),
                    child: const Text('Hủy'),
                  ),
                  const SizedBox(width: 10),
                  FilledButton.icon(
                    onPressed: _submitting ? null : _submit,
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

class _ReadOnlySummary extends StatelessWidget {
  const _ReadOnlySummary({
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

class BookingDateField extends StatelessWidget {
  const BookingDateField({
    super.key,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(12),
    child: InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        suffixIcon: const Icon(Icons.calendar_today_outlined, size: 18),
      ),
      child: Text(value),
    ),
  );
}

class BookingSchedulePicker extends StatelessWidget {
  const BookingSchedulePicker({
    super.key,
    required this.days,
    required this.timeSlots,
    required this.selectedSlots,
    required this.slotKey,
    required this.onToggle,
  });

  final List<({int value, String label})> days;
  final List<String> timeSlots;
  final Set<String> selectedSlots;
  final String Function(int dayOfWeek, int timeSlot) slotKey;
  final void Function(int dayOfWeek, int timeSlot) onToggle;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(8, 10, 8, 8),
    decoration: BoxDecoration(
      border: Border.all(color: CareNestColors.border),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Column(
      children: [
        Row(
          children: [
            const SizedBox(width: 44),
            for (final day in days)
              Expanded(
                child: Center(
                  child: Text(
                    day.label,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 5),
        for (var timeSlot = 0; timeSlot < timeSlots.length; timeSlot++)
          Padding(
            padding: const EdgeInsets.only(bottom: 5),
            child: Row(
              children: [
                SizedBox(
                  width: 44,
                  child: Text(
                    timeSlots[timeSlot],
                    style: const TextStyle(fontSize: 11),
                  ),
                ),
                for (final day in days)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: AspectRatio(
                        aspectRatio: 1,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: () => onToggle(day.value, timeSlot),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color:
                                  selectedSlots.contains(
                                    slotKey(day.value, timeSlot),
                                  )
                                  ? CareNestColors.forest
                                  : CareNestColors.mist.withValues(alpha: .55),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color:
                                    selectedSlots.contains(
                                      slotKey(day.value, timeSlot),
                                    )
                                    ? CareNestColors.forest
                                    : CareNestColors.border,
                              ),
                            ),
                            child:
                                selectedSlots.contains(
                                  slotKey(day.value, timeSlot),
                                )
                                ? const Icon(
                                    Icons.check_rounded,
                                    color: Colors.white,
                                    size: 17,
                                  )
                                : null,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    ),
  );
}
