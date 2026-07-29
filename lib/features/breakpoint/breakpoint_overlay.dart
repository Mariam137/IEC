import 'package:flutter/material.dart';
import 'dart:ui';

import '../../core/theme/theme_extensions.dart';
import '../../core/widgets/breakpoint_card.dart';
import '../../core/widgets/gradient_button.dart';
import '../../core/widgets/timeline_marker.dart';
import '../../models/pressure_event.dart';
import 'why_detected_sheet.dart';

/// Full-screen overlay shown when a breakpoint is detected. The live
/// session content behind it should already be blurred/frozen by the
/// caller via a [Stack].
class BreakpointOverlay extends StatelessWidget {
  const BreakpointOverlay({
    super.key,
    required this.event,
    required this.onRewindRetry,
    required this.onContinue,
  });

  final PressureEvent event;
  final VoidCallback onRewindRetry;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
      child: Container(
        color: colors.background.withValues(alpha: 0.6),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
        child: Center(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                BreakpointCard(event: event),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: colors.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: colors.border),
                  ),
                  child: const TimelineMarkerRow(
                    points: [
                      TimelinePoint(
                        label: 'Normal',
                        type: TimelinePointType.normal,
                      ),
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
                ),
                const SizedBox(height: 24),
                GradientButton(
                  label: 'Rewind 5 seconds and retry',
                  icon: Icons.replay_rounded,
                  onPressed: onRewindRetry,
                ),
                const SizedBox(height: 12),
                SecondaryButton(
                  label: 'Continue without retrying',
                  onPressed: onContinue,
                ),
                const SizedBox(height: 14),
                TextButton(
                  onPressed: () => WhyDetectedSheet.show(context),
                  child: const Text('Why was this detected?'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
