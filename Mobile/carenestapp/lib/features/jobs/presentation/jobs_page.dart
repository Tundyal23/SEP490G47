import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/maps/carto_basemap_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/carenest_account_trigger.dart';
import '../../../shared/widgets/carenest_brand.dart';
import '../../../shared/widgets/site_chrome.dart';
import '../../../shared/utils/money_input.dart';
import '../../auth/models/authenticated_user.dart';
import '../../auth/presentation/login_screen.dart';
import '../../contracts/presentation/create_booking_dialog.dart';
import '../../home/presentation/screen/profile_screen.dart';
import '../../messages/data/message_service.dart';
import '../../messages/models/message_models.dart';
import '../../recommendations/presentation/smart_recommendations_page.dart';
import '../../subscription/presentation/subscription_screen.dart';
import '../data/care_request_service.dart';
import '../models/care_request_models.dart';
import '../utils/care_request_rate_rules.dart';

class JobsPage extends StatefulWidget {
  const JobsPage({
    super.key,
    this.user,
    this.initialViewMode,
    this.initialCareRequestId,
    this.openApplications = false,
  });

  final AuthenticatedUser? user;
  final String? initialViewMode;
  final String? initialCareRequestId;
  final bool openApplications;

  @override
  State<JobsPage> createState() => _JobsPageState();
}

class _JobsPageState extends State<JobsPage> {
  final _service = CareRequestService();
  final _mapController = MapController();
  final _searchController = TextEditingController();
  final _minRateController = TextEditingController();
  final _maxRateController = TextEditingController();

  List<CareRequestItem> _items = const [];
  List<CareRequestItem> _ownedItems = const [];
  bool _loading = true;
  bool _loadingMoreJobs = false;
  bool _hasMoreJobs = false;
  bool _mapOnlyOnMobile = false;
  bool _mapAreaFilter = false;
  bool _mapReady = false;
  CareRequestItem? _editingItem;
  CareRequestPrefill? _editPrefill;
  List<LocationProvince> _editLocations = const [];
  String? _editError;
  bool _mapSearching = false;
  bool _suppressNextMapSearch = false;
  Timer? _mapSearchDebounce;
  String? _error;
  String? _city;
  String? _district;
  int? _careType;
  String _sortBy = 'newest';
  String _viewMode = 'all';
  String? _selectedId;
  int _jobsPage = 0;
  bool _initialTargetHandled = false;

  bool get _isFamily => widget.user?.hasRole('family') ?? false;
  bool get _isCaregiver => widget.user?.hasRole('caregiver') ?? false;

