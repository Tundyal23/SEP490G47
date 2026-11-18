import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/presentation/login_screen.dart';
import '../../../shared/widgets/carenest_account_trigger.dart';
import '../../../shared/widgets/site_chrome.dart';
import '../data/profile_service.dart';
import '../models/avatar_selection.dart';

class FamilyProfileForm extends StatefulWidget {
  const FamilyProfileForm({
    super.key,
    this.onboarding = false,
    this.initialSection = 'personal',
    this.singlePageEdit = false,
    this.service,
    this.pickAvatar,
  });
  final bool onboarding;
  final String initialSection;
  final bool singlePageEdit;
  final ProfileService? service;
  final Future<AvatarSelection?> Function()? pickAvatar;
  @override
  State<FamilyProfileForm> createState() => _FamilyProfileFormState();
}

class _ElderFields {
  _ElderFields([Map<String, dynamic>? data]) {
    id = data?['id'] as String?;
    level = data?['elderCareLevel'] as int?;
    for (final key in ['characteristic', 'specialNeeds', 'notes']) {
      fields[key] = TextEditingController(text: data?[key] as String? ?? '');
    }
  }
  String? id;
  int? level;
  final fields = <String, TextEditingController>{};
  bool get hasInput =>
      id != null ||
      level != null ||
      fields.values.any((c) => c.text.trim().isNotEmpty);
  Map<String, dynamic> get data => {
    'elderCareLevel': level,
    for (final entry in fields.entries) entry.key: entry.value.text.trim(),
  };
  void dispose() {
    for (final controller in fields.values) {
      controller.dispose();
    }
  }
}

