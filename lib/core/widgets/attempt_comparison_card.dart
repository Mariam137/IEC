import 'package:flutter/material.dart';

import '../theme/theme_extensions.dart';
import 'stage_card.dart';

/// Side-by-side attempt card used on the Attempt Comparison screen.
class AttemptComparisonCard extends StatelessWidget {
  const AttemptComparisonCard({
    super.key,
    required this.attemptLabel,
    required this.recoveryTime,
    required this.fillers,
    required this.directAnswer,
    required this.structureMaintained,
    this.highlight = false,
  });

  final String attemptLabel;
  final double recoveryTime;
  final int fillers;
  final bool directAnswer;
  final bool structureMaintained;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final accent = highlight ? colors.success : colors.textMuted;

    return StageCard(
      elevated: highlight,
      borderColor: highlight ? colors.success.withValues(alpha: 0.5) : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                attemptLabel,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const Spacer(),
              if (highlight)
                Icon(Icons.trending_up_rounded, color: accent, size: 18),
            ],
          ),
          const SizedBox(height: 14),
          _metric(
            context,
            'Recovery time',
            '${recoveryTime.toStringAsFixed(1)} sec',
          ),
          _metric(context, 'Fillers after interruption', '$fillers'),
          _boolMetric(context, 'Direct answer', directAnswer),
          _boolMetric(context, 'Structure maintained', structureMaintained),
        ],
      ),
    );
  }

  Widget _metric(BuildContext context, String label, String value) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 12.5, color: colors.textMuted),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: colors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _boolMetric(BuildContext context, String label, bool value) {
    final colors = context.colors;
    final color = value ? colors.success : colors.danger;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 12.5, color: colors.textMuted),
          ),
          Row(
            children: [
              Icon(
                value ? Icons.check_circle_rounded : Icons.cancel_rounded,
                size: 14,
                color: color,
              ),
              const SizedBox(width: 4),
              Text(
                value ? 'Yes' : 'No',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
