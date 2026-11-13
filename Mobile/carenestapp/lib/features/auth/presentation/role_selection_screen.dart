import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/session_store.dart';
import '../../../core/notifications/push_notification_service.dart';
import '../../../shared/widgets/carenest_brand.dart';
import 'session_gate.dart';
import 'login_screen.dart';

class RoleSelectionScreen extends StatefulWidget {
  const RoleSelectionScreen({super.key, this.client});
  final ApiClient? client;
  @override
  State<RoleSelectionScreen> createState() => _RoleSelectionScreenState();
}

class _RoleSelectionScreenState extends State<RoleSelectionScreen> {
  String? _role;
  String? _error;
  bool _saving = false;
  Future<void> _submit() async {
    if (_saving) return;
    if (_role == null) {
      setState(
        () =>
            _error = 'Vui lòng chọn vai trò Family hoặc Caregiver để tiếp tục.',
      );
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final data = await (widget.client ?? ApiClient.shared).request(
        'POST',
        '/Auth/set-role',
        body: {'role': _role},
      );
      await SessionStore.save(Map<String, dynamic>.from(data as Map));
      await PushNotificationService.instance.registerCurrentDevice();
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Chọn vai trò thành công.')));
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => SessionGate(client: widget.client)),
        (_) => false,
      );
    } catch (error) {
      if (!mounted) return;
      if (error is ApiException && error.unauthorized) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const LoginScreen()),
          (_) => false,
        );
        return;
      }
      setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    child: Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const CareNestBrand(),
                  const SizedBox(height: 32),
                  Text(
                    'Bạn muốn sử dụng CareNest với vai trò nào?',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Chọn vai trò phù hợp để bắt đầu. Sau khi xác nhận, việc đổi vai trò cần quản trị viên hỗ trợ.',
                  ),
                  const SizedBox(height: 24),
                  _card(
                    'Family',
                    Icons.family_restroom,
                    'Gia đình',
                    'Tìm kiếm người chăm sóc phù hợp cho người thân của bạn.',
                  ),
                  _card(
                    'Caregiver',
                    Icons.volunteer_activism,
                    'Người chăm sóc',
                    'Tìm kiếm cơ hội cung cấp dịch vụ chăm sóc người cao tuổi.',
                  ),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                        _error!,
                        semanticsLabel: _error,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: _saving ? null : _submit,
                    child: _saving
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Tiếp tục'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
  Widget _card(String role, IconData icon, String title, String description) {
    final selected = _role == role;
    final color = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Semantics(
        selected: selected,
        button: true,
        child: Material(
          color: selected ? color.primaryContainer : color.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(
              color: selected ? color.primary : color.outlineVariant,
              width: selected ? 2 : 1,
            ),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: _saving
                ? null
                : () => setState(() {
                    _role = role;
                    _error = null;
                  }),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Icon(icon, size: 32, color: color.primary),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 6),
                        Text(description),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    selected
                        ? Icons.radio_button_checked
                        : Icons.radio_button_off,
                    color: color.primary,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