  Future<void> _openSmartJobSuggestions() async {
    if (widget.user == null) {
      _notify(
        'Vui lòng đăng nhập tài khoản Người chăm sóc để dùng Gợi ý thông minh.',
        error: true,
      );
      return;
    }
    if (!_isCaregiver) {
      _notify(
        'Gợi ý thông minh chỉ dành cho tài khoản Người chăm sóc.',
        error: true,
      );
      return;
    }
    final careRequestId = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => const SmartRecommendationsPage(forFamily: false),
      ),
    );
    if (!mounted || careRequestId == null) return;
    try {
      final careRequest = await _service.detail(careRequestId);
      if (mounted) await _openDetail(careRequest);
    } on CareRequestApiException catch (error) {
      if (mounted) _notify(error.message, error: true);
    }
  }

  @override
  void initState() {
    super.initState();
    if (widget.initialViewMode == 'history' && _isFamily && !_isCaregiver) {
      _viewMode = 'history';
    }
    _load();
    if (_isCaregiver && widget.initialCareRequestId?.isNotEmpty == true) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        try {
          final request = await _service.detail(widget.initialCareRequestId!);
          if (mounted) await _openDetail(request);
        } on CareRequestApiException catch (error) {
          if (mounted) _notify(error.message, error: true);
        }
      });
    }
  }

  @override
  void dispose() {
    _mapSearchDebounce?.cancel();
    _service.dispose();
    _mapController.dispose();
    _searchController.dispose();
    _minRateController.dispose();
    _maxRateController.dispose();
    super.dispose();
  }

  Future<void> _load() => _loadJobs(reset: true);

  Future<void> _loadMoreJobs() => _loadJobs(reset: false);

  Future<void> _loadJobs({required bool reset}) async {
    if (!reset && (_loadingMoreJobs || !_hasMoreJobs)) return;
    setState(() {
      if (reset) {
        _loading = true;
        _error = null;
        _mapAreaFilter = false;
      } else {
        _loadingMoreJobs = true;
      }
    });
    try {
      final citySearch = _searchController.text.trim();
      final ownedItems = _isFamily
          ? await _service.myRequests()
          : const <CareRequestItem>[];
      final page = _isCaregiver
          ? await _service.discover(
              city: citySearch.isEmpty ? _city : citySearch,
              district: _district,
              careType: _careType,
              minRate: MoneyInput.parse(_minRateController.text),
              maxRate: MoneyInput.parse(_maxRateController.text),
              sortBy: _sortBy,
              page: reset ? 1 : _jobsPage + 1,
            )
          : await _service.discoverPublic(
              city: citySearch.isEmpty ? _city : citySearch,
              district: _district,
              careType: _careType,
              minRate: MoneyInput.parse(_minRateController.text),
              maxRate: MoneyInput.parse(_maxRateController.text),
              sortBy: _sortBy,
              page: reset ? 1 : _jobsPage + 1,
            );
      if (!mounted) return;
      setState(() {
        final ownedIds = ownedItems.map((item) => item.id).toSet();
        final nextItems = page.items
            .map((item) => item.copyWith(isOwner: ownedIds.contains(item.id)))
            .toList(growable: false);
        _items = reset ? nextItems : [..._items, ...nextItems];
        _ownedItems = ownedItems;
        _jobsPage = page.page;
        _hasMoreJobs = page.page < page.totalPages;
        final visible = _modeItems;
        _selectedId = visible.isEmpty
            ? null
            : (visible.any((item) => item.id == _selectedId)
                  ? _selectedId
                  : visible.first.id);
      });
      if (reset) _openInitialTargetIfNeeded();
      _fitMapSoon();
    } on CareRequestApiException catch (error) {
      if (!mounted) return;
      if (reset) {
        setState(() => _error = error.message);
      } else {
        _notify(error.message, error: true);
      }
    } finally {
      if (mounted) {
        setState(() {
          if (reset) {
            _loading = false;
          } else {
            _loadingMoreJobs = false;
          }
        });
      }
    }
  }

  void _openInitialTargetIfNeeded() {
    if (_initialTargetHandled) return;
    final requestId = widget.initialCareRequestId?.trim();
    if (requestId == null || requestId.isEmpty) return;

    CareRequestItem? target;
    for (final item in _ownedItems) {
      if (item.id == requestId) {
        target = item;
        break;
      }
    }
    if (target == null) return;

    _initialTargetHandled = true;
    setState(() {
      _viewMode = 'history';
      _selectedId = target!.id;
    });
    if (widget.openApplications) {
      final selected = target;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _openFamilyApplications(selected);
      });
    }
  }

  void _fitMapSoon() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_mapReady) return;
      final points = _modeItems
          .where((item) => item.hasCoordinates)
          .map(_approximatePoint)
          .toList();
      if (points.isEmpty) return;
      try {
        _suppressNextMapSearch = true;
        if (points.length == 1) {
          _mapController.move(points.first, 13);
        } else {
          _mapController.fitCamera(
            CameraFit.bounds(
              bounds: LatLngBounds.fromPoints(points),
              padding: const EdgeInsets.all(54),
            ),
          );
        }
      } on StateError {
        _mapReady = false;
      }
    });
  }

  LatLng _approximatePoint(CareRequestItem item) {
    final lat = ((item.latitude ?? 10.7769) * 100).round() / 100;
    final lng = ((item.longitude ?? 106.7009) * 100).round() / 100;
    final seed = item.id.codeUnits.fold<int>(0, (sum, value) => sum + value);
    final offset = ((seed % 7) - 3) * 0.0007;
    return LatLng(lat + offset, lng - offset);
  }

  List<CareRequestItem> get _modeItems {
    Iterable<CareRequestItem> results = switch (_viewMode) {
      'saved' => _items.where((item) => item.isFavorite),
      'applied' => _items.where((item) => item.applicationStatusLabel != null),
      'history' => _ownedItems,
      _ => _items,
    };
    return results.toList();
  }

  List<CareRequestItem> get _visibleItems {
    if (!_mapAreaFilter) return _modeItems;
    final bounds = _mapController.camera.visibleBounds;
    return _modeItems
        .where(
          (item) =>
              item.hasCoordinates && bounds.contains(_approximatePoint(item)),
        )
        .toList();
  }

  void _selectItem(CareRequestItem item) {
    setState(() => _selectedId = item.id);
    if (item.hasCoordinates && _mapReady) {
      try {
        _suppressNextMapSearch = true;
        _mapController.move(
          _approximatePoint(item),
          math.max(_mapController.camera.zoom, 13.0).toDouble(),
        );
      } on StateError {
        _mapReady = false;
      }
    }
  }

  void _handleMapEvent(MapEvent event) {
    if (event is! MapEventMoveEnd || !_mapReady) return;
    if (_suppressNextMapSearch) {
      _suppressNextMapSearch = false;
      return;
    }

    _mapSearchDebounce?.cancel();
    _mapSearchDebounce = Timer(
      const Duration(milliseconds: 350),
      _searchCurrentMapArea,
    );
  }

  void _zoomMap(double delta) {
    if (!_mapReady) return;
    try {
      final targetZoom = (_mapController.camera.zoom + delta)
          .clamp(3.0, 18.0)
          .toDouble();
      _mapController.move(_mapController.camera.center, targetZoom);
    } on StateError {
      _mapReady = false;
    }
  }

  Future<void> _searchCurrentMapArea() async {
    if (!mounted || !_mapReady) return;

    if (_viewMode == 'history') {
      setState(() => _mapAreaFilter = true);
      return;
    }

    setState(() {
      _mapSearching = false;
      _mapAreaFilter = true;
      final visible = _visibleItems;
      _selectedId = visible.isEmpty ? null : visible.first.id;
    });
  }

  void _clearFilters() {
    _searchController.clear();
    _minRateController.clear();
    _maxRateController.clear();
    setState(() {
      _city = null;
      _district = null;
      _careType = null;
      _sortBy = 'newest';
    });
    _load();
  }

  Future<void> _toggleFavorite(CareRequestItem item) async {
    final index = _items.indexWhere((candidate) => candidate.id == item.id);
    if (index < 0) return;
    setState(() {
      final copy = [..._items];
      copy[index] = item.copyWith(isFavorite: !item.isFavorite);
      _items = copy;
    });
    final result = await _service.toggleFavorite(item.id);
    if (!mounted) return;
    if (!result.success) {
      setState(() {
        final copy = [..._items];
        copy[index] = item;
        _items = copy;
      });
    }
    _notify(result.message, error: !result.success);
  }

  Future<void> _apply(CareRequestItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xác nhận ứng tuyển'),
        content: Text('Bạn muốn gửi hồ sơ ứng tuyển cho tin “${item.title}”?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Để sau'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Ứng tuyển'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final result = await _service.apply(item.id);
    if (!mounted) return;
    if (result.success) {
      final index = _items.indexWhere((candidate) => candidate.id == item.id);
      if (index >= 0) {
        setState(() {
          final copy = [..._items];
          copy[index] = item.copyWith(
            canApply: false,
            applicationStatusLabel: 'Đã ứng tuyển',
          );
          _items = copy;
        });
      }
    }
    _notify(result.message, error: !result.success);
  }

  Future<void> _report(CareRequestItem item) async {
    final result = await showDialog<CareRequestActionResult>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _ReportCareRequestDialog(item: item, service: _service),
    );
    if (!mounted || result == null) return;
    _notify(result.message, error: !result.success);
  }

  Future<void> _showPoster(CareRequestItem item) async {
    final name = item.posterName?.trim().isNotEmpty == true
        ? item.posterName!.trim()
        : 'Gia đình CareNest';
    final posterUserId = item.posterUserId ?? '';
    final conversations = posterUserId.isEmpty
        ? const <ChatConversation>[]
        : await MessageService().conversations();
    if (!mounted) return;
    final existingConversation = conversations
        .where((conversation) => conversation.otherUserId == posterUserId)
        .firstOrNull;
    final profile = <String, dynamic>{
      'userId': item.posterUserId,
      'firstName': name,
      'lastName': '',
      'avatarUrl': item.posterAvatarUrl,
      'familyDescription': item.posterDescription,
      'numberOfElders': item.numberOfElders,
      'address': item.posterAddress,
      'district': item.district,
      'city': item.city,
    };

    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProfileScreen(
          fullName: name,
          email: '',
          role: 'Family',
          initialProfileData: profile,
          readOnly: true,
          headerAction: existingConversation != null
              ? _JobProfileAction(
                  icon: Icons.chat_bubble_outline_rounded,
                  label: 'Nhắn tin',
                  onPressed: () => Navigator.of(context).pushNamed(
                    '/messages?conversationId=${Uri.encodeComponent(existingConversation.id)}',
                    arguments: widget.user,
                  ),
                )
              : item.canApply
              ? _JobProfileAction(
                  icon: Icons.send_rounded,
                  label: 'Ứng tuyển',
                  onPressed: () {
                    Navigator.of(context).pop();
                    _apply(item);
                  },
                )
              : null,
        ),
      ),
    );
  }

  void _openSubscriptions() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const SubscriptionScreen()));
  }

  Future<void> _openDetail(CareRequestItem item) async {
    CareRequestItem detail = item;
    try {
      if (_isCaregiver) detail = await _service.detail(item.id);
    } catch (_) {}
    if (!mounted) return;
    final detailContent = CareRequestDetailSheet(
      item: detail,
      isCaregiver: _isCaregiver,
      centered: MediaQuery.sizeOf(context).width >= 700,
      onApply: () {
        Navigator.pop(context);
        _apply(detail);
      },
      onFavorite: () {
        Navigator.pop(context);
        _toggleFavorite(detail);
      },
      onReport: () {
        Navigator.pop(context);
        _report(detail);
      },
      onViewPoster: () {
        Navigator.pop(context);
        _showPoster(detail);
      },
    );
    if (MediaQuery.sizeOf(context).width >= 700) {
      await showDialog<void>(
        context: context,
        barrierColor: Colors.black.withValues(alpha: .52),
        builder: (context) => Dialog(
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 28,
            vertical: 28,
          ),
          backgroundColor: Colors.transparent,
          elevation: 0,
          child: detailContent,
        ),
      );
    } else {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (context) => detailContent,
      );
    }
  }

  Future<void> _openCreateRequest() async {
    try {
      final results = await Future.wait<dynamic>([
        _service.prefill(),
        _service.locationTree(),
      ]);
      final prefill = results[0] as CareRequestPrefill;
      final locations = results[1] as List<LocationProvince>;
      if (!mounted) return;
      final created = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _CreateRequestDialog(
          prefill: prefill,
          locations: locations,
          service: _service,
        ),
      );
      if (created == true) _load();
    } on CareRequestApiException catch (error) {
      if (mounted) _notify(error.message, error: true);
    }
  }

  Future<void> _openEditRequest(CareRequestItem item) async {
    setState(() {
      _editingItem = item;
      _editPrefill = null;
      _editLocations = const [];
      _editError = null;
    });
    try {
      final results = await Future.wait<dynamic>([
        _service.prefill(),
        _service.locationTree(),
      ]);
      if (!mounted) return;
      setState(() {
        _editPrefill = results[0] as CareRequestPrefill;
        _editLocations = results[1] as List<LocationProvince>;
      });
    } on CareRequestApiException catch (error) {
      if (mounted) setState(() => _editError = error.message);
    }
  }

  Future<void> _openFamilyApplications(CareRequestItem item) async {
    await showDialog<void>(
      context: context,
      builder: (_) =>
          _FamilyApplicationsDialog(request: item, service: _service),
    );
    if (mounted) _load();
  }

  void _notify(String message, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error ? CareNestColors.danger : CareNestColors.forest,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F8F6),
      body: SafeArea(
        child: Column(
          children: [
            _JobsHeader(
              user: widget.user,
              onHome: () => Navigator.of(context).pushNamedAndRemoveUntil(
                '/',
                (_) => false,
                arguments: widget.user,
              ),
              onJobs: () => setState(() {
                _editingItem = null;
                _editPrefill = null;
                _editError = null;
                _viewMode = 'all';
                _mapAreaFilter = false;
              }),
              onCaregivers: () => Navigator.of(context)
                  .pushReplacementNamed('/caregivers', arguments: widget.user),
              onBlog: () =>
                  Navigator.of(context)
                      .pushReplacementNamed('/blog', arguments: widget.user),
              onFaq: () =>
                  Navigator.of(context)
                      .pushReplacementNamed('/faq', arguments: widget.user),
            ),
            Expanded(
              child: _editingItem != null
                  ? _buildEditPage(_editingItem!)
                  : _isFamily && !_isCaregiver && _viewMode == 'history'
                  ? _buildHistoryPage()
                  : _isFamily && !_isCaregiver
                  ? _buildFamilyView()
                  : _buildCaregiverView(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFamilyView() {
    return _buildNannyStyleWorkspace(isFamily: true);
  }

  Widget _buildHistoryPage() {
    final total = _ownedItems.length;
    final pending = _ownedItems
        .where((item) => item.moderationStatus != 2)
        .length;
    final visible = _ownedItems
        .where((item) => item.moderationStatus == 2 && item.status != 2)
        .length;
    return Container(
      color: const Color(0xFFFFFBF7),
      child: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(top: 30),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 920),
                  child: Container(
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: CareNestColors.peach.withValues(alpha: .32),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: CareNestColors.ink.withValues(alpha: .07),
                          blurRadius: 34,
                          offset: const Offset(0, 14),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(28),
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              colors: [Color(0xFFFFF9F3), Color(0xFFFFF1E4)],
                            ),
                          ),
                          child: LayoutBuilder(
                            builder: (context, constraints) {
                              final title = Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: const [
                                  Text(
                                    'BÀI ĐĂNG CỦA TÔI',
                                    style: TextStyle(
                                      color: CareNestColors.peach,
                                      fontSize: 11,
                                      letterSpacing: 2,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  SizedBox(height: 8),
                                  Text(
                                    'Lịch sử bài đăng',
                                    style: TextStyle(
                                      color: CareNestColors.ink,
                                      fontSize: 26,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  SizedBox(height: 6),
                                  Text(
                                    'Theo dõi trạng thái duyệt, ghi chú kiểm duyệt viên và toàn bộ thông tin bài đăng.',
                                    style: TextStyle(
                                      color: CareNestColors.muted,
                                      height: 1.5,
                                    ),
                                  ),
                                ],
                              );
                              if (constraints.maxWidth < 620) {
                                return Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    title,
                                    const SizedBox(height: 18),
                                    OutlinedButton(
                                      onPressed: () =>
                                          setState(() => _viewMode = 'all'),
                                      child: const Text('Quay lại tìm bài'),
                                    ),
                                  ],
                                );
                              }
                              return Row(
                                children: [
                                  Expanded(child: title),
                                  const SizedBox(width: 20),
                                  OutlinedButton(
                                    onPressed: () =>
                                        setState(() => _viewMode = 'all'),
                                    child: const Text('Quay lại tìm bài'),
                                  ),
                                ],
                              );
                            },
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(26),
                          child: Column(
                            children: [
                              LayoutBuilder(
                                builder: (context, constraints) {
                                  final cards = [
                                    _HistoryStat(
                                      label: 'TỔNG BÀI ĐĂNG',
                                      value: total,
                                      color: const Color(0xFF54708A),
                                    ),
                                    _HistoryStat(
                                      label: 'ĐANG CHỜ DUYỆT',
                                      value: pending,
                                      color: CareNestColors.peach,
                                    ),
                                    _HistoryStat(
                                      label: 'ĐANG HIỂN THỊ',
                                      value: visible,
                                      color: CareNestColors.forest,
                                    ),
                                  ];
                                  if (constraints.maxWidth < 680) {
                                    return Column(
                                      children: [
                                        for (final card in cards) ...[
                                          card,
                                          if (card != cards.last)
                                            const SizedBox(height: 10),
                                        ],
                                      ],
                                    );
                                  }
                                  return Row(
                                    children: [
                                      for (
                                        var index = 0;
                                        index < cards.length;
                                        index++
                                      ) ...[
                                        Expanded(child: cards[index]),
                                        if (index < cards.length - 1)
                                          const SizedBox(width: 12),
                                      ],
                                    ],
                                  );
                                },
                              ),
                              const SizedBox(height: 18),
                              if (_ownedItems.isEmpty)
                                _EmptyState(
                                  icon: Icons.history_rounded,
                                  title: 'Chưa có bài đăng nào',
                                  message:
                                      'Bài đăng bạn tạo sẽ xuất hiện tại đây.',
                                  actionLabel: 'Quay lại tìm bài',
                                  onAction: () =>
                                      setState(() => _viewMode = 'all'),
                                )
                              else
                                for (
                                  var index = 0;
                                  index < _ownedItems.length;
                                  index++
                                ) ...[
                                  _HistoryRequestCard(
                                    item: _ownedItems[index],
                                    onEdit: () =>
                                        _openEditRequest(_ownedItems[index]),
                                    onApplications: () =>
                                        _openFamilyApplications(
                                          _ownedItems[index],
                                        ),
                                  ),
                                  if (index < _ownedItems.length - 1)
                                    const SizedBox(height: 16),
                                ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 48),
            const CareNestSiteFooter(),
          ],
        ),
      ),
    );
  }

  Widget _buildEditPage(CareRequestItem item) {
    return Container(
      color: const Color(0xFFFFFBF7),
      child: _editError != null
          ? _ErrorState(
              message: _editError!,
              onRetry: () => _openEditRequest(item),
            )
          : _editPrefill == null
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 30, 16, 48),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 860),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(26),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    Color(0xFFFFF9F3),
                                    Color(0xFFFFF1E4),
                                  ],
                                ),
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(22),
                                ),
                                border: Border.all(
                                  color: CareNestColors.peach.withValues(
                                    alpha: .3,
                                  ),
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'CẬP NHẬT BÀI ĐĂNG',
                                          style: TextStyle(
                                            color: CareNestColors.peach,
                                            fontSize: 11,
                                            letterSpacing: 2,
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                        SizedBox(height: 8),
                                        Text(
                                          'Chỉnh sửa bài đăng',
                                          style: TextStyle(
                                            color: CareNestColors.ink,
                                            fontSize: 27,
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                        SizedBox(height: 5),
                                        Text(
                                          'Khi lưu thay đổi, bài đăng sẽ quay về trạng thái chờ kiểm duyệt lại.',
                                          style: TextStyle(
                                            color: CareNestColors.muted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  OutlinedButton(
                                    onPressed: () => setState(() {
                                      _editingItem = null;
                                      _editPrefill = null;
                                    }),
                                    child: const Text('Quay lại lịch sử'),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.fromLTRB(26, 18, 26, 0),
                              color: Colors.white,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: CareNestColors.cream,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: CareNestColors.peach.withValues(
                                      alpha: .7,
                                    ),
                                  ),
                                ),
                                child: const Text(
                                  'Nếu bạn chỉnh sửa bài đăng đang công khai và lưu lại, bài đăng sẽ quay về trạng thái chờ kiểm duyệt.',
                                  style: TextStyle(
                                    color: CareNestColors.ink,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ),
                            _CreateRequestDialog(
                              prefill: _editPrefill!,
                              locations: _editLocations,
                              service: _service,
                              initialItem: item,
                              embedded: true,
                              onCancel: () => setState(() {
                                _editingItem = null;
                                _editPrefill = null;
                              }),
                              onSaved: () async {
                                setState(() {
                                  _editingItem = null;
                                  _editPrefill = null;
                                  _viewMode = 'history';
                                });
                                await _load();
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const CareNestSiteFooter(),
                ],
              ),
            ),
    );
  }

  Widget _buildCaregiverView() {
    return _buildNannyStyleWorkspace(isFamily: false);
  }

  Widget _buildNannyStyleWorkspace({required bool isFamily}) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final desktop = constraints.maxWidth >= 900;
        return Column(
          children: [
            _NannyStyleToolbar(
              isFamily: isFamily,
              searchController: _searchController,
              resultCount: _visibleItems.length,
              viewMode: _viewMode,
              onViewModeChanged: (value) {
                if (value == 'applied' && _isCaregiver) {
                  Navigator.of(context)
                      .pushNamed('/applications', arguments: widget.user);
                  return;
                }
                setState(() {
                  _viewMode = value == 'saved' && _viewMode == 'saved'
                      ? 'all'
                      : value;
                  _mapAreaFilter = false;
                  final visible = _modeItems;
                  _selectedId = visible.any((item) => item.id == _selectedId)
                      ? _selectedId
                      : visible.isEmpty
                      ? null
                      : visible.first.id;
                });
                _fitMapSoon();
              },
              onSearch: _load,
              onCreate: _openCreateRequest,
              onHistory: () {
                setState(() {
                  _viewMode = _viewMode == 'history' ? 'all' : 'history';
                  _mapAreaFilter = false;
                  final visible = _modeItems;
                  if (!visible.any((item) => item.id == _selectedId)) {
                    _selectedId = visible.isEmpty ? null : visible.first.id;
                  }
                });
                _fitMapSoon();
              },
              onSubscription: _openSubscriptions,
              onSmartSuggestion: _openSmartJobSuggestions,
            ),
            if (!desktop)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                child: SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(
                      value: false,
                      icon: Icon(Icons.view_list_rounded),
                      label: Text('Danh sách'),
                    ),
                    ButtonSegment(
                      value: true,
                      icon: Icon(Icons.map_rounded),
                      label: Text('Bản đồ'),
                    ),
                  ],
                  selected: {_mapOnlyOnMobile},
                  onSelectionChanged: (value) => setState(() {
                    _mapOnlyOnMobile = value.first;
                    if (!_mapOnlyOnMobile) _mapReady = false;
                  }),
                ),
              ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                  ? _ErrorState(message: _error!, onRetry: _load)
                  : desktop
                  ? Row(
                      children: [
                        SizedBox(
                          width: math
                              .min(800.0, constraints.maxWidth * .52)
                              .toDouble(),
                          child: _buildList(),
                        ),
                        const VerticalDivider(width: 1, thickness: 1),
                        Expanded(child: _buildMap()),
                      ],
                    )
                  : _mapOnlyOnMobile
                  ? _buildMap()
                  : _buildList(),
            ),
          ],
        );
      },
    );
  }

  Widget _buildList() {
    final items = _visibleItems;
    if (items.isEmpty) {
      return LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: _EmptyState(
              icon: Icons.travel_explore_rounded,
              title: 'Chưa tìm thấy công việc phù hợp',
              message: _mapAreaFilter
                  ? 'Di chuyển bản đồ hoặc bỏ giới hạn khu vực để xem thêm.'
                  : 'Hãy thử thay đổi từ khóa hoặc bộ lọc.',
              actionLabel: _mapAreaFilter ? 'Xem tất cả kết quả' : 'Xóa bộ lọc',
              onAction: _mapAreaFilter
                  ? () => setState(() => _mapAreaFilter = false)
                  : _clearFilters,
            ),
          ),
        ),
      );
    }
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFCFFFD), Color(0xFFEEF7F1)],
        ),
      ),
      child: RefreshIndicator(
        onRefresh: _load,
        child: ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
          itemCount: items.length + (_hasMoreJobs ? 1 : 0),
          separatorBuilder: (_, _) => const SizedBox(height: 14),
          itemBuilder: (context, index) {
            if (index == items.length) {
              return Center(
                child: OutlinedButton.icon(
                  onPressed: _loadingMoreJobs ? null : _loadMoreJobs,
                  icon: _loadingMoreJobs
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.expand_more_rounded),
                  label: Text(
                    _loadingMoreJobs
                        ? 'Đang tải thêm...'
                        : 'Xem thêm công việc',
                  ),
                ),
              );
            }
            final item = items[index];
            if (_isFamily && !_isCaregiver) {
              return GestureDetector(
                onTap: () {
                  _selectItem(item);
                  _openDetail(item);
                },
                child: _FamilyRequestCard(
                  item: item,
                  selected: item.id == _selectedId,
                  onManage: item.isOwner
                      ? () => _openFamilyApplications(item)
                      : null,
                ),
              );
            }
            return _JobCard(
              item: item,
              selected: item.id == _selectedId,
              onTap: () {
                _selectItem(item);
                _openDetail(item);
              },
              onFavorite: () => _toggleFavorite(item),
            );
          },
        ),
      ),
    );
  }

  Widget _buildMap() {
    final mappedItems = _modeItems
        .where((item) => item.hasCoordinates)
        .toList();
    return Stack(
      children: [
        Positioned.fill(
          child: FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: const LatLng(10.7769, 106.7009),
              initialZoom: 11,
              onMapEvent: _handleMapEvent,
              onMapReady: () {
                _mapReady = true;
                _fitMapSoon();
              },
            ),
            children: [
              TileLayer(
                urlTemplate: CartoBasemapConfig.positronTileUrl,
                userAgentPackageName: 'vn.carenest.app',
                maxNativeZoom: 20,
              ),
              CircleLayer(
                circles: mappedItems
                    .map(
                      (item) => CircleMarker(
                        point: _approximatePoint(item),
                        radius: 230,
                        useRadiusInMeter: true,
                        color: CareNestColors.forest.withValues(alpha: .10),
                        borderColor: CareNestColors.forest.withValues(
                          alpha: .28,
                        ),
                        borderStrokeWidth: 1.5,
                      ),
                    )
                    .toList(),
              ),
              MarkerLayer(
                markers: mappedItems
                    .map(
                      (item) => Marker(
                        point: _approximatePoint(item),
                        width: 72,
                        height: 80,
                        child: GestureDetector(
                          onTap: () {
                            _selectItem(item);
                            _openDetail(item);
                          },
                          child: _MapPin(
                            selected: item.id == _selectedId,
                            label: _compactRate(item),
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
              RichAttributionWidget(
                attributions: const [
                  TextSourceAttribution('© OpenStreetMap contributors'),
                  TextSourceAttribution('© CARTO'),
                ],
              ),
            ],
          ),
        ),
        if (mappedItems.isEmpty)
          const Center(
            child: Card(
              child: Padding(
                padding: EdgeInsets.all(18),
                child: Text('Các tin hiện tại chưa có tọa độ để hiển thị.'),
              ),
            ),
          ),
        if (_mapSearching)
          Positioned(
            top: 16,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: CareNestColors.border),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: .12),
                      blurRadius: 14,
                    ),
                  ],
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox.square(
                      dimension: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    SizedBox(width: 9),
                    Text(
                      'Đang tìm công việc trong khu vực này...',
                      style: TextStyle(
                        color: CareNestColors.ink,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        if (MediaQuery.sizeOf(context).width < 900)
          Positioned(
            top: 16,
            right: 14,
            child: Material(
              color: Colors.white,
              elevation: 5,
              shadowColor: Colors.black26,
              borderRadius: BorderRadius.circular(14),
              child: Container(
                decoration: BoxDecoration(
                  border: Border.all(color: CareNestColors.border),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _MapZoomButton(
                      icon: Icons.add_rounded,
                      tooltip: 'Phóng to bản đồ',
                      onPressed: () => _zoomMap(1),
                    ),
                    Container(
                      width: 32,
                      height: 1,
                      color: CareNestColors.border,
                    ),
                    _MapZoomButton(
                      icon: Icons.remove_rounded,
                      tooltip: 'Thu nhỏ bản đồ',
                      onPressed: () => _zoomMap(-1),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _MapZoomButton extends StatelessWidget {
  const _MapZoomButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    onPressed: onPressed,
    tooltip: tooltip,
    constraints: const BoxConstraints.tightFor(width: 46, height: 46),
    padding: EdgeInsets.zero,
    color: CareNestColors.forest,
    icon: Icon(icon, size: 25),
  );
}

class _JobsHeader extends StatelessWidget {
  const _JobsHeader({
    required this.user,
    required this.onHome,
    required this.onJobs,
    required this.onCaregivers,
    required this.onBlog,
    required this.onFaq,
  });
  final AuthenticatedUser? user;
  final VoidCallback onHome;
  final VoidCallback onJobs;
  final VoidCallback onCaregivers;
  final VoidCallback onBlog;
  final VoidCallback onFaq;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 76,
      padding: EdgeInsets.symmetric(
        horizontal: MediaQuery.sizeOf(context).width < 360
            ? 6
            : MediaQuery.sizeOf(context).width < 600
            ? 12
            : 24,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(
          bottom: BorderSide(color: CareNestColors.border, width: .7),
        ),
        boxShadow: [
          BoxShadow(
            color: CareNestColors.ink.withValues(alpha: .06),
            blurRadius: 22,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final desktop = constraints.maxWidth >= 980;
          if (!desktop) {
            final narrow = constraints.maxWidth < 520;
            return Row(
              children: [
                IconButton(
                  onPressed: onHome,
                  tooltip: 'Quay lại trang chủ',
                  icon: const Icon(Icons.arrow_back_rounded),
                ),
                CareNestBrand(
                  compact: true,
                  showName: constraints.maxWidth >= 470,
                ),
                const Spacer(),
                PopupMenuButton<String>(
                  tooltip: 'Mở menu',
                  icon: const Icon(Icons.menu_rounded),
                  onSelected: (value) {
                    switch (value) {
                      case 'home':
                        onHome();
                      case 'jobs':
                        onJobs();
                      case 'caregivers':
                        onCaregivers();
                      case 'blog':
                        onBlog();
                      case 'faq':
                        onFaq();
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'home', child: Text('Trang chủ')),
                    PopupMenuItem(value: 'jobs', child: Text('Tìm công việc')),
                    PopupMenuItem(
                      value: 'caregivers',
                      child: Text('Tìm người chăm sóc'),
                    ),
                    PopupMenuItem(value: 'blog', child: Text('Blog')),
                    PopupMenuItem(value: 'faq', child: Text('Hỏi đáp')),
                  ],
                ),
                const SizedBox(width: 6),
                _JobsAccountControl(user: user, compact: narrow),
              ],
            );
          }
          return Stack(
            alignment: Alignment.center,
            children: [
              const Align(
                alignment: Alignment.centerLeft,
                child: CareNestBrand(compact: true),
              ),
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: CareNestColors.border),
                  boxShadow: [
                    BoxShadow(
                      color: CareNestColors.ink.withValues(alpha: .08),
                      blurRadius: 18,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _JobsNavButton(label: 'Trang chủ', onTap: onHome),
                    _JobsNavButton(
                      label: 'Tìm công việc',
                      active: true,
                      onTap: onJobs,
                    ),
                    _JobsNavButton(
                      label: 'Tìm người chăm sóc',
                      onTap: onCaregivers,
                    ),
                    _JobsNavButton(label: 'Blog', onTap: onBlog),
                    _JobsNavButton(label: 'Hỏi đáp', onTap: onFaq),
                  ],
                ),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: _JobsAccountControl(user: user),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _JobsNavButton extends StatelessWidget {
  const _JobsNavButton({required this.label, this.onTap, this.active = false});

  final String label;
  final VoidCallback? onTap;
  final bool active;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: onTap,
    style: TextButton.styleFrom(
      foregroundColor: active ? CareNestColors.forest : CareNestColors.muted,
      backgroundColor: active ? const Color(0xFFEAF3EE) : Colors.transparent,
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 11),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
    ),
    child: Text(
      label,
      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
    ),
  );
}

class _JobsAccountControl extends StatelessWidget {
  const _JobsAccountControl({required this.user, this.compact = false});

  final AuthenticatedUser? user;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final activeUser = user;
    if (activeUser != null) {
      return CareNestAccountTrigger(
        user: activeUser,
        compact: compact,
        showMessages: true,
      );
    }
    if (compact) {
      return IconButton(
        onPressed: () => Navigator.of(context)
            .push(MaterialPageRoute<void>(builder: (_) => const LoginScreen())),
        tooltip: 'Đăng nhập',
        icon: const Icon(Icons.login_rounded),
      );
    }
    return OutlinedButton.icon(
      onPressed: () => Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => const LoginScreen())),
      icon: const Icon(Icons.login_rounded, size: 18),
      label: const Text('Đăng nhập'),
    );
  }
}

class _NannyStyleToolbar extends StatelessWidget {
  const _NannyStyleToolbar({
    required this.isFamily,
    required this.searchController,
    required this.resultCount,
    required this.viewMode,
    required this.onViewModeChanged,
    required this.onSearch,
    required this.onCreate,
    required this.onHistory,
    required this.onSubscription,
    required this.onSmartSuggestion,
  });

  final bool isFamily;
  final TextEditingController searchController;
  final int resultCount;
  final String viewMode;
  final ValueChanged<String> onViewModeChanged;
  final VoidCallback onSearch;
  final VoidCallback onCreate;
  final VoidCallback onHistory;
  final VoidCallback onSubscription;
  final VoidCallback onSmartSuggestion;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .97),
        border: const Border(bottom: BorderSide(color: Color(0xFFE8EFEA))),
        boxShadow: [
          BoxShadow(
            color: CareNestColors.ink.withValues(alpha: .045),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 980;
          final controls = <Widget>[
            if (!isFamily)
              _ToolbarTabs(
                viewMode: viewMode,
                onAll: () => onViewModeChanged('all'),
                onSmart: onSmartSuggestion,
              ),
            ConstrainedBox(
              constraints: BoxConstraints(
                minWidth: compact ? constraints.maxWidth : 240,
                maxWidth: compact ? constraints.maxWidth : 440,
              ),
              child: TextField(
                controller: searchController,
                onSubmitted: (_) => onSearch(),
                decoration: InputDecoration(
                  hintText: 'Tìm theo thành phố...',
                  prefixIcon: const Icon(Icons.search_rounded, size: 20),
                  suffixIcon: searchController.text.isEmpty
                      ? null
                      : IconButton(
                          onPressed: () {
                            searchController.clear();
                            onSearch();
                          },
                          icon: const Icon(Icons.close_rounded, size: 18),
                        ),
                  filled: true,
                  fillColor: const Color(0xFFF7FAF8),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: CareNestColors.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: CareNestColors.border),
                  ),
                ),
              ),
            ),
            Text(
              '$resultCount tin đăng',
              style: const TextStyle(
                color: CareNestColors.muted,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (isFamily) ...[
              _ToolbarButton(
                icon: viewMode == 'history'
                    ? Icons.public_rounded
                    : Icons.history_rounded,
                label: viewMode == 'history'
                    ? 'Tin đã duyệt'
                    : 'Lịch sử bài đăng',
                active: viewMode == 'history',
                onPressed: onHistory,
              ),
              _ToolbarButton(
                icon: Icons.add_circle_rounded,
                label: 'Đăng tin',
                filled: true,
                onPressed: onCreate,
              ),
            ] else ...[
              _ToolbarButton(
                icon: Icons.work_history_rounded,
                label: 'Lịch sử ứng tuyển',
                active: viewMode == 'applied',
                onPressed: () => onViewModeChanged('applied'),
              ),
              _ToolbarButton(
                icon: Icons.bookmark_rounded,
                label: 'Bài đăng đã lưu',
                active: viewMode == 'saved',
                onPressed: () => onViewModeChanged('saved'),
              ),
            ],
            _PremiumButton(onPressed: onSubscription),
          ];

          if (compact) {
            return Wrap(
              spacing: 10,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: controls,
            );
          }
          return Row(
            children: [
              for (var index = 0; index < controls.length; index++) ...[
                if (index == 1 || (isFamily && index == 0))
                  Expanded(child: controls[index])
                else
                  controls[index],
                if (index != controls.length - 1) const SizedBox(width: 12),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _ToolbarTabs extends StatelessWidget {
  const _ToolbarTabs({
    required this.viewMode,
    required this.onAll,
    required this.onSmart,
  });

  final String viewMode;
  final VoidCallback onAll;
  final VoidCallback onSmart;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFEAF4EE),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: const Color(0xFFD6E9DD)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _ToolbarTab(
            icon: Icons.list_rounded,
            label: 'Tất cả',
            active: viewMode == 'all',
            onTap: onAll,
          ),
          _ToolbarTab(
            icon: Icons.auto_awesome_rounded,
            label: 'Gợi ý thông minh',
            active: false,
            onTap: onSmart,
          ),
        ],
      ),
    );
  }
}

class _ToolbarTab extends StatelessWidget {
  const _ToolbarTab({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: active ? Colors.white : Colors.transparent,
    borderRadius: BorderRadius.circular(10),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          children: [
            Icon(icon, size: 17, color: CareNestColors.forest),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                color: CareNestColors.forestDark,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _ToolbarButton extends StatelessWidget {
  const _ToolbarButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.filled = false,
    this.active = false,
  });
  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final bool filled;
  final bool active;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 42,
    child: filled
        ? FilledButton.icon(
            onPressed: onPressed,
            icon: Icon(icon, size: 18),
            label: Text(label),
            style: FilledButton.styleFrom(
              minimumSize: Size.zero,
              padding: const EdgeInsets.symmetric(horizontal: 15),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          )
        : OutlinedButton.icon(
            onPressed: onPressed,
            icon: Icon(icon, size: 18),
            label: Text(label),
            style: OutlinedButton.styleFrom(
              minimumSize: Size.zero,
              padding: const EdgeInsets.symmetric(horizontal: 15),
              foregroundColor: active
                  ? CareNestColors.forest
                  : CareNestColors.ink,
              backgroundColor: active ? CareNestColors.mist : Colors.white,
              side: BorderSide(
                color: active ? CareNestColors.forest : CareNestColors.border,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
  );
}

class _PremiumButton extends StatelessWidget {
  const _PremiumButton({required this.onPressed});
  final VoidCallback onPressed;
  @override
  Widget build(BuildContext context) => Container(
    height: 42,
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [CareNestColors.peach, Color(0xFFD7864E)],
      ),
      borderRadius: BorderRadius.circular(12),
      boxShadow: [
        BoxShadow(
          color: CareNestColors.peach.withValues(alpha: .25),
          blurRadius: 12,
          offset: const Offset(0, 5),
        ),
      ],
    ),
    child: Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(12),
        child: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.workspace_premium_rounded,
                color: Colors.white,
                size: 18,
              ),
              SizedBox(width: 6),
              Text(
                'Gói đăng ký',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _JobCard extends StatelessWidget {
  const _JobCard({
    required this.item,
    required this.selected,
    required this.onTap,
    required this.onFavorite,
  });
  final CareRequestItem item;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onFavorite;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(26),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(26),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: selected
                ? const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.white, Color(0xFFEFF8F2)],
                  )
                : null,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(
              color: selected ? CareNestColors.forest : const Color(0xFFDCECE2),
              width: selected ? 1.6 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: selected
                    ? CareNestColors.forest.withValues(alpha: .13)
                    : CareNestColors.ink.withValues(alpha: .045),
                blurRadius: selected ? 34 : 30,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LayoutBuilder(
                builder: (context, constraints) {
                  final title = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 18,
                          height: 1.32,
                          fontWeight: FontWeight.w900,
                          color: CareNestColors.ink,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Gia đình CareNest',
                        style: TextStyle(
                          color: CareNestColors.muted,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  );
                  final price = Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: CareNestColors.mist,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      priceLabel(item),
                      style: const TextStyle(
                        color: CareNestColors.forest,
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  );
                  final favorite = Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: item.isFavorite
                          ? const Color(0xFFFFF4E8)
                          : Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: item.isFavorite
                            ? CareNestColors.peach
                            : CareNestColors.border,
                      ),
                    ),
                    child: IconButton(
                      padding: EdgeInsets.zero,
                      onPressed: onFavorite,
                      tooltip: item.isFavorite
                          ? 'Bỏ lưu bài đăng'
                          : 'Lưu bài đăng',
                      icon: Icon(
                        item.isFavorite
                            ? Icons.bookmark_rounded
                            : Icons.bookmark_border_rounded,
                        size: 18,
                        color: item.isFavorite
                            ? CareNestColors.peach
                            : CareNestColors.muted,
                      ),
                    ),
                  );

                  if (constraints.maxWidth < 460) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: title),
                            favorite,
                          ],
                        ),
                        const SizedBox(height: 12),
                        price,
                      ],
                    );
                  }

                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: title),
                      const SizedBox(width: 12),
                      price,
                      const SizedBox(width: 8),
                      favorite,
                    ],
                  );
                },
              ),
              const SizedBox(height: 13),
              Text(
                _locationLabel(item),
                style: const TextStyle(
                  color: CareNestColors.forest,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                item.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: CareNestColors.muted,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _NannyStyleBadge(
                    label: careTypeLabel(item.careType),
                    color: CareNestColors.forest,
                    background: CareNestColors.mist,
                  ),
                  _NannyStyleBadge(
                    label: '${item.numberOfElders} người cao tuổi',
                    color: const Color(0xFF356999),
                    background: const Color(0xFFEDF5FC),
                  ),
                  if (item.applicationStatusLabel != null)
                    _NannyStyleBadge(
                      label: item.applicationStatusLabel!,
                      color: const Color(0xFF23815E),
                      background: const Color(0xFFEAF8F1),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NannyStyleBadge extends StatelessWidget {
  const _NannyStyleBadge({
    required this.label,
    required this.color,
    required this.background,
  });
  final String label;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(
      label,
      style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w800),
    ),
  );
}

class _MapPin extends StatelessWidget {
  const _MapPin({required this.selected, required this.label});
  final bool selected;
  final String label;
  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        height: 30,
        constraints: const BoxConstraints(maxWidth: 70),
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? CareNestColors.peach : Colors.white,
          borderRadius: BorderRadius.circular(10),
          boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 8)],
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            maxLines: 1,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w900,
              color: selected ? Colors.white : CareNestColors.forest,
            ),
          ),
        ),
      ),
      Icon(
        Icons.location_on_rounded,
        size: selected ? 33 : 29,
        color: selected ? CareNestColors.peach : CareNestColors.forest,
      ),
    ],
  );
}

