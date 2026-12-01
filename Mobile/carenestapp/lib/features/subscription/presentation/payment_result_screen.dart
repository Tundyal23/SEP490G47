import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/site_chrome.dart';
import '../../auth/presentation/login_screen.dart';
import '../data/subscription_service.dart';
import '../data/subscription_platform.dart';
import '../models/subscription_models.dart';
import '../widgets/subscription_components.dart';

class PaymentResultScreen extends StatefulWidget {
  const PaymentResultScreen({
    super.key,
    required this.transactionId,
    this.session,
    this.service,
    this.returnToCaller = false,
    this.pollInterval = const Duration(seconds: 5),
  });
  final String transactionId;
  final PaymentSession? session;
  final SubscriptionService? service;
  final bool returnToCaller;
  final Duration pollInterval;
  @override
  State<PaymentResultScreen> createState() => _PaymentResultScreenState();
}

class _PaymentResultScreenState extends State<PaymentResultScreen>
    with WidgetsBindingObserver {
  late final service = widget.service ?? SubscriptionService();
  Timer? timer;
  PaymentResult? result;
  String? error;
  bool checking = false,
      transferring = false,
      opening = false,
      expiredPolling = false;
  int polls = 0;
  @override
  void initState() {
    super.initState();
    if (isPlayConsumptionOnly) return;
    WidgetsBinding.instance.addObserver(this);
    check();
  }

  @override
  void dispose() {
    timer?.cancel();
    if (!isPlayConsumptionOnly) WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      check(manual: true);
    } else if (state == AppLifecycleState.paused) {
      timer?.cancel();
    }
  }

  void handle(Object e) {
    if (!mounted) return;
    if (e is ApiException && e.unauthorized) {
      timer?.cancel();
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (_) => false,
      );
    } else {
      setState(() => error = e.toString());
    }
  }

  Future<void> check({bool manual = false}) async {
    if (checking || transferring) return;
    timer?.cancel();
    if (manual) {
      polls = 0;
      expiredPolling = false;
    }
    setState(() {
      checking = true;
      error = null;
    });
    try {
      final value = await service.status(widget.transactionId);
      if (!mounted) return;
      setState(() => result = value);
    } catch (e) {
      handle(e);
    } finally {
      if (mounted) {
        setState(() => checking = false);
        if (result?.pending == true && error == null) {
          polls++;
          if (polls < 60) {
            timer = Timer(widget.pollInterval, check);
          } else {
            setState(() => expiredPolling = true);
          }
        }
      }
    }
  }

  Future<void> markTransferred() async {
    if (transferring || checking) return;
    setState(() => transferring = true);
    timer?.cancel();
    try {
      await service.markTransferred(widget.transactionId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Đã ghi nhận. Gói chỉ kích hoạt sau khi cổng thanh toán xác nhận.',
            ),
          ),
        );
      }
    } catch (e) {
      handle(e);
    } finally {
      if (mounted) {
        setState(() => transferring = false);
        await check(manual: true);
      }
    }
  }

  Future<void> openCheckout() async {
    if (opening) return;
    final uri = Uri.tryParse(
      widget.session?.checkout ?? result?.checkout ?? '',
    );
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
      setState(() => error = 'Chưa có đường dẫn thanh toán hợp lệ từ máy chủ.');
      return;
    }
    setState(() => opening = true);
    try {
      if (!await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
        webOnlyWindowName: '_blank',
      )) {
        throw const ApiException(
          'Không mở được trang thanh toán. Bạn có thể sao chép đường dẫn bên dưới.',
        );
      }
    } catch (e) {
      handle(e);
    } finally {
      if (mounted) setState(() => opening = false);
    }
  }

  void back() {
    if (widget.returnToCaller && Navigator.canPop(context)) {
      Navigator.pop(context, true);
    } else {
      Navigator.pushNamedAndRemoveUntil(
        context,
        '/subscriptions',
        (_) => false,
      );
    }
  }

  Widget row(String label, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: CareNestColors.muted, fontSize: 12),
        ),
        const SizedBox(height: 5),
        SelectableText(
          value,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ],
    ),
  );
  Widget details() => SubscriptionPanel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SubscriptionBadge('THÔNG TIN GIAO DỊCH'),
        const SizedBox(height: 20),
        row('Mã giao dịch', widget.transactionId),
        row('Gói dịch vụ', result?.name ?? widget.session?.name ?? 'Đang tải'),
        if (result != null || widget.session != null)
          row('Số tiền', money(result?.amount ?? widget.session!.amount)),
        if (result != null) ...[
          row('Trạng thái', transactionLabel(result!.status)),
          row('Ngày tạo', dateLabel(result!.created)),
          if (result!.completed != null)
            row('Ngày thanh toán', dateLabel(result!.completed)),
          if (result!.subscription != null)
            row(
              'Thời hạn đăng ký',
              '${dateLabel(result!.subscription!.start)} – ${dateLabel(result!.subscription!.end)}',
            ),
        ],
      ],
    ),
  );
  Widget checkout() {
    final session = widget.session;
    final url = session?.checkout ?? result?.checkout ?? '';
    return SubscriptionPanel(
      tint: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Thanh toán qua PayOS',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          const Text(
            'Chỉ sử dụng thông tin do máy chủ trả về. Sau khi thanh toán, hệ thống sẽ đối soát và cập nhật kết quả.',
            style: TextStyle(color: CareNestColors.muted, height: 1.6),
          ),
          const SizedBox(height: 20),
          if (session != null) ...[
            if (session.qr.isNotEmpty)
              Center(
                child: Image.network(
                  session.qr,
                  width: 240,
                  height: 240,
                  errorBuilder: (_, _, _) => const SizedBox(
                    height: 100,
                    child: Center(
                      child: Text(
                        'Không tải được mã QR. Vui lòng mở trang PayOS.',
                      ),
                    ),
                  ),
                ),
              ),
            if (session.bank.isNotEmpty) row('Ngân hàng', session.bank),
            if (session.account.isNotEmpty)
              row('Số tài khoản', session.account),
            if (session.accountName.isNotEmpty)
              row('Tên tài khoản', session.accountName),
            if (session.content.isNotEmpty)
              row('Nội dung chuyển khoản', session.content),
            if (session.expires != null)
              row('Phiên thanh toán hết hạn', dateTimeLabel(session.expires)),
          ],
          if (url.isNotEmpty) ...[
            FilledButton.icon(
              onPressed: opening ? null : openCheckout,
              icon: const Icon(Icons.open_in_new),
              label: const Text('Mở trang thanh toán PayOS'),
            ),
            const SizedBox(height: 12),
            TextButton.icon(
              onPressed: () => Clipboard.setData(ClipboardData(text: url)),
              icon: const Icon(Icons.copy, size: 18),
              label: const Text('Sao chép đường dẫn thanh toán'),
            ),
          ],
          const SizedBox(height: 12),
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              textStyle: const TextStyle(
                fontFamily: 'Lato',
                fontFamilyFallback: ['Arial'],
              ),
            ),
            onPressed: checking || transferring ? null : markTransferred,
            child: Text(
              transferring ? 'Đang ghi nhận…' : 'Tôi đã chuyển khoản',
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isPlayConsumptionOnly) {
      return CareNestSiteFrame(
        onBack: back,
        body: const Center(
          child: Text('Thông tin gói dịch vụ có trong mục Gói của bạn.'),
        ),
      );
    }
    final pending = result?.pending == true;
    final success = result?.success == true;
    final title = result == null
        ? 'Kiểm tra thanh toán'
        : success
        ? 'Thanh toán thành công'
        : pending
        ? 'Đang chờ xác nhận thanh toán'
        : result!.status == 4
        ? 'Giao dịch đã hoàn tiền'
        : 'Thanh toán không thành công / đã hủy';
    return CareNestSiteFrame(
      onBack: back,
      body: SingleChildScrollView(
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                MediaQuery.sizeOf(context).width < 600 ? 16 : 32,
                MediaQuery.sizeOf(context).width < 600 ? 16 : 32,
                MediaQuery.sizeOf(context).width < 600 ? 16 : 32,
                48,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1000),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SubscriptionPanel(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SubscriptionBadge('THANH TOÁN'),
                            const SizedBox(height: 20),
                            Icon(
                              success
                                  ? Icons.check_circle_outline
                                  : pending
                                  ? Icons.hourglass_top
                                  : Icons.receipt_long,
                              size: 48,
                              color: success
                                  ? CareNestColors.forest
                                  : CareNestColors.muted,
                            ),
                            const SizedBox(height: 18),
                            Text(
                              title,
                              style: Theme.of(context).textTheme.headlineMedium,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              success
                                  ? 'Máy chủ đã xác nhận giao dịch và ghi nhận gói đăng ký.'
                                  : 'Trạng thái được kiểm tra trực tiếp từ máy chủ. Việc mở hoặc quay về từ PayOS không tự kích hoạt gói.',
                              style: const TextStyle(
                                color: CareNestColors.muted,
                                height: 1.6,
                              ),
                            ),
                            if (checking)
                              const Padding(
                                padding: EdgeInsets.only(top: 16),
                                child: LinearProgressIndicator(),
                              ),
                            if (error != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 16),
                                child: Text(
                                  error!,
                                  style: const TextStyle(
                                    color: CareNestColors.danger,
                                  ),
                                ),
                              ),
                            if (expiredPolling)
                              const Padding(
                                padding: EdgeInsets.only(top: 12),
                                child: Text(
                                  'Đã tạm dừng kiểm tra tự động. Bạn có thể kiểm tra lại hoặc xem lịch sử sau.',
                                ),
                              ),
                            const SizedBox(height: 20),
                            Wrap(
                              spacing: 12,
                              runSpacing: 12,
                              children: [
                                FilledButton(
                                  onPressed: checking || transferring
                                      ? null
                                      : () => check(manual: true),
                                  child: const Text('Kiểm tra lại trạng thái'),
                                ),
                                TextButton(
                                  onPressed: back,
                                  child: const Text('Về gói dịch vụ'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      LayoutBuilder(
                        builder: (_, s) {
                          final info = details();
                          if (!pending) return info;
                          final payment = checkout();
                          return s.maxWidth >= 750
                              ? Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(child: info),
                                    const SizedBox(width: 20),
                                    Expanded(child: payment),
                                  ],
                                )
                              : Column(
                                  children: [
                                    info,
                                    const SizedBox(height: 20),
                                    payment,
                                  ],
                                );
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
}
