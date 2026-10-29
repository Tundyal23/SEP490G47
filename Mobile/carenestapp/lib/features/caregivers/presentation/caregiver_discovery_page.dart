import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/carenest_brand.dart';
import '../../auth/models/authenticated_user.dart';
import '../../auth/presentation/login_screen.dart';
import '../data/caregiver_discovery_service.dart';
import '../models/caregiver_discovery_models.dart';

class CaregiverDiscoveryPage extends StatefulWidget {
  const CaregiverDiscoveryPage({super.key, this.user, this.initialKeyword});

  final AuthenticatedUser? user;
  final String? initialKeyword;

  @override
  State<CaregiverDiscoveryPage> createState() => _CaregiverDiscoveryPageState();
}

class _CaregiverDiscoveryPageState extends State<CaregiverDiscoveryPage> {
  final _service = CaregiverDiscoveryService();
  final _mapController = MapController();
  final _searchController = TextEditingController();

  List<CaregiverDiscoveryItem> _items = const [];
  bool _loading = true;
  bool _favoritesMode = false;
  bool _smartMode = false;
  bool _mobileMapMode = false;
  bool _mapReady = false;
  bool _mapAreaFilter = false;
  bool _suppressNextMapFilter = false;
  String? _selectedId;
  String? _error;
  Timer? _searchDebounce;
  Timer? _mapDebounce;

  bool get _isFamily => widget.user?.hasRole('family') == true;

  @override
  void initState() {
    super.initState();
    _searchController.text = widget.initialKeyword?.trim() ?? '';
    _load();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _mapDebounce?.cancel();
    _searchController.dispose();
    _mapController.dispose();
    _service.dispose();
    super.dispose();
  }

  List<CaregiverDiscoveryItem> get _orderedItems {
    final items = [..._items];
    if (_smartMode) {
      items.sort((left, right) {
        final verified = (right.isVerified ? 1 : 0).compareTo(
          left.isVerified ? 1 : 0,
        );
        if (verified != 0) return verified;
        final rating = (right.averageRating ?? 0).compareTo(
          left.averageRating ?? 0,
        );
        if (rating != 0) return rating;
        return (right.yearsOfExperience ?? 0).compareTo(
          left.yearsOfExperience ?? 0,
        );
      });
    }
    return items;
  }

  List<CaregiverDiscoveryItem> get _visibleItems {
    final items = _orderedItems;
    if (!_mapAreaFilter || !_mapReady) return items;
    final bounds = _mapController.camera.visibleBounds;
    return items
        .where(
          (item) =>
              item.hasCoordinates &&
              bounds.contains(LatLng(item.latitude!, item.longitude!)),
        )
        .toList(growable: false);
  }

