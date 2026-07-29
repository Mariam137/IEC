import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/theme_extensions.dart';
import '../../../core/widgets/stage_card.dart';
import '../../../providers/history_provider.dart';

/// Compact card summarizing a recently completed session on Home.
class RecentSessionCard extends StatelessWidget {
  const RecentSessionCard({
    super.key,
    required this.entry,
    required this.onViewResults,
  });

  final SessionHistoryEntry entry;
  final VoidCallback onViewResults;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final dateLabel = DateFormat('MMM d').format(entry.date);

    return StageCard(
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: colors.elevatedSurface,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(Icons.history_rounded, color: colors.textSecondary),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.type.label,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 2),
                Text(
                  '$dateLabel · ${entry.mainBreakpoint}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: colors.textMuted),
                ),
                const SizedBox(height: 4),
                Text(
                  '+${entry.recoveryImprovement.toStringAsFixed(1)}s recovery',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: colors.success,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Semantics(
            button: true,
            label: 'View results for ${entry.type.label}',
            child: TextButton(
              onPressed: onViewResults,
              child: const Text('View'),
            ),
          ),
        ],
      ),
    );
  }
}
