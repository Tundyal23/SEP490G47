import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

class CareNestBrand extends StatelessWidget {
  const CareNestBrand({
    super.key,
    this.light = false,
    this.compact = false,
    this.showName = true,
  });

  final bool light;
  final bool compact;
  final bool showName;

  @override
  Widget build(BuildContext context) {
    final foreground = light ? Colors.white : CareNestColors.ink;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const CareNestMark(),
        if (showName) const SizedBox(width: 12),
        if (showName) Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'CareNest',
              style: TextStyle(
                color: foreground,
                fontSize: compact ? 21 : 25,
                height: 1,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.5,
              ),
            ),
            if (!compact) ...[
              const SizedBox(height: 4),
              Text(
                'Care that feels like home',
                style: TextStyle(
                  color: foreground.withValues(alpha: 0.7),
                  fontSize: 11,
                  letterSpacing: 0.6,
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class CareNestMark extends StatelessWidget {
  const CareNestMark({super.key, this.size = 48});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: CareNestColors.cream,
        borderRadius: BorderRadius.circular(size * 0.3),
        boxShadow: [
          BoxShadow(
            color: CareNestColors.forestDark.withValues(alpha: 0.15),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(
            Icons.home_rounded,
            size: size * 0.62,
            color: CareNestColors.forest,
          ),
          Positioned(
            bottom: size * 0.17,
            child: Icon(
              Icons.favorite_rounded,
              size: size * 0.22,
              color: CareNestColors.peach,
            ),
          ),
        ],
      ),
    );
  }
}
