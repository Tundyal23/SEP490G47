import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../data/verification_service.dart';
import 'verification_components.dart';

String verificationDate(dynamic value) {
  final date = DateTime.tryParse(value?.toString() ?? '')?.toLocal();
  return date == null
      ? '—'
      : '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
}

String verificationTime(dynamic value) {
  final date = DateTime.tryParse(value?.toString() ?? '')?.toLocal();
  return date == null
      ? ''
      : '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
}

Widget statusBadge(dynamic status) {
  final color = switch (status) {
    2 => CareNestColors.forest,
    3 => CareNestColors.danger,
    1 => CareNestColors.forestDark,
    _ => CareNestColors.muted,
  };
  return VerificationPill(
    label: verificationStatuses[status] ?? 'Không rõ',
    foreground: color,
    background: status == 1
        ? CareNestColors.cream
        : color.withValues(alpha: .09),
  );
}

AppBar verificationAppBar(String title) => AppBar(
  title: Text(
    title,
    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
  ),
  backgroundColor: Colors.white,
  foregroundColor: CareNestColors.ink,
  surfaceTintColor: Colors.transparent,
  elevation: 0,
  scrolledUnderElevation: 0,
  bottom: PreferredSize(
    preferredSize: const Size.fromHeight(1),
    child: Container(
      height: 1,
      color: CareNestColors.border.withValues(alpha: .6),
    ),
  ),
);