class CareRequestDetailAction {
  const CareRequestDetailAction({
    required this.label,
    required this.icon,
    required this.onPressed,
    this.primary = false,
    this.danger = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;
  final bool primary;
  final bool danger;
}

class CareRequestDetailSheet extends StatelessWidget {
  const CareRequestDetailSheet({
    super.key,
    required this.item,
    required this.isCaregiver,
    required this.centered,
    this.onApply,
    this.onFavorite,
    this.onReport,
    required this.onViewPoster,
    this.actions,
  });
  final CareRequestItem item;
  final bool isCaregiver;
  final bool centered;
  final VoidCallback? onApply;
  final VoidCallback? onFavorite;
  final VoidCallback? onReport;
  final VoidCallback onViewPoster;
  final List<CareRequestDetailAction>? actions;

  @override
  Widget build(BuildContext context) {
    final viewport = MediaQuery.sizeOf(context);
    final selectedSlots = item.schedule
        .map((slot) => '${slot.dayOfWeek}-${slot.timeSlot}')
        .toSet();
    final locationParts = [
      item.location,
      item.district,
      item.city,
    ].whereType<String>().where((value) => value.trim().isNotEmpty).toList();
    final ageRange =
        item.minCaregiverAge == null && item.maxCaregiverAge == null
        ? 'Chưa xác định'
        : '${item.minCaregiverAge ?? 18} - ${item.maxCaregiverAge ?? 60} tuổi';
    return Container(
      width: centered ? math.min(900, viewport.width * .92).toDouble() : null,
      constraints: BoxConstraints(
        maxWidth: 900,
        maxHeight: viewport.height * (centered ? .92 : .94),
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: centered
            ? BorderRadius.circular(28)
            : const BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: centered
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: .22),
                  blurRadius: 50,
                  offset: const Offset(0, 20),
                ),
              ]
            : null,
      ),
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, centered ? 14 : 12, 20, 22),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 860),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!centered)
                  Center(
                    child: Container(
                      width: 46,
                      height: 5,
                      decoration: BoxDecoration(
                        color: CareNestColors.border,
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                  ),
                SizedBox(height: centered ? 0 : 18),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 11,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: CareNestColors.mist,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.article_rounded,
                                  size: 16,
                                  color: CareNestColors.forest,
                                ),
                                SizedBox(width: 6),
                                Text(
                                  'Chi tiết tin đăng',
                                  style: TextStyle(
                                    color: CareNestColors.forest,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            item.title,
                            style: const TextStyle(
                              fontSize: 26,
                              height: 1.2,
                              fontWeight: FontWeight.w900,
                              color: CareNestColors.ink,
                            ),
                          ),
                          const SizedBox(height: 7),
                          Text(
                            'Đăng bởi ${item.posterName ?? 'gia đình CareNest'}',
                            style: const TextStyle(
                              color: CareNestColors.muted,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (centered)
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        tooltip: 'Đóng',
                        icon: const Icon(Icons.close_rounded),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 9,
                  runSpacing: 9,
                  children: [
                    _DetailChip(text: careTypeLabel(item.careType)),
                    _DetailChip(
                      text: item.rateNegotiable
                          ? 'Có thể thương lượng'
                          : priceLabel(item),
                      emphasized: true,
                    ),
                    _DetailChip(
                      text: item.status == null || item.status == 1
                          ? 'Đang tuyển'
                          : 'Đã đóng',
                      muted: true,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const Divider(height: 1),
                const SizedBox(height: 18),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final description = _DetailCard(
                      title: 'Mô tả công việc',
                      child: Text(
                        item.description,
                        style: const TextStyle(
                          height: 1.65,
                          color: CareNestColors.muted,
                        ),
                      ),
                    );
                    final mainInfo = _DetailCard(
                      title: 'Thông tin chính',
                      child: Column(
                        children: [
                          _DetailMeta(
                            label: 'Địa điểm',
                            value: locationParts.isEmpty
                                ? _locationLabel(item)
                                : locationParts.join(', '),
                          ),
                          _DetailMeta(
                            label: 'Số người cao tuổi cần chăm',
                            value: '${item.numberOfElders} người',
                          ),
                          _DetailMeta(
                            label: 'Độ tuổi người chăm sóc',
                            value: ageRange,
                            isLast: true,
                          ),
                        ],
                      ),
                    );
                    if (constraints.maxWidth < 680) {
                      return Column(
                        children: [
                          description,
                          const SizedBox(height: 12),
                          mainInfo,
                        ],
                      );
                    }
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: description),
                        const SizedBox(width: 12),
                        Expanded(child: mainInfo),
                      ],
                    );
                  },
                ),
                if (item.requirements.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _DetailCard(
                    title: 'Kỹ năng yêu cầu',
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: item.requirements
                          .map(
                            (skill) => Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: CareNestColors.mist,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: CareNestColors.forest.withValues(
                                    alpha: .25,
                                  ),
                                ),
                              ),
                              child: Text(
                                skill.name,
                                style: const TextStyle(
                                  color: CareNestColors.forest,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ),
                ],
                if (item.schedule.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _DetailCard(
                    title: 'Lịch ngày muốn tuyển',
                    child: _ScheduleMatrix(
                      selectedSlots: selectedSlots,
                      readOnly: true,
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                if (actions != null) ...[
                  _CustomDetailActions(actions: actions!),
                ] else if (isCaregiver) ...[
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: onFavorite,
                          icon: Icon(
                            item.isFavorite
                                ? Icons.bookmark_remove_outlined
                                : Icons.bookmark_add_outlined,
                          ),
                          label: Text(
                            item.isFavorite ? 'Bỏ lưu' : 'Lưu công việc',
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: item.canApply ? onApply : null,
                          icon: const Icon(Icons.send_rounded),
                          label: Text(
                            item.canApply
                                ? 'Ứng tuyển ngay'
                                : (item.applicationStatusLabel ??
                                      'Không thể ứng tuyển'),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final viewPoster = OutlinedButton.icon(
                        onPressed: onViewPoster,
                        icon: const Icon(Icons.person_search_outlined),
                        label: const Text('Xem thông tin người đăng'),
                      );
                      final report = OutlinedButton.icon(
                        onPressed: onReport,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: CareNestColors.danger,
                          side: BorderSide(
                            color: CareNestColors.danger.withValues(alpha: .4),
                          ),
                          backgroundColor: CareNestColors.danger.withValues(
                            alpha: .04,
                          ),
                        ),
                        icon: const Icon(Icons.flag_outlined),
                        label: const Text('Báo cáo bài đăng'),
                      );
                      if (constraints.maxWidth < 520) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            viewPoster,
                            const SizedBox(height: 9),
                            report,
                          ],
                        );
                      }
                      return Row(
                        children: [
                          Expanded(child: viewPoster),
                          const SizedBox(width: 12),
                          Expanded(child: report),
                        ],
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CustomDetailActions extends StatelessWidget {
  const _CustomDetailActions({required this.actions});

  final List<CareRequestDetailAction> actions;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final buttons = actions
          .map(
            (action) => action.primary
                ? FilledButton.icon(
                    onPressed: action.onPressed,
                    icon: Icon(action.icon),
                    label: Text(action.label),
                  )
                : OutlinedButton.icon(
                    onPressed: action.onPressed,
                    icon: Icon(action.icon),
                    label: Text(action.label),
                    style: action.danger
                        ? OutlinedButton.styleFrom(
                            foregroundColor: CareNestColors.danger,
                            side: BorderSide(
                              color: CareNestColors.danger.withValues(
                                alpha: .45,
                              ),
                            ),
                          )
                        : null,
                  ),
          )
          .toList(growable: false);

      if (buttons.length == 1) {
        return SizedBox(width: double.infinity, child: buttons.single);
      }
      if (constraints.maxWidth < 520) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var index = 0; index < buttons.length; index++) ...[
              buttons[index],
              if (index < buttons.length - 1) const SizedBox(height: 9),
            ],
          ],
        );
      }
      return Row(
        children: [
          for (var index = 0; index < buttons.length; index++) ...[
            Expanded(child: buttons[index]),
            if (index < buttons.length - 1) const SizedBox(width: 12),
          ],
        ],
      );
    },
  );
}

