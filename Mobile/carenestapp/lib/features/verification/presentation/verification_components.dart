import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/models/authenticated_user.dart';

class VerificationSurface extends StatelessWidget {
  const VerificationSurface({
    super.key,
    required this.child,
    this.padding = EdgeInsets.zero,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: CareNestColors.border.withValues(alpha: .55)),
      boxShadow: [
        BoxShadow(
          color: CareNestColors.forestDark.withValues(alpha: .045),
          blurRadius: 28,
          offset: const Offset(0, 10),
        ),
      ],
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(23),
      child: Padding(padding: padding, child: child),
    ),
  );
}

class VerificationPill extends StatelessWidget {
  const VerificationPill({
    super.key,
    required this.label,
    this.foreground = CareNestColors.forest,
    this.background = CareNestColors.mist,
    this.outlined = false,
  });

  final String label;
  final Color foreground;
  final Color background;
  final bool outlined;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(30),
      border: outlined
          ? Border.all(color: foreground.withValues(alpha: .24))
          : null,
    ),
    child: Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        color: foreground,
        height: 1.3,
      ),
    ),
  );
}

class VerificationProfileCard extends StatelessWidget {
  const VerificationProfileCard({
    super.key,
    required this.user,
    required this.profile,
    this.compact = false,
  });

  final AuthenticatedUser user;
  final Map<String, dynamic> profile;
  final bool compact;

  String text(dynamic value) {
    final result = value?.toString().trim() ?? '';
    return result.isEmpty ? 'Chưa cập nhật' : result;
  }

  @override
  Widget build(BuildContext context) {
    final avatarUrl = profile['avatarUrl'] as String? ?? user.avatarUrl;
    final region = [
      profile['ward'],
      profile['district'],
      profile['city'],
    ].whereType<String>().where((part) => part.trim().isNotEmpty).join(', ');
    final fallback = ColoredBox(
      color: CareNestColors.mist,
      child: Center(
        child: Text(
          user.initial,
          style: const TextStyle(
            color: CareNestColors.forest,
            fontSize: 28,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
    final avatar = Container(
      width: compact ? 68 : 92,
      height: compact ? 68 : 92,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: CareNestColors.forestDark.withValues(alpha: .12),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: ClipOval(
        child: avatarUrl == null || avatarUrl.trim().isEmpty
            ? fallback
            : Image.network(
                avatarUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => fallback,
              ),
      ),
    );
    final identity = Column(
      crossAxisAlignment: compact
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.center,
      children: [
        Text(
          user.displayName,
          textAlign: compact ? TextAlign.start : TextAlign.center,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: CareNestColors.ink,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          user.email,
          textAlign: compact ? TextAlign.start : TextAlign.center,
          style: const TextStyle(fontSize: 12, color: CareNestColors.muted),
        ),
      ],
    );
    return VerificationSurface(
      key: const ValueKey('verification-profile-card'),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (compact)
            Row(
              children: [
                avatar,
                const SizedBox(width: 16),
                Expanded(child: identity),
              ],
            )
          else ...[
            Center(child: avatar),
            const SizedBox(height: 18),
            identity,
          ],
          const SizedBox(height: 24),
          _ProfileField(
            label: 'SỐ ĐIỆN THOẠI',
            value: text(profile['phoneNumber']),
          ),
          const SizedBox(height: 12),
          _ProfileField(label: 'KHU VỰC', value: text(region)),
          const SizedBox(height: 12),
          _ProfileField(label: 'ĐỊA CHỈ', value: text(profile['address'])),
        ],
      ),
    );
  }
}

class _ProfileField extends StatelessWidget {
  const _ProfileField({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(
      color: CareNestColors.mist,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            letterSpacing: .7,
            color: CareNestColors.muted,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          value,
          style: const TextStyle(fontSize: 14, color: CareNestColors.ink),
        ),
      ],
    ),
  );
}

class VerificationFormSection extends StatelessWidget {
  const VerificationFormSection({
    super.key,
    required this.title,
    required this.child,
    this.description,
    this.icon,
    this.required = false,
  });

  final String title;
  final String? description;
  final IconData? icon;
  final bool required;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(22),
    decoration: BoxDecoration(
      color: Color.alphaBlend(
        CareNestColors.mist.withValues(alpha: .5),
        Colors.white,
      ),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: CareNestColors.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 21, color: CareNestColors.forest),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: Text.rich(
                TextSpan(
                  text: title,
                  children: [
                    if (required)
                      const TextSpan(
                        text: ' *',
                        style: TextStyle(color: CareNestColors.danger),
                      ),
                  ],
                ),
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: CareNestColors.ink,
                ),
              ),
            ),
          ],
        ),
        if (description != null) ...[
          const SizedBox(height: 7),
          Text(
            description!,
            style: const TextStyle(fontSize: 12, color: CareNestColors.muted),
          ),
        ],
        const SizedBox(height: 16),
        child,
      ],
    ),
  );
}

class VerificationUploadTile extends StatelessWidget {
  const VerificationUploadTile({
    super.key,
    required this.title,
    required this.identity,
    required this.onPick,
    this.file,
    this.onRemove,
  });

  final String title;
  final bool identity;
  final ApiFile? file;
  final VoidCallback? onPick;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) => CustomPaint(
    foregroundPainter: _DashedBorderPainter(
      color: file != null ? CareNestColors.forest : CareNestColors.border,
    ),
    child: Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Semantics(
            label: 'Chọn file $title',
            child: InkWell(
              onTap: onPick,
              borderRadius: BorderRadius.circular(16),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 164),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 24,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Icon(
                        file == null
                            ? Icons.cloud_upload_rounded
                            : Icons.task_alt_rounded,
                        color: CareNestColors.forest,
                        size: 25,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        file?.filename ?? title,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: CareNestColors.ink,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        file == null
                            ? 'Nhấn để chọn file'
                            : 'Nhấn để thay file',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 12,
                          color: CareNestColors.forest,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        identity
                            ? 'JPG, JPEG, PNG · Tối đa 5 MB'
                            : 'JPG, JPEG, PNG hoặc PDF · Tối đa 10 MB',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 10.5,
                          color: CareNestColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (file != null)
            Positioned(
              top: 4,
              right: 4,
              child: IconButton(
                onPressed: onRemove,
                tooltip: 'Bỏ file ${file!.filename}',
                iconSize: 17,
                color: CareNestColors.muted,
                icon: const Icon(Icons.close_rounded),
              ),
            ),
        ],
      ),
    ),
  );
}

class _DashedBorderPainter extends CustomPainter {
  const _DashedBorderPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(.5),
          const Radius.circular(16),
        ),
      );
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (final metric in path.computeMetrics()) {
      for (double distance = 0; distance < metric.length; distance += 9) {
        canvas.drawPath(
          metric.extractPath(distance, math.min(distance + 5, metric.length)),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter oldDelegate) =>
      oldDelegate.color != color;
}
