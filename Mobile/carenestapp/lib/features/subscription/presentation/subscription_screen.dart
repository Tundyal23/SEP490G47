import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/carenest_account_trigger.dart';
import '../../../shared/widgets/site_chrome.dart';
import '../../auth/presentation/login_screen.dart';
import '../data/subscription_service.dart';
import '../data/subscription_platform.dart';
import '../models/subscription_models.dart';
import '../widgets/subscription_components.dart';
import 'payment_result_screen.dart';

class SubscriptionScreen extends StatefulWidget {
  const SubscriptionScreen({super.key, this.service});
  final SubscriptionService? service;
  @override
  State<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends State<SubscriptionScreen> {
  late final service = widget.service ?? SubscriptionService();
  SubscriptionContext? data;
  TransactionPage? transactions;
  List<OwnSubscription> history = [];
  String? error, historyError, actionError;
  bool loading = true, busy = false, historyLoading = false;
  String? pendingPlan;
  @override
  void initState() {
    super.initState();
    load();
  }

  void fail(Object e, {bool history = false, bool action = false}) {
    if (!mounted) return;
    if (e is ApiException && e.unauthorized) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (_) => false,
      );
      return;
    }
    setState(() {
      if (action) {
        actionError = e.toString();
      } else if (history) {
        historyError = e.toString();
      } else {
        error = e.toString();
      }
    });
  }

  Future<void> load() async {
    if (busy) return;
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final value = await service.context();
      if (!mounted) return;
      if (!['Family', 'Caregiver'].contains(value.role)) {
        throw const ApiException(
          'Tài khoản này không có quyền sử dụng gói dịch vụ.',
        );
      }
      setState(() => data = value);
      await loadTransactions(1);
    } catch (e) {
      fail(e);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> loadTransactions(int page) async {
    if (historyLoading) return;
    setState(() {
      historyLoading = true;
      historyError = null;
    });
    try {
      final result = await service.transactions(page);
      final subscriptions = await service.history();
      if (!mounted) return;
      setState(() {
        transactions = result;
        history = subscriptions;
      });
    } catch (e) {
      fail(e, history: true);
    } finally {
      if (mounted) setState(() => historyLoading = false);
    }
  }

  Future<void> purchase(SubscriptionPlan plan) async {
    if (busy ||
        data == null ||
        !data!.canPurchase ||
        (isPlayConsumptionOnly && plan.price > 0)) {
      return;
    }
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          '${plan.price == 0 ? 'Kích hoạt' : 'Đăng ký'} ${plan.name}',
        ),
        content: Text(
          plan.price == 0
              ? 'Gói miễn phí sẽ được kích hoạt sau khi máy chủ xác nhận. Không tự động gia hạn.'
              : '${money(plan.price)} / ${plan.duration} ngày. Gói chỉ được kích hoạt khi máy chủ xác nhận thanh toán. Không tự động gia hạn.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Quay lại'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Tiếp tục'),
          ),
        ],
      ),
    );
    if (yes != true || !mounted || busy) return;
    setState(() {
      busy = true;
      pendingPlan = plan.id;
      actionError = null;
    });
    try {
      if (plan.price == 0) {
        await service.subscribeFree(plan.id);
      } else {
        final session = await service.purchase(plan.id);
        if (!mounted) return;
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => PaymentResultScreen(
              transactionId: session.id,
              session: session,
              service: service,
              returnToCaller: true,
            ),
          ),
        );
      }
    } catch (e) {
      fail(e, action: true);
    } finally {
      if (mounted) {
        setState(() {
          busy = false;
          pendingPlan = null;
        });
        await load();
      }
    }
  }

  Future<void> cancel() async {
    if (busy) return;
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hủy gói đăng ký?'),
        content: const Text(
          'Gói và quyền lợi trả phí sẽ kết thúc ngay sau khi hủy. Hành động này không tự động hoàn tiền. Bạn sẽ trở về quyền lợi mặc định.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Giữ gói'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Xác nhận hủy'),
          ),
        ],
      ),
    );
    if (yes != true || !mounted || busy) return;
    setState(() {
      busy = true;
      actionError = null;
    });
    try {
      await service.cancel();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Đã hủy gói theo xác nhận của máy chủ.'),
          ),
        );
      }
    } catch (e) {
      fail(e, action: true);
    } finally {
      if (mounted) {
        setState(() => busy = false);
        await load();
      }
    }
  }

  Widget title(String badge, String title, String description) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SubscriptionBadge(badge),
      const SizedBox(height: 16),
      Text(title, style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 10),
      Text(
        description,
        style: const TextStyle(color: CareNestColors.muted, height: 1.6),
      ),
      const SizedBox(height: 24),
    ],
  );
  Widget overview() => LayoutBuilder(
    builder: (_, s) {
      final intro = SubscriptionPanel(
        tint: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              data!.role == 'Family'
                  ? 'Gói dịch vụ dành cho gia đình'
                  : 'Gói dịch vụ dành cho người chăm sóc',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 16),
            Text(
              isPlayConsumptionOnly
                  ? 'Theo dõi gói hiện tại và các quyền lợi của tài khoản.'
                  : data!.role == 'Family'
                  ? 'Lựa chọn gói phù hợp để tìm kiếm, kết nối và quản lý nhu cầu chăm sóc người cao tuổi thuận tiện hơn.'
                  : 'Nâng cấp tài khoản để tiếp cận thêm cơ hội chăm sóc và mở rộng khả năng ứng tuyển theo quyền lợi từng gói.',
              style: const TextStyle(color: CareNestColors.muted, height: 1.7),
            ),
            const SizedBox(height: 26),
            Wrap(
              spacing: 8,
              runSpacing: 10,
              children: [
                if (!isPlayConsumptionOnly)
                  SubscriptionBadge('${data!.plans.length} gói đang bán'),
                if (!isPlayConsumptionOnly && data!.paymentAvailable)
                  const SubscriptionBadge('Thanh toán qua PayOS'),
                const SubscriptionBadge('Quyền lợi đồng bộ từ hệ thống'),
              ],
            ),
          ],
        ),
      );
      final current = currentCard();
      return s.maxWidth >= 850
          ? IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(flex: 2, child: intro),
                  const SizedBox(width: 22),
                  Expanded(child: current),
                ],
              ),
            )
          : Column(children: [intro, const SizedBox(height: 20), current]);
    },
  );
  Widget currentCard() {
    final current = data!.current;
    final matchingRole = current?.plan.role == data!.role;
    return SubscriptionPanel(
      dark: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SubscriptionBadge('GÓI CỦA BẠN', dark: true),
          const SizedBox(height: 20),
          Text(
            current == null
                ? 'Quyền lợi miễn phí'
                : matchingRole
                ? current.plan.name
                : 'Gói cần kiểm tra cấu hình',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 27,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            current?.statusLabel ?? 'Mức mặc định của tài khoản',
            style: const TextStyle(color: Colors.white70),
          ),
          const SizedBox(height: 20),
          if (current != null && !matchingRole)
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: Text(
                'Gói đã đăng ký chưa khớp vai trò. Vui lòng liên hệ hỗ trợ để kiểm tra quyền lợi.',
                style: TextStyle(color: Colors.white70),
              ),
            ),
          if (current != null &&
              matchingRole &&
              current.plan.description.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Text(
                current.plan.description,
                style: const TextStyle(color: Colors.white70, height: 1.5),
              ),
            ),
          BenefitList(
            matchingRole ? current!.plan.benefits : data!.defaultBenefits,
            dark: true,
          ),
          if (current != null) ...[
            const SizedBox(height: 10),
            Text(
              'Hiệu lực đến ${dateLabel(current.end)}',
              style: const TextStyle(color: Colors.white),
            ),
            const SizedBox(height: 14),
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: const BorderSide(color: Colors.white38),
                textStyle: const TextStyle(
                  fontFamily: 'Lato',
                  fontFamilyFallback: ['Arial'],
                ),
              ),
              onPressed: busy ? null : cancel,
              child: const Text('Hủy gói đăng ký'),
            ),
          ] else
            const Text(
              'Đây là quyền lợi mặc định, không phải gói đã mua. Không tự động gia hạn.',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 12,
                height: 1.6,
              ),
            ),
        ],
      ),
    );
  }

  Widget planCard(SubscriptionPlan? plan, {bool equalHeight = false}) {
    final current = plan == null
        ? data!.current == null
        : data!.current?.plan.id == plan.id;
    final premium = plan?.premium ?? false;
    final canBuy =
        plan != null &&
        !current &&
        data!.canPurchase &&
        (!isPlayConsumptionOnly || plan.price == 0) &&
        (plan.price == 0 || data!.paymentAvailable);
    return SubscriptionPanel(
      dark: premium,
      tint: plan != null && !premium,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SubscriptionBadge(
            plan == null ? 'MẶC ĐỊNH' : plan.name.toUpperCase(),
            dark: premium,
          ),
          const SizedBox(height: 20),
          Text(
            plan?.name ?? 'Miễn phí',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: premium ? Colors.white : CareNestColors.ink,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            plan?.description ?? 'Quyền lợi cơ bản dành cho tài khoản của bạn.',
            style: TextStyle(
              color: premium ? Colors.white70 : CareNestColors.muted,
              height: 1.6,
            ),
          ),
          const SizedBox(height: 30),
          Text(
            money(plan?.price ?? 0),
            style: TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w700,
              color: premium ? Colors.white : CareNestColors.ink,
            ),
          ),
          Text(
            plan == null ? 'Mức mặc định' : '/ ${plan.duration} ngày',
            style: TextStyle(
              color: premium ? Colors.white70 : CareNestColors.muted,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'QUYỀN LỢI THEO GÓI',
            style: TextStyle(
              fontSize: 11,
              color: premium ? Colors.white70 : CareNestColors.muted,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 16),
          BenefitList(plan?.benefits ?? data!.defaultBenefits, dark: premium),
          if (equalHeight) const Spacer(),
          const SizedBox(height: 22),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              style: FilledButton.styleFrom(
                disabledBackgroundColor: current ? CareNestColors.mist : null,
                disabledForegroundColor: current ? CareNestColors.forest : null,
              ),
              onPressed: busy || !canBuy ? null : () => purchase(plan),
              child: Text(
                pendingPlan == plan?.id && busy
                    ? 'Đang xử lý…'
                    : current
                    ? 'Gói hiện tại của bạn'
                    : plan == null
                    ? 'Quyền lợi mặc định'
                    : 'Đăng ký ${plan.name}',
              ),
            ),
          ),
          if (plan != null && !current && !canBuy && !isPlayConsumptionOnly)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                data!.blockedReason ??
                    'Thanh toán trực tuyến hiện chưa sẵn sàng.',
                style: TextStyle(
                  color: premium ? Colors.white70 : CareNestColors.muted,
                  fontSize: 12,
                  height: 1.5,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget plans() => SubscriptionPanel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        title(
          'BẢNG GÓI',
          'Lựa chọn phù hợp với bạn',
          'Giá và quyền lợi được cập nhật theo cấu hình hệ thống. Không tự động gia hạn.',
        ),
        if (!isPlayConsumptionOnly && data!.hasUnmappedPlans)
          const Padding(
            padding: EdgeInsets.only(bottom: 18),
            child: Text(
              'Một số gói chưa được cấu hình đúng vai trò nên chưa thể đăng ký. Vui lòng liên hệ quản trị viên.',
              style: TextStyle(color: CareNestColors.muted),
            ),
          ),
        if (!isPlayConsumptionOnly && data!.plans.isEmpty)
          const Padding(
            padding: EdgeInsets.only(bottom: 18),
            child: Text(
              'Hiện chưa có gói trả phí phù hợp với vai trò của bạn.',
            ),
          ),
        LayoutBuilder(
          builder: (_, s) {
            final count = s.maxWidth >= 1000
                ? 3
                : s.maxWidth >= 640
                ? 2
                : 1;
            final cards = <SubscriptionPlan?>[
              null,
              ...data!.plans.where(
                (plan) => !isPlayConsumptionOnly || plan.price == 0,
              ),
            ];
            if (count == 1) {
              return Column(
                children: [
                  for (final plan in cards)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 18),
                      child: planCard(plan),
                    ),
                ],
              );
            }
            return Column(
              children: [
                for (var start = 0; start < cards.length; start += count)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 18),
                    child: IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (var offset = 0; offset < count; offset++) ...[
                            if (offset > 0) const SizedBox(width: 18),
                            Expanded(
                              child: start + offset < cards.length
                                  ? planCard(
                                      cards[start + offset],
                                      equalHeight: true,
                                    )
                                  : const SizedBox(),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    ),
  );
  Future<void> openTransaction(String id) async {
    if (busy || isPlayConsumptionOnly) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PaymentResultScreen(
          transactionId: id,
          service: service,
          returnToCaller: true,
        ),
      ),
    );
    if (mounted) await load();
  }

  Widget transactionCard(SubscriptionTransaction item) => Container(
    key: ValueKey('subscription-transaction-${item.id}'),
    width: double.infinity,
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: CareNestColors.mist,
      border: Border.all(color: CareNestColors.border),
      borderRadius: BorderRadius.circular(18),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 16,
          runSpacing: 10,
          children: [
            Text(
              item.name,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            PaymentStatusBadge(item.status),
            Text(
              money(item.amount),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SelectableText(
          'Mã giao dịch: ${item.reference ?? item.id}',
          style: const TextStyle(color: CareNestColors.muted, fontSize: 13),
        ),
        const SizedBox(height: 8),
        Text(
          'Ngày tạo: ${dateLabel(item.created)}${item.completed == null ? '' : ' • Thanh toán: ${dateLabel(item.completed)}'}',
          style: const TextStyle(color: CareNestColors.muted),
        ),
        if (item.start != null)
          Text('Thời hạn: ${dateLabel(item.start)} – ${dateLabel(item.end)}'),
        const SizedBox(height: 8),
        if (!isPlayConsumptionOnly)
          TextButton(
            onPressed: busy ? null : () => openTransaction(item.id),
            child: const Text('Xem trạng thái thanh toán'),
          ),
      ],
    ),
  );
  Widget historySection() => SubscriptionPanel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        title(
          'GIAO DỊCH',
          'Lịch sử thanh toán',
          'Theo dõi các giao dịch mua gói dịch vụ, trạng thái thanh toán và thời gian sử dụng gói của bạn.',
        ),
        if (historyLoading)
          const Center(child: CircularProgressIndicator())
        else if (historyError != null) ...[
          Text(
            historyError!,
            style: const TextStyle(color: CareNestColors.danger),
          ),
          TextButton(
            onPressed: () => loadTransactions(transactions?.page ?? 1),
            child: const Text('Thử tải lại lịch sử'),
          ),
        ] else if (transactions != null) ...[
          if (transactions!.items.isEmpty)
            const Text('Bạn chưa có giao dịch thanh toán nào.'),
          for (final item in transactions!.items) transactionCard(item),
          const SizedBox(height: 12),
          Row(
            children: [
              TextButton(
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                ),
                onPressed: transactions!.page > 1
                    ? () => loadTransactions(transactions!.page - 1)
                    : null,
                child: const Text('Trang trước'),
              ),
              Expanded(
                child: Text(
                  'Trang ${transactions!.page}',
                  textAlign: TextAlign.center,
                ),
              ),
              TextButton(
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                ),
                onPressed: transactions!.hasMore
                    ? () => loadTransactions(transactions!.page + 1)
                    : null,
                child: const Text('Trang sau'),
              ),
            ],
          ),
        ],
        if (history.any((s) => !s.active)) ...[
          const Divider(height: 32),
          const Text(
            'Lịch sử gói đăng ký',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          for (final sub in history.where((s) => !s.active))
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                '${sub.plan.name} • ${sub.statusLabel} • ${dateLabel(sub.start)} – ${dateLabel(sub.end)}',
              ),
            ),
        ],
      ],
    ),
  );

  Widget _pageBody(Widget content) => SingleChildScrollView(
    physics: const AlwaysScrollableScrollPhysics(),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            MediaQuery.sizeOf(context).width < 600 ? 16 : 32,
            28,
            MediaQuery.sizeOf(context).width < 600 ? 16 : 32,
            46,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1200),
              child: content,
            ),
          ),
        ),
        const CareNestSiteFooter(),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: CareNestColors.mist,
    appBar: PreferredSize(
      preferredSize: Size.fromHeight(
        CareNestSiteHeader.preferredHeight(context),
      ),
      child: CareNestSiteHeader(
        onBack: () => Navigator.of(context).pop(),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: 'Tải lại',
              onPressed: busy || loading ? null : load,
              icon: const Icon(Icons.refresh_rounded),
            ),
            const CareNestSessionAccountTrigger(),
          ],
        ),
        mobileTrailing: const CareNestSessionAccountTrigger(),
      ),
    ),
    body: loading
        ? _pageBody(
            const SizedBox(
              height: 360,
              child: Center(child: CircularProgressIndicator()),
            ),
          )
        : error != null
        ? _pageBody(
            SizedBox(
              height: 360,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(error!, textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    FilledButton(onPressed: load, child: const Text('Thử lại')),
                  ],
                ),
              ),
            ),
          )
        : data == null
        ? _pageBody(const SizedBox(height: 360))
        : _pageBody(
            Column(
              children: [
                if (actionError != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 18),
                    child: Text(
                      actionError!,
                      style: const TextStyle(color: CareNestColors.danger),
                    ),
                  ),
                overview(),
                const SizedBox(height: 24),
                if (!isPlayConsumptionOnly ||
                    data!.plans.any((plan) => plan.price == 0)) ...[
                  plans(),
                  const SizedBox(height: 24),
                ],
                historySection(),
              ],
            ),
          ),
  );
}
