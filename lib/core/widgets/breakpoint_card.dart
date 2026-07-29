import 'package:flutter/material.dart';

import '../../models/pressure_event.dart';
import '../theme/theme_extensions.dart';

/// Flagship "Breakpoint detected" card rendered with the warm breakpoint
/// gradient border/glow.
class BreakpointCard extends StatelessWidget {
  const BreakpointCard({super.key, required this.event});

  final PressureEvent event;

  String _formatTimestamp(Duration d) {
    final minutes = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        gradient: colors.breakpointGradient,
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: colors.danger.withValues(alpha: 0.35),
            blurRadius: 30,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ShaderMask(
              shaderCallback: (bounds) =>
                  colors.breakpointGradient.createShader(bounds),
              child: const Text(
                'Breakpoint detected',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Your delivery changed after the interviewer challenged your '
              'contribution.',
              style: TextStyle(fontSize: 14, color: colors.textSecondary),
            ),
            const SizedBox(height: 20),
            _row(context, 'Timestamp', _formatTimestamp(event.timestamp)),
            _row(context, 'Trigger', event.triggerType),
            _row(
              context,
              'Recovery time',
              '${event.recoveryTimeBefore.toStringAsFixed(1)} seconds',
            ),
            _row(context, 'Pace change', '+${event.paceChangePercent ?? 0}%'),
            _row(
              context,
              'Filler words',
              '${event.fillersBefore} → ${event.fillersAfter ?? event.fillersBefore + 5}',
            ),
            _row(context, 'Answer structure', event.structureBefore.label),
          ],
        ),
      ),
    );
  }

  Widget _row(BuildContext context, String label, String value) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: 13, color: colors.textMuted)),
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
}
