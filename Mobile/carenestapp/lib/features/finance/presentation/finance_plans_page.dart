import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../admin/presentation/widgets/admin_full_width_table.dart';
import '../../moderator/presentation/widgets/moderator_widgets.dart';
import '../data/finance_plan_service.dart';
import '../models/finance_plan_models.dart';
import 'finance_plan_editor.dart';

class FinancePlansPage extends StatefulWidget {
  const FinancePlansPage({super.key});
  @override
  State<FinancePlansPage> createState() => _FinancePlansPageState();
}

class _FinancePlansPageState extends State<FinancePlansPage> {
  final _service = FinancePlanService();
  final _search = TextEditingController();
  FinancePlanPage? _page;
  String? _role;
  bool? _active;
  String? _error;
  bool _loading = true;
  bool _editing = false;
  FinancePlan? _editingPlan;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load({int page = 1}) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await _service.getPlans(
        search: _search.text,
        targetRole: _role,
        isActive: _active,
        page: page,
      );
      if (mounted) setState(() => _page = result);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Không thể tải danh sách gói dịch vụ.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _run(Future<void> Function() action, String success) async {
    try {
      await action();
      if (!mounted) return;
      _notice(success);
      await _load(page: _page?.page ?? 1);
    } on ApiException catch (e) {
      if (mounted) _notice(e.message, error: true);
    } catch (_) {
      if (mounted) _notice('Không thể hoàn tất thao tác.', error: true);
    }
  }

