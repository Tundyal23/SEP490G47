import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../data/profile_service.dart';

Future<void> showElderManagementDialog(
  BuildContext context, {
  required ProfileService service,
  required List<Map<String, dynamic>> elders,
  required String Function() familyDescription,
  required ValueChanged<List<Map<String, dynamic>>> onChanged,
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _ElderManagementDialog(
      service: service,
      elders: elders,
      familyDescription: familyDescription,
      onChanged: onChanged,
    ),
  );
}

class _ElderManagementDialog extends StatefulWidget {
  const _ElderManagementDialog({
    required this.service,
    required this.elders,
    required this.familyDescription,
    required this.onChanged,
  });

  final ProfileService service;
  final List<Map<String, dynamic>> elders;
  final String Function() familyDescription;
  final ValueChanged<List<Map<String, dynamic>>> onChanged;

  @override
  State<_ElderManagementDialog> createState() => _ElderManagementDialogState();
}

class _ElderManagementDialogState extends State<_ElderManagementDialog> {
  final _formKey = GlobalKey<FormState>();
  late final List<_ElderDraft> _elders;
  var _selectedIndex = 0;
  var _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _elders = widget.elders.map(_ElderDraft.fromMap).toList();
    if (_elders.isEmpty) _elders.add(_ElderDraft());
  }

  @override
  void dispose() {
    for (final elder in _elders) {
      elder.dispose();
    }
    super.dispose();
  }

  _ElderDraft get _selected => _elders[_selectedIndex];

  String _careLevelLabel(int? level) => switch (level) {
    0 => 'Cơ bản',
    1 => 'Trung bình',
    2 => 'Nâng cao',
    3 => 'Đặc biệt',
    _ => 'Chưa hoàn thiện',
  };

  List<Map<String, dynamic>> get _savedElders => _elders
      .where((elder) => elder.id != null)
      .map((elder) => elder.toMap())
      .toList(growable: false);

  void _publish() => widget.onChanged(_savedElders);

  void _addElder() {
    if (_elders.length >= 20) {
      setState(
        () => _error =
            'Mỗi gia đình chỉ có thể quản lý tối đa 20 người cao tuổi.',
      );
      return;
    }
    setState(() {
      _elders.add(_ElderDraft());
      _selectedIndex = _elders.length - 1;
      _error = null;
    });
  }

  Future<void> _saveSelected() async {
    if (_saving || _formKey.currentState?.validate() != true) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final saved = await widget.service.saveElder(
        _selected.toPayload(),
        id: _selected.id,
      );
      _selected.id = saved['id']?.toString() ?? _selected.id;
      _publish();
      await widget.service.saveFamily(
        description: widget.familyDescription(),
        count: _savedElders.length,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã lưu hồ sơ người cao tuổi.')),
      );
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _removeSelected() async {
    if (_saving) return;
    final elder = _selected;
    if (elder.id == null) {
      setState(() {
        elder.dispose();
        _elders.removeAt(_selectedIndex);
        if (_elders.isEmpty) _elders.add(_ElderDraft());
        _selectedIndex = math.min(_selectedIndex, _elders.length - 1);
        _error = null;
      });
      return;
    }
    if (_savedElders.length <= 1) {
      setState(
        () => _error = 'Hồ sơ gia đình cần có ít nhất một người cao tuổi.',
      );
      return;
    }
    final accepted =
        await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Xóa hồ sơ?'),
            content: const Text(
              'Hồ sơ người cao tuổi này sẽ bị xóa khỏi gia đình.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Hủy'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                style: FilledButton.styleFrom(
                  backgroundColor: CareNestColors.danger,
                ),
                child: const Text('Xóa'),
              ),
            ],
          ),
        ) ??
        false;
    if (!accepted || !mounted) return;

    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.service.deleteElder(elder.id!);
      elder.dispose();
      _elders.removeAt(_selectedIndex);
      _selectedIndex = math.min(_selectedIndex, _elders.length - 1);
      _publish();
      await widget.service.saveFamily(
        description: widget.familyDescription(),
        count: _savedElders.length,
      );
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _elderList() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      FilledButton.icon(
        onPressed: _saving ? null : _addElder,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Thêm người cao tuổi'),
      ),
      const SizedBox(height: 12),
      Expanded(
        child: ListView.separated(
          itemCount: _elders.length,
          separatorBuilder: (_, _) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final elder = _elders[index];
            final selected = index == _selectedIndex;
            return Material(
              color: selected ? CareNestColors.mist : Colors.white,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                onTap: _saving
                    ? null
                    : () => setState(() => _selectedIndex = index),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: selected
                          ? CareNestColors.forest
                          : CareNestColors.border,
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 16,
                        backgroundColor: selected
                            ? CareNestColors.forest
                            : CareNestColors.border,
                        child: Text(
                          '${index + 1}',
                          style: TextStyle(
                            color: selected ? Colors.white : CareNestColors.ink,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Người cao tuổi ${index + 1}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _careLevelLabel(elder.level),
                              style: const TextStyle(
                                color: CareNestColors.muted,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    ],
  );

  Widget _editor() {
    final elder = _selected;
    return Form(
      key: _formKey,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(4, 4, 4, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              elder.id == null
                  ? 'Thêm người cao tuổi'
                  : 'Chỉnh sửa người cao tuổi',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 20),
            DropdownButtonFormField<int>(
              key: ValueKey('manager-level-$_selectedIndex'),
              initialValue: elder.level,
              decoration: const InputDecoration(
                labelText: 'Mức độ chăm sóc *',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: 0, child: Text('Cơ bản')),
                DropdownMenuItem(value: 1, child: Text('Trung bình')),
                DropdownMenuItem(value: 2, child: Text('Nâng cao')),
                DropdownMenuItem(value: 3, child: Text('Đặc biệt')),
              ],
              onChanged: _saving ? null : (value) => elder.level = value,
              validator: (value) =>
                  value == null ? 'Vui lòng chọn mức độ chăm sóc.' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: elder.characteristic,
              enabled: !_saving,
              maxLength: 500,
              decoration: const InputDecoration(
                labelText: 'Đặc điểm / Tình trạng sức khỏe',
                hintText: 'Ví dụ: Đi lại chậm, cần hỗ trợ di chuyển...',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: elder.specialNeeds,
              enabled: !_saving,
              maxLength: 500,
              decoration: const InputDecoration(
                labelText: 'Nhu cầu chăm sóc đặc biệt',
                hintText: 'Ví dụ: Hỗ trợ ăn uống, vệ sinh cá nhân...',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: elder.notes,
              enabled: !_saving,
              maxLength: 1000,
              minLines: 3,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Ghi chú',
                hintText: 'Thói quen sinh hoạt và các lưu ý khi chăm sóc...',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            if (_error != null)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF1F1),
                  border: Border.all(color: const Color(0xFFF2C9CD)),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  _error!,
                  style: const TextStyle(color: CareNestColors.danger),
                ),
              ),
            const SizedBox(height: 12),
            Row(
              children: [
                OutlinedButton.icon(
                  onPressed: _saving ? null : _removeSelected,
                  icon: const Icon(Icons.delete_outline_rounded),
                  label: const Text('Xóa'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: CareNestColors.danger,
                  ),
                ),
                const Spacer(),
                FilledButton.icon(
                  onPressed: _saving ? null : _saveSelected,
                  icon: _saving
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save_outlined),
                  label: const Text('Lưu hồ sơ'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.sizeOf(context).height * .86;
    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: SizedBox(
        width: 820,
        height: math.min(720, maxHeight),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.elderly_rounded,
                    color: CareNestColors.forest,
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Quản lý người cao tuổi',
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Đóng',
                    onPressed: _saving
                        ? null
                        : () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              const Text(
                'Thêm, cập nhật hoặc xóa từng hồ sơ người cần chăm sóc.',
                style: TextStyle(color: CareNestColors.muted),
              ),
              const SizedBox(height: 20),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    if (constraints.maxWidth < 620) {
                      return Column(
                        children: [
                          SizedBox(height: 170, child: _elderList()),
                          const SizedBox(height: 18),
                          Expanded(child: _editor()),
                        ],
                      );
                    }
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(width: 245, child: _elderList()),
                        const VerticalDivider(width: 36),
                        Expanded(child: _editor()),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ElderDraft {
  _ElderDraft({
    this.id,
    this.level,
    String? characteristic,
    String? specialNeeds,
    String? notes,
  }) : characteristic = TextEditingController(text: characteristic ?? ''),
       specialNeeds = TextEditingController(text: specialNeeds ?? ''),
       notes = TextEditingController(text: notes ?? '');

  factory _ElderDraft.fromMap(Map<String, dynamic> data) => _ElderDraft(
    id: data['id']?.toString(),
    level: data['elderCareLevel'] as int?,
    characteristic: data['characteristic']?.toString(),
    specialNeeds: data['specialNeeds']?.toString(),
    notes: data['notes']?.toString(),
  );

  String? id;
  int? level;
  final TextEditingController characteristic;
  final TextEditingController specialNeeds;
  final TextEditingController notes;

  Map<String, dynamic> toPayload() => {
    'elderCareLevel': level,
    'characteristic': characteristic.text.trim(),
    'specialNeeds': specialNeeds.text.trim(),
    'notes': notes.text.trim(),
  };

  Map<String, dynamic> toMap() => {'id': id, ...toPayload()};

  void dispose() {
    characteristic.dispose();
    specialNeeds.dispose();
    notes.dispose();
  }
}
