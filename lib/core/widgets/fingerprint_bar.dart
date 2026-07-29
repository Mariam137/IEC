import 'package:flutter/material.dart';

import '../../models/session_result.dart';
import '../theme/theme_extensions.dart';

/// Horizontal bar representing one Pressure Fingerprint category. Uses
/// qualitative labels ("Strong" / "Developing" / "Training priority")
/// instead of numeric confidence scores.
class FingerprintBar extends StatelessWidget {
  const FingerprintBar({
    super.key,
    required this.label,
    required this.level,
    this.animate = true,
  });

  final String label;
  final PressureFingerprintLevel level;
  final bool animate;

  Color _color(BuildContext context) {
    final colors = context.colors;
    switch (level) {
      case PressureFingerprintLevel.strong:
        return colors.success;
      case PressureFingerprintLevel.developing:
        return colors.secondaryAccent;
      case PressureFingerprintLevel.trainingPriority:
        return colors.warning;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final color = _color(context);

    return Semantics(
      label: '$label: ${level.label}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: TextStyle(fontSize: 13, color: colors.textSecondary),
              ),
              Text(
                level.label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: SizedBox(
              height: 8,
              child: Stack(
                children: [
                  Container(color: colors.border),
                  AnimatedFractionallySizedBox(
                    duration: animate
                        ? const Duration(milliseconds: 700)
                        : Duration.zero,
                    curve: Curves.easeOutCubic,
                    widthFactor: level.value,
                    child: Container(color: color),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