class _JobProfileAction extends StatelessWidget {
  const _JobProfileAction({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => FilledButton.icon(
    onPressed: onPressed,
    icon: Icon(icon, size: 18),
    label: Text(label),
  );
}

class _ReportCareRequestDialog extends StatefulWidget {
  const _ReportCareRequestDialog({required this.item, required this.service});

  final CareRequestItem item;
  final CareRequestService service;

  @override
  State<_ReportCareRequestDialog> createState() =>
      _ReportCareRequestDialogState();
}

class _ReportCareRequestDialogState extends State<_ReportCareRequestDialog> {
  final _formKey = GlobalKey<FormState>();
  final _reason = TextEditingController();
  final _evidence = TextEditingController();
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _reason.dispose();
    _evidence.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    final result = await widget.service.report(
      id: widget.item.id,
      reason: _reason.text.trim(),
      evidence: _evidence.text.trim(),
    );
    if (!mounted) return;
    if (result.success) {
      Navigator.pop(context, result);
      return;
    }
    setState(() {
      _submitting = false;
      _error = result.message;
    });
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Row(
      children: [
        Icon(Icons.flag_outlined, color: CareNestColors.danger),
        SizedBox(width: 9),
        Expanded(child: Text('Báo cáo bài đăng')),
      ],
    ),
    content: SizedBox(
      width: 520,
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.item.title,
                style: const TextStyle(
                  color: CareNestColors.muted,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _reason,
                minLines: 3,
                maxLines: 5,
                maxLength: 500,
                decoration: const InputDecoration(
                  labelText: 'Lý do báo cáo *',
                  alignLabelWithHint: true,
                  hintText: 'Mô tả vấn đề bạn nhận thấy trong bài đăng...',
                  prefixIcon: Icon(Icons.report_problem_outlined),
                ),
                validator: (value) {
                  final reason = value?.trim() ?? '';
                  if (reason.length < 5) {
                    return 'Lý do báo cáo phải có ít nhất 5 ký tự.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _evidence,
                minLines: 2,
                maxLines: 4,
                maxLength: 2000,
                decoration: const InputDecoration(
                  labelText: 'Bằng chứng (không bắt buộc)',
                  alignLabelWithHint: true,
                  hintText: 'Thêm đường dẫn hoặc thông tin liên quan...',
                  prefixIcon: Icon(Icons.attach_file_rounded),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(
                  _error!,
                  style: const TextStyle(
                    color: CareNestColors.danger,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: _submitting ? null : () => Navigator.pop(context),
        child: const Text('Hủy'),
      ),
      FilledButton.icon(
        onPressed: _submitting ? null : _submit,
        style: FilledButton.styleFrom(backgroundColor: CareNestColors.danger),
        icon: _submitting
            ? const SizedBox.square(
                dimension: 17,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : const Icon(Icons.send_rounded),
        label: Text(_submitting ? 'Đang gửi...' : 'Gửi báo cáo'),
      ),
    ],
  );
}

class _DetailChip extends StatelessWidget {
  const _DetailChip({
    required this.text,
    this.emphasized = false,
    this.muted = false,
  });
  final String text;
  final bool emphasized;
  final bool muted;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
    decoration: BoxDecoration(
      color: emphasized
          ? CareNestColors.mist
          : muted
          ? const Color(0xFFF5F7F6)
          : Colors.white,
      borderRadius: BorderRadius.circular(999),
      border: Border.all(
        color: emphasized
            ? CareNestColors.forest.withValues(alpha: .3)
            : CareNestColors.border,
      ),
    ),
    child: Text(
      text,
      style: TextStyle(
        color: emphasized ? CareNestColors.forest : CareNestColors.ink,
        fontWeight: FontWeight.w700,
        fontSize: 12,
      ),
    ),
  );
}

class _DetailCard extends StatelessWidget {
  const _DetailCard({required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: const Color(0xFFFCFEFD),
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: const Color(0xFFDDEBE2)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w900,
            color: CareNestColors.ink,
          ),
        ),
        const SizedBox(height: 11),
        child,
      ],
    ),
  );
}

class _DetailMeta extends StatelessWidget {
  const _DetailMeta({
    required this.label,
    required this.value,
    this.isLast = false,
  });
  final String label;
  final String value;
  final bool isLast;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: isLast ? 0 : 11),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: const TextStyle(
            color: CareNestColors.muted,
            fontSize: 10,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: const TextStyle(
            color: CareNestColors.ink,
            fontWeight: FontWeight.w800,
            fontSize: 13,
          ),
        ),
      ],
    ),
  );
}

