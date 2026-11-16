import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../moderator/presentation/widgets/moderator_widgets.dart';
import '../data/finance_plan_service.dart';
import '../models/finance_plan_models.dart';

/// A full page form, following the sectioned plan editor used by NannyMatch.
class FinancePlanEditor extends StatefulWidget {
  const FinancePlanEditor({
    super.key,
    required this.service,
    required this.onCancel,
    required this.onSaved,
    this.plan,
  });

  final FinancePlanService service;
  final FinancePlan? plan;
  final VoidCallback onCancel;
  final VoidCallback onSaved;

  @override
  State<FinancePlanEditor> createState() => _FinancePlanEditorState();
}

class _FinancePlanEditorState extends State<FinancePlanEditor> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _description;
  late final TextEditingController _price;
  late final TextEditingController _duration;
  late final TextEditingController _features;
  late final TextEditingController _careLimit;
  late final TextEditingController _contactLimit;
  late final TextEditingController _applicationLimit;
  late final TextEditingController _listingDays;
  late String _role;
  late bool _active;
  late bool _featured;
  late bool _priority;
  late bool _recommendation;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final plan = widget.plan;
    _name = TextEditingController(text: plan?.name ?? '');
    _description = TextEditingController(text: plan?.description ?? '');
    _price = TextEditingController(
      text: plan == null ? '' : plan.price.toStringAsFixed(0),
    );
    _duration = TextEditingController(text: '${plan?.durationDays ?? 30}');
    _features = TextEditingController(text: plan?.features.join('\n') ?? '');
    _careLimit = TextEditingController(
      text: '${plan?.benefits['monthlyCareRequestLimit'] ?? 0}',
    );
    _contactLimit = TextEditingController(
      text: '${plan?.benefits['monthlyContactRequestLimit'] ?? 0}',
    );
    _applicationLimit = TextEditingController(
      text: '${plan?.benefits['monthlyApplicationLimit'] ?? 0}',
    );
    _listingDays = TextEditingController(
      text: '${plan?.benefits['listingDurationDays'] ?? 0}',
    );
    _role = plan?.targetRole == 'Caregiver' ? 'Caregiver' : 'Family';
    _active = plan?.isActive ?? true;
    _featured = _role == 'Caregiver' && plan?.benefits['featuredBadge'] == true;
    _priority =
        _role == 'Caregiver' && plan?.benefits['searchPriority'] == true;
    _recommendation = plan?.canUseRecommendation ?? false;
  }

  @override
  void dispose() {
    for (final controller in [
      _name,
      _description,
      _price,
      _duration,
      _features,
      _careLimit,
      _contactLimit,
      _applicationLimit,
      _listingDays,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  String? _required(String? value, {int minLength = 1}) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Vui lòng nhập thông tin này.';
    if (text.length < minLength) return 'Cần ít nhất $minLength ký tự.';
    return null;
  }

  String? _number(String? value, {required int min, required int max}) {
    final number = int.tryParse(value?.trim() ?? '');
    if (number == null || number < min || number > max) {
      return 'Nhập số từ $min đến $max.';
    }
    return null;
  }

  String? _validateFeatures(String? value) {
    final lines = (value ?? '')
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();
    if (lines.isEmpty) return 'Nhập ít nhất một tính năng.';
    if (lines.any((line) => line.length > 500)) {
      return 'Mỗi tính năng tối đa 500 ký tự.';
    }
    return null;
  }

  Future<void> _save() async {
    setState(() => _error = null);
    if (!_formKey.currentState!.validate()) return;
    final request = <String, dynamic>{
      'name': _name.text.trim(),
      'description': _description.text.trim(),
      'targetRole': _role,
      'price': int.parse(_price.text.trim()),
      'durationDays': int.parse(_duration.text.trim()),
      'features': _features.text
          .split('\n')
          .map((line) => line.trim())
          .where((line) => line.isNotEmpty)
          .toList(),
      'benefits': {
        'monthlyCareRequestLimit': _role == 'Family'
            ? int.parse(_careLimit.text.trim())
            : 0,
        'monthlyContactRequestLimit': _role == 'Family'
            ? int.parse(_contactLimit.text.trim())
            : 0,
        'monthlyApplicationLimit': _role == 'Caregiver'
            ? int.parse(_applicationLimit.text.trim())
            : 0,
        'listingDurationDays': _role == 'Family'
            ? int.parse(_listingDays.text.trim())
            : 0,
        'featuredBadge': _role == 'Caregiver' && _featured,
        'searchPriority': _role == 'Caregiver' && _priority,
      },
      'canUseRecommendation': _recommendation,
      'isActive': _active,
    };
    setState(() => _saving = true);
    try {
      if (widget.plan == null) {
        await widget.service.create(request);
      } else {
        await widget.service.update(widget.plan!.id, request);
      }
      if (mounted) {
        widget.onSaved();
      }
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Không thể lưu gói. Vui lòng thử lại.');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.plan != null;
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1040),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 20,
                runSpacing: 14,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'QUẢN LÝ GÓI ĐĂNG KÝ',
                        style: TextStyle(
                          color: CareNestColors.forest,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        editing ? 'Chỉnh sửa gói đăng ký' : 'Tạo gói đăng ký',
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Thiết lập giá, thời hạn, tính năng và quyền lợi của gói.',
                      ),
                    ],
                  ),
                  OutlinedButton.icon(
                    onPressed: _saving ? null : widget.onCancel,
                    icon: const Icon(Icons.arrow_back, size: 18),
                    label: const Text('Quay lại danh sách'),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              if (_error != null) ...[
                ModeratorErrorPanel(
                  message: _error!,
                  onRetry: () => setState(() => _error = null),
                ),
                const SizedBox(height: 16),
              ],
              _section(
                title: 'Thông tin cơ bản',
                subtitle:
                    'Nhập thông tin hiển thị cho khách hàng khi chọn gói.',
                child: Column(
                  children: [
                    _pair(
                      _field(
                        'Tên gói *',
                        _name,
                        maxLength: 100,
                        validator: (value) => _required(value, minLength: 2),
                      ),
                      _fieldWidget(
                        'Dành cho *',
                        DropdownButtonFormField<String>(
                          initialValue: _role,
                          isExpanded: true,
                          decoration: _decoration(),
                          items: const [
                            DropdownMenuItem(
                              value: 'Family',
                              child: Text('Gia đình'),
                            ),
                            DropdownMenuItem(
                              value: 'Caregiver',
                              child: Text('Người chăm sóc'),
                            ),
                          ],
                          onChanged: _saving || editing
                              ? null
                              : (value) {
                                  if (value != null) {
                                    setState(() {
                                      _role = value;
                                      _features.clear();
                                      if (value == 'Family') {
                                        _featured = false;
                                        _priority = false;
                                      }
                                    });
                                  }
                                },
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    _field(
                      'Mô tả',
                      _description,
                      maxLength: 500,
                      maxLines: 3,
                      hint: 'Mô tả ngắn về gói đăng ký',
                    ),
                    const SizedBox(height: 18),
                    _pair(
                      _field(
                        'Giá gói (đ) *',
                        _price,
                        hint: 'Ví dụ: 150000',
                        numeric: true,
                        validator: (value) =>
                            _number(value, min: 0, max: 999999999),
                      ),
                      _field(
                        'Thời hạn (ngày) *',
                        _duration,
                        numeric: true,
                        validator: (value) => _number(value, min: 1, max: 3650),
                      ),
                    ),
                    const SizedBox(height: 18),
                    _field(
                      'Tính năng *',
                      _features,
                      maxLines: 5,
                      hint: 'Mỗi tính năng một dòng',
                      helper: _role == 'Family'
                          ? 'Mỗi dòng là một tính năng dành cho Gia đình.'
                          : 'Mỗi dòng là một tính năng dành cho Người chăm sóc.',
                      validator: _validateFeatures,
                    ),
                    if (!editing) ...[
                      const SizedBox(height: 16),
                      _hint(
                        'Mã gói và thứ tự hiển thị được tạo tự động khi lưu.',
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 18),
              _section(
                title: 'Quyền lợi',
                subtitle: _role == 'Family'
                    ? 'Quyền lợi áp dụng cho tài khoản Gia đình.'
                    : 'Quyền lợi áp dụng cho tài khoản Người chăm sóc.',
                child: Column(
                  children: [
                    if (_role == 'Family') ...[
                      _pair(
                        _field(
                          'Yêu cầu chăm sóc mỗi tháng',
                          _careLimit,
                          numeric: true,
                          helper: 'Nhập 0 nếu không giới hạn số yêu cầu chăm sóc.',
                          validator: (value) =>
                              _number(value, min: 0, max: 1000),
                        ),
                        _field(
                          'Lượt yêu cầu liên hệ mỗi tháng',
                          _contactLimit,
                          numeric: true,
                          helper: 'Nhập 0 nếu không giới hạn lượt liên hệ.',
                          validator: (value) =>
                              _number(value, min: 0, max: 1000),
                        ),
                      ),
                      const SizedBox(height: 16),
                      _pair(
                        _field(
                          'Thời hạn hiển thị yêu cầu (ngày)',
                          _listingDays,
                          numeric: true,
                          validator: (value) =>
                              _number(value, min: 0, max: 3650),
                        ),
                        const SizedBox.shrink(),
                      ),
                    ]
                    else ...[
                      _pair(
                        _field(
                          'Lượt ứng tuyển mỗi tháng',
                          _applicationLimit,
                          numeric: true,
                          helper: 'Nhập 0 nếu không giới hạn lượt ứng tuyển.',
                          validator: (value) =>
                              _number(value, min: 0, max: 1000),
                        ),
                        const SizedBox.shrink(),
                      ),
                      const SizedBox(height: 16),
                      _switch(
                        'Huy hiệu hồ sơ nổi bật',
                        _featured,
                        (value) => setState(() => _featured = value),
                      ),
                      _switch(
                        'Ưu tiên trong kết quả tìm kiếm',
                        _priority,
                        (value) => setState(() => _priority = value),
                      ),
                    ],
                    _switch(
                      _role == 'Family'
                          ? 'Gợi ý người chăm sóc phù hợp'
                          : 'Gợi ý công việc chăm sóc phù hợp',
                      _recommendation,
                      (value) => setState(() => _recommendation = value),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              _section(
                title: 'Trạng thái',
                subtitle:
                    'Gói đang hoạt động sẽ hiển thị cho lượt đăng ký mới.',
                child: _switch(
                  'Cho phép đăng ký gói này',
                  _active,
                  (value) => setState(() => _active = value),
                ),
              ),
              const SizedBox(height: 22),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 12,
                runSpacing: 12,
                children: [
                  OutlinedButton(
                    onPressed: _saving ? null : widget.onCancel,
                    child: const Text('Hủy'),
                  ),
                  FilledButton.icon(
                    onPressed: _saving ? null : _save,
                    icon: _saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.save_outlined),
                    label: Text(
                      _saving
                          ? 'Đang lưu...'
                          : editing
                          ? 'Lưu thay đổi'
                          : 'Tạo gói đăng ký',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _section({
    required String title,
    required String subtitle,
    required Widget child,
  }) => ModeratorPanel(
    padding: const EdgeInsets.all(24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w800,
            color: CareNestColors.forestDark,
          ),
        ),
        const SizedBox(height: 4),
        Text(subtitle, style: const TextStyle(color: CareNestColors.muted)),
        const SizedBox(height: 22),
        child,
      ],
    ),
  );

  Widget _pair(Widget first, Widget second) => LayoutBuilder(
    builder: (context, constraints) => constraints.maxWidth < 640
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              first,
              if (second is! SizedBox) ...[const SizedBox(height: 18), second],
            ],
          )
        : Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: first),
              const SizedBox(width: 18),
              Expanded(child: second),
            ],
          ),
  );

  Widget _field(
    String label,
    TextEditingController controller, {
    int? maxLength,
    int maxLines = 1,
    bool numeric = false,
    String? hint,
    String? helper,
    String? Function(String?)? validator,
  }) => _fieldWidget(
    label,
    TextFormField(
      controller: controller,
      maxLength: maxLength,
      maxLines: maxLines,
      keyboardType: numeric
          ? TextInputType.number
          : maxLines > 1
          ? TextInputType.multiline
          : TextInputType.text,
      inputFormatters: numeric
          ? [FilteringTextInputFormatter.digitsOnly]
          : null,
      decoration: _decoration(hint: hint, helper: helper),
      validator: validator,
    ),
  );

  Widget _fieldWidget(String label, Widget input) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        label,
        style: const TextStyle(
          fontWeight: FontWeight.w700,
          color: CareNestColors.forestDark,
        ),
      ),
      const SizedBox(height: 8),
      input,
    ],
  );

  InputDecoration _decoration({String? hint, String? helper}) =>
      InputDecoration(
        hintText: hint,
        helperText: helper,
        helperMaxLines: 2,
        counterText: '',
        filled: true,
        fillColor: const Color(0xFFF7FAF8),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      );

  Widget _hint(String message) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: const Color(0xFFFFF6EA),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      children: [
        const Icon(Icons.info_outline, size: 18, color: Color(0xFFB56A2A)),
        const SizedBox(width: 8),
        Expanded(child: Text(message)),
      ],
    ),
  );

  Widget _switch(
    String label,
    bool value,
    ValueChanged<bool> onChanged,
  ) => Material(
    color: Colors.transparent,
    child: SwitchListTile.adaptive(
      contentPadding: EdgeInsets.zero,
      title: Text(label),
      value: value,
      onChanged: _saving ? null : onChanged,
    ),
  );
}
