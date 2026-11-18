import 'dart:math' as math;

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/network/api_client.dart';
import '../../auth/presentation/login_screen.dart';
import '../../../shared/widgets/carenest_account_trigger.dart';
import '../../../shared/widgets/site_chrome.dart';
import '../../../shared/utils/money_input.dart';
import '../data/profile_service.dart';
import '../models/avatar_selection.dart';
import '../models/caregiver_onboarding.dart';

class CaregiverProfileForm extends StatefulWidget {
  const CaregiverProfileForm({
    super.key,
    this.onboarding = false,
    this.initialSection = 'personal',
    this.singlePageEdit = false,
    this.service,
  });
  final bool onboarding;
  final String initialSection;
  final bool singlePageEdit;
  final ProfileService? service;
  @override
  State<CaregiverProfileForm> createState() => _CaregiverProfileFormState();
}

class _CaregiverProfileFormState extends State<CaregiverProfileForm> {
  late final service = widget.service ?? ProfileService();
  final forms = List.generate(4, (_) => GlobalKey<FormState>());
  final fields = <String, TextEditingController>{};
  final selected = <String, int?>{};
  final schedule = WeeklyAvailability();
  Map<String, dynamic>? profile;
  CaregiverOptions? options;
  List<CareSkill> skills = [];
  List<Map<String, dynamic>> locations = [];
  String? city, district, ward, error;
  DateTime? birth;
  int? gender, education;
  AvatarSelection? avatar;
  bool loading = true,
      saving = false,
      draft = false,
      dirty = false,
      leaving = false;
  int step = 0;
  static const titles = [
    'Thông tin cá nhân',
    'Kinh nghiệm và kỳ vọng công việc',
    'Kỹ năng chăm sóc người cao tuổi',
    'Chọn lịch làm việc',
  ];
  TextEditingController c(String k) =>
      fields.putIfAbsent(k, () => TextEditingController());
  String text(String k) => c(k).text.trim();
  int section(String value) => switch (value) {
    'profile' || 'experience' || 'CaregiverProfile' => 1,
    'skills' || 'CaregiverSkills' => 2,
    'availability' || 'CaregiverAvailability' => 3,
    _ => 0,
  };
  @override
  void initState() {
    super.initState();
    step = section(widget.initialSection);
    load();
  }

  @override
  void dispose() {
    for (final v in fields.values) {
      v.dispose();
    }
    super.dispose();
  }