class _ScheduleMatrix extends StatelessWidget {
  const _ScheduleMatrix({
    required this.selectedSlots,
    required this.readOnly,
    this.onToggle,
    this.compact = false,
  });

  static const _visualDays = [1, 2, 3, 4, 5, 6, 0];
  static const _dayLabels = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];
  static const _timeLabels = ['Sáng', 'Chiều', 'Tối', 'Đêm'];

  final Set<String> selectedSlots;
  final bool readOnly;
  final void Function(int day, int time)? onToggle;
  final bool compact;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final narrow = compact || constraints.maxWidth < 500;
      final labelWidth = narrow ? 46.0 : 78.0;
      final markerSize = narrow ? 28.0 : 32.0;

      return Container(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: CareNestColors.forest.withValues(alpha: .28),
          ),
        ),
        child: Column(
          children: [
            Row(
              children: [
                SizedBox(width: labelWidth),
                for (final label in _dayLabels)
                  Expanded(
                    child: Center(
                      child: Text(
                        label,
                        style: const TextStyle(
                          color: CareNestColors.ink,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            ...List.generate(4, (time) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    SizedBox(
                      width: labelWidth,
                      child: Text(
                        _timeLabels[time],
                        style: const TextStyle(
                          color: CareNestColors.ink,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    ...List.generate(_visualDays.length, (index) {
                      final day = _visualDays[index];
                      final selected = selectedSlots.contains('$day-$time');
                      return Expanded(
                        child: Center(
                          child: InkWell(
                            onTap: readOnly || onToggle == null
                                ? null
                                : () => onToggle!(day, time),
                            customBorder: const CircleBorder(),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 150),
                              width: markerSize,
                              height: markerSize,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: selected
                                    ? CareNestColors.forest
                                    : const Color(0xFFFAFCFB),
                                border: Border.all(
                                  color: selected
                                      ? CareNestColors.forest
                                      : const Color(0xFFD5E2DA),
                                ),
                                boxShadow: selected
                                    ? [
                                        BoxShadow(
                                          color: CareNestColors.forest
                                              .withValues(alpha: .24),
                                          blurRadius: 10,
                                        ),
                                      ]
                                    : null,
                              ),
                              child: selected
                                  ? const Icon(
                                      Icons.check_rounded,
                                      color: Colors.white,
                                      size: 18,
                                    )
                                  : null,
                            ),
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              );
            }),
          ],
        ),
      );
    },
  );
}

class _HistoryStat extends StatelessWidget {
  const _HistoryStat({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .035),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: color.withValues(alpha: .45)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: color,
            fontSize: 10,
            letterSpacing: 1.5,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          '$value',
          style: const TextStyle(
            color: CareNestColors.ink,
            fontSize: 24,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    ),
  );
}

class _HistoryRequestCard extends StatelessWidget {
  const _HistoryRequestCard({
    required this.item,
    required this.onEdit,
    required this.onApplications,
  });

  final CareRequestItem item;
  final VoidCallback onEdit;
  final VoidCallback onApplications;

  @override
  Widget build(BuildContext context) {
    final approved = item.moderationStatus == 2;
    final rejected = item.moderationStatus == 1;
    final moderationLabel = approved
        ? 'Đã duyệt'
        : rejected
        ? 'Bị từ chối'
        : 'Chờ duyệt';
    final moderationColor = approved
        ? CareNestColors.forest
        : rejected
        ? CareNestColors.danger
        : CareNestColors.peach;
    final public = item.status != 2;
    final slots = item.schedule
        .map((slot) => '${slot.dayOfWeek}-${slot.timeSlot}')
        .toSet();

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: approved
              ? CareNestColors.forest.withValues(alpha: .35)
              : CareNestColors.peach.withValues(alpha: .4),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            color: const Color(0xFFFFFBF7),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final title = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: const TextStyle(
                        color: CareNestColors.ink,
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      _locationLabel(item),
                      style: const TextStyle(
                        color: CareNestColors.muted,
                        fontSize: 13,
                      ),
                    ),
                  ],
                );
                final actions = Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _NannyStyleBadge(
                      label: priceLabel(item),
                      color: CareNestColors.peach,
                      background: CareNestColors.cream,
                    ),
                    OutlinedButton.icon(
                      onPressed: onEdit,
                      icon: const Icon(Icons.edit_outlined, size: 17),
                      label: const Text('Chỉnh sửa'),
                    ),
                  ],
                );
                if (constraints.maxWidth < 620) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [title, const SizedBox(height: 14), actions],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: title),
                    const SizedBox(width: 16),
                    actions,
                  ],
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _NannyStyleBadge(
                      label: moderationLabel,
                      color: moderationColor,
                      background: moderationColor.withValues(alpha: .1),
                    ),
                    _NannyStyleBadge(
                      label: public ? 'Công khai' : 'Đang ẩn',
                      color: public
                          ? CareNestColors.forest
                          : CareNestColors.muted,
                      background: public
                          ? CareNestColors.mist
                          : const Color(0xFFF1F3F4),
                    ),
                    _NannyStyleBadge(
                      label: careTypeLabel(item.careType),
                      color: CareNestColors.ink,
                      background: const Color(0xFFF4F6F5),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final details = Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'MÔ TẢ',
                          style: TextStyle(
                            color: CareNestColors.muted,
                            fontSize: 10,
                            letterSpacing: 1.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFFCF9),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: CareNestColors.peach.withValues(alpha: .4),
                            ),
                          ),
                          child: Text(
                            item.description,
                            style: const TextStyle(
                              color: CareNestColors.muted,
                              height: 1.55,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: _HistoryInfoBox(
                                label: 'NGƯỜI CAO TUỔI',
                                value: '${item.numberOfElders} người',
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _HistoryInfoBox(
                                label: 'ĐỘ TUỔI NGƯỜI CHĂM SÓC',
                                value:
                                    '${item.minCaregiverAge ?? 18} - ${item.maxCaregiverAge ?? 60} tuổi',
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 15),
                        const Text(
                          'LỊCH NGÀY MUỐN TUYỂN',
                          style: TextStyle(
                            color: CareNestColors.muted,
                            fontSize: 10,
                            letterSpacing: 1.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 8),
                        _ScheduleMatrix(
                          selectedSlots: slots,
                          readOnly: true,
                          compact: true,
                        ),
                      ],
                    );
                    final moderation = Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: CareNestColors.mist.withValues(alpha: .6),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: CareNestColors.forest.withValues(alpha: .3),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            'CHI TIẾT DUYỆT BÀI',
                            style: TextStyle(
                              color: CareNestColors.forest,
                              fontSize: 11,
                              letterSpacing: 1.5,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 14),
                          _DetailMeta(
                            label: 'Trạng thái',
                            value: moderationLabel,
                          ),
                          _DetailMeta(
                            label: 'Hiển thị',
                            value: public ? 'Công khai' : 'Đang ẩn',
                          ),
                          if (item.expiresAt != null)
                            _DetailMeta(
                              label: 'Ngày hết hạn hiển thị',
                              value: _formatDateTime(item.expiresAt!),
                            ),
                          const SizedBox(height: 8),
                          const Text(
                            'Ghi chú kiểm duyệt viên',
                            style: TextStyle(
                              color: CareNestColors.ink,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 7),
                          Container(
                            padding: const EdgeInsets.all(11),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: CareNestColors.border),
                            ),
                            child: Text(
                              item.moderationNote ?? 'Chưa có ghi chú.',
                              style: const TextStyle(
                                color: CareNestColors.muted,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Kỹ năng yêu cầu',
                            style: TextStyle(
                              color: CareNestColors.ink,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 8),
                          if (item.requirements.isEmpty)
                            const Text(
                              'Không có kỹ năng bắt buộc.',
                              style: TextStyle(color: CareNestColors.muted),
                            )
                          else
                            Wrap(
                              spacing: 7,
                              runSpacing: 7,
                              children: item.requirements
                                  .map(
                                    (skill) => _NannyStyleBadge(
                                      label: skill.name,
                                      color: CareNestColors.forest,
                                      background: Colors.white,
                                    ),
                                  )
                                  .toList(),
                            ),
                        ],
                      ),
                    );
                    if (constraints.maxWidth < 760) {
                      return Column(
                        children: [
                          details,
                          const SizedBox(height: 14),
                          moderation,
                        ],
                      );
                    }
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 3, child: details),
                        const SizedBox(width: 14),
                        Expanded(flex: 2, child: moderation),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFAFCFB),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: CareNestColors.border),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${item.applicationCount} đơn ứng tuyển từ người chăm sóc',
                          style: const TextStyle(
                            color: CareNestColors.muted,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: item.applicationCount > 0
                            ? onApplications
                            : null,
                        icon: const Icon(Icons.visibility_outlined, size: 17),
                        label: const Text('Xem đơn'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HistoryInfoBox extends StatelessWidget {
  const _HistoryInfoBox({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: const Color(0xFFF5F7F6),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: CareNestColors.muted,
            fontSize: 10,
            letterSpacing: 1.2,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(
            color: CareNestColors.ink,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    ),
  );
}

class _FamilyRequestCard extends StatelessWidget {
  const _FamilyRequestCard({
    required this.item,
    required this.selected,
    required this.onManage,
  });
  final CareRequestItem item;
  final bool selected;
  final VoidCallback? onManage;
  @override
  Widget build(BuildContext context) {
    final moderationLabel = switch (item.moderationStatus) {
      2 => 'Đã duyệt',
      1 => 'Bị từ chối',
      _ => 'Chờ duyệt',
    };
    final moderationColor = switch (item.moderationStatus) {
      2 => CareNestColors.forest,
      1 => CareNestColors.danger,
      _ => CareNestColors.peach,
    };
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        gradient: selected
            ? const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.white, Color(0xFFEFF8F2)],
              )
            : null,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: selected ? CareNestColors.forest : const Color(0xFFDCECE2),
          width: selected ? 1.6 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: selected
                ? CareNestColors.forest.withValues(alpha: .13)
                : CareNestColors.ink.withValues(alpha: .045),
            blurRadius: selected ? 34 : 30,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 18,
                        height: 1.32,
                        fontWeight: FontWeight.w900,
                        color: CareNestColors.ink,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      item.isOwner ? 'Bài đăng của bạn' : 'Bài đăng công khai',
                      style: const TextStyle(
                        color: CareNestColors.muted,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: CareNestColors.mist,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  priceLabel(item),
                  style: const TextStyle(
                    color: CareNestColors.forest,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          Text(
            _locationLabel(item),
            style: const TextStyle(
              color: CareNestColors.forest,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            item.description,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: CareNestColors.muted, height: 1.6),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _NannyStyleBadge(
                label: careTypeLabel(item.careType),
                color: CareNestColors.forest,
                background: CareNestColors.mist,
              ),
              _NannyStyleBadge(
                label: moderationLabel,
                color: moderationColor,
                background: moderationColor.withValues(alpha: .10),
              ),
              _NannyStyleBadge(
                label: '${item.numberOfElders} người cao tuổi',
                color: const Color(0xFF356999),
                background: const Color(0xFFEDF5FC),
              ),
            ],
          ),
          if (item.isOwner) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                Icon(
                  Icons.group_outlined,
                  size: 18,
                  color: item.applicationCount > 0
                      ? CareNestColors.forest
                      : CareNestColors.muted,
                ),
                const SizedBox(width: 6),
                Text(
                  '${item.applicationCount} ứng viên',
                  style: const TextStyle(
                    color: CareNestColors.muted,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: item.applicationCount > 0 ? onManage : null,
                  icon: const Icon(Icons.manage_accounts_outlined, size: 18),
                  label: Text(
                    item.applicationCount > 0
                        ? 'Xem ứng viên'
                        : 'Chưa có hồ sơ',
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _FamilyApplicationsDialog extends StatefulWidget {
  const _FamilyApplicationsDialog({
    required this.request,
    required this.service,
  });

  final CareRequestItem request;
  final CareRequestService service;

  @override
  State<_FamilyApplicationsDialog> createState() =>
      _FamilyApplicationsDialogState();
}

class _FamilyApplicationsDialogState extends State<_FamilyApplicationsDialog> {
  late Future<Map<String, dynamic>> _future;

  @override
  void initState() {
    super.initState();
    _future = widget.service.familyApplications(widget.request.id);
  }

  void _reload() {
    setState(() {
      _future = widget.service.familyApplications(widget.request.id);
    });
  }

  Future<bool> _review(Map<String, dynamic> application, bool approve) async {
    String? reason;
    if (!approve) {
      final controller = TextEditingController();
      reason = await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Lý do từ chối'),
          content: TextField(
            controller: controller,
            minLines: 3,
            maxLines: 5,
            decoration: const InputDecoration(
              hintText: 'Nhập lý do để người chăm sóc hiểu rõ...',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: () {
                final value = controller.text.trim();
                if (value.isNotEmpty) Navigator.pop(context, value);
              },
              child: const Text('Xác nhận'),
            ),
          ],
        ),
      );
      controller.dispose();
      if (reason == null) return false;
    }
    final result = await widget.service.reviewApplication(
      applicationId: application['id']?.toString() ?? '',
      approve: approve,
      rejectionReason: reason,
    );
    if (!mounted) return false;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(result.message),
        backgroundColor: result.success
            ? CareNestColors.forest
            : CareNestColors.danger,
      ),
    );
    if (result.success) _reload();
    return result.success;
  }

  Future<void> _openApplicantProfile(
    Map<String, dynamic> application,
    Map<String, dynamic> caregiver,
  ) async {
    final profile = <String, dynamic>{
      'userId': caregiver['userId'],
      'caregiverProfileId': caregiver['profileId'],
      'firstName': caregiver['fullName'],
      'lastName': '',
      'avatarUrl': caregiver['avatarUrl'],
      'city': caregiver['city'],
      'district': caregiver['district'],
      'phoneNumber': caregiver['phoneNumber'],
      'yearsOfExperience': caregiver['yearsOfExperience'],
      'expectedSalaryMin': caregiver['expectedRateMin'],
      'expectedSalaryMax': caregiver['expectedRateMax'],
      'verificationStatusCode': caregiver['verificationStatus'],
    };
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ProfileScreen(
          fullName: caregiver['fullName']?.toString() ?? 'Người chăm sóc',
          email: '',
          role: 'Caregiver',
          initialProfileData: profile,
          readOnly: true,
          headerAction: _ApplicationReviewActions(
            canReview: application['canReview'] == true,
            caregiverUserId: caregiver['userId']?.toString() ?? '',
            careApplicationId: application['id']?.toString() ?? '',
            caregiverName:
                caregiver['fullName']?.toString() ?? 'Người chăm sóc',
            request: widget.request,
            initiallyApproved: application['status'] == 1,
            onReview: (approve) => _review(application, approve),
          ),
        ),
      ),
    );
  }

  Future<void> _showApplicationDetail(Map<String, dynamic> application) async {
    final decision = await showDialog<bool>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.48),
      builder: (_) => _FamilyApplicationDetailDialog(
        application: application,
        careRequestTitle: widget.request.title,
        onViewProfile: () {
          final caregiver = application['caregiver'] is Map
              ? Map<String, dynamic>.from(application['caregiver'] as Map)
              : <String, dynamic>{};
          return _openApplicantProfile(application, caregiver);
        },
      ),
    );
    if (decision != null && mounted) {
      await _review(application, decision);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.all(18),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760, maxHeight: 720),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 18, 10, 14),
              child: Row(
                children: [
                  const Icon(
                    Icons.manage_accounts_rounded,
                    color: CareNestColors.forest,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Hồ sơ ứng tuyển',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            color: CareNestColors.ink,
                          ),
                        ),
                        Text(
                          widget.request.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: CareNestColors.muted),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: FutureBuilder<Map<String, dynamic>>(
                future: _future,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return _ErrorState(
                      message: snapshot.error.toString(),
                      onRetry: _reload,
                    );
                  }
                  final raw = snapshot.data?['applications'];
                  final applications = raw is List
                      ? raw
                            .whereType<Map>()
                            .map((item) => Map<String, dynamic>.from(item))
                            .toList()
                      : <Map<String, dynamic>>[];
                  if (applications.isEmpty) {
                    return const Center(
                      child: Text('Tin này chưa có hồ sơ ứng tuyển.'),
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.all(18),
                    itemCount: applications.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final application = applications[index];
                      final caregiver = application['caregiver'] is Map
                          ? Map<String, dynamic>.from(
                              application['caregiver'] as Map,
                            )
                          : <String, dynamic>{};
                      final canReview = application['canReview'] == true;
                      return Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: CareNestColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  backgroundColor: CareNestColors.mist,
                                  backgroundImage:
                                      caregiver['avatarUrl'] == null
                                      ? null
                                      : NetworkImage(
                                          caregiver['avatarUrl'].toString(),
                                        ),
                                  child: caregiver['avatarUrl'] == null
                                      ? const Icon(
                                          Icons.person_rounded,
                                          color: CareNestColors.forest,
                                        )
                                      : null,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        caregiver['fullName']?.toString() ??
                                            'Người chăm sóc',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w900,
                                          color: CareNestColors.ink,
                                        ),
                                      ),
                                      Text(
                                        '${caregiver['yearsOfExperience'] ?? 0} năm kinh nghiệm • ${caregiver['district'] ?? ''} ${caregiver['city'] ?? ''}',
                                        style: const TextStyle(
                                          color: CareNestColors.muted,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Chip(
                                  label: Text(
                                    application['statusLabel']?.toString() ??
                                        'Đang chờ',
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Align(
                              alignment: Alignment.centerRight,
                              child: OutlinedButton.icon(
                                onPressed: () =>
                                    _showApplicationDetail(application),
                                icon: const Icon(Icons.visibility_outlined),
                                label: Text(
                                  canReview
                                      ? 'Xem hồ sơ và xử lý'
                                      : 'Xem hồ sơ',
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ApplicationReviewActions extends StatefulWidget {
  const _ApplicationReviewActions({
    required this.canReview,
    required this.caregiverUserId,
    required this.careApplicationId,
    required this.caregiverName,
    required this.request,
    required this.initiallyApproved,
    required this.onReview,
  });

  final bool canReview;
  final String caregiverUserId;
  final String careApplicationId;
  final String caregiverName;
  final CareRequestItem request;
  final bool initiallyApproved;
  final Future<bool> Function(bool approve) onReview;

  @override
  State<_ApplicationReviewActions> createState() =>
      _ApplicationReviewActionsState();
}

class _ApplicationReviewActionsState extends State<_ApplicationReviewActions> {
  bool? _approved;
  var _busy = false;

  @override
  void initState() {
    super.initState();
    _approved = widget.initiallyApproved ? true : null;
  }

  Future<void> _review(bool approve) async {
    setState(() => _busy = true);
    final success = await widget.onReview(approve);
    if (mounted) {
      setState(() {
        _busy = false;
        if (success) _approved = approve;
      });
    }
  }

  Future<void> _openMessages() async {
    if (widget.caregiverUserId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Không xác định được tài khoản người chăm sóc.'),
        ),
      );
      return;
    }

    setState(() => _busy = true);
    try {
      final conversation = await MessageService().getOrCreateConversation(
        widget.caregiverUserId,
      );
      if (!mounted) return;
      await Navigator.of(context).pushNamed(
        '/messages?conversationId=${Uri.encodeComponent(conversation.id)}',
      );
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _createBooking() async {
    if (widget.careApplicationId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không xác định được hồ sơ ứng tuyển.')),
      );
      return;
    }
    final created = await showDialog<bool>(
      context: context,
      builder: (_) => CreateBookingDialog(
        request: widget.request,
        careApplicationId: widget.careApplicationId,
        caregiverName: widget.caregiverName,
      ),
    );
    if (created != true || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Đã gửi hợp đồng. Chờ người chăm sóc xác nhận.'),
        backgroundColor: CareNestColors.forest,
      ),
    );
    await Navigator.of(context).pushNamed('/contracts');
  }

  @override
  Widget build(BuildContext context) {
    if (_approved == true) {
      return Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          OutlinedButton.icon(
            onPressed: _busy ? null : _createBooking,
            icon: const Icon(Icons.description_outlined),
            label: const Text('Tạo hợp đồng'),
          ),
          FilledButton.icon(
            onPressed: _busy ? null : _openMessages,
            icon: const Icon(Icons.chat_bubble_outline_rounded),
            label: Text(_busy ? 'Đang mở...' : 'Nhắn tin'),
          ),
        ],
      );
    }
    if (_approved == false) {
      return const Chip(label: Text('Đã từ chối đơn ứng tuyển'));
    }
    if (!widget.canReview) {
      return const SizedBox.shrink();
    }
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        OutlinedButton(
          onPressed: _busy ? null : () => _review(false),
          child: const Text('Từ chối'),
        ),
        FilledButton.icon(
          onPressed: _busy ? null : () => _review(true),
          icon: const Icon(Icons.check_rounded),
          label: Text(_busy ? 'Đang xử lý' : 'Đồng ý'),
        ),
      ],
    );
  }
}

class _FamilyApplicationDetailDialog extends StatelessWidget {
  const _FamilyApplicationDetailDialog({
    required this.application,
    required this.careRequestTitle,
    required this.onViewProfile,
  });

  final Map<String, dynamic> application;
  final String careRequestTitle;
  final Future<void> Function() onViewProfile;

  @override
  Widget build(BuildContext context) {
    final caregiver = application['caregiver'] is Map
        ? Map<String, dynamic>.from(application['caregiver'] as Map)
        : <String, dynamic>{};
    final canReview = application['canReview'] == true;
    final rejectionReason = application['rejectionReason']?.toString().trim();

    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      backgroundColor: Colors.transparent,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680, maxHeight: 760),
        child: Material(
          color: const Color(0xFFFFFDFC),
          elevation: 18,
          borderRadius: BorderRadius.circular(24),
          clipBehavior: Clip.antiAlias,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 12, 14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'ĐƠN ỨNG TUYỂN',
                            style: TextStyle(
                              color: Color(0xFFE8733A),
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.2,
                            ),
                          ),
                          const SizedBox(height: 7),
                          Text(
                            careRequestTitle,
                            style: const TextStyle(
                              color: CareNestColors.ink,
                              fontSize: 19,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            canReview
                                ? 'Xem thông tin người chăm sóc trước khi duyệt đơn.'
                                : 'Đơn này đã được xử lý. Bạn đang xem lại chi tiết.',
                            style: const TextStyle(
                              color: CareNestColors.muted,
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: const Color(0xFF8A9AAF),
                        side: const BorderSide(color: CareNestColors.border),
                      ),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: Color(0xFFF1E7E1)),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final compact = constraints.maxWidth < 540;
                      final width = compact
                          ? constraints.maxWidth
                          : (constraints.maxWidth - 12) / 2;
                      return Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          SizedBox(
                            width: width,
                            child: _ApplicationDetailCard(
                              label: 'NGƯỜI CHĂM SÓC',
                              tinted: true,
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    radius: 19,
                                    backgroundColor: CareNestColors.mist,
                                    backgroundImage:
                                        caregiver['avatarUrl'] == null
                                        ? null
                                        : NetworkImage(
                                            caregiver['avatarUrl'].toString(),
                                          ),
                                    child: caregiver['avatarUrl'] == null
                                        ? const Icon(
                                            Icons.person_rounded,
                                            color: CareNestColors.forest,
                                          )
                                        : null,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          caregiver['fullName']?.toString() ??
                                              'Người chăm sóc',
                                          style: const TextStyle(
                                            color: CareNestColors.ink,
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          _applicationLocation(caregiver),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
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
                          SizedBox(
                            width: width,
                            child: _ApplicationDetailCard(
                              label: 'TRẠNG THÁI ĐƠN',
                              tinted: true,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _ApplicationStatusBadge(
                                    status: application['status'],
                                    label:
                                        application['statusLabel']
                                            ?.toString() ??
                                        'Đang chờ duyệt',
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Ngày ứng tuyển: ${_applicationDateTime(application['appliedAt'])}',
                                    style: const TextStyle(
                                      color: CareNestColors.muted,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          SizedBox(
                            width: width,
                            child: _ApplicationValueCard(
                              label: 'SỐ ĐIỆN THOẠI',
                              value: _applicationValue(
                                caregiver['phoneNumber'],
                              ),
                            ),
                          ),
                          SizedBox(
                            width: width,
                            child: _ApplicationValueCard(
                              label: 'KINH NGHIỆM',
                              value:
                                  '${caregiver['yearsOfExperience'] ?? 0} năm',
                            ),
                          ),
                          SizedBox(
                            width: width,
                            child: _ApplicationValueCard(
                              label: 'MỨC LƯƠNG MONG MUỐN',
                              value: _applicationExpectedRate(caregiver),
                            ),
                          ),
                          SizedBox(
                            width: width,
                            child: _ApplicationValueCard(
                              label: 'LÝ DO TỪ CHỐI',
                              value: rejectionReason?.isNotEmpty == true
                                  ? rejectionReason!
                                  : 'Chưa có.',
                              muted: rejectionReason?.isNotEmpty != true,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: CareNestColors.border)),
                ),
                child: Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    OutlinedButton.icon(
                      onPressed: onViewProfile,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFFE56C2F),
                        side: const BorderSide(color: Color(0xFFFFB587)),
                      ),
                      icon: const Icon(Icons.badge_outlined, size: 18),
                      label: const Text('Xem hồ sơ người chăm sóc'),
                    ),
                    OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Đóng'),
                    ),
                    if (canReview)
                      FilledButton.icon(
                        onPressed: () => Navigator.pop(context, true),
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFFDDF7E9),
                          foregroundColor: const Color(0xFF218B62),
                        ),
                        icon: const Icon(Icons.check_circle_rounded, size: 18),
                        label: const Text('Chấp nhận'),
                      ),
                    if (canReview)
                      OutlinedButton.icon(
                        onPressed: () => Navigator.pop(context, false),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFD86072),
                          side: const BorderSide(color: Color(0xFFF2C8D0)),
                        ),
                        icon: const Icon(Icons.cancel_rounded, size: 18),
                        label: const Text('Từ chối'),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ApplicationDetailCard extends StatelessWidget {
  const _ApplicationDetailCard({
    required this.label,
    required this.child,
    this.tinted = false,
  });

  final String label;
  final Widget child;
  final bool tinted;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 90),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: tinted ? const Color(0xFFF7FAFC) : Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: const Color(0xFFE6ECF1)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Color(0xFF8FA0B4),
            fontSize: 10.5,
            fontWeight: FontWeight.w900,
            letterSpacing: 1,
          ),
        ),
        const SizedBox(height: 8),
        child,
      ],
    ),
  );
}

