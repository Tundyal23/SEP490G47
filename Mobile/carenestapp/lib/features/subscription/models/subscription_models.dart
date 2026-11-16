import 'dart:convert';

Map<String, dynamic> object(dynamic value) =>
    Map<String, dynamic>.from(value as Map);
List<dynamic> list(dynamic value) => value as List? ?? [];
String money(num value) {
  final parts = value
      .toStringAsFixed(value == value.roundToDouble() ? 0 : 2)
      .split('.');
  final grouped = parts.first.replaceAllMapped(
    RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
    (m) => '${m[1]}.',
  );
  return '$grouped${parts.length > 1 ? ',${parts[1]}' : ''} đ';
}

String dateLabel(String? value) {
  final date = DateTime.tryParse(value ?? '')?.toLocal();
  return date == null
      ? 'Chưa có'
      : '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
}

String dateTimeLabel(String? value) {
  final d = DateTime.tryParse(value ?? '')?.toLocal();
  return d == null
      ? 'Chưa có'
      : '${dateLabel(value)} ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
}

String transactionLabel(int value) => switch (value) {
  1 => 'Chờ thanh toán',
  2 => 'Thành công',
  3 => 'Thất bại / đã hủy',
  4 => 'Đã hoàn tiền',
  5 => 'Đang xử lý',
  _ => 'Chưa xác định',
};

class BenefitDisplay {
  BenefitDisplay(this.labels, this.hasUnknown);
  final List<String> labels;
  final bool hasUnknown;
  static BenefitDisplay from(
    Map<String, dynamic> data,
    String role,
    List<dynamic> features, {
    bool unknown = false,
  }) {
    const known = {
      'monthlyCareRequestLimit',
      'monthlyContactRequestLimit',
      'monthlyApplicationLimit',
      'featuredBadge',
      'searchPriority',
      'listingDurationDays',
      'canUseRecommendation',
    };
    var unmapped = unknown || data.keys.any((k) => !known.contains(k));
    final labels = <String>[];
    if (role == 'Family') {
      if (data['monthlyCareRequestLimit'] is num) {
        final limit = data['monthlyCareRequestLimit'] as num;
        labels.add(
          limit == 0
              ? 'Không giới hạn yêu cầu chăm sóc'
              : '$limit yêu cầu chăm sóc / tháng',
        );
      }
      if (data['monthlyContactRequestLimit'] is num) {
        final limit = data['monthlyContactRequestLimit'] as num;
        labels.add(
          limit == 0
              ? 'Không giới hạn lượt yêu cầu liên hệ'
              : '$limit lượt yêu cầu liên hệ / tháng',
        );
      }
      if (data['listingDurationDays'] is num) {
        labels.add('Yêu cầu hiển thị ${data['listingDurationDays']} ngày');
      }
    } else if (role == 'Caregiver' && data['monthlyApplicationLimit'] is num) {
      final limit = data['monthlyApplicationLimit'] as num;
      labels.add(
        limit == 0
            ? 'Không giới hạn lượt ứng tuyển'
            : '$limit lượt ứng tuyển / tháng',
      );
    }
    if (role == 'Family' &&
        (data['featuredBadge'] == true || data['searchPriority'] == true)) {
      unmapped = true;
    }
    if (role == 'Caregiver' && data['featuredBadge'] == true) {
      labels.add('Huy hiệu hồ sơ nổi bật');
    }
    if (role == 'Caregiver' && data['searchPriority'] == true) {
      labels.add('Quyền ưu tiên tìm kiếm theo cấu hình gói');
    }
    if (data['canUseRecommendation'] == true) {
      labels.add(
        role == 'Family'
            ? 'Sử dụng gợi ý người chăm sóc'
            : 'Sử dụng gợi ý công việc chăm sóc',
      );
    }
    for (final feature in features) {
      if (feature is! String) {
        unmapped = true;
        continue;
      }
      final text = feature.trim();
      if (text.isEmpty) continue;
      var structured =
          text.contains('{') || text.contains('}') || text.startsWith('[');
      try {
        final decoded = jsonDecode(text);
        if (decoded is Map || decoded is List) structured = true;
      } catch (_) {}
      if (structured) {
        unmapped = true;
      } else if (!labels.contains(text)) {
        labels.add(text);
      }
    }
    return BenefitDisplay(labels, unmapped);
  }
}

