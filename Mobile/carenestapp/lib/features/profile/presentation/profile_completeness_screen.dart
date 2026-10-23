import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';
import '../../auth/presentation/login_screen.dart';
import '../data/profile_service.dart';
import '../models/profile_completeness.dart';
import 'profile_edit_screen.dart';

class ProfileCompletenessScreen extends StatefulWidget {
  const ProfileCompletenessScreen({super.key, this.service});
  final ProfileService? service;
  @override
  State<ProfileCompletenessScreen> createState() =>
      _ProfileCompletenessScreenState();
}

class _ProfileCompletenessScreenState extends State<ProfileCompletenessScreen> {
  late final ProfileService _service = widget.service ?? ProfileService();
  ProfileCompleteness? _data;
  Object? _error;
  bool _loading = true;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await _service.completeness();
      if (mounted) setState(() => _data = data);
    } catch (error) {
      if (!mounted) return;
      if (error is ApiException && error.unauthorized) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const LoginScreen()),
          (_) => false,
        );
        return;
      }
      setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _edit(String section) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ProfileEditScreen(
          role: _data!.role,
          initialSection: section,
          service: _service,
        ),
      ),
    );
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Độ hoàn thiện hồ sơ')),
    body: RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: _body(),
            ),
          ),
        ],
      ),
    ),
  );
  Widget _body() {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.all(48),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_error != null) {
      return Column(
        children: [
          Text(_error.toString()),
          FilledButton(onPressed: _load, child: const Text('Thử lại')),
        ],
      );
    }
    final data = _data!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '${data.percentage}% hồ sơ đã hoàn thành',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 16),
        LinearProgressIndicator(
          value: data.percentage / 100,
          minHeight: 10,
          borderRadius: BorderRadius.circular(12),
          semanticsLabel: 'Tiến độ hoàn thiện hồ sơ',
          semanticsValue: '${data.percentage}%',
        ),
        const SizedBox(height: 24),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  data.fullName,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                Text(data.profile['email'] as String? ?? ''),
                const SizedBox(height: 8),
                Text(
                  data.profile['phoneNumber'] as String? ??
                      'Chưa có số điện thoại',
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        for (final section in data.sections)
          Card(
            child: ListTile(
              contentPadding: const EdgeInsets.all(16),
              leading: Icon(
                section.isComplete
                    ? Icons.check_circle
                    : Icons.pending_outlined,
                color: section.isComplete
                    ? Theme.of(context).colorScheme.primary
                    : null,
              ),
              title: Text(section.title),
              subtitle: Text(
                section.isComplete
                    ? 'Đã hoàn thành'
                    : 'Còn thiếu: ${section.missingFields.join(', ')}',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _edit(section.key),
            ),
          ),
        const SizedBox(height: 20),
        Text(
          data.isComplete
              ? 'Hồ sơ của bạn đã đầy đủ. Trạng thái xác minh được quản lý riêng.'
              : 'Vui lòng bổ sung các thông tin còn thiếu để hoàn thiện hồ sơ.',
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: () => _edit(
            data.isComplete
                ? 'personal'
                : data.sections.firstWhere((s) => !s.isComplete).key,
          ),
          child: Text(data.isComplete ? 'Cập nhật hồ sơ' : 'Hoàn thiện hồ sơ'),
        ),
      ],
    );
  }
}
