import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../models/subscription_models.dart';

class SubscriptionPanel extends StatelessWidget {
  const SubscriptionPanel({
    super.key,
    required this.child,
    this.dark = false,
    this.tint = false,
    this.padding = 24,
  });
  final Widget child;
  final bool dark, tint;
  final double padding;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: EdgeInsets.all(padding),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(26),
      border: Border.all(
        color: dark ? CareNestColors.forestDark : CareNestColors.border,
      ),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: dark
            ? [CareNestColors.ink, CareNestColors.forestDark]
            : tint
            ? [CareNestColors.cream, Colors.white]
            : [Colors.white, Colors.white],
      ),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0819332E),
          blurRadius: 24,
          offset: Offset(0, 8),
        ),
      ],
    ),
    child: DefaultTextStyle.merge(
      style: TextStyle(color: dark ? Colors.white : CareNestColors.ink),
      child: Material(type: MaterialType.transparency, child: child),
    ),
  );
}

class SubscriptionBadge extends StatelessWidget {
  const SubscriptionBadge(this.label, {super.key, this.dark = false});
  final String label;
  final bool dark;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(
      color: dark ? Colors.white.withValues(alpha: .1) : CareNestColors.mist,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      label,
      style: TextStyle(
        color: dark ? Colors.white : CareNestColors.forest,
        fontSize: 12,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

class BenefitList extends StatelessWidget {
  const BenefitList(this.benefits, {super.key, this.dark = false});
  final BenefitDisplay benefits;
  final bool dark;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (final label in benefits.labels)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.check_circle_outline,
                size: 18,
                color: dark ? CareNestColors.peach : CareNestColors.forest,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    color: dark ? Colors.white : CareNestColors.ink,
                    height: 1.5,
                  ),
                ),
              ),
            ],
          ),
        ),
      if (benefits.hasUnknown)
        Text(
          'Một số quyền lợi đang chờ chuẩn hóa thông tin. Vui lòng liên hệ hỗ trợ để biết chi tiết.',
          style: TextStyle(
            color: dark ? Colors.white70 : CareNestColors.muted,
            fontSize: 13,
            height: 1.5,
          ),
        ),
    ],
  );
}

class PaymentStatusBadge extends StatelessWidget {
  const PaymentStatusBadge(this.status, {super.key});
  final int status;
  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      2 => CareNestColors.forest,
      3 => CareNestColors.danger,
      4 => CareNestColors.muted,
      _ => const Color(0xFF8A6118),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .09),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        transactionLabel(status),
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