class SubscriptionPlan {
  SubscriptionPlan.fromJson(Map<String, dynamic> data)
    : id = data['id'] as String,
      code = data['code'] as String? ?? '',
      role = data['targetRole'] as String? ?? '',
      name = data['name'] as String,
      description = data['description'] as String? ?? '',
      price = data['price'] as num,
      duration = (data['durationDays'] as num).toInt(),
      benefits = BenefitDisplay.from(
        object(data['benefits']),
        data['targetRole'] as String? ?? '',
        list(data['features']),
        unknown: data['hasUnmappedConfiguration'] == true,
      );
  final String id, code, role, name, description;
  final num price;
  final int duration;
  final BenefitDisplay benefits;
  bool get premium =>
      name.toLowerCase().contains('premium') ||
      code.toUpperCase().endsWith('_PRO') ||
      name.toLowerCase() == 'pro';
}

class OwnSubscription {
  OwnSubscription.fromJson(Map<String, dynamic> data)
    : id = data['id'] as String,
      status = (data['status'] as num).toInt(),
      active = data['isActive'] == true,
      start = data['startDate'] as String,
      end = data['endDate'] as String,
      plan = SubscriptionPlan.fromJson(object(data['plan']));
  final String id, start, end;
  final int status;
  final bool active;
  final SubscriptionPlan plan;
  String get statusLabel => switch (status) {
    1 => active ? 'Đang sử dụng' : 'Hết hạn',
    2 => 'Đã hủy',
    3 => 'Hết hạn',
    _ => 'Chưa xác định',
  };
}

class SubscriptionContext {
  SubscriptionContext.fromJson(Map<String, dynamic> data)
    : role = data['role'] as String,
      canPurchase = data['canPurchase'] == true,
      paymentAvailable = data['paymentAvailable'] == true,
      blockedReason = data['purchaseBlockedReason'] as String?,
      hasUnmappedPlans = data['hasUnmappedPlans'] == true,
      current = data['currentSubscription'] == null
          ? null
          : OwnSubscription.fromJson(object(data['currentSubscription'])),
      defaultBenefits = BenefitDisplay.from(
        object(data['defaultBenefits']),
        data['role'] as String,
        [],
      ),
      plans = list(data['plans'])
          .map((p) => SubscriptionPlan.fromJson(object(p)))
          .where((p) => p.role == data['role'])
          .toList();
  final String role;
  final bool canPurchase, paymentAvailable, hasUnmappedPlans;
  final String? blockedReason;
  final OwnSubscription? current;
  final BenefitDisplay defaultBenefits;
  final List<SubscriptionPlan> plans;
}

class SubscriptionTransaction {
  SubscriptionTransaction.fromJson(Map<String, dynamic> data)
    : id = data['id'] as String,
      reference = data['paymentGatewayTransactionId'] as String?,
      name = data['planName'] as String? ?? 'Gói dịch vụ',
      amount = data['amount'] as num,
      status = (data['status'] as num).toInt(),
      created = data['createdAt'] as String,
      completed = data['completedAt'] as String?,
      start = data['subscriptionStartDate'] as String?,
      end = data['subscriptionEndDate'] as String?;
  final String id, name, created;
  final String? reference, completed, start, end;
  final num amount;
  final int status;
}

class TransactionPage {
  TransactionPage.fromJson(Map<String, dynamic> data)
    : items = list(data['items'])
          .map((e) => SubscriptionTransaction.fromJson(object(e)))
          .toList(),
      page = (data['page'] as num).toInt(),
      hasMore = data['hasMore'] == true;
  final List<SubscriptionTransaction> items;
  final int page;
  final bool hasMore;
}

class PaymentSession {
  PaymentSession.fromJson(Map<String, dynamic> data)
    : id = data['transactionId'] as String,
      name = data['planName'] as String,
      amount = data['amount'] as num,
      checkout = data['checkoutUrl'] as String? ?? '',
      qr = data['qrCodeUrl'] as String? ?? '',
      content = data['paymentContent'] as String? ?? '',
      bank = data['bankId'] as String? ?? '',
      account = data['accountNumber'] as String? ?? '',
      accountName = data['accountName'] as String? ?? '',
      expires = data['expiresAt'] as String?;
  final String id, name, checkout, qr, content, bank, account, accountName;
  final String? expires;
  final num amount;
}

class PaymentResult {
  PaymentResult.fromJson(Map<String, dynamic> data)
    : checkout = data['checkoutUrl'] as String?,
      id = data['transactionId'] as String,
      name = data['planName'] as String,
      amount = data['amount'] as num,
      status = (data['transactionStatus'] as num).toInt(),
      activated = data['subscriptionActivated'] == true,
      created = data['createdAt'] as String,
      completed = data['completedAt'] as String?,
      subscription = data['subscription'] == null
          ? null
          : OwnSubscription.fromJson(object(data['subscription']));
  final String id, name, created;
  final String? completed;
  final num amount;
  final int status;
  final bool activated;
  final String? checkout;
  final OwnSubscription? subscription;
  bool get pending => status == 1 || status == 5 || (status == 2 && !activated);
  bool get success => status == 2 && activated;
}