  Future<void> _load({bool preserveMapFilter = false}) async {
    setState(() {
      _loading = true;
      _error = null;
      if (!preserveMapFilter) _mapAreaFilter = false;
    });
    try {
      final result = _favoritesMode
          ? await _service.favorites()
          : await _service.search(
              keyword: _searchController.text.trim(),
              pageSize: 50,
            );
      if (!mounted) return;
      setState(() {
        _items = result.items;
        _selectedId = _items.isEmpty ? null : _items.first.id;
      });
      _fitMapSoon();
    } on CaregiverDiscoveryException catch (error) {
      if (!mounted) return;
      setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _onSearchChanged(String _) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 450), () {
      if (mounted) _load();
    });
  }

  void _fitMapSoon() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_mapReady) return;
      final points = _items
          .where((item) => item.hasCoordinates)
          .map((item) => LatLng(item.latitude!, item.longitude!))
          .toList(growable: false);
      if (points.isEmpty) return;
      try {
        _suppressNextMapFilter = true;
        if (points.length == 1) {
          _mapController.move(points.first, 13);
        } else {
          _mapController.fitCamera(
            CameraFit.bounds(
              bounds: LatLngBounds.fromPoints(points),
              padding: const EdgeInsets.all(58),
              maxZoom: 13,
            ),
          );
        }
      } on StateError {
        _mapReady = false;
      }
    });
  }

  void _onMapEvent(MapEvent event) {
    if (event is! MapEventMoveEnd || !_mapReady) return;
    if (_suppressNextMapFilter) {
      _suppressNextMapFilter = false;
      return;
    }
    _mapDebounce?.cancel();
    _mapDebounce = Timer(const Duration(milliseconds: 250), () {
      if (!mounted || !_mapReady) return;
      setState(() {
        _mapAreaFilter = true;
        final visible = _visibleItems;
        _selectedId = visible.isEmpty ? null : visible.first.id;
      });
    });
  }

  void _selectCaregiver(CaregiverDiscoveryItem item) {
    setState(() => _selectedId = item.id);
    if (!item.hasCoordinates || !_mapReady) return;
    try {
      _suppressNextMapFilter = true;
      _mapController.move(
        LatLng(item.latitude!, item.longitude!),
        math.max(_mapController.camera.zoom, 15).toDouble(),
      );
    } on StateError {
      _mapReady = false;
    }
  }

  void _zoom(double delta) {
    if (!_mapReady) return;
    try {
      _suppressNextMapFilter = true;
      final zoom = (_mapController.camera.zoom + delta).clamp(3, 18).toDouble();
      _mapController.move(_mapController.camera.center, zoom);
    } on StateError {
      _mapReady = false;
    }
  }

  Future<void> _openDetail(CaregiverDiscoveryItem item) async {
    _selectCaregiver(item);
    CaregiverDiscoveryItem detail = item;
    try {
      detail = await _service.detail(item.id);
    } on CaregiverDiscoveryException catch (error) {
      if (mounted) _notify(error.message, error: true);
    }
    if (!mounted) return;

    final content = _CaregiverDetailContent(
      caregiver: detail,
      canInteract: _isFamily,
      onFavorite: () {
        Navigator.pop(context);
        _toggleFavorite(detail);
      },
      onViewProfile: () {
        Navigator.pop(context);
        _notify('Trang hồ sơ đầy đủ của người chăm sóc đang được hoàn thiện.');
      },
    );

    if (MediaQuery.sizeOf(context).width >= 720) {
      await showDialog<void>(
        context: context,
        barrierColor: Colors.black.withValues(alpha: 0.5),
        builder: (_) => Dialog(
          insetPadding: const EdgeInsets.all(28),
          backgroundColor: Colors.transparent,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760, maxHeight: 860),
            child: content,
          ),
        ),
      );
    } else {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) =>
            FractionallySizedBox(heightFactor: 0.93, child: content),
      );
    }
  }

  Future<void> _toggleFavorite(CaregiverDiscoveryItem item) async {
    if (!_requireFamily()) return;
    final index = _items.indexWhere((candidate) => candidate.id == item.id);
    if (index < 0) return;
    final oldValue = _items[index];
    setState(() {
      final copy = [..._items];
      copy[index] = oldValue.copyWith(isFavorite: !oldValue.isFavorite);
      _items = copy;
    });
    final result = await _service.toggleFavorite(item.id);
    if (!mounted) return;
    if (!result.success) {
      setState(() {
        final copy = [..._items];
        copy[index] = oldValue;
        _items = copy;
      });
    }
    _notify(
      result.success
          ? (!oldValue.isFavorite
                ? 'Đã thêm vào người chăm sóc yêu thích.'
                : 'Đã bỏ khỏi danh sách yêu thích.')
          : result.message,
      error: !result.success,
    );
  }

  bool _requireFamily() {
    final user = widget.user;
    if (user == null) {
      Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => const LoginScreen()));
      return false;
    }
    if (!user.hasRole('family')) {
      _notify('Chức năng này chỉ dành cho tài khoản Gia đình.', error: true);
      return false;
    }
    return true;
  }

  void _notify(String message, {bool error = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: error
              ? CareNestColors.danger
              : CareNestColors.forest,
        ),
      );
  }

  Future<void> _toggleFavoritesMode() async {
    if (!_requireFamily()) return;
    setState(() {
      _favoritesMode = !_favoritesMode;
      _smartMode = false;
    });
    await _load();
  }

  void _openJobs() {
    final user = widget.user;
    if (user == null) {
      Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => const LoginScreen()));
      return;
    }
    if (!user.hasRole('family') && !user.hasRole('caregiver')) {
      _notify('Trang tìm công việc dành cho Family và người chăm sóc.');
      return;
    }
    Navigator.of(context).pushReplacementNamed('/jobs', arguments: user);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6FAF8),
      body: SafeArea(
        child: Column(
          children: [
            _CaregiverPageHeader(
              user: widget.user,
              onHome: () => Navigator.of(context).pushNamedAndRemoveUntil(
                '/',
                (_) => false,
                arguments: widget.user,
              ),
              onJobs: _openJobs,
              onBlog: () =>
                  Navigator.of(context)
                      .pushReplacementNamed('/blog', arguments: widget.user),
              onFaq: () =>
                  Navigator.of(context)
                      .pushReplacementNamed('/faq', arguments: widget.user),
            ),
            _buildToolbar(),
            Expanded(child: _buildWorkspace()),
          ],
        ),
      ),
    );
  }

  Widget _buildToolbar() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 11),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.97),
        border: const Border(bottom: BorderSide(color: CareNestColors.border)),
        boxShadow: [
          BoxShadow(
            color: CareNestColors.ink.withValues(alpha: 0.04),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final desktop = constraints.maxWidth >= 1050;
          final tabs = _DiscoveryTabs(
            smartMode: _smartMode,
            onAll: () {
              setState(() {
                _smartMode = false;
                _favoritesMode = false;
              });
              _load();
            },
            onSmart: () {
              setState(() {
                _smartMode = true;
                _favoritesMode = false;
              });
              _load();
            },
          );
          final search = TextField(
            controller: _searchController,
            onChanged: _onSearchChanged,
            onSubmitted: (_) => _load(),
            decoration: InputDecoration(
              hintText: 'Tìm theo tên, kỹ năng, khu vực hoặc mô tả...',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _searchController.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Xóa tìm kiếm',
                      onPressed: () {
                        _searchController.clear();
                        _load();
                      },
                      icon: const Icon(Icons.close_rounded),
                    ),
              fillColor: Colors.white,
            ),
          );
          final actions = Wrap(
            alignment: desktop ? WrapAlignment.end : WrapAlignment.start,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 9,
            runSpacing: 8,
            children: [
              _ToolbarButton(
                icon: _favoritesMode
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded,
                label: 'Người chăm sóc yêu thích',
                active: _favoritesMode,
                onTap: _toggleFavoritesMode,
              ),
              Text(
                '${_visibleItems.length} hồ sơ',
                style: const TextStyle(
                  color: CareNestColors.muted,
                  fontWeight: FontWeight.w800,
                ),
              ),
              FilledButton.icon(
                onPressed: () =>
                    _notify('Trang gói đăng ký đang được hoàn thiện.'),
                style: FilledButton.styleFrom(
                  backgroundColor: CareNestColors.peach,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(0, 46),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                icon: const Icon(Icons.workspace_premium_outlined, size: 19),
                label: const Text('Gói đăng ký'),
              ),
            ],
          );

          if (desktop) {
            return Row(
              children: [
                tabs,
                const SizedBox(width: 12),
                Expanded(child: search),
                const SizedBox(width: 12),
                actions,
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(children: [tabs, const Spacer()]),
              const SizedBox(height: 10),
              search,
              const SizedBox(height: 10),
              actions,
            ],
          );
        },
      ),
    );
  }

  Widget _buildWorkspace() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final desktop = constraints.maxWidth >= 900;
        return Column(
          children: [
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
                  selected: {_mobileMapMode},
                  onSelectionChanged: (value) => setState(() {
                    _mobileMapMode = value.first;
                    if (!_mobileMapMode) _mapReady = false;
                  }),
                ),
              ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                  ? _ErrorPanel(message: _error!, onRetry: _load)
                  : desktop
                  ? Row(
                      children: [
                        SizedBox(
                          width: math
                              .min(720, constraints.maxWidth * 0.43)
                              .toDouble(),
                          child: _buildList(),
                        ),
                        const VerticalDivider(width: 1, thickness: 1),
                        Expanded(child: _buildMap()),
                      ],
                    )
                  : _mobileMapMode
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
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFCFFFD), Color(0xFFEEF7F1)],
        ),
      ),
      child: Column(
        children: [
          if (_smartMode)
            const _SmartSuggestionBanner()
          else if (_mapAreaFilter)
            _MapAreaBanner(
              onShowAll: () => setState(() => _mapAreaFilter = false),
            ),
          Expanded(
            child: items.isEmpty
                ? _EmptyCaregiverPanel(
                    favoritesMode: _favoritesMode,
                    mapFiltered: _mapAreaFilter,
                    onReset: () {
                      setState(() {
                        _favoritesMode = false;
                        _mapAreaFilter = false;
                        _smartMode = false;
                      });
                      _searchController.clear();
                      _load();
                    },
                  )
                : RefreshIndicator(
                    onRefresh: _load,
                    child: ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(15, 14, 15, 28),
                      itemCount: items.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 13),
                      itemBuilder: (_, index) {
                        final item = items[index];
                        return _CaregiverCard(
                          caregiver: item,
                          selected: item.id == _selectedId,
                          canFavorite: _isFamily,
                          onTap: () => _openDetail(item),
                          onFavorite: () => _toggleFavorite(item),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildMap() {
    final mobile = MediaQuery.sizeOf(context).width < 900;
    final mappedItems = _orderedItems
        .where((item) => item.hasCoordinates)
        .toList(growable: false);
    return Stack(
      children: [
        Positioned.fill(
          child: FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: const LatLng(10.7769, 106.7009),
              initialZoom: 10.5,
              onMapEvent: _onMapEvent,
              onMapReady: () {
                _mapReady = true;
                _fitMapSoon();
              },
            ),
            children: [
              ColorFiltered(
                colorFilter: const ColorFilter.matrix(<double>[
                  0.17,
                  0.57,
                  0.06,
                  0,
                  28,
                  0.17,
                  0.57,
                  0.06,
                  0,
                  28,
                  0.17,
                  0.57,
                  0.06,
                  0,
                  28,
                  0,
                  0,
                  0,
                  1,
                  0,
                ]),
                child: TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.example.carenestapp',
                  maxNativeZoom: 19,
                ),
              ),
              CircleLayer(
                circles: mappedItems
                    .map(
                      (item) => CircleMarker(
                        point: LatLng(item.latitude!, item.longitude!),
                        radius: item.maxTravelDistance == null
                            ? 650
                            : item.maxTravelDistance! * 1000.0,
                        useRadiusInMeter: true,
                        color: CareNestColors.forest.withValues(alpha: 0.09),
                        borderColor: CareNestColors.forest.withValues(
                          alpha: 0.27,
                        ),
                        borderStrokeWidth: 1.4,
                      ),
                    )
                    .toList(growable: false),
              ),
              MarkerLayer(
                markers: mappedItems
                    .map(
                      (item) => Marker(
                        point: LatLng(item.latitude!, item.longitude!),
                        width: 54,
                        height: 64,
                        child: GestureDetector(
                          onTap: () => _openDetail(item),
                          child: _CaregiverMapPin(
                            selected: item.id == _selectedId,
                            verified: item.isVerified,
                          ),
                        ),
                      ),
                    )
                    .toList(growable: false),
              ),
              const RichAttributionWidget(
                attributions: [
                  TextSourceAttribution('© OpenStreetMap contributors'),
                ],
              ),
            ],
          ),
        ),
        Positioned(
          top: 16,
          left: mobile ? null : 16,
          right: mobile ? 14 : null,
          child: mobile
              ? Material(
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
                        IconButton(
                          onPressed: () => _zoom(1),
                          tooltip: 'Phóng to bản đồ',
                          constraints: const BoxConstraints.tightFor(
                            width: 46,
                            height: 46,
                          ),
                          icon: const Icon(
                            Icons.add_rounded,
                            color: CareNestColors.forest,
                          ),
                        ),
                        Container(
                          width: 32,
                          height: 1,
                          color: CareNestColors.border,
                        ),
                        IconButton(
                          onPressed: () => _zoom(-1),
                          tooltip: 'Thu nhỏ bản đồ',
                          constraints: const BoxConstraints.tightFor(
                            width: 46,
                            height: 46,
                          ),
                          icon: const Icon(
                            Icons.remove_rounded,
                            color: CareNestColors.forest,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : Column(
                  children: [
                    _MapControlButton(
                      icon: Icons.add_rounded,
                      onTap: () => _zoom(1),
                    ),
                    const SizedBox(height: 6),
                    _MapControlButton(
                      icon: Icons.remove_rounded,
                      onTap: () => _zoom(-1),
                    ),
                  ],
                ),
        ),
        if (mappedItems.isEmpty)
          const Center(
            child: Card(
              child: Padding(
                padding: EdgeInsets.all(18),
                child: Text('Các hồ sơ hiện tại chưa có tọa độ trên bản đồ.'),
              ),
            ),
          ),
      ],
    );
  }
}

class _CaregiverPageHeader extends StatelessWidget {
  const _CaregiverPageHeader({
    required this.user,
    required this.onHome,
    required this.onJobs,
    required this.onBlog,
    required this.onFaq,
  });

  final AuthenticatedUser? user;
  final VoidCallback onHome;
  final VoidCallback onJobs;
  final VoidCallback onBlog;
  final VoidCallback onFaq;

  @override
  Widget build(BuildContext context) {
    final mobile = MediaQuery.sizeOf(context).width < 980;
    return Container(
      height: 76,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(bottom: BorderSide(color: CareNestColors.border)),
        boxShadow: mobile
            ? null
            : [
                BoxShadow(
                  color: CareNestColors.ink.withValues(alpha: 0.06),
                  blurRadius: 20,
                  offset: const Offset(0, 6),
                ),
              ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final desktop = constraints.maxWidth >= 980;
          if (!desktop) {
            return Row(
              children: [
                IconButton(
                  onPressed: onHome,
                  tooltip: 'Quay lại',
                  icon: const Icon(Icons.arrow_back_rounded),
                ),
                const SizedBox(width: 6),
                const CareNestBrand(compact: true),
                const Spacer(),
                if (constraints.maxWidth >= 680) ...[
                  const Icon(
                    Icons.people_alt_outlined,
                    color: CareNestColors.forest,
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'Tìm người chăm sóc',
                    style: TextStyle(
                      color: CareNestColors.forest,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(width: 24),
                ],
                if (user == null)
                  IconButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const LoginScreen(),
                      ),
                    ),
                    tooltip: 'Đăng nhập',
                    icon: const Icon(Icons.login_rounded),
                  )
                else ...[
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: CareNestColors.mist,
                    backgroundImage: user!.avatarUrl == null
                        ? null
                        : NetworkImage(user!.avatarUrl!),
                    child: user!.avatarUrl == null
                        ? Text(
                            user!.initial,
                            style: const TextStyle(
                              color: CareNestColors.forest,
                              fontWeight: FontWeight.w800,
                            ),
                          )
                        : null,
                  ),
                  if (constraints.maxWidth >= 520) ...[
                    const SizedBox(width: 10),
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user!.displayName,
                          style: const TextStyle(
                            color: CareNestColors.ink,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          user!.roleLabel,
                          style: const TextStyle(
                            color: CareNestColors.muted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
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
                      color: CareNestColors.ink.withValues(alpha: 0.08),
                      blurRadius: 18,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _NavButton(label: 'Trang chủ', onTap: onHome),
                    _NavButton(label: 'Tìm công việc', onTap: onJobs),
                    _NavButton(
                      label: 'Tìm người chăm sóc',
                      onTap: () {},
                      active: true,
                    ),
                    _NavButton(label: 'Blog', onTap: onBlog),
                    _NavButton(label: 'Hỏi đáp', onTap: onFaq),
                  ],
                ),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: user == null
                    ? OutlinedButton.icon(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const LoginScreen(),
                          ),
                        ),
                        icon: const Icon(Icons.login_rounded, size: 18),
                        label: const Text('Đăng nhập'),
                      )
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            onPressed: () {},
                            tooltip: 'Thông báo',
                            icon: const Icon(Icons.notifications_none_rounded),
                          ),
                          const SizedBox(width: 5),
                          CircleAvatar(
                            radius: 19,
                            backgroundColor: CareNestColors.forest,
                            child: Text(
                              user!.initial,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            user!.displayName,
                            style: const TextStyle(
                              color: CareNestColors.ink,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.label,
    required this.onTap,
    this.active = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return TextButton(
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
}

class _DiscoveryTabs extends StatelessWidget {
  const _DiscoveryTabs({
    required this.smartMode,
    required this.onAll,
    required this.onSmart,
  });

  final bool smartMode;
  final VoidCallback onAll;
  final VoidCallback onSmart;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFF4F8F6),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: CareNestColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _DiscoveryTab(
            icon: Icons.list_rounded,
            label: 'Tất cả',
            active: !smartMode,
            onTap: onAll,
          ),
          _DiscoveryTab(
            icon: Icons.auto_awesome_rounded,
            label: 'Gợi ý thông minh',
            active: smartMode,
            onTap: onSmart,
          ),
        ],
      ),
    );
  }
}

class _DiscoveryTab extends StatelessWidget {
  const _DiscoveryTab({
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
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(11),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
        decoration: BoxDecoration(
          color: active ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(11),
          border: active ? Border.all(color: CareNestColors.forest) : null,
          boxShadow: active
              ? [
                  BoxShadow(
                    color: CareNestColors.forest.withValues(alpha: 0.12),
                    blurRadius: 12,
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 17, color: CareNestColors.forest),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                color: CareNestColors.forestDark,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ToolbarButton extends StatelessWidget {
  const _ToolbarButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.active = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 46),
        foregroundColor: active ? CareNestColors.danger : CareNestColors.forest,
        backgroundColor: active
            ? const Color(0xFFFFF0F2)
            : const Color(0xFFF7FBF9),
        side: BorderSide(
          color: active
              ? CareNestColors.danger.withValues(alpha: 0.28)
              : CareNestColors.border,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      ),
      icon: Icon(icon, size: 18),
      label: Text(label),
    );
  }
}

class _CaregiverCard extends StatelessWidget {
  const _CaregiverCard({
    required this.caregiver,
    required this.selected,
    required this.canFavorite,
    required this.onTap,
    required this.onFavorite,
  });

  final CaregiverDiscoveryItem caregiver;
  final bool selected;
  final bool canFavorite;
  final VoidCallback onTap;
  final VoidCallback onFavorite;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(25),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.all(17),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: selected
                  ? [Colors.white, const Color(0xFFEAF5EF)]
                  : [Colors.white, const Color(0xFFFAFDFC)],
            ),
            borderRadius: BorderRadius.circular(25),
            border: Border.all(
              color: selected ? CareNestColors.forest : CareNestColors.border,
              width: selected ? 1.6 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: CareNestColors.ink.withValues(
                  alpha: selected ? 0.1 : 0.05,
                ),
                blurRadius: selected ? 25 : 18,
                offset: const Offset(0, 9),
              ),
            ],
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxWidth < 470;
              final avatar = _CaregiverAvatar(
                caregiver: caregiver,
                size: compact ? 76 : 96,
              );
              final body = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              caregiver.fullName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: CareNestColors.ink,
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Row(
                              children: [
                                const Icon(
                                  Icons.location_on_outlined,
                                  size: 15,
                                  color: CareNestColors.forest,
                                ),
                                const SizedBox(width: 3),
                                Expanded(
                                  child: Text(
                                    caregiver.locationLabel,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: CareNestColors.forest,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          _SalaryBadge(label: caregiver.salaryLabel),
                          const SizedBox(height: 7),
                          if (canFavorite)
                            IconButton.filledTonal(
                              tooltip: caregiver.isFavorite
                                  ? 'Bỏ yêu thích'
                                  : 'Yêu thích',
                              onPressed: onFavorite,
                              style: IconButton.styleFrom(
                                backgroundColor: caregiver.isFavorite
                                    ? const Color(0xFFFFE9EC)
                                    : Colors.white,
                                foregroundColor: caregiver.isFavorite
                                    ? CareNestColors.danger
                                    : CareNestColors.muted,
                                side: const BorderSide(
                                  color: CareNestColors.border,
                                ),
                              ),
                              icon: Icon(
                                caregiver.isFavorite
                                    ? Icons.favorite_rounded
                                    : Icons.favorite_border_rounded,
                                size: 19,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    caregiver.bio ?? 'Hồ sơ người chăm sóc đang được cập nhật thêm thông tin giới thiệu.',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: CareNestColors.muted,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 11),
                  Wrap(
                    spacing: 7,
                    runSpacing: 7,
                    children: [
                      if (caregiver.isVerified)
                        const _InfoChip(
                          icon: Icons.verified_rounded,
                          label: 'Đã xác minh',
                          emphasized: true,
                        ),
                      if (caregiver.age != null)
                        _InfoChip(label: '${caregiver.age} tuổi'),
                      _InfoChip(label: caregiver.experienceLabel),
                      if ((caregiver.averageRating ?? 0) > 0)
                        _InfoChip(
                          icon: Icons.star_rounded,
                          label:
                              '${caregiver.averageRating!.toStringAsFixed(1)} (${caregiver.totalReviews})',
                        ),
                    ],
                  ),
                  if (caregiver.skills.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 7,
                      runSpacing: 7,
                      children: caregiver.skills
                          .take(4)
                          .map((skill) => _SkillChip(label: skill.name))
                          .toList(growable: false),
                    ),
                  ],
                ],
              );

              if (compact) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [avatar, const SizedBox(height: 13), body],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  avatar,
                  const SizedBox(width: 16),
                  Expanded(child: body),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _CaregiverAvatar extends StatelessWidget {
  const _CaregiverAvatar({required this.caregiver, required this.size});

  final CaregiverDiscoveryItem caregiver;
  final double size;

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      color: const Color(0xFFDDECE4),
      alignment: Alignment.center,
      child: Text(
        caregiver.fullName.trim().isEmpty
            ? 'C'
            : caregiver.fullName.trim()[0].toUpperCase(),
        style: TextStyle(
          color: CareNestColors.forest,
          fontSize: size * 0.42,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
    return Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.26),
        border: Border.all(color: Colors.white, width: 4),
        boxShadow: [
          BoxShadow(
            color: CareNestColors.ink.withValues(alpha: 0.14),
            blurRadius: 20,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: caregiver.avatarUrl == null
          ? fallback
          : Image.network(
              caregiver.avatarUrl!,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => fallback,
            ),
    );
  }
}

class _SalaryBadge extends StatelessWidget {
  const _SalaryBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 190),
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
      decoration: BoxDecoration(
        color: CareNestColors.cream,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: CareNestColors.forestDark,
          fontSize: 11,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({this.icon, required this.label, this.emphasized = false});

  final IconData? icon;
  final String label;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: emphasized ? const Color(0xFFEAF5EF) : const Color(0xFFF6F9F8),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: emphasized
              ? CareNestColors.forest.withValues(alpha: 0.25)
              : CareNestColors.border,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: CareNestColors.forest),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: const TextStyle(
              color: CareNestColors.ink,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _SkillChip extends StatelessWidget {
  const _SkillChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: CareNestColors.border),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: CareNestColors.forestDark,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _CaregiverMapPin extends StatelessWidget {
  const _CaregiverMapPin({required this.selected, required this.verified});

  final bool selected;
  final bool verified;

  @override
  Widget build(BuildContext context) {
    final color = selected ? CareNestColors.peach : CareNestColors.forest;
    return Stack(
      alignment: Alignment.topCenter,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 170),
          width: selected ? 38 : 32,
          height: selected ? 38 : 32,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 3),
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.34),
                blurRadius: 16,
                offset: const Offset(0, 7),
              ),
            ],
          ),
          child: Icon(
            verified ? Icons.verified_rounded : Icons.elderly_rounded,
            color: Colors.white,
            size: selected ? 20 : 17,
          ),
        ),
        Positioned(
          top: selected ? 31 : 27,
          child: Icon(Icons.arrow_drop_down_rounded, color: color, size: 27),
        ),
      ],
    );
  }
}

class _MapControlButton extends StatelessWidget {
  const _MapControlButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 5,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          width: 42,
          height: 42,
          child: Icon(icon, color: CareNestColors.forestDark),
        ),
      ),
    );
  }
}