class _FamilyProfileFormState extends State<FamilyProfileForm> {
  late final _service = widget.service ?? ProfileService();
  final _basicKey = GlobalKey<FormState>();
  final _familyKey = GlobalKey<FormState>();
  final _scroll = ScrollController();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _birthText = TextEditingController();
  final _address = TextEditingController();
  final _description = TextEditingController();
  final _count = TextEditingController(text: '1');
  final _elders = <_ElderFields>[];
  Map<String, dynamic>? _profile;
  List<Map<String, dynamic>> _locations = [];
  String? _city, _district, _ward;
  DateTime? _birth;
  int? _gender;
  int _step = 0;
  int _visibleCount = 1;
  int _existingCount = 0;
  bool _loading = true;
  bool _saving = false;
  bool _confirming = false;
  bool _dirty = false;
  bool _leaving = false;
  _ElderFields? _uncertainElder;
  bool get _uncertainCreate => _uncertainElder != null;
  bool _locationsLoading = false;
  String? _error, _locationError, _avatarError;
  AvatarSelection? _avatar;
  String? _avatarUrl;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final c in [
      _name,
      _phone,
      _birthText,
      _address,
      _description,
      _count,
    ]) {
      c.dispose();
    }
    for (final elder in _elders) {
      elder.dispose();
    }
    _scroll.dispose();
    super.dispose();
  }

  String _displayDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  DateTime get _adultDate {
    final today = DateTime.now();
    return DateTime(today.year - 18, today.month, today.day);
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final profile = await _service.profile();
      if (!mounted) return;
      _profile = profile;
      _name.text = '${profile['firstName'] ?? ''} ${profile['lastName'] ?? ''}'
          .trim();
      _phone.text = profile['phoneNumber'] as String? ?? '';
      _birth = DateTime.tryParse(profile['dateOfBirth'] as String? ?? '');
      _birthText.text = _birth == null ? '' : _displayDate(_birth!);
      _gender = profile['gender'] as int?;
      _address.text = profile['address'] as String? ?? '';
      _description.text = profile['familyDescription'] as String? ?? '';
      _city = profile['city'] as String?;
      _district = profile['district'] as String?;
      _ward = profile['ward'] as String?;
      _avatarUrl = profile['avatarUrl'] as String?;
      for (final elder in _elders) {
        elder.dispose();
      }
      _elders.clear();
      for (final data in profile['elders'] as List? ?? []) {
        _elders.add(_ElderFields(Map<String, dynamic>.from(data as Map)));
      }
      _existingCount = _elders.length;
      final savedCount = profile['numberOfElders'] as int? ?? 1;
      _visibleCount = savedCount.clamp(1, 20);
      if (_existingCount > _visibleCount) _visibleCount = _existingCount;
      _count.text = _visibleCount.toString();
      _ensureElders();
      _step = widget.initialSection == 'profile' ? 1 : 0;
      _dirty = false;
      await _loadLocations();
    } catch (error) {
      _handle(error);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadLocations() async {
    if (mounted) {
      setState(() {
        _locationsLoading = true;
        _locationError = null;
      });
    }
    try {
      final data = await _service.locations();
      if (data.isEmpty) {
        throw const ApiException(
          'Danh sách địa chỉ đang trống. Vui lòng thử lại.',
        );
      }
      if (mounted) setState(() => _locations = data);
    } catch (error) {
      if (error is ApiException && error.unauthorized) {
        _handle(error);
      } else if (mounted) {
        setState(() => _locationError = error.toString());
      }
    } finally {
      if (mounted) setState(() => _locationsLoading = false);
    }
  }

  void _handle(Object error) {
    if (!mounted) return;
    if (error is ApiException && error.unauthorized) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (_) => false,
      );
    } else {
      setState(() => _error = error.toString());
    }
  }

  void _ensureElders() {
    while (_elders.length < _visibleCount) {
      _elders.add(_ElderFields());
    }
  }

  void _showStep(int step) {
    setState(() {
      _step = step;
      _error = null;
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  Future<void> _back() async {
    if (_saving) return;
    if (_step == 1) {
      _showStep(0);
      return;
    }
    if (_dirty) {
      final leave = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Rời khỏi biểu mẫu?'),
          content: const Text(
            'Thông tin chưa lưu sẽ mất khi bạn rời khỏi biểu mẫu.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Tiếp tục nhập'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Rời khỏi'),
            ),
          ],
        ),
      );
      if (leave != true || !mounted) return;
    }
    if (!widget.onboarding && Navigator.of(context).canPop()) {
      setState(() => _leaving = true);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.of(context).pop();
      });
    } else {
      // An assigned business role cannot be undone by returning to role selection.
      try {
        await _service.client.logout();
      } catch (_) {
        /* Local credentials are cleared. */
      }
      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const LoginScreen()),
          (_) => false,
        );
      }
    }
  }

  Future<void> _chooseAvatar() async {
    if (_saving) return;
    try {
      AvatarSelection? selected;
      if (widget.pickAvatar != null) {
        selected = await widget.pickAvatar!();
      } else {
        final file = await openFile(
          acceptedTypeGroups: [
            const XTypeGroup(
              label: 'Ảnh đại diện',
              extensions: ['jpg', 'jpeg', 'png', 'webp'],
              mimeTypes: ['image/jpeg', 'image/png', 'image/webp'],
              uniformTypeIdentifiers: [
                'public.jpeg',
                'public.png',
                'public.image',
              ],
            ),
          ],
        );
        if (file == null || !mounted) return;
        if (await file.length() > AvatarSelection.maxBytes) {
          if (mounted) {
            setState(
              () => _avatarError = 'Ảnh đại diện không được vượt quá 5 MB.',
            );
          }
          return;
        }
        selected = AvatarSelection(file.name, await file.readAsBytes());
      }
      if (selected == null || !mounted) return;
      final error = selected.validate();
      setState(() {
        _avatarError = error;
        if (error == null) {
          _avatar = selected;
          _dirty = true;
        }
      });
    } catch (_) {
      if (mounted) {
        setState(() => _avatarError = 'Không thể mở ảnh. Vui lòng chọn lại.');
      }
    }
  }

  Future<void> _pickDate() async {
    final latest = _adultDate;
    final date = await showDatePicker(
      context: context,
      initialDate:
          _birth != null && !_birth!.isAfter(latest) && _birth!.year >= 1900
          ? _birth
          : latest,
      firstDate: DateTime(1900),
      lastDate: latest,
    );
    if (date != null && mounted) {
      setState(() {
        _birth = date;
        _birthText.text = _displayDate(date);
        _dirty = true;
      });
    }
  }

  void _continue() {
    if (_basicKey.currentState?.validate() != true) return;
    if (_locations.isEmpty || _locationError != null) {
      setState(
        () => _error = 'Vui lòng tải danh sách địa chỉ trước khi tiếp tục.',
      );
      return;
    }
    _showStep(1);
  }

  String? _validateName(String? value) {
    final parts = (value ?? '')
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.length < 2) return 'Vui lòng nhập đầy đủ họ và tên.';
    if (parts.last.length > 100 ||
        parts.take(parts.length - 1).join(' ').length > 100) {
      return 'Họ và tên không được vượt quá giới hạn 100 ký tự cho mỗi phần.';
    }
    return null;
  }

  void _changeCount(String value) {
    final count = int.tryParse(value);
    if (count == null || count < 1 || count > 20 || count < _existingCount) {
      return;
    }
    // Retain hidden drafts rather than destroying entered information when the count decreases.
    setState(() {
      _visibleCount = count;
      _ensureElders();
      _dirty = true;
    });
  }

  Future<bool> _confirmHiddenDrafts() async {
    final hidden = _elders.skip(_visibleCount).any((e) => e.hasInput);
    if (!hidden) return true;
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Có hồ sơ đang được ẩn'),
            content: const Text(
              'Bạn đã giảm số lượng người cao tuổi. Dữ liệu các mục đang ẩn vẫn được giữ khi quay lại, nhưng sẽ không được gửi khi hoàn thành.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Kiểm tra lại'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Tiếp tục'),
              ),
            ],
          ),
        ) ==
        true;
  }

  Future<void> _submit() async {
    if (_saving || _confirming || _uncertainCreate) return;
    if (_basicKey.currentState?.validate() != true) {
      _showStep(0);
      return;
    }
    if (!widget.singlePageEdit && _familyKey.currentState?.validate() != true) {
      return;
    }
    var confirmed = true;
    if (!widget.singlePageEdit) {
      _confirming = true;
      try {
        confirmed = await _confirmHiddenDrafts();
      } finally {
        _confirming = false;
      }
    }
    if (!confirmed || !mounted || _saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    var savedSomething = false;
    try {
      final fullName = _name.text.trim().replaceAll(RegExp(r'\s+'), ' ');
      final original =
          '${_profile!['firstName'] ?? ''} ${_profile!['lastName'] ?? ''}'
              .trim();
      final parts = fullName.split(' ');
      final province = _selected(_locations, _city);
      final districts = _children(province, 'districts');
      final district = _selected(districts, _district);
      final ward = _selected(_children(district, 'wards'), _ward);
      await _service.savePersonal({
        'firstName': fullName == original
            ? _profile!['firstName']
            : parts.take(parts.length - 1).join(' '),
        'lastName': fullName == original ? _profile!['lastName'] : parts.last,
        'phoneNumber': _phone.text.trim().isEmpty ? null : _phone.text.trim(),
        'dateOfBirth':
            '${_birth!.year}-${_birth!.month.toString().padLeft(2, '0')}-${_birth!.day.toString().padLeft(2, '0')}',
        'gender': _gender,
        'address': _address.text.trim(),
        'city': _city,
        'district': _district,
        'ward': _ward,
        'latitude':
            ward?['latitude'] ?? district?['latitude'] ?? province?['latitude'],
        'longitude':
            ward?['longitude'] ??
            district?['longitude'] ??
            province?['longitude'],
      });
      savedSomething = true;
      if (!mounted) return;
      if (_avatar != null) {
        final url = await _service.uploadAvatar(_avatar!.toFile());
        if (!mounted) return;
        setState(() {
          _avatarUrl = url;
          _avatar = null;
        });
      }
      await _service.saveFamily(
        description: _description.text.trim(),
        count: widget.singlePageEdit ? _existingCount : _visibleCount,
      );
      if (!mounted) return;
      if (!widget.singlePageEdit) {
        for (final elder in _elders.take(_visibleCount)) {
          final isNew = elder.id == null;
          try {
            final result = await _service.saveElder(elder.data, id: elder.id);
            elder.id = result['id'] as String;
            _existingCount = _elders.where((e) => e.id != null).length;
          } catch (_) {
            // Without an idempotency key, an interrupted POST can have committed on the server.
            // Block blind re-submission until the user reconciles the server state.
            if (isNew) _uncertainElder = elder;
            rethrow;
          }
          if (!mounted) return;
        }
      }
      final status = await _service.status();
      if (!mounted) return;
      if (widget.onboarding && status['requiresOnboarding'] == true) {
        setState(
          () => _error = 'Đã lưu thông tin. Vui lòng kiểm tra các mục bắt buộc của thông tin cá nhân và hồ sơ gia đình.',
        );
        return;
      }
      _dirty = false;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Hoàn thiện hồ sơ gia đình thành công.')),
      );
      if (widget.onboarding) {
        Navigator.of(context).pushNamedAndRemoveUntil('/', (_) => false);
      } else {
        setState(() => _leaving = true);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) Navigator.of(context).pop(true);
        });
      }
    } catch (error) {
      _handle(error);
      if (mounted && _error != null && savedSomething) {
        setState(() => _error = 'Một phần thông tin đã được lưu. $_error');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _reconcileElders() async {
    setState(() => _saving = true);
    try {
      final latest = await _service.profile();
      final existing = (latest['elders'] as List? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      final used = _elders.map((e) => e.id).whereType<String>().toSet();
      for (final draft in [_uncertainElder].whereType<_ElderFields>()) {
        final matches = existing
            .where(
              (e) =>
                  !used.contains(e['id']) &&
                  [
                    'elderCareLevel',
                    'characteristic',
                    'specialNeeds',
                    'notes',
                  ].every(
                    (key) =>
                        (e[key] ?? '').toString().trim() ==
                        (draft.data[key] ?? '').toString().trim(),
                  ),
            )
            .toList();
        if (matches.length == 1) {
          draft.id = matches.single['id'] as String;
          used.add(draft.id!);
        }
      }
      if (!mounted) return;
      final unresolved = _uncertainElder?.id == null;
      setState(() {
        if (!unresolved) _uncertainElder = null;
        _existingCount = _elders.where((e) => e.id != null).length;
        _error = unresolved
            ? 'Chưa xác nhận được hồ sơ mới trên máy chủ. Hãy kiểm tra lại sau hoặc mở lại biểu mẫu để tải dữ liệu đã lưu; dữ liệu đang nhập vẫn được giữ tại đây.'
            : 'Đã đối chiếu hồ sơ đã lưu. Bạn có thể bấm Hoàn thành để tiếp tục.';
      });
    } catch (error) {
      _handle(error);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Map<String, dynamic>? _selected(
    List<Map<String, dynamic>> list,
    String? name,
  ) {
    for (final item in list) {
      if (item['name'] == name) return item;
    }
    return null;
  }

  List<Map<String, dynamic>> _children(
    Map<String, dynamic>? node,
    String key,
  ) => (node?[key] as List? ?? [])
      .map((e) => Map<String, dynamic>.from(e as Map))
      .toList();
  Widget _label(String label, {bool required = false}) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text.rich(
      TextSpan(
        text: label,
        style: const TextStyle(
          color: CareNestColors.ink,
          fontWeight: FontWeight.w700,
          fontSize: 13,
        ),
        children: [
          if (required)
            const TextSpan(
              text: ' *',
              style: TextStyle(color: CareNestColors.danger),
            ),
        ],
      ),
    ),
  );
  Widget _input(
    String label,
    TextEditingController controller, {
    bool required = false,
    String? hint,
    int lines = 1,
    int maxLength = 1000,
    TextInputType? keyboard,
    String? Function(String?)? validator,
    ValueChanged<String>? onChanged,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _label(label, required: required),
      TextFormField(
        key: ValueKey('field-$label'),
        controller: controller,
        enabled: !_saving,
        maxLines: lines,
        maxLength: maxLength,
        keyboardType: keyboard,
        decoration: InputDecoration(hintText: hint, counterText: ''),
        validator:
            validator ??
            (value) => required && (value?.trim().isEmpty ?? true)
                ? 'Vui lòng nhập $label.'
                : null,
        onChanged: (value) {
          _dirty = true;
          onChanged?.call(value);
        },
      ),
    ],
  );
  Widget _columns(Widget first, Widget second) => LayoutBuilder(
    builder: (context, constraints) => constraints.maxWidth >= 560
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: first),
              const SizedBox(width: 20),
              Expanded(child: second),
            ],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [first, const SizedBox(height: 20), second],
          ),
  );
  Widget _card(
    String title,
    List<Widget> children, {
    String? description,
    bool nested = false,
  }) => Container(
    margin: EdgeInsets.only(bottom: nested ? 16 : 20),
    padding: EdgeInsets.all(nested ? 18 : 24),
    decoration: BoxDecoration(
      color: nested
          ? CareNestColors.cream.withValues(alpha: .45)
          : Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(nested ? 20 : 24),
      border: Border.all(color: CareNestColors.border),
    ),
    child: Material(
      type: MaterialType.transparency,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          if (description != null) ...[
            const SizedBox(height: 8),
            Text(
              description,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: CareNestColors.muted, height: 1.6),
            ),
          ],
          const SizedBox(height: 22),
          ...children,
        ],
      ),
    ),
  );
  Widget _location(
    String label,
    List<Map<String, dynamic>> values,
    String? current,
    ValueChanged<String?> change, {
    bool required = true,
  }) {
    final value = _selected(values, current) == null ? null : current;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _label(label, required: required),
        DropdownButtonFormField<String>(
          key: ValueKey('$label:$current:${values.length}'),
          initialValue: value,
          isExpanded: true,
          decoration: InputDecoration(
            hintText: current != null && value == null
                ? 'Chọn lại (đã lưu: $current)'
                : 'Chọn ${label.toLowerCase()}',
          ),
          items: values
              .map(
                (item) => DropdownMenuItem(
                  value: item['name'] as String,
                  child: Text(
                    item['name'] as String,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              )
              .toList(),
          onChanged: _saving || values.isEmpty
              ? null
              : (v) {
                  _dirty = true;
                  change(v);
                },
          validator: (v) => required && v == null
              ? 'Vui lòng chọn ${label.toLowerCase()}.'
              : null,
        ),
      ],
    );
  }

  Widget _avatarPicker({bool showLabel = true}) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (showLabel) _label('Ảnh đại diện'),
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: CareNestColors.cream,
          border: Border.all(color: CareNestColors.border),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: SizedBox(
                width: 86,
                height: 86,
                child: ColoredBox(
                  color: CareNestColors.mist,
                  child: _avatar != null
                      ? Image.memory(
                          _avatar!.bytes,
                          fit: BoxFit.cover,
                          cacheWidth: 180,
                          errorBuilder: (_, error, stack) => const Icon(
                            Icons.broken_image_outlined,
                            color: CareNestColors.muted,
                          ),
                        )
                      : _avatarUrl?.isNotEmpty == true
                      ? Image.network(
                          _avatarUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, error, stack) => const Icon(
                            Icons.person,
                            size: 36,
                            color: CareNestColors.muted,
                          ),
                        )
                      : const Icon(
                          Icons.person,
                          size: 36,
                          color: CareNestColors.muted,
                        ),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      textStyle: const TextStyle(
                        fontFamily: 'Lato',
                        fontFamilyFallback: ['Arial'],
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                      minimumSize: const Size(100, 40),
                      shape: const StadiumBorder(),
                    ),
                    onPressed: _saving ? null : _chooseAvatar,
                    child: const Text('Chọn ảnh'),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _avatar?.filename ??
                        (_avatarUrl?.isNotEmpty == true
                            ? 'Ảnh đại diện hiện tại'
                            : 'Chưa chọn tệp'),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'JPG, JPEG, PNG, WebP · Tối đa 5 MB',
                    style: TextStyle(fontSize: 11, color: CareNestColors.muted),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      if (_avatarError != null)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(
            _avatarError!,
            style: const TextStyle(color: CareNestColors.danger),
          ),
        ),
    ],
  );

  Widget _genderSelector() => FormField<int>(
    initialValue: _gender,
    validator: (value) => value == null ? 'Vui lòng chọn giới tính.' : null,
    builder: (field) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _label('Giới tính', required: true),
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
                        onPressed: _saving
                            ? null
                            : () {
                                setState(() {
                                  _gender = option.key;
                                  _dirty = true;
                                });
                                field.didChange(option.key);
                              },
                        style: TextButton.styleFrom(
                          minimumSize: const Size(0, 36),
                          foregroundColor: _gender == option.key
                              ? Colors.white
                              : CareNestColors.forest,
                          backgroundColor: _gender == option.key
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

  Widget _basic() {
    final province = _selected(_locations, _city);
    final districts = _children(province, 'districts');
    final wards = _children(_selected(districts, _district), 'wards');
    return Form(
      key: _basicKey,
      child: _card(
        'Thông Tin Cá Nhân',
        [
          _input(
            'Họ và tên',
            _name,
            required: true,
            maxLength: 201,
            hint: 'Nhập đầy đủ họ và tên',
            validator: _validateName,
          ),
          const SizedBox(height: 22),
          _columns(
            _input(
              'Số điện thoại',
              _phone,
              maxLength: 10,
              keyboard: TextInputType.phone,
              hint: 'Nhập đúng 10 chữ số',
              validator: (value) =>
                  value?.trim().isNotEmpty == true &&
                      !RegExp(r'^0[35789][0-9]{8}$').hasMatch(value!.trim())
                  ? 'Nhập 10 chữ số, bắt đầu bằng 03, 05, 07, 08 hoặc 09.'
                  : null,
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _label('Ngày sinh', required: true),
                TextFormField(
                  controller: _birthText,
                  readOnly: true,
                  onTap: _saving ? null : _pickDate,
                  decoration: const InputDecoration(
                    hintText: 'DD/MM/YYYY',
                    suffixIcon: Icon(Icons.calendar_month_outlined, size: 18),
                  ),
                  validator: (_) => _birth == null
                      ? 'Vui lòng chọn ngày sinh.'
                      : _birth!.isAfter(_adultDate)
                      ? 'Bạn phải đủ 18 tuổi.'
                      : null,
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          widget.singlePageEdit
              ? _genderSelector()
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _label('Giới tính', required: true),
                    DropdownButtonFormField<int>(
                      isExpanded: true,
                      initialValue: [0, 1, 2].contains(_gender)
                          ? _gender
                          : null,
                      decoration: const InputDecoration(
                        hintText: 'Chọn giới tính',
                      ),
                      items: const [
                        DropdownMenuItem(value: 0, child: Text('Nam')),
                        DropdownMenuItem(value: 1, child: Text('Nữ')),
                        DropdownMenuItem(value: 2, child: Text('Khác')),
                      ],
                      onChanged: _saving
                          ? null
                          : (v) => setState(() {
                              _gender = v;
                              _dirty = true;
                            }),
                      validator: (v) =>
                          v == null ? 'Vui lòng chọn giới tính.' : null,
                    ),
                  ],
                ),
          const SizedBox(height: 22),
          if (!widget.singlePageEdit) ...[
            _avatarPicker(),
            const SizedBox(height: 22),
          ],
          _input(
            'Địa chỉ chi tiết (không bắt buộc)',
            _address,
            maxLength: 500,
            hint: 'Số nhà, tên đường, thôn, tổ dân phố',
          ),
          const SizedBox(height: 22),
          if (_locationsLoading) const LinearProgressIndicator(),
          if (_locationError != null) ...[
            Text(
              _locationError!,
              style: const TextStyle(color: CareNestColors.danger),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: _locationsLoading ? null : _loadLocations,
                child: const Text('Tải lại danh sách địa chỉ'),
              ),
            ),
          ],
          _columns(
            _location(
              'Tỉnh / Thành phố',
              _locations,
              _city,
              (v) => setState(() {
                _city = v;
                _district = null;
                _ward = null;
              }),
            ),
            _location(
              'Quận / Huyện',
              districts,
              _district,
              (v) => setState(() {
                _district = v;
                _ward = null;
              }),
            ),
          ),
          if (!widget.singlePageEdit && wards.isNotEmpty) ...[
            const SizedBox(height: 22),
            _location(
              'Phường / Xã',
              wards,
              _ward,
              (v) => setState(() => _ward = v),
              required: false,
            ),
          ],
          if (widget.singlePageEdit) ...[
            const SizedBox(height: 22),
            _input(
              'Mô tả gia đình',
              _description,
              required: true,
              lines: 4,
              hint: 'Mô tả nhu cầu chăm sóc, thói quen sinh hoạt và những điều cần lưu ý...',
            ),
          ],
        ],
        description: 'Thông tin cá nhân và địa chỉ sẽ được sử dụng để hoàn thiện hồ sơ gia đình của bạn.',
      ),
    );
  }

  Widget _elderCard(int index) {
    final elder = _elders[index];
    return _card('Người cao tuổi thứ ${index + 1}', [
      _columns(
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _label('Mức độ chăm sóc', required: true),
            DropdownButtonFormField<int>(
              key: ValueKey('elder-level-$index'),
              initialValue: elder.level,
              isExpanded: true,
              decoration: const InputDecoration(
                hintText: 'Chọn mức độ chăm sóc',
              ),
              items: const [
                DropdownMenuItem(value: 0, child: Text('Cơ bản')),
                DropdownMenuItem(value: 1, child: Text('Trung bình')),
                DropdownMenuItem(value: 2, child: Text('Nâng cao')),
                DropdownMenuItem(value: 3, child: Text('Đặc biệt')),
              ],
              onChanged: _saving
                  ? null
                  : (v) => setState(() {
                      elder.level = v;
                      _dirty = true;
                    }),
              validator: (v) =>
                  v == null ? 'Vui lòng chọn mức độ chăm sóc.' : null,
            ),
          ],
        ),
        _input(
          'Đặc điểm / Tình trạng sức khỏe',
          elder.fields['characteristic']!,
          hint: 'Ví dụ: Đi lại chậm, cần hỗ trợ di chuyển...',
        ),
      ),
      const SizedBox(height: 22),
      _input(
        'Nhu cầu chăm sóc đặc biệt',
        elder.fields['specialNeeds']!,
        hint: 'Ví dụ: Hỗ trợ ăn uống, vệ sinh cá nhân...',
      ),
      const SizedBox(height: 22),
      _input(
        'Ghi chú',
        elder.fields['notes']!,
        lines: 3,
        hint: 'Thói quen sinh hoạt và các lưu ý khi chăm sóc...',
      ),
    ], nested: true);
  }

  Widget _family() => Form(
    key: _familyKey,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _card('Tổng quan gia đình', [
          _input(
            'Mô tả gia đình',
            _description,
            required: true,
            lines: 4,
            hint: 'Mô tả nhu cầu chăm sóc, thói quen sinh hoạt, hoàn cảnh gia đình và những điều cần lưu ý...',
          ),
          const SizedBox(height: 22),
          Align(
            alignment: Alignment.centerLeft,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380),
              child: _input(
                'Số lượng người cao tuổi cần chăm sóc',
                _count,
                required: true,
                maxLength: 2,
                keyboard: TextInputType.number,
                onChanged: _changeCount,
                validator: (value) {
                  final count = int.tryParse(value?.trim() ?? '');
                  if (count == null || count < 1 || count > 20) {
                    return 'Vui lòng nhập số nguyên từ 1 đến 20.';
                  }
                  if (count < _existingCount) {
                    return 'Bạn đang có $_existingCount hồ sơ. Không thể giảm số lượng dưới mức này tại đây.';
                  }
                  return null;
                },
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Từ 1 đến 20 người. Hãy cung cấp thông tin chi tiết cho từng người cần chăm sóc.',
            style: TextStyle(fontSize: 12, color: CareNestColors.muted),
          ),
        ]),
        _card(
          'Thông tin từng người cao tuổi',
          [for (var i = 0; i < _visibleCount; i++) _elderCard(i)],
          description:
              'Bạn đang bổ sung thông tin cho $_visibleCount người cao tuổi.',
        ),
      ],
    ),
  );

  Widget _editHeader() => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(24),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surface,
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
          'Cập nhật thông tin cá nhân và gia đình. Hồ sơ người cao tuổi được quản lý tại trang hồ sơ của bạn.',
          style: TextStyle(color: CareNestColors.muted, height: 1.6),
        ),
      ],
    ),
  );

  Widget _editSidebar() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _card('Ảnh đại diện', [_avatarPicker(showLabel: false)]),
      const SizedBox(height: 20),
      _card('Hành động', [
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            onPressed: _saving ? null : _back,
            style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
            child: const Text('Hủy bỏ'),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: _saving || _uncertainCreate ? null : _submit,
            style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
            child: _saving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Lưu thông tin'),
          ),
        ),
      ]),
    ],
  );

  Widget _editLayout() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _editHeader(),
      const SizedBox(height: 20),
      LayoutBuilder(
        builder: (_, constraints) {
          final wide = constraints.maxWidth >= 980;
          final main = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _basic(),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 18),
                  child: Text(
                    _error!,
                    style: const TextStyle(color: CareNestColors.danger),
                  ),
                ),
              if (_uncertainCreate)
                TextButton(
                  onPressed: _saving ? null : _reconcileElders,
                  child: const Text('Kiểm tra trạng thái hồ sơ đã lưu'),
                ),
            ],
          );
          final side = _editSidebar();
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
    canPop: _leaving,
    onPopInvokedWithResult: (didPop, result) {
      if (!didPop) _back();
    },
    child: Scaffold(
      appBar: widget.singlePageEdit
          ? PreferredSize(
              preferredSize: Size.fromHeight(
                CareNestSiteHeader.preferredHeight(context),
              ),
              child: CareNestSiteHeader(
                onBack: _back,
                trailing: const CareNestSessionAccountTrigger(),
              ),
            )
          : null,
      backgroundColor: CareNestColors.mist,
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _profile == null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_error ?? 'Không tải được hồ sơ.'),
                      FilledButton(
                        onPressed: _load,
                        child: const Text('Thử lại'),
                      ),
                    ],
                  ),
                ),
              )
            : SingleChildScrollView(
                controller: _scroll,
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
                            maxWidth: widget.singlePageEdit ? 1180 : 920,
                          ),
                          child: widget.singlePageEdit
                              ? _editLayout()
                              : Container(
                                  padding: EdgeInsets.all(
                                    MediaQuery.sizeOf(context).width < 600
                                        ? 18
                                        : 30,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .surface,
                                    borderRadius: BorderRadius.circular(30),
                                    border: Border.all(
                                      color: CareNestColors.border,
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Wrap(
                                        alignment: WrapAlignment.spaceBetween,
                                        spacing: 12,
                                        runSpacing: 8,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 14,
                                              vertical: 8,
                                            ),
                                            decoration: BoxDecoration(
                                              color: CareNestColors.mist,
                                              border: Border.all(
                                                color: CareNestColors.border,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(30),
                                            ),
                                            child: Text(
                                              widget.singlePageEdit
                                                  ? 'CHỈNH SỬA HỒ SƠ'
                                                  : 'ĐĂNG KÝ GIA ĐÌNH',
                                              style: TextStyle(
                                                color: CareNestColors.forest,
                                                fontSize: 10,
                                                fontWeight: FontWeight.w700,
                                                letterSpacing: 1.5,
                                              ),
                                            ),
                                          ),
                                          if (!widget.singlePageEdit)
                                            Text(
                                              'BƯỚC ${_step + 1}/2',
                                              style: const TextStyle(
                                                color: CareNestColors.muted,
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                        ],
                                      ),
                                      const SizedBox(height: 18),
                                      Text(
                                        widget.singlePageEdit
                                            ? 'Chỉnh sửa thông tin cá nhân'
                                            : _step == 0
                                            ? 'Thông tin cơ bản'
                                            : 'Thông tin gia đình và người cao tuổi',
                                        style: Theme.of(context)
                                            .textTheme
                                            .headlineMedium
                                            ?.copyWith(
                                              fontSize:
                                                  MediaQuery.sizeOf(context)
                                                          .width <
                                                      600
                                                  ? 26
                                                  : 34,
                                              fontWeight: FontWeight.w700,
                                              height: 1.2,
                                            ),
                                      ),
                                      const SizedBox(height: 12),
                                      Text(
                                        widget.singlePageEdit
                                            ? 'Cập nhật thông tin cá nhân, gia đình và người cao tuổi cần chăm sóc.'
                                            : _step == 0
                                            ? 'Đầu tiên, hãy cung cấp thông tin cá nhân để CareNest có thể xây dựng hồ sơ gia đình và hỗ trợ tìm kiếm dịch vụ chăm sóc người cao tuổi phù hợp.'
                                            : 'Vui lòng cung cấp thông tin về gia đình và người cao tuổi cần chăm sóc để CareNest hỗ trợ tìm kiếm người chăm sóc phù hợp.',
                                        style: const TextStyle(
                                          color: CareNestColors.muted,
                                          height: 1.7,
                                        ),
                                      ),
                                      const SizedBox(height: 26),
                                      if (widget.singlePageEdit) ...[
                                        _basic(),
                                        const SizedBox(height: 24),
                                        _family(),
                                      ] else ...[
                                        Visibility(
                                          visible: _step == 0,
                                          maintainState: true,
                                          child: _basic(),
                                        ),
                                        Visibility(
                                          visible: _step == 1,
                                          maintainState: true,
                                          child: _family(),
                                        ),
                                      ],
                                      if (_error != null)
                                        Padding(
                                          padding: const EdgeInsets.only(
                                            bottom: 20,
                                          ),
                                          child: Text(
                                            _error!,
                                            style: const TextStyle(
                                              color: CareNestColors.danger,
                                            ),
                                          ),
                                        ),
                                      if (_uncertainCreate)
                                        TextButton(
                                          onPressed: _saving
                                              ? null
                                              : _reconcileElders,
                                          child: const Text(
                                            'Kiểm tra trạng thái hồ sơ đã lưu',
                                          ),
                                        ),
                                      Wrap(
                                        alignment: WrapAlignment.spaceBetween,
                                        spacing: 12,
                                        runSpacing: 12,
                                        children: [
                                          OutlinedButton(
                                            onPressed: _saving ? null : _back,
                                            style: OutlinedButton.styleFrom(
                                              textStyle: const TextStyle(
                                                fontFamily: 'Lato',
                                                fontFamilyFallback: ['Arial'],
                                                fontSize: 14,
                                                fontWeight: FontWeight.w700,
                                              ),
                                              minimumSize: const Size(100, 48),
                                              shape: const StadiumBorder(),
                                            ),
                                            child: Text(
                                              widget.singlePageEdit
                                                  ? 'Hủy bỏ'
                                                  : 'Quay lại',
                                            ),
                                          ),
                                          FilledButton(
                                            onPressed:
                                                _saving || _uncertainCreate
                                                ? null
                                                : widget.singlePageEdit
                                                ? _submit
                                                : _step == 0
                                                ? _continue
                                                : _submit,
                                            style: FilledButton.styleFrom(
                                              minimumSize: const Size(118, 48),
                                              shape: const StadiumBorder(),
                                            ),
                                            child: _saving
                                                ? const SizedBox(
                                                    width: 20,
                                                    height: 20,
                                                    child:
                                                        CircularProgressIndicator(
                                                          strokeWidth: 2,
                                                        ),
                                                  )
                                                : Text(
                                                    widget.singlePageEdit
                                                        ? 'Lưu thông tin'
                                                        : _step == 0
                                                        ? 'Tiếp tục'
                                                        : 'Hoàn thành',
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