  Future<void> load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final p = await service.profile();
      if (!(p['roles'] as List? ?? []).contains('Caregiver')) {
        throw const ApiException('Tài khoản không có vai trò người chăm sóc.');
      }
      final values = await Future.wait<dynamic>([
        service.caregiverOptions(),
        service.caregiverSkills(),
        service.locations(),
      ]);
      if (!mounted) return;
      options = CaregiverOptions.fromJson(values[0] as Map<String, dynamic>);
      skills = (values[1] as List<Map<String, dynamic>>)
          .map(CareSkill.fromJson)
          .where((s) => s.isElderCare)
          .toList();
      locations = values[2] as List<Map<String, dynamic>>;
      if (locations.isEmpty) {
        throw const ApiException(
          'Chưa tải được danh mục địa chỉ. Vui lòng thử lại.',
        );
      }
      profile = p;
      for (final k in [
        'phoneNumber',
        'address',
        'bio',
        'yearsOfExperience',
        'expectedSalaryMin',
        'expectedSalaryMax',
        'maxTravelDistance',
      ]) {
        c(k).text = k.startsWith('expectedSalary')
            ? MoneyInput.format(p[k])
            : p[k]?.toString() ?? '';
      }
      c('name').text = '${p['firstName'] ?? ''} ${p['lastName'] ?? ''}'.trim();
      birth = DateTime.tryParse(p['dateOfBirth']?.toString() ?? '');
      setBirthText();
      gender = p['gender'] as int?;
      education = p['educationLevel'] as int?;
      city = p['city'] as String?;
      district = p['district'] as String?;
      ward = p['ward'] as String?;
      selected.clear();
      for (final s in p['skills'] as List? ?? []) {
        selected[s['skillId'] as String] = s['proficiencyLevel'] as int?;
      }
      schedule.restore(p['availabilities'] as List? ?? []);
    } catch (e) {
      handle(e);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  void handle(Object e) {
    if (!mounted) return;
    if (e is ApiException && e.unauthorized) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (_) => false,
      );
    } else {
      setState(() => error = e.toString());
    }
  }

  void setBirthText() {
    c('birth').text = birth == null
        ? ''
        : '${birth!.day.toString().padLeft(2, '0')}/${birth!.month.toString().padLeft(2, '0')}/${birth!.year}';
  }

  DateTime get adultDate {
    final now = DateTime.now();
    final year = now.year - (options?.minimumAge ?? 18);
    return DateTime(
      year,
      now.month,
      math.min(now.day, DateTime(year, now.month + 1, 0).day),
    );
  }

  int get age {
    if (birth == null) return 0;
    final now = DateTime.now();
    return now.year -
        birth!.year -
        ((now.month < birth!.month ||
                (now.month == birth!.month && now.day < birth!.day))
            ? 1
            : 0);
  }

  Future<void> pickBirth() async {
    final last = adultDate;
    final date = await showDatePicker(
      context: context,
      firstDate: DateTime(1900),
      lastDate: last,
      initialDate: birth != null && !birth!.isAfter(last) && birth!.year >= 1900
          ? birth!
          : last,
    );
    if (date != null && mounted) {
      setState(() {
        birth = date;
        setBirthText();
        dirty = true;
      });
    }
  }

  Future<void> pickImage() async {
    try {
      final file = await openFile(
        acceptedTypeGroups: [
          const XTypeGroup(
            label: 'Ảnh',
            extensions: ['jpg', 'jpeg', 'png', 'webp'],
          ),
        ],
      );
      if (file == null) return;
      if (await file.length() > AvatarSelection.maxBytes) {
        throw const ApiException('Ảnh không được vượt quá 5 MB.');
      }
      final image = AvatarSelection(file.name, await file.readAsBytes());
      final message = image.validate();
      if (message != null) {
        throw ApiException(message);
      }
      if (mounted) {
        setState(() {
          avatar = image;
          dirty = true;
        });
      }
    } catch (e) {
      handle(e);
    }
  }

  List<Map<String, dynamic>> children(
    List<Map<String, dynamic>> source,
    String? name,
    String key,
  ) {
    for (final item in source) {
      if (item['name'] == name) {
        return (item[key] as List? ?? [])
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
      }
    }
    return [];
  }

  List<Map<String, dynamic>> get districts =>
      children(locations, city, 'districts');
  List<Map<String, dynamic>> get wards =>
      children(districts, district, 'wards');
  String? validate(String key, String value) {
    if (value.isEmpty) {
      return !draft || key == 'name' ? 'Vui lòng nhập thông tin.' : null;
    }
    if (key == 'name' &&
        (value.split(RegExp(r'\s+')).length < 2 || value.length > 200)) {
      return 'Nhập đầy đủ họ và tên (tối đa 200 ký tự).';
    }
    if (key == 'name') {
      final parts = value.split(RegExp(r'\s+'));
      if (parts.last.length > 100 ||
          parts.sublist(0, parts.length - 1).join(' ').length > 100) {
        return 'Phần họ và phần tên mỗi phần tối đa 100 ký tự.';
      }
    }
    if (key == 'address' && value.length > 500) {
      return 'Địa chỉ tối đa 500 ký tự.';
    }
    if (key == 'phoneNumber' &&
        !RegExp(r'^0[35789][0-9]{8}$').hasMatch(value)) {
      return 'Nhập 10 chữ số, bắt đầu bằng 03, 05, 07, 08 hoặc 09.';
    }
    if (key == 'birth' && (birth == null || birth!.isAfter(adultDate))) {
      return 'Người chăm sóc phải đủ ${options!.minimumAge} tuổi.';
    }
    if (key == 'bio' && value.length > 2000) {
      return 'Tối đa 2.000 ký tự.';
    }
    if ([
      'yearsOfExperience',
      'maxTravelDistance',
      'expectedSalaryMin',
      'expectedSalaryMax',
    ].contains(key)) {
      final n = key.startsWith('expectedSalary')
          ? MoneyInput.parse(value)
          : num.tryParse(value);
      if (n == null || !n.isFinite) {
        return 'Nhập số hợp lệ.';
      }
      if (key == 'yearsOfExperience' &&
          (int.tryParse(value) == null ||
              n < 0 ||
              n >
                  math.min(
                    options!.maximumExperience,
                    math.max(0, age - options!.minimumAge),
                  ))) {
        return 'Kinh nghiệm phải phù hợp với tuổi (từ 18 tuổi).';
      }
      if (key == 'maxTravelDistance' &&
          (int.tryParse(value) == null ||
              n < 0 ||
              n > options!.maximumDistance)) {
        return 'Khoảng cách từ 0 đến ${options!.maximumDistance} km.';
      }
      if (key.startsWith('expectedSalary') &&
          (n < options!.minimumRate || n > options!.maximumRate)) {
        return 'Lương từ ${options!.minimumRate.toInt()} đến ${options!.maximumRate.toInt()} ${options!.rateUnitLabel}.';
      }
      if (key == 'expectedSalaryMax' &&
          n < (MoneyInput.parse(text('expectedSalaryMin')) ?? 0)) {
        return 'Lương đến phải lớn hơn hoặc bằng lương từ.';
      }
    }
    return null;
  }

  Widget input(
    String key,
    String label, {
    int lines = 1,
    bool number = false,
    bool readOnly = false,
    VoidCallback? onTap,
  }) {
    final isCurrency = key.startsWith('expectedSalary');
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: TextFormField(
        key: ValueKey('caregiver-$key'),
        controller: c(key),
        enabled: !saving,
        maxLines: lines,
        readOnly: readOnly,
        onTap: onTap,
        keyboardType: number ? TextInputType.number : TextInputType.text,
        inputFormatters: isCurrency ? [MoneyInput.digitsOnly] : null,
        onTapOutside: isCurrency
            ? (_) => MoneyInput.formatController(c(key))
            : null,
        decoration: InputDecoration(
          labelText: label,
          errorMaxLines: 3,
          suffixIcon: key == 'birth'
              ? const Icon(Icons.calendar_month_outlined)
              : null,
        ),
        validator: (v) => validate(key, v?.trim() ?? ''),
        onChanged: (_) => dirty = true,
      ),
    );
  }

  Widget columns(Widget a, Widget b) => LayoutBuilder(
    builder: (_, s) => s.maxWidth < 560
        ? Column(children: [a, b])
        : Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: a),
              const SizedBox(width: 18),
              Expanded(child: b),
            ],
          ),
  );
  Widget dropdown<T>(
    String label,
    T? value,
    List<DropdownMenuItem<T>> items,
    ValueChanged<T?> change, {
    bool required = true,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 20),
    child: DropdownButtonFormField<T>(
      key: ValueKey('$label-$value'),
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(labelText: label, errorMaxLines: 3),
      items: items,
      onChanged: saving
          ? null
          : (v) {
              setState(() {
                change(v);
                dirty = true;
              });
            },
      validator: (v) =>
          !draft && required && v == null ? 'Vui lòng chọn thông tin.' : null,
    ),
  );
  Widget addressSelect(
    String label,
    String? value,
    List<Map<String, dynamic>> source,
    ValueChanged<String?> change, {
    bool required = true,
  }) {
    final names = source.map((e) => e['name'] as String).toSet();
    return dropdown<String>(
      label,
      names.contains(value) ? value : null,
      names
          .map(
            (n) => DropdownMenuItem(
              value: n,
              child: Text(n, overflow: TextOverflow.ellipsis),
            ),
          )
          .toList(),
      change,
      required: required,
    );
  }

  Widget card(
    String title,
    List<Widget> body, {
    Color background = Colors.white,
  }) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: CareNestColors.border),
    ),
    child: Material(
      type: MaterialType.transparency,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 22),
          ...body,
        ],
      ),
    ),
  );
  Widget avatarEditor({bool sidebar = false}) => Container(
    padding: EdgeInsets.all(sidebar ? 16 : 14),
    margin: sidebar ? EdgeInsets.zero : const EdgeInsets.only(bottom: 24),
    decoration: BoxDecoration(
      color: CareNestColors.cream,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: CareNestColors.border),
    ),
    child: Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: avatar != null
              ? Image.memory(
                  avatar!.bytes,
                  width: 72,
                  height: 72,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const Icon(Icons.person, size: 64),
                )
              : profile!['avatarUrl'] != null
              ? Image.network(
                  profile!['avatarUrl'] as String,
                  width: 72,
                  height: 72,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const Icon(Icons.person, size: 64),
                )
              : const Icon(
                  Icons.person_outline,
                  size: 64,
                  color: CareNestColors.muted,
                ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 40),
                  textStyle: const TextStyle(
                    fontFamily: 'Lato',
                    fontFamilyFallback: ['Arial'],
                  ),
                ),
                onPressed: saving ? null : pickImage,
                child: const Text('Chọn ảnh'),
              ),
              if (sidebar) const SizedBox(height: 6),
              Text(
                avatar?.filename ??
                    (sidebar && profile!['avatarUrl'] != null
                        ? 'Ảnh đại diện hiện tại'
                        : 'Ảnh đại diện (không bắt buộc)'),
                overflow: TextOverflow.ellipsis,
              ),
              if (sidebar) const SizedBox(height: 4),
              const Text(
                'JPG, PNG, WebP • Tối đa 5 MB',
                style: TextStyle(fontSize: 12, color: CareNestColors.muted),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget genderSelector() => FormField<int>(
    initialValue: gender,
    validator: (value) => value == null ? 'Vui lòng chọn giới tính.' : null,
    builder: (field) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Giới tính *'),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: SizedBox(
            width: 240,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                border: Border.all(color: CareNestColors.border),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Row(
                children: [
                  for (final option in const {0: 'Nam', 1: 'Nữ'}.entries)
                    Expanded(
                      child: TextButton(
                        onPressed: saving
                            ? null
                            : () {
                                setState(() {
                                  gender = option.key;
                                  dirty = true;
                                });
                                field.didChange(option.key);
                              },
                        style: TextButton.styleFrom(
                          minimumSize: const Size(0, 36),
                          foregroundColor: gender == option.key
                              ? Colors.white
                              : CareNestColors.forest,
                          backgroundColor: gender == option.key
                              ? CareNestColors.forest
                              : Colors.transparent,
                          shape: const StadiumBorder(),
                        ),
                        child: Text(option.value),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        if (field.hasError) ...[
          const SizedBox(height: 6),
          Text(
            field.errorText!,
            style: TextStyle(
              color: Theme.of(context).colorScheme.error,
              fontSize: 12,
            ),
          ),
        ],
      ],
    ),
  );

  Widget personal() => card('Thông tin cá nhân', [
    input('name', 'Họ và tên *'),
    if (!widget.singlePageEdit) avatarEditor(),
    columns(
      input('phoneNumber', 'Số điện thoại *'),
      input('birth', 'Ngày sinh *', readOnly: true, onTap: pickBirth),
    ),
    if (widget.singlePageEdit) ...[
      genderSelector(),
      const SizedBox(height: 20),
    ] else
      dropdown<int>('Giới tính *', gender, [
        for (final e in {0: 'Nam', 1: 'Nữ', 2: 'Khác'}.entries)
          DropdownMenuItem(value: e.key, child: Text(e.value)),
      ], (v) => gender = v),
    input('address', 'Địa chỉ chi tiết *'),
    columns(
      addressSelect('Tỉnh / Thành phố *', city, locations, (v) {
        city = v;
        district = null;
        ward = null;
      }),
      addressSelect('Quận / Huyện *', district, districts, (v) {
        district = v;
        ward = null;
      }),
    ),
    const Text(
      'Giấy tờ định danh và chứng chỉ được quản lý trong quy trình xác minh riêng.',
      style: TextStyle(color: CareNestColors.muted, fontSize: 13),
    ),
  ]);
  Widget experience() => card('Kinh nghiệm và kỳ vọng công việc', [
    input('bio', 'Giới thiệu bản thân *', lines: 4),
    columns(
      input('yearsOfExperience', 'Số năm kinh nghiệm *', number: true),
      dropdown<int>(
        'Trình độ học vấn *',
        options!.education.any((e) => e.value == education) ? education : null,
        [
          for (final e in options!.education)
            DropdownMenuItem(value: e.value, child: Text(e.label)),
        ],
        (v) => education = v,
      ),
    ),
    columns(
      input(
        'expectedSalaryMin',
        'Lương từ (${options!.rateUnitLabel}) *',
        number: true,
      ),
      input(
        'expectedSalaryMax',
        'Lương đến (${options!.rateUnitLabel}) *',
        number: true,
      ),
    ),
    Text(
      'Lương hợp lệ từ ${options!.minimumRate.toInt()} đến ${options!.maximumRate.toInt()} ${options!.rateUnitLabel}.',
      style: const TextStyle(color: CareNestColors.muted),
    ),
    const SizedBox(height: 24),
    input(
      'maxTravelDistance',
      'Khoảng cách di chuyển tối đa (km) *',
      number: true,
    ),
  ]);
  Widget skillStep() => Column(
    children: [
      if (!widget.singlePageEdit) ...[
        Container(
          width: 100,
          height: 100,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: CareNestColors.cream,
          ),
          child: const Icon(
            Icons.volunteer_activism_outlined,
            size: 48,
            color: CareNestColors.forest,
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          decoration: BoxDecoration(
            color: CareNestColors.cream,
            border: Border.all(color: CareNestColors.border),
            borderRadius: BorderRadius.circular(24),
          ),
          child: const Text(
            'Bạn có những kỹ năng gì?',
            style: TextStyle(fontSize: 20, color: CareNestColors.forest),
          ),
        ),
        const SizedBox(height: 28),
      ],
      card('Chọn kỹ năng chăm sóc chính của bạn', [
        if (skills.isEmpty)
          const Text(
            'Chưa có kỹ năng phù hợp. Vui lòng liên hệ quản trị viên hoặc thử tải lại.',
          ),
        LayoutBuilder(
          builder: (_, s) => Wrap(
            spacing: 16,
            runSpacing: 12,
            children: [
              for (final skill in skills)
                SizedBox(
                  width: s.maxWidth >= 580 ? (s.maxWidth - 16) / 2 : s.maxWidth,
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: selected.containsKey(skill.id)
                            ? CareNestColors.forest
                            : CareNestColors.border,
                      ),
                    ),
                    child: Column(
                      children: [
                        CheckboxListTile(
                          key: ValueKey('skill-${skill.id}'),
                          controlAffinity: ListTileControlAffinity.leading,
                          title: Text(skill.label),
                          value: selected.containsKey(skill.id),
                          onChanged: saving
                              ? null
                              : (v) => setState(() {
                                  dirty = true;
                                  if (v == true) {
                                    selected[skill.id] = null;
                                  } else {
                                    selected.remove(skill.id);
                                  }
                                }),
                        ),
                        if (selected.containsKey(skill.id))
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: dropdown<int>(
                              'Trình độ (tùy chọn)',
                              options!.proficiency.any(
                                    (e) => e.value == selected[skill.id],
                                  )
                                  ? selected[skill.id]
                                  : null,
                              [
                                const DropdownMenuItem<int>(
                                  value: null,
                                  child: Text('Chưa chọn trình độ'),
                                ),
                                for (final e in options!.proficiency)
                                  DropdownMenuItem(
                                    value: e.value,
                                    child: Text(e.label),
                                  ),
                              ],
                              (v) => selected[skill.id] = v,
                              required: false,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (selected.keys.any((id) => !skills.any((s) => s.id == id)))
          const Padding(
            padding: EdgeInsets.only(top: 16),
            child: Text(
              'Hồ sơ có kỹ năng cũ không còn trong danh mục. Hãy tải lại hoặc liên hệ quản trị viên để cập nhật; hệ thống giữ nguyên dữ liệu này.',
            ),
          ),
      ], background: CareNestColors.cream),
    ],
  );
  Widget scheduleStep() => card('Lịch tuần', [
    const Text('Chọn các khung giờ bạn có thể nhận việc.'),
    const SizedBox(height: 20),
    dropdown<ScheduleTemplate>(
      'Mẫu lịch nhanh',
      schedule.template,
      [
        for (final t in ScheduleTemplate.values)
          DropdownMenuItem(value: t, child: Text(t.label)),
      ],
      (v) {
        if (v != null) schedule.apply(v);
      },
      required: false,
    ),
    const Text(
      'Chọn mẫu để tự động tích lịch. Bạn vẫn có thể chỉnh từng ô bên dưới.',
      style: TextStyle(color: CareNestColors.muted),
    ),
    const SizedBox(height: 20),
    weeklyGrid(),
    const SizedBox(height: 18),
    Text('Đã chọn ${schedule.selected.length} khung giờ / tuần.'),
  ]);
  Widget weeklyGrid() => LayoutBuilder(
    builder: (_, constraints) {
      final compact = constraints.maxWidth < 520;
      final labelWidth = compact ? 52.0 : 100.0;
      final cellHeight = compact ? 40.0 : 60.0;
      final cellPadding = compact ? 2.0 : 6.0;
      Widget cell(int day, int slot) => Expanded(
        child: Padding(
          padding: EdgeInsets.all(cellPadding),
          child: Semantics(
            label:
                '${WeeklyAvailability.dayLabels[WeeklyAvailability.days.indexOf(day)]}, ${WeeklyAvailability.slotLabels[slot]}',
            checked: schedule.contains(day, slot),
            button: true,
            child: InkWell(
              key: ValueKey('slot-$day-$slot'),
              borderRadius: BorderRadius.circular(compact ? 10 : 14),
              onTap: saving
                  ? null
                  : () => setState(() {
                      schedule.toggle(day, slot);
                      dirty = true;
                    }),
              child: Container(
                height: compact ? 34 : 48,
                decoration: BoxDecoration(
                  color: schedule.contains(day, slot)
                      ? CareNestColors.forest
                      : CareNestColors.mist,
                  borderRadius: BorderRadius.circular(compact ? 10 : 14),
                  border: Border.all(color: CareNestColors.border),
                ),
                child: schedule.contains(day, slot)
                    ? const Icon(Icons.check, color: Colors.white)
                    : null,
              ),
            ),
          ),
        ),
      );
      return Column(
        children: [
          Row(
            children: [
              SizedBox(width: labelWidth),
              for (final label in WeeklyAvailability.dayLabels)
                Expanded(
                  child: SizedBox(
                    height: compact ? 34 : 44,
                    child: Center(
                      child: Text(
                        label,
                        style: TextStyle(fontSize: compact ? 10 : 14),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          for (var slot = 0; slot < 4; slot++)
            Row(
              children: [
                SizedBox(
                  width: labelWidth,
                  height: cellHeight,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      WeeklyAvailability.slotLabels[slot],
                      style: TextStyle(fontSize: compact ? 10 : 14),
                    ),
                  ),
                ),
                for (final day in WeeklyAvailability.days) cell(day, slot),
              ],
            ),
        ],
      );
    },
  );
  bool validateStep(int index) {
    final valid = forms[index].currentState!.validate();
    if (!valid) return false;
    if (index == 2 &&
        selected.keys.any((id) => !skills.any((s) => s.id == id))) {
      error = 'Danh mục kỹ năng đã thay đổi. Vui lòng liên hệ quản trị viên trước khi lưu để giữ đúng dữ liệu.';
      return false;
    }
    if (!draft && index == 2 && selected.isEmpty) {
      error = 'Chọn ít nhất một kỹ năng chăm sóc.';
      return false;
    }
    if (!draft && index == 3 && schedule.selected.isEmpty) {
      error = 'Chọn ít nhất một khung giờ làm việc.';
      return false;
    }
    return true;
  }

  void next() {
    draft = false;
    setState(() {
      error = null;
      if (validateStep(step)) {
        step++;
      }
    });
  }

  Future<void> exit() async {
    if (saving) return;
    if (dirty) {
      final yes = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Rời khỏi biểu mẫu?'),
          content: const Text(
            'Thông tin chưa lưu sẽ bị mất. Bạn có thể chọn “Lưu và thoát” để tiếp tục sau.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Ở lại'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Rời khỏi'),
            ),
          ],
        ),
      );
      if (yes != true) return;
    }
    if (!mounted) return;
    if (widget.onboarding) {
      await logout();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (_) => false,
      );
    } else {
      setState(() => leaving = true);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.pop(context);
      });
    }
  }

  Future<void> logout() async {
    try {
      await service.client.logout();
    } catch (_) {
      // ApiClient clears the local session even if the logout request fails.
    }
  }

  Future<void> save({bool asDraft = false}) async {
    if (saving) return;
    draft = asDraft;
    error = null;
    for (var i = 0; i < 4; i++) {
      if (!validateStep(i)) {
        setState(() => step = i);
        return;
      }
    }
    if (profile!['rateType'] != null &&
        profile!['rateType'] != options!.rateType) {
      setState(
        () => error = 'Hồ sơ đang dùng chu kỳ lương khác. Vui lòng liên hệ quản trị viên trước khi cập nhật lương tháng.',
      );
      return;
    }
    if (birth == null &&
        ([
              'bio',
              'yearsOfExperience',
              'expectedSalaryMin',
              'expectedSalaryMax',
              'maxTravelDistance',
            ].any((k) => text(k).isNotEmpty) ||
            education != null)) {
      setState(() {
        step = 0;
        error = 'Vui lòng chọn ngày sinh trước khi lưu kinh nghiệm.';
      });
      return;
    }
    setState(() => saving = true);
    bool partial = false;
    var savingSection = 'thông tin cá nhân';
    try {
      final parts = text('name').split(RegExp(r'\s+'));
      final professional = <String, dynamic>{
        'bio': text('bio').isEmpty ? null : text('bio'),
        'yearsOfExperience': int.tryParse(text('yearsOfExperience')),
        'educationLevel': education,
        'expectedSalaryMin': MoneyInput.parse(text('expectedSalaryMin')),
        'expectedSalaryMax': MoneyInput.parse(text('expectedSalaryMax')),
        'maxTravelDistance': int.tryParse(text('maxTravelDistance')),
      };
      final originalName = '${profile!['firstName']} ${profile!['lastName']}'
          .trim();
      final address =
          wards.where((e) => e['name'] == ward).firstOrNull ??
          districts.where((e) => e['name'] == district).firstOrNull ??
          locations.where((e) => e['name'] == city).firstOrNull;
      await service.savePersonal({
        'firstName': text('name') == originalName
            ? profile!['firstName']
            : parts.sublist(0, parts.length - 1).join(' '),
        'lastName': text('name') == originalName
            ? profile!['lastName']
            : parts.last,
        'phoneNumber': text('phoneNumber').isEmpty ? null : text('phoneNumber'),
        'dateOfBirth': birth?.toIso8601String().split('T').first,
        'gender': gender,
        'city': city,
        'district': district,
        'ward': ward,
        'address': text('address').isEmpty ? null : text('address'),
        'latitude': address?['latitude'],
        'longitude': address?['longitude'],
        ...professional,
      });
      partial = true;
      if (avatar != null) {
        savingSection = 'ảnh đại diện';
        final url = await service.uploadAvatar(avatar!.toFile());
        profile!['avatarUrl'] = url;
        avatar = null;
      }
      if (birth != null) {
        savingSection = 'kinh nghiệm và mức lương';
        await service.saveCaregiver({
          'bio': professional['bio'],
          'yearsOfExperience': professional['yearsOfExperience'],
          'educationLevel': education,
          'expectedRateMin': professional['expectedSalaryMin'],
          'expectedRateMax': professional['expectedSalaryMax'],
          'maxTravelDistance': professional['maxTravelDistance'],
        });
      }
      savingSection = 'kỹ năng chăm sóc';
      await service.saveCaregiverSkills([
        for (final e in selected.entries)
          {'skillId': e.key, 'proficiencyLevel': e.value},
      ]);
      savingSection = 'lịch làm việc';
      await service.saveCaregiverSchedule(schedule.toRequest());
      if (!mounted) return;
      if (asDraft) {
        dirty = false;
        if (widget.onboarding) {
          await logout();
          if (!mounted) return;
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (_) => const LoginScreen()),
            (_) => false,
          );
        } else {
          setState(() => leaving = true);
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) Navigator.pop(context, true);
          });
        }
        return;
      }
      savingSection = 'kiểm tra trạng thái hồ sơ';
      final status = await service.status();
      if (!mounted) return;
      if (status['requiresOnboarding'] == true) {
        setState(() {
          step = section(status['nextStep']?.toString() ?? '');
          error = 'Đã lưu tiến độ. Vui lòng hoàn tất các thông tin còn thiếu.';
        });
        return;
      }
      dirty = false;
      if (widget.onboarding) {
        Navigator.of(context).pushNamedAndRemoveUntil('/', (_) => false);
      } else {
        setState(() => leaving = true);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) Navigator.pop(context, true);
        });
      }
    } catch (e) {
      handle(e);
      if (mounted && error != null && partial) {
        setState(
          () => error =
              'Một số thay đổi đã được lưu. Chưa hoàn tất phần $savingSection. $error Thông tin đang nhập vẫn được giữ, bạn có thể thử lưu lại.',
        );
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Widget editHeader() => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(24),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: CareNestColors.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'HỒ SƠ',
          style: TextStyle(
            color: CareNestColors.forest,
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.4,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Chỉnh sửa thông tin cá nhân',
          style: Theme.of(context).textTheme.headlineMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        const Text(
          'Cập nhật hồ sơ, kỹ năng và lịch làm việc để gia đình có thể tìm thấy bạn dễ dàng hơn.',
          style: TextStyle(color: CareNestColors.muted, height: 1.6),
        ),
      ],
    ),
  );

  Widget editSidebar() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      card('Ảnh đại diện', [avatarEditor(sidebar: true)]),
      const SizedBox(height: 20),
      card('Hành động', [
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            onPressed: saving ? null : exit,
            style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
            child: const Text('Hủy bỏ'),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: saving ? null : () => save(),
            style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
            child: Text(saving ? 'Đang lưu...' : 'Lưu thông tin'),
          ),
        ),
      ]),
    ],
  );

  Widget editLayout() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      editHeader(),
      const SizedBox(height: 20),
      LayoutBuilder(
        builder: (_, constraints) {
          final wide = constraints.maxWidth >= 980;
          final main = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Form(key: forms[0], child: personal()),
              const SizedBox(height: 20),
              Form(key: forms[1], child: experience()),
              const SizedBox(height: 20),
              Form(key: forms[2], child: skillStep()),
              const SizedBox(height: 20),
              Form(key: forms[3], child: scheduleStep()),
              if (error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 18),
                  child: Text(
                    error!,
                    style: const TextStyle(color: CareNestColors.danger),
                  ),
                ),
            ],
          );
          final side = editSidebar();
          return wide
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 7, child: main),
                    const SizedBox(width: 20),
                    SizedBox(width: 300, child: side),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [main, const SizedBox(height: 20), side],
                );
        },
      ),
    ],
  );

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: leaving,
    onPopInvokedWithResult: (didPop, result) {
      if (!didPop) exit();
    },
    child: Scaffold(
      appBar: widget.singlePageEdit
          ? PreferredSize(
              preferredSize: Size.fromHeight(
                CareNestSiteHeader.preferredHeight(context),
              ),
              child: CareNestSiteHeader(
                onBack: exit,
                trailing: const CareNestSessionAccountTrigger(),
              ),
            )
          : null,
      body: SafeArea(
        child: loading
            ? const Center(child: CircularProgressIndicator())
            : profile == null || options == null || locations.isEmpty
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(error ?? 'Không tải được hồ sơ.'),
                    FilledButton(onPressed: load, child: const Text('Thử lại')),
                  ],
                ),
              )
            : SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        MediaQuery.sizeOf(context).width < 600 ? 12 : 32,
                        MediaQuery.sizeOf(context).width < 600 ? 12 : 32,
                        MediaQuery.sizeOf(context).width < 600 ? 12 : 32,
                        widget.singlePageEdit
                            ? 48
                            : MediaQuery.sizeOf(context).width < 600
                            ? 12
                            : 32,
                      ),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: widget.singlePageEdit ? 1180 : 960,
                          ),
                          child: widget.singlePageEdit
                              ? editLayout()
                              : Container(
                                  padding: EdgeInsets.all(
                                    MediaQuery.sizeOf(context).width < 600
                                        ? 18
                                        : 30,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(30),
                                    border: Border.all(
                                      color: CareNestColors.border,
                                    ),
                                    boxShadow: const [
                                      BoxShadow(
                                        color: Color(0x10176B5B),
                                        blurRadius: 32,
                                        offset: Offset(0, 12),
                                      ),
                                    ],
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Wrap(
                                        alignment: WrapAlignment.spaceBetween,
                                        spacing: 24,
                                        runSpacing: 10,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 14,
                                              vertical: 8,
                                            ),
                                            decoration: BoxDecoration(
                                              color: CareNestColors.mist,
                                              borderRadius:
                                                  BorderRadius.circular(20),
                                            ),
                                            child: Text(
                                              widget.singlePageEdit
                                                  ? 'CHỈNH SỬA HỒ SƠ'
                                                  : 'HỒ SƠ NGƯỜI CHĂM SÓC',
                                              style: TextStyle(
                                                color: CareNestColors.forest,
                                                fontWeight: FontWeight.bold,
                                                fontSize: 12,
                                              ),
                                            ),
                                          ),
                                          if (!widget.singlePageEdit)
                                            Text(
                                              'BƯỚC ${step + 1} / 4',
                                              style: const TextStyle(
                                                color: CareNestColors.muted,
                                              ),
                                            ),
                                        ],
                                      ),
                                      const SizedBox(height: 20),
                                      Text(
                                        widget.singlePageEdit
                                            ? 'Chỉnh sửa thông tin cá nhân'
                                            : titles[step],
                                        style: Theme.of(context)
                                            .textTheme
                                            .headlineMedium,
                                      ),
                                      const SizedBox(height: 12),
                                      Text(
                                        widget.singlePageEdit
                                            ? 'Cập nhật thông tin cá nhân, nghề nghiệp, kỹ năng và lịch làm việc của bạn.'
                                            : 'Hoàn thiện hồ sơ để gia đình hiểu rõ hơn về bạn và tìm được dịch vụ chăm sóc phù hợp.',
                                        style: TextStyle(
                                          color: CareNestColors.muted,
                                          height: 1.6,
                                        ),
                                      ),
                                      if (!widget.singlePageEdit) ...[
                                        const SizedBox(height: 22),
                                        Row(
                                          children: [
                                            for (var i = 0; i < 4; i++)
                                              Expanded(
                                                child: Container(
                                                  height: 5,
                                                  margin: const EdgeInsets.only(
                                                    right: 6,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: i <= step
                                                        ? CareNestColors.forest
                                                        : CareNestColors.border,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          4,
                                                        ),
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                      ],
                                      const SizedBox(height: 28),
                                      if (!widget.singlePageEdit)
                                        for (var i = 0; i < 4; i++)
                                          Visibility(
                                            visible: step == i,
                                            maintainState: true,
                                            child: Form(
                                              key: forms[i],
                                              child: [
                                                personal,
                                                experience,
                                                skillStep,
                                                scheduleStep,
                                              ][i](),
                                            ),
                                          )
                                      else ...[
                                        for (var i = 0; i < 4; i++) ...[
                                          Form(
                                            key: forms[i],
                                            child: [
                                              personal,
                                              experience,
                                              skillStep,
                                              scheduleStep,
                                            ][i](),
                                          ),
                                          if (i < 3) const SizedBox(height: 24),
                                        ],
                                      ],
                                      if (error != null)
                                        Padding(
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 18,
                                          ),
                                          child: Text(
                                            error!,
                                            style: const TextStyle(
                                              color: CareNestColors.danger,
                                            ),
                                          ),
                                        ),
                                      const SizedBox(height: 24),
                                      if (!widget.singlePageEdit) ...[
                                        Row(
                                          children: [
                                            OutlinedButton(
                                              style: OutlinedButton.styleFrom(
                                                minimumSize: const Size(0, 48),
                                                textStyle: const TextStyle(
                                                  fontFamily: 'Lato',
                                                  fontFamilyFallback: ['Arial'],
                                                ),
                                              ),
                                              onPressed: saving
                                                  ? null
                                                  : () {
                                                      if (step > 0) {
                                                        setState(() {
                                                          step--;
                                                          error = null;
                                                        });
                                                      } else {
                                                        exit();
                                                      }
                                                    },
                                              child: const Text('Quay lại'),
                                            ),
                                            const Spacer(),
                                            FilledButton(
                                              onPressed: saving
                                                  ? null
                                                  : step < 3
                                                  ? next
                                                  : () => save(),
                                              child: Text(
                                                saving
                                                    ? 'Đang lưu…'
                                                    : step == 3
                                                    ? 'Hoàn tất'
                                                    : 'Tiếp tục',
                                              ),
                                            ),
                                          ],
                                        ),
                                        Center(
                                          child: TextButton(
                                            onPressed: saving
                                                ? null
                                                : () => save(asDraft: true),
                                            child: const Text('Lưu và thoát'),
                                          ),
                                        ),
                                      ] else
                                        Row(
                                          children: [
                                            OutlinedButton(
                                              onPressed: saving ? null : exit,
                                              child: const Text('Hủy bỏ'),
                                            ),
                                            const Spacer(),
                                            FilledButton(
                                              onPressed: saving
                                                  ? null
                                                  : () => save(),
                                              child: Text(
                                                saving
                                                    ? 'Đang lưu…'
                                                    : 'Lưu thông tin',
                                              ),
                                            ),
                                          ],
                                        ),
                                    ],
                                  ),
                                ),
                        ),
                      ),
                    ),
                    if (widget.singlePageEdit) const CareNestSiteFooter(),
                  ],
                ),
              ),
      ),
    ),
  );
}