class _CaregiverDetailContent extends StatelessWidget {
  const _CaregiverDetailContent({
    required this.caregiver,
    required this.canInteract,
    required this.onFavorite,
    required this.onViewProfile,
  });

  final CaregiverDiscoveryItem caregiver;
  final bool canInteract;
  final VoidCallback onFavorite;
  final VoidCallback onViewProfile;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(28),
      clipBehavior: Clip.antiAlias,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(
            right: BorderSide(color: CareNestColors.peach, width: 5),
          ),
        ),
        child: Stack(
          children: [
            SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(0, 6, 44, 18),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final compact = constraints.maxWidth < 540;
                        final avatar = _CaregiverAvatar(
                          caregiver: caregiver,
                          size: compact ? 78 : 94,
                        );
                        final info = Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _VerificationBadge(
                              verified: caregiver.isVerified,
                              label: caregiver.verificationStatusLabel,
                            ),
                            const SizedBox(height: 9),
                            Text(
                              caregiver.fullName,
                              style: const TextStyle(
                                color: CareNestColors.ink,
                                fontSize: 25,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _publicCaregiverAddress(caregiver),
                              style: const TextStyle(
                                color: CareNestColors.muted,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 7,
                              runSpacing: 7,
                              children: [
                                if (caregiver.age != null)
                                  _InfoChip(label: '${caregiver.age} tuổi'),
                                _InfoChip(label: caregiver.experienceLabel),
                                if (caregiver.educationLevelLabel != null)
                                  _InfoChip(
                                    label: caregiver.educationLevelLabel!,
                                  ),
                                _InfoChip(
                                  label: caregiver.salaryLabel,
                                  emphasized: true,
                                ),
                              ],
                            ),
                            if (canInteract) ...[
                              const SizedBox(height: 10),
                              OutlinedButton.icon(
                                onPressed: onFavorite,
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: CareNestColors.peach,
                                  side: const BorderSide(
                                    color: CareNestColors.peach,
                                  ),
                                  visualDensity: VisualDensity.compact,
                                ),
                                icon: Icon(
                                  caregiver.isFavorite
                                      ? Icons.favorite_rounded
                                      : Icons.favorite_border_rounded,
                                  size: 17,
                                ),
                                label: Text(
                                  caregiver.isFavorite
                                      ? 'Đã yêu thích'
                                      : 'Yêu thích',
                                ),
                              ),
                            ],
                          ],
                        );
                        return compact
                            ? Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  avatar,
                                  const SizedBox(height: 14),
                                  info,
                                ],
                              )
                            : Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  avatar,
                                  const SizedBox(width: 18),
                                  Expanded(child: info),
                                ],
                              );
                      },
                    ),
                  ),
                  const Divider(height: 1, color: CareNestColors.border),
                  const SizedBox(height: 16),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final introduction = _DetailSection(
                        title: 'Giới thiệu',
                        child: Text(
                          caregiver.bio ??
                              'Người chăm sóc chưa cập nhật giới thiệu.',
                          style: const TextStyle(
                            color: CareNestColors.muted,
                            fontSize: 14,
                            height: 1.55,
                          ),
                        ),
                      );
                      final activity = _DetailSection(
                        title: 'Thông tin hoạt động',
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _ProfileDetailItem(
                              label: 'Khu vực',
                              value: _publicCaregiverAddress(caregiver),
                            ),
                            const SizedBox(height: 12),
                            _ProfileDetailItem(
                              label: 'Bán kính di chuyển',
                              value: caregiver.maxTravelDistance == null
                                  ? 'Chưa cập nhật'
                                  : '${caregiver.maxTravelDistance} km',
                            ),
                            const SizedBox(height: 12),
                            _ProfileDetailItem(
                              label: 'Đánh giá',
                              value: (caregiver.averageRating ?? 0) <= 0
                                  ? 'Chưa có đánh giá'
                                  : '${caregiver.averageRating!.toStringAsFixed(1)}/5 từ ${caregiver.totalReviews} đánh giá',
                            ),
                          ],
                        ),
                      );
                      if (constraints.maxWidth < 580) {
                        return Column(
                          children: [
                            introduction,
                            const SizedBox(height: 12),
                            activity,
                          ],
                        );
                      }
                      return IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(child: introduction),
                            const SizedBox(width: 12),
                            Expanded(child: activity),
                          ],
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  _DetailSection(
                    title: 'Kỹ năng nổi bật',
                    child: caregiver.skills.isEmpty
                        ? const Text('Chưa cập nhật kỹ năng.')
                        : Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: caregiver.skills
                                .map(
                                  (skill) => _SkillChip(
                                    label: skill.proficiencyLabel == null
                                        ? skill.name
                                        : '${skill.name}   ${skill.proficiencyLabel}',
                                  ),
                                )
                                .toList(growable: false),
                          ),
                  ),
                  const SizedBox(height: 12),
                  _DetailSection(
                    title: 'Lịch rảnh',
                    child: _CaregiverAvailabilityGrid(
                      slots: caregiver.availabilitySlots,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    alignment: WrapAlignment.end,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: onViewProfile,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: CareNestColors.peach,
                          side: const BorderSide(color: CareNestColors.peach),
                        ),
                        icon: const Icon(Icons.visibility_outlined, size: 18),
                        label: const Text('Xem hồ sơ đầy đủ'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Positioned(
              top: 12,
              right: 12,
              child: IconButton.outlined(
                onPressed: () => Navigator.pop(context),
                style: IconButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: CareNestColors.muted,
                  side: const BorderSide(color: CareNestColors.peach),
                ),
                icon: const Icon(Icons.close_rounded),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _publicCaregiverAddress(CaregiverDiscoveryItem caregiver) {
  final location = [
    caregiver.ward,
    caregiver.district,
    caregiver.city,
  ].whereType<String>().where((part) => part.trim().isNotEmpty).join(', ');
  return location.isEmpty ? caregiver.locationLabel : location;
}

class _VerificationBadge extends StatelessWidget {
  const _VerificationBadge({required this.verified, this.label});

  final bool verified;
  final String? label;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: verified ? const Color(0xFFFFF2E7) : const Color(0xFFF3F6F4),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Text(
          verified ? 'Đã xác minh danh tính' : (label ?? 'Đang cập nhật'),
          style: TextStyle(
            color: verified ? CareNestColors.peach : CareNestColors.muted,
            fontSize: 11,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

class _ProfileDetailItem extends StatelessWidget {
  const _ProfileDetailItem({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: const TextStyle(
            color: CareNestColors.muted,
            fontSize: 10,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.4,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            color: CareNestColors.ink,
            fontSize: 13,
            height: 1.35,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _CaregiverAvailabilityGrid extends StatelessWidget {
  const _CaregiverAvailabilityGrid({required this.slots});

  final List<CaregiverAvailabilitySlot> slots;

  static const _days = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];
  static const _times = ['Sáng', 'Chiều', 'Tối', 'Đêm'];

  @override
  Widget build(BuildContext context) {
    final selected = slots
        .map((slot) => '${slot.dayOfWeek}-${slot.timeSlot}')
        .toSet();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (slots.isEmpty)
          const Padding(
            padding: EdgeInsets.only(bottom: 10),
            child: Text(
              'Người chăm sóc chưa cập nhật lịch rảnh.',
              style: TextStyle(color: CareNestColors.muted),
            ),
          ),
        Table(
          columnWidths: const {
            0: FixedColumnWidth(52),
            1: FlexColumnWidth(),
            2: FlexColumnWidth(),
            3: FlexColumnWidth(),
            4: FlexColumnWidth(),
            5: FlexColumnWidth(),
            6: FlexColumnWidth(),
            7: FlexColumnWidth(),
          },
          defaultVerticalAlignment: TableCellVerticalAlignment.middle,
          children: [
            TableRow(
              children: [
                const SizedBox(height: 30),
                ..._days.map(
                  (day) => Center(
                    child: Text(
                      day,
                      style: const TextStyle(
                        color: CareNestColors.muted,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            for (var time = 0; time < _times.length; time++)
              TableRow(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Text(
                      _times[time],
                      style: const TextStyle(
                        color: CareNestColors.ink,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  for (var day = 0; day < _days.length; day++)
                    Center(
                      child: _ScheduleDot(
                        active: selected.contains('$day-$time'),
                      ),
                    ),
                ],
              ),
          ],
        ),
      ],
    );
  }
}

class _ScheduleDot extends StatelessWidget {
  const _ScheduleDot({required this.active});

  final bool active;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 31,
      height: 31,
      margin: const EdgeInsets.symmetric(vertical: 3),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: active ? CareNestColors.peach : Colors.white,
        border: Border.all(
          color: active ? CareNestColors.peach : CareNestColors.border,
        ),
        boxShadow: active
            ? [
                BoxShadow(
                  color: CareNestColors.peach.withValues(alpha: 0.25),
                  blurRadius: 8,
                ),
              ]
            : null,
      ),
      child: active
          ? const Icon(Icons.check_rounded, color: Colors.white, size: 18)
          : null,
    );
  }
}

class _DetailSection extends StatelessWidget {
  const _DetailSection({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(19),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FBF9),
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: CareNestColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: CareNestColors.ink,
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    this.last = false,
  });

  final String label;
  final String value;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        border: last
            ? null
            : const Border(bottom: BorderSide(color: CareNestColors.border)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 150,
            child: Text(
              label,
              style: const TextStyle(
                color: CareNestColors.muted,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: CareNestColors.ink,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SmartSuggestionBanner extends StatelessWidget {
  const _SmartSuggestionBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(15, 13, 15, 0),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFE8F4ED), Color(0xFFFFF3E8)],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: CareNestColors.border),
      ),
      child: const Row(
        children: [
          Icon(Icons.auto_awesome_rounded, color: CareNestColors.forest),
          SizedBox(width: 9),
          Expanded(
            child: Text(
              'Đang ưu tiên hồ sơ đã xác minh, có đánh giá tốt và nhiều kinh nghiệm.',
              style: TextStyle(
                color: CareNestColors.forestDark,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MapAreaBanner extends StatelessWidget {
  const _MapAreaBanner({required this.onShowAll});

  final VoidCallback onShowAll;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(15, 13, 15, 0),
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
      decoration: BoxDecoration(
        color: const Color(0xFFEAF5EF),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const Icon(Icons.map_outlined, color: CareNestColors.forest),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              'Đang hiển thị người chăm sóc trong vùng bản đồ.',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          TextButton(onPressed: onShowAll, child: const Text('Xem tất cả')),
        ],
      ),
    );
  }
}

class _EmptyCaregiverPanel extends StatelessWidget {
  const _EmptyCaregiverPanel({
    required this.favoritesMode,
    required this.mapFiltered,
    required this.onReset,
  });

  final bool favoritesMode;
  final bool mapFiltered;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.manage_search_rounded,
              size: 58,
              color: CareNestColors.leaf,
            ),
            const SizedBox(height: 13),
            Text(
              favoritesMode
                  ? 'Bạn chưa lưu người chăm sóc nào'
                  : mapFiltered
                  ? 'Không có người chăm sóc trong vùng này'
                  : 'Chưa tìm thấy người chăm sóc phù hợp',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: CareNestColors.ink,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Hãy thay đổi khu vực trên bản đồ hoặc thử từ khóa khác.',
              textAlign: TextAlign.center,
              style: TextStyle(color: CareNestColors.muted),
            ),
            const SizedBox(height: 16),
            OutlinedButton(onPressed: onReset, child: const Text('Xem tất cả')),
          ],
        ),
      ),
    );
  }
}

class _ErrorPanel extends StatelessWidget {
  const _ErrorPanel({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              size: 54,
              color: CareNestColors.danger,
            ),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 14),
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
}

String _dayVietnamese(int day) => switch (day) {
  0 => 'Thứ 2',
  1 => 'Thứ 3',
  2 => 'Thứ 4',
  3 => 'Thứ 5',
  4 => 'Thứ 6',
  5 => 'Thứ 7',
  6 => 'Chủ nhật',
  _ => 'Ngày ${day + 1}',
};

String _slotVietnamese(int slot) => switch (slot) {
  0 => 'Buổi sáng',
  1 => 'Buổi chiều',
  2 => 'Buổi tối',
  3 => 'Qua đêm',
  _ => 'Khung giờ $slot',
};
