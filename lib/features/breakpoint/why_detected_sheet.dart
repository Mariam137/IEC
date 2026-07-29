import 'package:flutter/material.dart';

import '../../core/theme/theme_extensions.dart';
import '../../core/widgets/app_modal_sheet.dart';

/// Explains, in plain language, how the prototype flagged this moment as a
/// breakpoint. Explicitly avoids diagnosing anxiety or confidence.
class WhyDetectedSheet extends StatelessWidget {
  const WhyDetectedSheet({super.key});

  static Future<void> show(BuildContext context) {
    return AppModalSheet.show(
      context: context,
      builder: (_) => const WhyDetectedSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final points = [
      'A simulated increase in speaking pace right after the interruption.',
      'A longer pause before the next words were spoken.',
      'An increase in filler words such as "um" and "like".',
      'A loss of the structured start → example → conclusion pattern.',
    ];

    return AppModalSheet(
      title: 'Why was this detected?',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'This prototype uses simulated changes in pace, pauses, filler '
            'words, and answer structure to flag this moment. It does not '
            'diagnose anxiety or confidence.',
            style: TextStyle(
              fontSize: 13.5,
              color: colors.textSecondary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          ...points.map(
            (p) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.circle, size: 6, color: colors.textMuted),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      p,
                      style: TextStyle(fontSize: 13, color: colors.textPrimary),
                    ),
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
