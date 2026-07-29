import 'package:flutter/material.dart';

import '../theme/theme_extensions.dart';
import 'stage_card.dart';

/// Quick-practice scenario card shown on Home and as a selectable type card
/// in Practice Setup.
class ScenarioCard extends StatelessWidget {
  const ScenarioCard({
    super.key,
    required this.title,
    required this.description,
    required this.icon,
    required this.onTap,
    this.duration,
    this.difficulty,
    this.selected = false,
  });

  final String title;
  final String description;
  final IconData icon;
  final VoidCallback onTap;
  final String? duration;
  final String? difficulty;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: true,
      selected: selected,
      label: '$title. $description',
      child: StageCard(
        onTap: onTap,
        selected: selected,
        elevated: selected,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  gradient: colors.primaryGradient,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: Colors.white, size: 22),
              ),
              const SizedBox(height: 10),
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 4),
              Text(
                description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12.5, color: colors.textMuted),
              ),
              if (duration != null || difficulty != null) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    if (duration != null)
                      _Tag(icon: Icons.timer_outlined, label: duration!),
                    if (difficulty != null)
                      _Tag(icon: Icons.speed_rounded, label: difficulty!),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: colors.elevatedSurface,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: colors.textMuted),
          const SizedBox(width: 4),
          Text(label, style: TextStyle(fontSize: 11, color: colors.textMuted)),
        ],
      ),
    );
  }
}
