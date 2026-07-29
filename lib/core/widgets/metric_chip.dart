import 'package:flutter/material.dart';

import '../theme/theme_extensions.dart';

/// Small pill used to display a concrete metric such as "Pace: 154 wpm".
/// Never used to display a fake overall "confidence" score.
class MetricChip extends StatelessWidget {
  const MetricChip({
    super.key,
    required this.label,
    required this.value,
    this.icon,
    this.tone = MetricTone.neutral,
  });

  final String label;
  final String value;
  final IconData? icon;
  final MetricTone tone;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final Color accent = switch (tone) {
      MetricTone.neutral => colors.textSecondary,
      MetricTone.positive => colors.success,
      MetricTone.warning => colors.warning,
      MetricTone.danger => colors.danger,
    };

    return Semantics(
      label: '$label $value',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: colors.elevatedSurface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: colors.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 14, color: accent),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(fontSize: 12, color: colors.textMuted),
            ),
            const SizedBox(width: 4),
            Text(
              value,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: colors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum MetricTone { neutral, positive, warning, danger }