class _ApplicationValueCard extends StatelessWidget {
  const _ApplicationValueCard({
    required this.label,
    required this.value,
    this.muted = false,
  });

  final String label;
  final String value;
  final bool muted;

  @override
  Widget build(BuildContext context) => _ApplicationDetailCard(
    label: label,
    child: Text(
      value,
      style: TextStyle(
        color: muted ? CareNestColors.muted : CareNestColors.ink,
        fontSize: 13,
        fontWeight: muted ? FontWeight.w500 : FontWeight.w800,
      ),
    ),
  );
}

class _ApplicationStatusBadge extends StatelessWidget {
  const _ApplicationStatusBadge({required this.status, required this.label});

  final dynamic status;
  final String label;

  @override
  Widget build(BuildContext context) {
    final normalized = label.toLowerCase();
    final rejected = status == 2 || normalized.contains('từ chối');
    final approved = status == 1 || normalized.contains('chấp nhận');
    final color = rejected
        ? const Color(0xFFCB5265)
        : approved
        ? const Color(0xFF218B62)
        : const Color(0xFFC17A24);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

String _applicationLocation(Map<String, dynamic> caregiver) {
  final parts = [caregiver['district'], caregiver['city']]
      .map((value) => value?.toString().trim() ?? '')
      .where((value) => value.isNotEmpty)
      .toList(growable: false);
  return parts.isEmpty ? 'Chưa cập nhật khu vực' : parts.join(', ');
}

String _applicationDateTime(dynamic value) {
  final parsed = DateTime.tryParse(value?.toString() ?? '')?.toLocal();
  if (parsed == null) return 'Chưa cập nhật';
  return '${parsed.hour.toString().padLeft(2, '0')}:'
      '${parsed.minute.toString().padLeft(2, '0')} '
      '${parsed.day.toString().padLeft(2, '0')}/'
      '${parsed.month.toString().padLeft(2, '0')}/${parsed.year}';
}

String _applicationValue(dynamic value) {
  final text = value?.toString().trim() ?? '';
  return text.isEmpty ? 'Chưa cập nhật' : text;
}

String _applicationExpectedRate(Map<String, dynamic> caregiver) {
  final min = _applicationMoney(caregiver['expectedRateMin']);
  final max = _applicationMoney(caregiver['expectedRateMax']);
  if (min == null && max == null) return 'Chưa cập nhật';
  if (min != null && max != null) return '$min VND - $max VND';
  return '${min ?? max} VND';
}

String? _applicationMoney(dynamic value) {
  final number = value is num ? value.round() : num.tryParse('$value')?.round();
  if (number == null) return null;
  return number.toString().replaceAllMapped(
    RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
    (match) => '${match[1]}.',
  );
}

class _CreateRequestDialog extends StatefulWidget {
  const _CreateRequestDialog({
    required this.prefill,
    required this.locations,
    required this.service,
    this.initialItem,
    this.embedded = false,
    this.onCancel,
    this.onSaved,
  });
  final CareRequestPrefill prefill;
  final List<LocationProvince> locations;
  final CareRequestService service;
  final CareRequestItem? initialItem;
  final bool embedded;
  final VoidCallback? onCancel;
  final VoidCallback? onSaved;

  @override
  State<_CreateRequestDialog> createState() => _CreateRequestDialogState();
}

class _CreateRequestDialogState extends State<_CreateRequestDialog> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _location = TextEditingController();
  final _rateMin = TextEditingController();
  final _rateMax = TextEditingController();
  final _rateMinFocus = FocusNode();
  final _rateMaxFocus = FocusNode();
  final _minAge = TextEditingController(text: '18');
  final _maxAge = TextEditingController(text: '60');
  String? _elderId;
  int _careType = 1;
  int _rateType = 1;
  bool _negotiable = false;
  bool _submitting = false;
  String? _selectedCity;
  String? _selectedDistrict;
  String? _schedulePreset;
  final Set<String> _skills = {};
  final Set<String> _scheduleSlots = {};

  CareRequestElder? get _selectedElder {
    for (final elder in widget.prefill.elders) {
      if (elder.id == _elderId) return elder;
    }
    return null;
  }

  void _close({required bool saved}) {
    if (widget.embedded) {
      if (saved) {
        widget.onSaved?.call();
      } else {
        widget.onCancel?.call();
      }
      return;
    }
    Navigator.pop(context, saved);
  }

  @override
  void initState() {
    super.initState();
    _rateMinFocus.addListener(_formatRateFieldsAfterFocusLoss);
    _rateMaxFocus.addListener(_formatRateFieldsAfterFocusLoss);
    final item = widget.initialItem;
    if (item == null) {
      if (widget.prefill.elders.isNotEmpty) {
        _elderId = widget.prefill.elders.first.id;
      }
      return;
    }
    _title.text = item.title;
    _description.text = item.description;
    _location.text = item.location ?? '';
    _rateMin.text = MoneyInput.format(item.rateMin);
    _rateMax.text = MoneyInput.format(item.rateMax);
    _minAge.text = item.minCaregiverAge?.toString() ?? '18';
    _maxAge.text = item.maxCaregiverAge?.toString() ?? '60';
    final elderExists = widget.prefill.elders.any(
      (elder) => elder.id == item.elderProfileId,
    );
    _elderId = elderExists
        ? item.elderProfileId
        : (widget.prefill.elders.isEmpty
              ? null
              : widget.prefill.elders.first.id);
    _careType = item.careType;
    _rateType = item.rateType ?? 1;
    _negotiable = item.rateNegotiable;
    for (final province in widget.locations) {
      if (province.name != item.city) continue;
      _selectedCity = province.name;
      if (province.districts.any(
        (district) => district.name == item.district,
      )) {
        _selectedDistrict = item.district;
      }
      break;
    }
    _skills.addAll(item.requirements.map((skill) => skill.id));
    _scheduleSlots.addAll(
      item.schedule.map((slot) => '${slot.dayOfWeek}-${slot.timeSlot}'),
    );
  }

  void _formatRateFieldsAfterFocusLoss() {
    if (!_rateMinFocus.hasFocus) MoneyInput.formatController(_rateMin);
    if (!_rateMaxFocus.hasFocus) MoneyInput.formatController(_rateMax);
  }

  @override
  void dispose() {
    for (final controller in [
      _title,
      _description,
      _location,
      _rateMin,
      _rateMax,
      _minAge,
      _maxAge,
    ]) {
      controller.dispose();
    }
    _rateMinFocus
      ..removeListener(_formatRateFieldsAfterFocusLoss)
      ..dispose();
    _rateMaxFocus
      ..removeListener(_formatRateFieldsAfterFocusLoss)
      ..dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    _formatRateFieldsAfterFocusLoss();
    if (!_formKey.currentState!.validate()) return;
    if (_elderId == null) {
      _show('Gia đình cần tạo hồ sơ người cao tuổi trước khi đăng tin.');
      return;
    }
    if (_scheduleSlots.isEmpty) {
      _show('Vui lòng chọn ít nhất một ô trong lịch chăm sóc.');
      return;
    }
    setState(() => _submitting = true);
    final schedules = _scheduleSlots.map((key) {
      final parts = key.split('-');
      return {
        'dayOfWeek': int.parse(parts[0]),
        'timeSlot': int.parse(parts[1]),
        'isRequired': true,
      };
    }).toList();
    final payload = <String, dynamic>{
      'title': _title.text.trim(),
      'description': _description.text.trim(),
      'careType': _careType,
      'rateMin': _negotiable ? null : MoneyInput.parse(_rateMin.text),
      'rateMax': _negotiable ? null : MoneyInput.parse(_rateMax.text),
      'rateType': _rateType,
      'rateNegotiable': _negotiable,
      'numberOfElders': 1,
      'elderProfileId': _elderId,
      'location': _location.text.trim(),
      'city': _selectedCity,
      'district': _selectedDistrict,
      'minCaregiverAge': int.tryParse(_minAge.text.trim()),
      'maxCaregiverAge': int.tryParse(_maxAge.text.trim()),
      'requirements': _skills
          .map(
            (id) => {
              'skillId': id,
              'isRequired': true,
              'minProficiencyLevel': null,
            },
          )
          .toList(),
      'scheduleSlots': schedules,
      'status': widget.initialItem?.status == 2 ? 2 : 1,
    };
    final coordinates = _coordinatesForSubmission();
    if (coordinates != null) {
      payload['latitude'] = coordinates.$1;
      payload['longitude'] = coordinates.$2;
    }
    final result = widget.initialItem == null
        ? await widget.service.createRequest(payload)
        : await widget.service.updateRequest(widget.initialItem!.id, payload);
    if (!mounted) return;
    setState(() => _submitting = false);
    if (result.success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.message),
          backgroundColor: CareNestColors.forest,
        ),
      );
      _close(saved: true);
    } else {
      _show(result.message);
    }
  }

  void _show(String message) => ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(message), backgroundColor: CareNestColors.danger),
  );

  String? _validateRateRange() => CareRequestRateRules.validate(
    minimum: MoneyInput.parse(_rateMin.text),
    maximum: MoneyInput.parse(_rateMax.text),
    rateType: _rateType,
    negotiable: _negotiable,
  );

  String? _validateAgeRange(String? value) {
    final age = int.tryParse(value?.trim() ?? '');
    if (age == null) return 'Vui lòng nhập tuổi bằng số.';
    if (age < 18 || age > 80) {
      return 'Tuổi phải từ 18 đến 80.';
    }

    final minimum = int.tryParse(_minAge.text.trim());
    final maximum = int.tryParse(_maxAge.text.trim());
    if (minimum != null && maximum != null && minimum > maximum) {
      return 'Tuổi tối thiểu không được lớn hơn tuổi tối đa.';
    }
    return null;
  }

  String _rateLimitHint() {
    final bounds = CareRequestRateRules.boundsFor(_rateType);
    if (bounds == null) {
      return 'Chọn lương thỏa thuận để không cần nhập mức giá.';
    }
    return 'Giới hạn ${bounds.unitLabel}: ${MoneyInput.format(bounds.minimum)} - ${MoneyInput.format(bounds.maximum)} đ.';
  }

  LocationProvince? get _selectedProvince {
    for (final province in widget.locations) {
      if (province.name == _selectedCity) return province;
    }
    return null;
  }

  LocationDistrict? get _selectedDistrictLocation {
    for (final district in _selectedProvince?.districts ?? const []) {
      if (district.name == _selectedDistrict) return district;
    }
    return null;
  }

  (double, double)? _coordinatesForSubmission() {
    final district = _selectedDistrictLocation;
    final province = _selectedProvince;
    final latitude = district?.latitude ?? province?.latitude;
    final longitude = district?.longitude ?? province?.longitude;
    if (latitude != null && longitude != null) return (latitude, longitude);

    final item = widget.initialItem;
    final unchangedAddress =
        item != null &&
        item.city == _selectedCity &&
        item.district == _selectedDistrict &&
        item.location?.trim() == _location.text.trim();
    if (unchangedAddress && item.hasCoordinates) {
      return (item.latitude!, item.longitude!);
    }
    return null;
  }

  void _toggleSchedule(int day, int time) {
    final key = '$day-$time';
    setState(() {
      _schedulePreset = null;
      if (!_scheduleSlots.add(key)) _scheduleSlots.remove(key);
    });
  }

  void _applySchedulePreset(String? preset) {
    if (preset == null) return;
    final slots = <String>{};
    const weekdays = [1, 2, 3, 4, 5];
    const allDays = [1, 2, 3, 4, 5, 6, 0];

    void addSlots(Iterable<int> days, Iterable<int> times) {
      for (final day in days) {
        for (final time in times) {
          slots.add('$day-$time');
        }
      }
    }

    if (preset == 'morning-afternoon') {
      addSlots(allDays, const [0, 1]);
    } else if (preset == 'afternoon-evening') {
      addSlots(allDays, const [1, 2]);
    } else if (preset == 'weekday-only') {
      addSlots(weekdays, const [0, 1, 2, 3]);
    } else if (preset == 'all-week') {
      addSlots(allDays, const [0, 1, 2, 3]);
    }
    setState(() {
      _schedulePreset = preset;
      _scheduleSlots
        ..clear()
        ..addAll(slots);
    });
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final content = ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: 860,
        maxHeight: widget.embedded ? 1100 : 850,
      ),
      child: Column(
        children: [
          if (!widget.embedded)
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 14, 16),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: CareNestColors.mist,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.post_add_rounded,
                      color: CareNestColors.forest,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.initialItem == null
                              ? 'Tạo bài đăng chăm sóc'
                              : 'Chỉnh sửa bài đăng',
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: CareNestColors.ink,
                          ),
                        ),
                        Text(
                          widget.initialItem == null
                              ? 'Tạo bài đăng rõ ràng để kiểm duyệt nhanh hơn và người chăm sóc dễ ứng tuyển hơn.'
                              : 'Cập nhật nội dung và gửi bài đăng để kiểm duyệt lại.',
                          style: const TextStyle(color: CareNestColors.muted),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: _submitting ? null : () => _close(saved: false),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
          if (!widget.embedded) const Divider(height: 1),
          Expanded(
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  _FormSection(
                    title: 'Thông tin cơ bản',
                    children: [
                      TextFormField(
                        controller: _title,
                        decoration: const InputDecoration(
                          labelText: 'Tiêu đề tin *',
                          hintText:
                              'Ví dụ: Cần người chăm sóc ban ngày tại Quận 7',
                        ),
                        validator: (value) => (value?.trim().length ?? 0) < 5
                            ? 'Tiêu đề cần ít nhất 5 ký tự.'
                            : null,
                      ),
                      TextFormField(
                        controller: _description,
                        minLines: 4,
                        maxLines: 7,
                        decoration: const InputDecoration(
                          labelText: 'Mô tả nhu cầu *',
                          alignLabelWithHint: true,
                        ),
                        validator: (value) => (value?.trim().length ?? 0) < 10
                            ? 'Mô tả cần ít nhất 10 ký tự.'
                            : null,
                      ),
                      DropdownButtonFormField<int>(
                        initialValue: _careType,
                        decoration: const InputDecoration(
                          labelText: 'Loại chăm sóc',
                        ),
                        items: List.generate(
                          10,
                          (index) => DropdownMenuItem(
                            value: index + 1,
                            child: Text(careTypeLabel(index + 1)),
                          ),
                        ),
                        onChanged: (value) =>
                            setState(() => _careType = value ?? 1),
                      ),
                    ],
                  ),
                  _FormSection(
                    title: 'Khu vực chăm sóc',
                    children: [
                      TextFormField(
                        controller: _location,
                        decoration: const InputDecoration(
                          labelText: 'Địa chỉ',
                          prefixIcon: Icon(Icons.home_work_outlined),
                        ),
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: _selectedCity,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Tỉnh / thành phố *',
                                prefixIcon: Icon(Icons.location_city_rounded),
                              ),
                              hint: const Text('Chọn tỉnh / thành phố'),
                              items: widget.locations
                                  .map(
                                    (province) => DropdownMenuItem(
                                      value: province.name,
                                      child: Text(
                                        province.name,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (value) => setState(() {
                                _selectedCity = value;
                                _selectedDistrict = null;
                              }),
                              validator: (value) => value == null
                                  ? 'Vui lòng chọn tỉnh / thành phố.'
                                  : null,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: _selectedDistrict,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Phường / xã *',
                                prefixIcon: Icon(Icons.place_outlined),
                              ),
                              hint: Text(
                                _selectedCity == null
                                    ? 'Chọn tỉnh / thành phố trước'
                                    : 'Chọn phường / xã',
                              ),
                              items: (_selectedProvince?.districts ?? const [])
                                  .map(
                                    (district) => DropdownMenuItem(
                                      value: district.name,
                                      child: Text(
                                        district.name,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  )
                                  .toList(),
                              onChanged: _selectedCity == null
                                  ? null
                                  : (value) => setState(
                                      () => _selectedDistrict = value,
                                    ),
                              validator: (value) => value == null
                                  ? 'Vui lòng chọn phường / xã.'
                                  : null,
                            ),
                          ),
                        ],
                      ),
                      const Text(
                        'Người chăm sóc chỉ thấy khu vực gần đúng trên bản đồ.',
                        style: TextStyle(
                          color: CareNestColors.muted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  _FormSection(
                    title: 'Chi phí và yêu cầu',
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _rateMin,
                              focusNode: _rateMinFocus,
                              enabled: !_negotiable,
                              keyboardType: TextInputType.number,
                              inputFormatters: [MoneyInput.digitsOnly],
                              onTapOutside: (_) =>
                                  MoneyInput.formatController(_rateMin),
                              decoration: const InputDecoration(
                                labelText: 'Mức giá từ',
                                suffixText: 'đ',
                              ),
                              validator: _negotiable
                                  ? null
                                  : (_) => _validateRateRange(),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              controller: _rateMax,
                              focusNode: _rateMaxFocus,
                              enabled: !_negotiable,
                              keyboardType: TextInputType.number,
                              inputFormatters: [MoneyInput.digitsOnly],
                              onTapOutside: (_) =>
                                  MoneyInput.formatController(_rateMax),
                              decoration: const InputDecoration(
                                labelText: 'Mức giá đến',
                                suffixText: 'đ',
                              ),
                              validator: _negotiable
                                  ? null
                                  : (_) => _validateRateRange(),
                            ),
                          ),
                        ],
                      ),
                      DropdownButtonFormField<int>(
                        initialValue: _rateType,
                        decoration: const InputDecoration(
                          labelText: 'Đơn vị mức giá',
                        ),
                        items: List.generate(
                          6,
                          (index) => DropdownMenuItem(
                            value: index,
                            child: Text(rateTypeLabel(index)),
                          ),
                        ),
                        onChanged: (value) => setState(() {
                          _rateType = value ?? 1;
                          if (_rateType == 5) _negotiable = true;
                        }),
                      ),
                      Text(
                        _rateLimitHint(),
                        style: const TextStyle(
                          color: CareNestColors.muted,
                          fontSize: 12,
                        ),
                      ),
                      const Text(
                        'Tùy chọn lương',
                        style: TextStyle(
                          color: CareNestColors.ink,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Container(
                        decoration: BoxDecoration(
                          color: CareNestColors.cream,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: CareNestColors.border),
                        ),
                        child: CheckboxListTile(
                          value: _negotiable,
                          controlAffinity: ListTileControlAffinity.leading,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          checkboxShape: const CircleBorder(),
                          activeColor: CareNestColors.forest,
                          title: const Text(
                            'Lương thỏa thuận',
                            style: TextStyle(
                              color: CareNestColors.ink,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          subtitle: const Text(
                            'Bật nếu bạn muốn trao đổi mức lương trực tiếp với người chăm sóc.',
                            style: TextStyle(
                              color: CareNestColors.muted,
                              fontSize: 12,
                            ),
                          ),
                          onChanged: (value) => setState(() {
                            _negotiable = value ?? false;
                            if (!_negotiable && _rateType == 5) {
                              _rateType = 1;
                            }
                          }),
                        ),
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _minAge,
                              keyboardType: TextInputType.number,
                              inputFormatters: [MoneyInput.digitsOnly],
                              decoration: const InputDecoration(
                                labelText: 'Tuổi tối thiểu',
                              ),
                              validator: _validateAgeRange,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              controller: _maxAge,
                              keyboardType: TextInputType.number,
                              inputFormatters: [MoneyInput.digitsOnly],
                              decoration: const InputDecoration(
                                labelText: 'Tuổi tối đa',
                              ),
                              validator: _validateAgeRange,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  _FormSection(
                    title: 'Lịch ngày muốn tuyển',
                    children: [
                      const Text(
                        'Mẫu lịch nhanh',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                      DropdownButtonFormField<String>(
                        initialValue: _schedulePreset,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          hintText: '-- Chọn mẫu lịch nhanh --',
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'morning-afternoon',
                            child: Text('Từ sáng đến chiều'),
                          ),
                          DropdownMenuItem(
                            value: 'afternoon-evening',
                            child: Text('Từ chiều đến tối'),
                          ),
                          DropdownMenuItem(
                            value: 'weekday-only',
                            child: Text('Các ngày trong tuần trừ cuối tuần'),
                          ),
                          DropdownMenuItem(
                            value: 'all-week',
                            child: Text('Làm cả tuần'),
                          ),
                        ],
                        onChanged: _applySchedulePreset,
                      ),
                      const Text(
                        'Chọn mẫu để tự động tích lịch, sau đó bạn vẫn có thể chỉnh từng ô.',
                        style: TextStyle(
                          color: CareNestColors.muted,
                          fontSize: 12,
                        ),
                      ),
                      _ScheduleMatrix(
                        selectedSlots: _scheduleSlots,
                        readOnly: false,
                        onToggle: _toggleSchedule,
                      ),
                    ],
                  ),
                  _FormSection(
                    title: 'Thông tin từ hồ sơ gia đình',
                    children: [
                      Text(
                        widget.prefill.familyName.isEmpty
                            ? 'Gia đình CareNest'
                            : widget.prefill.familyName,
                        style: const TextStyle(
                          color: CareNestColors.forest,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      DropdownButtonFormField<String>(
                        initialValue: _elderId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Người cao tuổi cần chăm sóc *',
                          prefixIcon: Icon(Icons.elderly_rounded),
                        ),
                        items: widget.prefill.elders
                            .asMap()
                            .entries
                            .map(
                              (entry) => DropdownMenuItem(
                                value: entry.value.id,
                                child: Text(
                                  'Người cao tuổi ${entry.key + 1}',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (value) => setState(() => _elderId = value),
                      ),
                      if (_selectedElder != null)
                        _ElderProfileSummary(elder: _selectedElder!),
                    ],
                  ),
                  if (widget.prefill.skills.isNotEmpty)
                    _FormSection(
                      title: 'Kỹ năng yêu cầu',
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: widget.prefill.skills
                              .map(
                                (skill) => FilterChip(
                                  label: Text(skill.name),
                                  selected: _skills.contains(skill.id),
                                  selectedColor: CareNestColors.mist,
                                  checkmarkColor: CareNestColors.forest,
                                  onSelected: (selected) => setState(
                                    () => selected
                                        ? _skills.add(skill.id)
                                        : _skills.remove(skill.id),
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: _submitting ? null : () => _close(saved: false),
                  child: const Text('Hủy'),
                ),
                const SizedBox(width: 10),
                FilledButton.icon(
                  onPressed: _submitting ? null : _submit,
                  icon: _submitting
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Icon(
                          widget.initialItem == null
                              ? Icons.send_rounded
                              : Icons.save_outlined,
                        ),
                  label: Text(
                    widget.initialItem == null ? 'Đăng bài' : 'Lưu thay đổi',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
    if (widget.embedded) {
      return Material(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(22)),
        clipBehavior: Clip.antiAlias,
        child: content,
      );
    }
    return Dialog(
      insetPadding: EdgeInsets.symmetric(
        horizontal: size.width < 680 ? 12 : 40,
        vertical: 20,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: content,
    );
  }
}

class _FormSection extends StatelessWidget {
  const _FormSection({required this.title, required this.children});
  final String title;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    margin: const EdgeInsets.only(bottom: 16),
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: const Color(0xFFFCFEFD),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: CareNestColors.forest.withValues(alpha: .24)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w900,
            color: CareNestColors.ink,
          ),
        ),
        const SizedBox(height: 12),
        for (var index = 0; index < children.length; index++) ...[
          children[index],
          if (index != children.length - 1) const SizedBox(height: 12),
        ],
      ],
    ),
  );
}

class _ElderProfileSummary extends StatelessWidget {
  const _ElderProfileSummary({required this.elder});

  final CareRequestElder elder;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final characteristic = _ElderInfoBox(
        label: 'Đặc điểm',
        value: elder.characteristic,
        icon: Icons.psychology_alt_outlined,
      );
      final careLevel = _ElderInfoBox(
        label: 'Mức độ chăm sóc',
        value: _elderCareLevelLabel(elder.careLevel),
        icon: Icons.health_and_safety_outlined,
      );

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Thông tin người cao tuổi',
            style: TextStyle(
              color: CareNestColors.ink,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 10),
          if (constraints.maxWidth >= 620)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: characteristic),
                const SizedBox(width: 12),
                Expanded(child: careLevel),
              ],
            )
          else ...[
            characteristic,
            const SizedBox(height: 10),
            careLevel,
          ],
          const SizedBox(height: 10),
          _ElderInfoBox(
            label: 'Bệnh nền / nhu cầu đặc biệt',
            value: elder.specialNeeds,
            icon: Icons.medical_information_outlined,
            minHeight: 92,
          ),
          const SizedBox(height: 10),
          _ElderInfoBox(
            label: 'Mô tả / ghi chú',
            value: elder.notes,
            icon: Icons.notes_rounded,
            minHeight: 92,
          ),
        ],
      );
    },
  );
}

class _ElderInfoBox extends StatelessWidget {
  const _ElderInfoBox({
    required this.label,
    required this.value,
    required this.icon,
    this.minHeight = 76,
  });

  final String label;
  final String? value;
  final IconData icon;
  final double minHeight;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    constraints: BoxConstraints(minHeight: minHeight),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: CareNestColors.mist.withValues(alpha: .7),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: CareNestColors.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 17, color: CareNestColors.forest),
            const SizedBox(width: 7),
            Text(
              label,
              style: const TextStyle(
                color: CareNestColors.muted,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        const SizedBox(height: 7),
        Text(
          value?.trim().isNotEmpty == true ? value!.trim() : 'Chưa cập nhật',
          style: const TextStyle(
            color: CareNestColors.ink,
            fontWeight: FontWeight.w700,
            height: 1.35,
          ),
        ),
      ],
    ),
  );
}