  void _notice(String message, {bool error = false}) =>
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: error
              ? CareNestColors.danger
              : CareNestColors.forest,
        ),
      );

  @override
  Widget build(BuildContext context) {
    if (_editing) {
      return FinancePlanEditor(
        service: _service,
        plan: _editingPlan,
        onCancel: () => setState(() {
          _editing = false;
          _editingPlan = null;
        }),
        onSaved: () {
          final wasCreating = _editingPlan == null;
          setState(() {
            _editing = false;
            _editingPlan = null;
          });
          _notice(
            wasCreating ? 'Đã tạo gói đăng ký.' : 'Đã cập nhật gói đăng ký.',
          );
          _load(page: _page?.page ?? 1);
        },
      );
    }
    if (_loading && _page == null) {
      return const Padding(
        padding: EdgeInsets.only(top: 120),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    final page = _page;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ModeratorPageHeader(
          title: 'Quản lý',
          highlight: 'gói đăng ký',
          subtitle: 'Tạo và cập nhật gói đăng ký dành cho gia đình hoặc người chăm sóc.',
          actionLabel: 'Thêm gói đăng ký',
          actionIcon: Icons.add_rounded,
          onAction: () => _edit(),
        ),
        const SizedBox(height: 20),
        ModeratorPanel(
          child: Wrap(
            spacing: 12,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 310,
                child: TextField(
                  controller: _search,
                  onSubmitted: (_) => _load(),
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    hintText: 'Tìm tên hoặc mã gói...',
                  ),
                ),
              ),
              SizedBox(
                width: 180,
                child: DropdownButtonFormField<String>(
                  initialValue: _role,
                  decoration: const InputDecoration(labelText: 'Đối tượng'),
                  items: const [
                    DropdownMenuItem(value: '', child: Text('Tất cả')),
                    DropdownMenuItem(value: 'Family', child: Text('Gia đình')),
                    DropdownMenuItem(
                      value: 'Caregiver',
                      child: Text('Người chăm sóc'),
                    ),
                  ],
                  onChanged: (value) => setState(
                    () => _role = value?.isEmpty == true ? null : value,
                  ),
                ),
              ),
              SizedBox(
                width: 170,
                child: DropdownButtonFormField<bool>(
                  initialValue: _active,
                  decoration: const InputDecoration(labelText: 'Trạng thái'),
                  items: const [
                    DropdownMenuItem(value: null, child: Text('Tất cả')),
                    DropdownMenuItem(value: true, child: Text('Hoạt động')),
                    DropdownMenuItem(value: false, child: Text('Đã tắt')),
                  ],
                  onChanged: (value) => setState(() => _active = value),
                ),
              ),
              FilledButton.icon(
                onPressed: _loading ? null : () => _load(),
                icon: const Icon(Icons.search),
                label: const Text('Tìm kiếm'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: ModeratorErrorPanel(
              message: _error!,
              onRetry: () => _load(page: page?.page ?? 1),
            ),
          ),
        if (page != null)
          ModeratorPanel(
            padding: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.all(18),
                  child: Text(
                    'Danh sách gói đăng ký · ${page.total} gói',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                ),
                const Divider(height: 1),
                if (page.items.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(40),
                    child: Center(child: Text('Không có gói phù hợp.')),
                  )
                else
                  AdminFullWidthTable(
                    table: DataTable(
                      columns: const [
                        DataColumn(label: Text('GÓI')),
                        DataColumn(label: Text('ĐỐI TƯỢNG')),
                        DataColumn(label: Text('GIÁ')),
                        DataColumn(label: Text('THỜI HẠN')),
                        DataColumn(label: Text('ĐANG DÙNG')),
                        DataColumn(label: Text('TRẠNG THÁI')),
                        DataColumn(label: Text('THỨ TỰ')),
                        DataColumn(label: Text('THAO TÁC')),
                      ],
                      rows: [
                        for (var index = 0; index < page.items.length; index++)
                          _row(page.items[index], page.items, index),
                      ],
                    ),
                  ),
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: ModeratorPagination(
                    page: page.page,
                    totalPages: page.totalPages,
                    onPageChanged: _loading
                        ? (_) {}
                        : (next) => _load(page: next),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  DataRow _row(FinancePlan plan, List<FinancePlan> plans, int index) => DataRow(
    cells: [
      DataCell(
        SizedBox(
          width: 190,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                plan.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              Text(
                plan.code,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  color: CareNestColors.muted,
                ),
              ),
            ],
          ),
        ),
      ),
      DataCell(
        Text(plan.targetRole == 'Family' ? 'Gia đình' : 'Người chăm sóc'),
      ),
      DataCell(Text(_money(plan.price))),
      DataCell(Text('${plan.durationDays} ngày')),
      DataCell(Text('${plan.activeSubscriberCount}')),
      DataCell(
        ModeratorStatusChip(
          label: plan.isActive ? 'Hoạt động' : 'Đã tắt',
          color: plan.isActive ? CareNestColors.forest : CareNestColors.muted,
        ),
      ),
      DataCell(
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: 'Chuyển lên',
              onPressed: index == 0
                  ? null
                  : () => _swap(plans, index, index - 1),
              icon: const Icon(Icons.arrow_upward, size: 18),
            ),
            Text('${plan.sortOrder}'),
            IconButton(
              tooltip: 'Chuyển xuống',
              onPressed: index == plans.length - 1
                  ? null
                  : () => _swap(plans, index, index + 1),
              icon: const Icon(Icons.arrow_downward, size: 18),
            ),
          ],
        ),
      ),
      DataCell(
        PopupMenuButton<String>(
          tooltip: 'Thao tác',
          onSelected: (value) {
            if (value == 'detail') _detail(plan);
            if (value == 'edit') _edit(plan);
            if (value == 'status') _toggle(plan);
          },
          itemBuilder: (_) => [
            const PopupMenuItem(value: 'detail', child: Text('Xem chi tiết')),
            const PopupMenuItem(value: 'edit', child: Text('Chỉnh sửa')),
            PopupMenuItem(
              value: 'status',
              child: Text(plan.isActive ? 'Tắt gói' : 'Bật gói'),
            ),
          ],
          child: const Icon(Icons.more_vert),
        ),
      ),
    ],
  );

  Future<void> _swap(List<FinancePlan> plans, int first, int second) => _run(
    () => _service.updateOrder([
      _withOrder(plans[first], plans[second].sortOrder),
      _withOrder(plans[second], plans[first].sortOrder),
    ]),
    'Đã cập nhật thứ tự hiển thị.',
  );

  FinancePlan _withOrder(FinancePlan plan, int order) => FinancePlan(
    id: plan.id,
    name: plan.name,
    code: plan.code,
    targetRole: plan.targetRole,
    price: plan.price,
    durationDays: plan.durationDays,
    sortOrder: order,
    isActive: plan.isActive,
    activeSubscriberCount: plan.activeSubscriberCount,
  );

  Future<void> _toggle(FinancePlan plan) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(plan.isActive ? 'Tắt gói dịch vụ?' : 'Bật gói dịch vụ?'),
        content: Text(
          'Gói ${plan.name} sẽ ${plan.isActive ? 'ngừng hiển thị cho đăng ký mới' : 'được hiển thị trở lại'}. Gói đã mua của khách hàng không bị xóa.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Xác nhận'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await _run(() async {
        await _service.setActive(plan.id, !plan.isActive);
      }, 'Đã cập nhật trạng thái gói.');
    }
  }

  Future<void> _detail(FinancePlan plan) async {
    try {
      final item = await _service.getDetail(plan.id);
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(item.name),
          content: SizedBox(
            width: 560,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Mã: ${item.code} · ${item.targetRole == 'Family' ? 'Gia đình' : 'Người chăm sóc'}',
                  ),
                  const SizedBox(height: 8),
                  Text(item.description ?? 'Không có mô tả'),
                  const SizedBox(height: 12),
                  Text(
                    'Giá: ${_money(item.price)} · ${item.durationDays} ngày',
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Tính năng',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  ...item.features.map((feature) => Text('• $feature')),
                  const SizedBox(height: 12),
                  if (item.targetRole == 'Family') ...[
                    Text(
                      'Yêu cầu chăm sóc mỗi tháng: ${item.benefits['monthlyCareRequestLimit'] == 0 ? 'Không giới hạn' : item.benefits['monthlyCareRequestLimit'] ?? 0}',
                    ),
                    Text(
                      'Lượt yêu cầu liên hệ mỗi tháng: ${item.benefits['monthlyContactRequestLimit'] == 0 ? 'Không giới hạn' : item.benefits['monthlyContactRequestLimit'] ?? 0}',
                    ),
                    Text(
                      'Thời hạn hiển thị yêu cầu: ${item.benefits['listingDurationDays'] ?? 0} ngày',
                    ),
                  ] else if (item.targetRole == 'Caregiver') ...[
                    Text(
                      'Lượt ứng tuyển mỗi tháng: ${item.benefits['monthlyApplicationLimit'] == 0 ? 'Không giới hạn' : item.benefits['monthlyApplicationLimit'] ?? 0}',
                    ),
                    Text(
                      'Huy hiệu hồ sơ nổi bật: ${item.benefits['featuredBadge'] == true ? 'Có' : 'Không'}',
                    ),
                    Text(
                      'Ưu tiên trong tìm kiếm: ${item.benefits['searchPriority'] == true ? 'Có' : 'Không'}',
                    ),
                  ],
                  Text(
                    '${item.targetRole == 'Family' ? 'Gợi ý người chăm sóc' : 'Gợi ý công việc chăm sóc'}: ${item.canUseRecommendation ? 'Có' : 'Không'}',
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Đóng'),
            ),
          ],
        ),
      );
    } on ApiException catch (e) {
      if (mounted) _notice(e.message, error: true);
    }
  }

  Future<void> _edit([FinancePlan? existing]) async {
    FinancePlan? detail;
    if (existing != null) {
      try {
        detail = await _service.getDetail(existing.id);
      } on ApiException catch (error) {
        if (mounted) _notice(error.message, error: true);
        return;
      } catch (_) {
        if (mounted) _notice('Không thể tải thông tin gói.', error: true);
        return;
      }
    }
    if (!mounted) return;
    setState(() {
      _editingPlan = detail;
      _editing = true;
    });
  }

  String _money(double amount) {
    final digits = amount.round().toString();
    return '${digits.replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (match) => '${match[1]}.')} đ';
  }
}
