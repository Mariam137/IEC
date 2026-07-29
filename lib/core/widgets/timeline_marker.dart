import 'package:flutter/material.dart';

import '../theme/theme_extensions.dart';

enum TimelinePointType { normal, pressure, breakpoint, recovery }

class TimelinePoint {
  const TimelinePoint({required this.label, required this.type});
  final String label;
  final TimelinePointType type;
}

/// Mini horizontal timeline used on the Breakpoint, Comparison and Results
/// screens to show normal performance -> pressure -> breakpoint -> recovery.
class TimelineMarkerRow extends StatelessWidget {
  const TimelineMarkerRow({
    super.key,
    required this.points,
    this.selectedIndex,
    this.onSelected,
  });

  final List<TimelinePoint> points;
  final int? selectedIndex;
  final ValueChanged<int>? onSelected;

  Color _colorFor(BuildContext context, TimelinePointType type) {
    final colors = context.colors;
    switch (type) {
      case TimelinePointType.normal:
        return colors.secondaryAccent;
      case TimelinePointType.pressure:
        return colors.warning;
      case TimelinePointType.breakpoint:
        return colors.danger;
      case TimelinePointType.recovery:
        return colors.success;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      children: List.generate(points.length, (index) {
        final point = points[index];
        final color = _colorFor(context, point.type);
        final isLast = index == points.length - 1;
        final isSelected = selectedIndex == index;

        return Expanded(
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: onSelected == null
                          ? null
                          : () => onSelected!(index),
                      child: Column(
                        children: [
                          Container(
                            width: isSelected ? 16 : 12,
                            height: isSelected ? 16 : 12,
                            decoration: BoxDecoration(
                              color: color,
                              shape: BoxShape.circle,
                              border: isSelected
                                  ? Border.all(
                                      color: colors.textPrimary,
                                      width: 2,
                                    )
                                  : null,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            point.label,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: isSelected
                                  ? colors.textPrimary
                                  : colors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (!isLast)
                    Container(
                      height: 2,
                      width: 16,
                      margin: const EdgeInsets.only(bottom: 18),
                      color: colors.border,
                    ),
                ],
              ),
            ],
          ),
        );
      }),
    );
  }
}