String _elderCareLevelLabel(int? level) => switch (level) {
  0 => 'Chăm sóc cơ bản',
  1 => 'Chăm sóc trung bình',
  2 => 'Chăm sóc nâng cao',
  3 => 'Chăm sóc đặc biệt',
  _ => 'Chưa cập nhật',
};

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.icon,
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });
  final IconData icon;
  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              color: CareNestColors.mist,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 42, color: CareNestColors.forest),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w900,
              color: CareNestColors.ink,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: CareNestColors.muted),
          ),
          const SizedBox(height: 18),
          FilledButton.tonal(onPressed: onAction, child: Text(actionLabel)),
        ],
      ),
    ),
  );
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.cloud_off_rounded,
            size: 48,
            color: CareNestColors.danger,
          ),
          const SizedBox(height: 14),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Thử lại'),
          ),
        ],
      ),
    ),
  );
}

String _formatDateTime(DateTime value) {
  final local = value.toLocal();
  final day = local.day.toString().padLeft(2, '0');
  final month = local.month.toString().padLeft(2, '0');
  final hour = local.hour.toString().padLeft(2, '0');
  final minute = local.minute.toString().padLeft(2, '0');
  return '$hour:$minute $day/$month/${local.year}';
}

String careTypeLabel(int type) => switch (type) {
  1 => 'Chăm sóc tại nhà',
  2 => 'Chăm sóc ban ngày',
  3 => 'Chăm sóc ban đêm',
  4 => 'Chăm sóc theo giờ',
  5 => 'Đồng hành bệnh viện',
  6 => 'Phục hồi chức năng',
  7 => 'Hỗ trợ sinh hoạt',
  8 => 'Chăm sóc sa sút trí tuệ',
  9 => 'Chăm sóc sau điều trị',
  10 => 'Khác',
  _ => 'Chăm sóc người cao tuổi',
};

