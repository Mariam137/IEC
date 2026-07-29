import 'package:flutter/material.dart';

import '../../../core/theme/theme_extensions.dart';

/// Simple custom-painted bar chart representing weekly practice activity.
/// Avoids pulling in a heavy charting package for a lightweight prototype.
class WeeklyActivityChart extends StatelessWidget {
  const WeeklyActivityChart({super.key, required this.values});

  /// Values from 0.0 to 1.0 representing relative practice time per day.
  final List<double> values;

  static const _labels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return SizedBox(
      height: 120,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: List.generate(values.length, (index) {
          final value = values[index].clamp(0.04, 1.0);
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Expanded(
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: FractionallySizedBox(
                        heightFactor: value,
                        widthFactor: 1,
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: colors.primaryGradient,
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _labels[index % _labels.length],
                    style: TextStyle(fontSize: 11, color: colors.textMuted),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}
