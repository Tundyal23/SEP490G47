import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../jobs/data/care_request_service.dart';
import '../../jobs/models/care_request_models.dart';
import '../data/recommendation_service.dart';

/// Returns the selected profile or care request ID to the caller, which opens
/// the existing detail flow (including contact, favorite, and apply actions).
class SmartRecommendationsPage extends StatefulWidget {
  const SmartRecommendationsPage({super.key, required this.forFamily});

  final bool forFamily;

  @override
  State<SmartRecommendationsPage> createState() =>
      _SmartRecommendationsPageState();
}

class _SmartRecommendationsPageState extends State<SmartRecommendationsPage> {
  final _service = const RecommendationService();
  final _careRequests = CareRequestService();
  List<CareRequestItem> _myRequests = const [];
  String? _selectedRequestId;
  RecommendationResult? _result;
  String? _error;
  bool _loadingRequests = false;
  bool _loading = false;
  int _loadVersion = 0;

  @override
  void initState() {
    super.initState();
    if (widget.forFamily) {
      _loadOwnedRequests();
    } else {
      _loadRecommendations();
    }
  }

  @override
  void dispose() {
    _careRequests.dispose();
    super.dispose();
  }

  Future<void> _loadOwnedRequests() async {
    setState(() {
      _loadingRequests = true;
      _error = null;
    });
    try {
      final requests = await _careRequests.myRequests();
      if (!mounted) return;
      setState(() {
        _myRequests = requests;
        if (!requests.any((item) => item.id == _selectedRequestId)) {
          _selectedRequestId = requests.isEmpty ? null : requests.first.id;
        }
      });
      if (_selectedRequestId != null) await _loadRecommendations();
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } on CareRequestApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Không thể tải yêu cầu chăm sóc của bạn.');
      }
    } finally {
      if (mounted) setState(() => _loadingRequests = false);
    }
  }

  Future<void> _loadRecommendations() async {
    final requestId = _selectedRequestId;
    if (widget.forFamily && requestId == null) return;
    final version = ++_loadVersion;
    setState(() {
      _loading = true;
      _error = null;
      _result = null;
    });
    try {
      final result = widget.forFamily
          ? await _service.caregiversForRequest(requestId!)
          : await _service.careRequestsForMe();
      if (mounted && version == _loadVersion) {
        setState(() => _result = result);
      }
    } on ApiException catch (error) {
      if (mounted && version == _loadVersion) {
        setState(() => _error = error.message);
      }
    } catch (_) {
      if (mounted && version == _loadVersion) {
        setState(() => _error = 'Không thể tải gợi ý. Vui lòng thử lại.');
      }
    } finally {
      if (mounted && version == _loadVersion) {
        setState(() => _loading = false);
      }
    }
  }

  bool get _needsPlan {
    final error = _error?.toLowerCase() ?? '';
    return error.contains('gói subscription') ||
        error.contains('không hỗ trợ gợi ý ai');
  }

  Future<void> _openVerification() async {
    await Navigator.of(context).pushNamed('/verifications');
    if (mounted) await _loadRecommendations();
  }

  @override
  Widget build(BuildContext context) {
    final family = widget.forFamily;
    return Scaffold(
      backgroundColor: CareNestColors.mist,
      appBar: AppBar(
        title: const Text('Gợi ý thông minh'),
        backgroundColor: Colors.white,
        foregroundColor: CareNestColors.forestDark,
      ),
      body: RefreshIndicator(
        onRefresh: family ? _loadOwnedRequests : _loadRecommendations,
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 880),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      family ? 'Người chăm sóc phù hợp' : 'Công việc phù hợp',
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      family ? 'Chọn yêu cầu chăm sóc để tìm người phù hợp.' : 'Gợi ý dựa trên hồ sơ, kỹ năng và điều kiện làm việc của bạn.',
                      style: const TextStyle(color: CareNestColors.muted),
                    ),
                    if (family) ...[
                      const SizedBox(height: 20),
                      _requestPicker(),
                    ],
                    const SizedBox(height: 20),
                    if (_loading || _loadingRequests)
                      const Padding(
                        padding: EdgeInsets.all(44),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (_needsPlan)
                      _planUnavailableAlert()
                    else if (_error != null)
                      _messageCard(
                        icon: Icons.error_outline,
                        title: 'Chưa thể hiển thị gợi ý',
                        message: _error!,
                        action: 'Thử lại',
                        onAction: family && _myRequests.isEmpty
                            ? _loadOwnedRequests
                            : _loadRecommendations,
                      )
                    else if (family && _myRequests.isEmpty)
                      _messageCard(
                        icon: Icons.post_add_outlined,
                        title: 'Chưa có yêu cầu chăm sóc',
                        message: 'Hãy tạo yêu cầu chăm sóc trước khi tìm người phù hợp.',
                      )
                    else if (_result?.items.isEmpty == true)
                      _messageCard(
                        icon: Icons.search_off_outlined,
                        title: 'Chưa tìm thấy kết quả phù hợp',
                        message: !family && _result!.applyBlockReason != null
                            ? _result!.applyBlockReason!
                            : 'Hãy thử cập nhật hồ sơ hoặc yêu cầu chăm sóc.',
                        action: !family && _result!.applyBlockReason != null
                            ? 'Hoàn tất xác minh'
                            : null,
                        onAction: !family && _result!.applyBlockReason != null
                            ? _openVerification
                            : null,
                      )
                    else if (_result != null) ...[
                      if (!family &&
                          !_result!.canApply &&
                          _result!.applyBlockReason != null) ...[
                        _surface(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(_result!.applyBlockReason!),
                              const SizedBox(height: 8),
                              TextButton.icon(
                                onPressed: _openVerification,
                                icon: const Icon(Icons.verified_user_outlined),
                                label: const Text('Hoàn tất xác minh'),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],
                      _rankingNote(_result!),
                      const SizedBox(height: 14),
                      for (final item in _result!.items) ...[
                        _recommendationCard(item),
                        const SizedBox(height: 12),
                      ],
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _requestPicker() {
    if (_loadingRequests && _myRequests.isEmpty) {
      return const SizedBox.shrink();
    }
    if (_myRequests.isEmpty) return const SizedBox.shrink();
    return _surface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Yêu cầu chăm sóc của bạn',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            key: ValueKey(_selectedRequestId),
            initialValue: _selectedRequestId,
            isExpanded: true,
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              contentPadding: EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
            ),
            items: [
              for (final request in _myRequests)
                DropdownMenuItem(
                  value: request.id,
                  child: Text(
                    request.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: (value) {
              if (value == null || value == _selectedRequestId) return;
              setState(() => _selectedRequestId = value);
              _loadRecommendations();
            },
          ),
        ],
      ),
    );
  }

  Widget _rankingNote(RecommendationResult result) => _surface(
    child: Row(
      children: [
        Icon(
          result.usesAi ? Icons.auto_awesome : Icons.tune,
          color: CareNestColors.forest,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            result.usesAi ? 'Kết quả có sử dụng AI để so khớp nội dung.' : 'Kết quả được xếp theo kỹ năng, lịch, giá và khu vực. AI hiện chưa khả dụng.',
          ),
        ),
      ],
    ),
  );

  Widget _recommendationCard(RecommendedItem item) => _surface(
    child: InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => Navigator.of(context).pop(item.id),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (widget.forFamily) ...[
                CircleAvatar(
                  radius: 24,
                  backgroundImage: item.avatarUrl?.isNotEmpty == true
                      ? NetworkImage(item.avatarUrl!)
                      : null,
                  child: item.avatarUrl?.isNotEmpty == true
                      ? null
                      : const Icon(Icons.person_outline),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (item.location.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        item.location,
                        style: const TextStyle(color: CareNestColors.muted),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Chip(label: Text('${item.score.overall.toStringAsFixed(0)}%')),
            ],
          ),
          if (item.description.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              item.description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
          if (item.reasons.isNotEmpty) ...[
            const SizedBox(height: 12),
            for (final reason in item.reasons.take(3))
              Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: Text(
                  '• $reason',
                  style: const TextStyle(color: CareNestColors.muted),
                ),
              ),
          ],
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              widget.forFamily ? 'Xem hồ sơ →' : 'Xem công việc →',
              style: const TextStyle(
                color: CareNestColors.forest,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _messageCard({
    required IconData icon,
    required String title,
    required String message,
    String? action,
    VoidCallback? onAction,
  }) => _surface(
    child: Column(
      children: [
        Icon(icon, size: 40, color: CareNestColors.forest),
        const SizedBox(height: 10),
        Text(
          title,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        Text(message, textAlign: TextAlign.center),
        if (action != null && onAction != null) ...[
          const SizedBox(height: 14),
          FilledButton(onPressed: onAction, child: Text(action)),
        ],
      ],
    ),
  );

  Widget _planUnavailableAlert() => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: const Color(0xFFFFF1F2),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: const Color(0xFFF4B7BE)),
    ),
    child: const Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.error_outline_rounded, color: CareNestColors.danger),
        SizedBox(width: 10),
        Expanded(
          child: Text(
            'Gói hiện tại không hỗ trợ gợi ý AI.',
            style: TextStyle(
              color: CareNestColors.danger,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _surface({required Widget child}) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: CareNestColors.border),
      borderRadius: BorderRadius.circular(16),
    ),
    child: child,
  );
}
