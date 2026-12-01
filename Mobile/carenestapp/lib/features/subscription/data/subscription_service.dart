import '../../../core/network/api_client.dart';
import '../models/subscription_models.dart';
import 'subscription_platform.dart';

class SubscriptionService {
  SubscriptionService({ApiClient? client})
    : client = client ?? ApiClient.shared;
  final ApiClient client;
  static const base = '/subscriptions';
  Future<T> read<T>(
    Future<dynamic> request,
    T Function(Map<String, dynamic>) parse,
  ) async {
    final data = await request;
    try {
      return parse(object(data));
    } catch (_) {
      throw const ApiException(
        'Dữ liệu gói dịch vụ chưa tương thích. Vui lòng kiểm tra backend đã được cập nhật.',
      );
    }
  }

  Future<SubscriptionContext> context() => read(
    client.request('GET', '$base/context'),
    SubscriptionContext.fromJson,
  );
  Future<TransactionPage> transactions(int page) => read(
    client.request('GET', '$base/transaction-page?page=$page&pageSize=10'),
    TransactionPage.fromJson,
  );
  Future<List<OwnSubscription>> history() async {
    final data = await client.request('GET', '$base/history');
    return list(data).map((e) => OwnSubscription.fromJson(object(e))).toList();
  }

  Future<PaymentSession> purchase(String planId) async {
    if (isPlayConsumptionOnly) {
      throw const ApiException(
        'Mua gói không khả dụng trong ứng dụng Android.',
      );
    }
    return read(
      client.request(
        'POST',
        '$base/create-payment',
        body: {'subscriptionPlanId': planId},
      ),
      PaymentSession.fromJson,
    );
  }

  Future<void> subscribeFree(String planId) => client.request(
    'POST',
    '$base/subscribe',
    body: {'subscriptionPlanId': planId},
  );
  Future<PaymentResult> status(String transactionId) => read(
    client.request('GET', '$base/payment-status/$transactionId'),
    PaymentResult.fromJson,
  );
  Future<void> markTransferred(String transactionId) async {
    if (isPlayConsumptionOnly) {
      throw const ApiException(
        'Thanh toán không khả dụng trong ứng dụng Android.',
      );
    }
    await client.request('POST', '$base/mark-transferred/$transactionId');
  }

  Future<void> cancel() => client.request('POST', '$base/cancel-current');
}
