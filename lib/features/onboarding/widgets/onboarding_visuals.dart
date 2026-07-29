import 'package:flutter/material.dart';

import '../../../core/theme/theme_extensions.dart';
import '../../../core/widgets/fingerprint_bar.dart';
import '../../../core/widgets/stage_card.dart';
import '../../../core/widgets/timeline_marker.dart';
import '../../../models/session_result.dart';

/// Page 1 visual: a professional interview card with a question bubble and
/// pressure indicator.
class InterviewPressureVisual extends StatelessWidget {
  const InterviewPressureVisual({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return SizedBox(
      width: 260,
      child: StageCard(
        elevated: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    gradient: colors.primaryGradient,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.smart_toy_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'AI Interviewer',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: colors.danger.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'HIGH',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: colors.danger,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colors.elevatedSurface,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                'What did you personally contribute?',
                style: TextStyle(fontSize: 13, color: colors.textPrimary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Page 2 visual: timeline with a highlighted breakpoint and rewind symbol.
class RewindTimelineVisual extends StatelessWidget {
  const RewindTimelineVisual({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return SizedBox(
      width: 280,
      child: StageCard(
        elevated: true,
        child: Column(
          children: [
            const TimelineMarkerRow(
              points: [
                TimelinePoint(label: 'Normal', type: TimelinePointType.normal),
                TimelinePoint(
                  label: 'Pressure',
                  type: TimelinePointType.pressure,
                ),
                TimelinePoint(
                  label: 'Breakpoint',
                  type: TimelinePointType.breakpoint,
                ),
                TimelinePoint(
                  label: 'Recovery',
                  type: TimelinePointType.recovery,
                ),
              ],
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                gradient: colors.breakpointGradient,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.replay_rounded, color: Colors.white, size: 16),
                  SizedBox(width: 8),
                  Text(
                    'Rewind 5 seconds',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Page 3 visual: fingerprint-style graphic made from pressure categories.
class FingerprintVisual extends StatelessWidget {
  const FingerprintVisual({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 280,
      child: StageCard(
        elevated: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            FingerprintBar(
              label: 'Interruptions',
              level: PressureFingerprintLevel.trainingPriority,
            ),
            SizedBox(height: 14),
            FingerprintBar(
              label: 'Silence',
              level: PressureFingerprintLevel.strong,
            ),
            SizedBox(height: 14),
            FingerprintBar(
              label: 'Time pressure',
              level: PressureFingerprintLevel.developing,
            ),
          ],
        ),
      ),
    );
  }
}