String rateTypeLabel(int type) => switch (type) {
  0 => 'Theo giờ',
  1 => 'Theo ngày',
  2 => 'Theo tuần',
  3 => 'Theo tháng',
  4 => 'Theo ca',
  5 => 'Thỏa thuận',
  _ => 'Theo ngày',
};
String dayLabel(int day) => switch (day) {
  0 => 'Chủ nhật',
  1 => 'Thứ 2',
  2 => 'Thứ 3',
  3 => 'Thứ 4',
  4 => 'Thứ 5',
  5 => 'Thứ 6',
  6 => 'Thứ 7',
  _ => 'Linh hoạt',
};
String timeSlotLabel(int slot) => switch (slot) {
  0 => 'Buổi sáng',
  1 => 'Buổi chiều',
  2 => 'Buổi tối',
  3 => 'Qua đêm',
  _ => 'Linh hoạt',
};

String _locationLabel(CareRequestItem item) {
  final parts = [
    item.district,
    item.city,
  ].whereType<String>().where((value) => value.trim().isNotEmpty).toList();
  return parts.isEmpty ? 'Khu vực chưa cập nhật' : parts.join(', ');
}

String priceLabel(CareRequestItem item) {
  if (item.rateNegotiable && item.rateMin == null && item.rateMax == null) {
    return 'Thỏa thuận';
  }
  final suffix = item.rateType == null
      ? ''
      : '/${rateTypeLabel(item.rateType!).replaceFirst('Theo ', '').toLowerCase()}';
  if (item.rateMin != null && item.rateMax != null) {
    return '${_money(item.rateMin!)} – ${_money(item.rateMax!)}$suffix';
  }
  if (item.rateMin != null) return 'Từ ${_money(item.rateMin!)}$suffix';
  if (item.rateMax != null) return 'Đến ${_money(item.rateMax!)}$suffix';
  return 'Thỏa thuận';
}

String _compactRate(CareRequestItem item) {
  final value = item.rateMin ?? item.rateMax;
  if (value == null) return 'Thỏa thuận';
  return value >= 1000000
      ? '${(value / 1000000).toStringAsFixed(value % 1000000 == 0 ? 0 : 1)}tr'
      : '${(value / 1000).round()}k';
}

String _money(double value) {
  final digits = value.round().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('.');
    buffer.write(digits[i]);
  }
  return '${buffer.toString()} đ';
}
