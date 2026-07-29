import 'package:flutter/material.dart';

import '../../models/practice_session.dart';
import '../theme/theme_extensions.dart';
import 'stage_card.dart';

/// Selectable set of pressure-level cards used in Practice Setup.
class PressureLevelSelector extends StatelessWidget {
  const PressureLevelSelector({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final PressureLevel selected;
  final ValueChanged<PressureLevel> onChanged;

  Color _accent(BuildContext context, PressureLevel level) {
    final colors = context.colors;
    switch (level) {
      case PressureLevel.calm:
        return colors.success;
      case PressureLevel.challenging:
        return colors.warning;
      case PressureLevel.highPressure:
        return colors.danger;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: PressureLevel.values.map((level) {
        final isSelected = level == selected;
        final accent = _accent(context, level);
        final colors = context.colors;

        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Semantics(
            button: true,
            selected: isSelected,
            label: '${level.label}: ${level.description}',
            child: StageCard(
              selected: isSelected,
              onTap: () => onChanged(level),
              child: Row(
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: accent,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          level.label,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          level.description,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: colors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    isSelected
                        ? Icons.radio_button_checked
                        : Icons.radio_button_off,
                    color: isSelected ? colors.primaryAccent : colors.textMuted,
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
