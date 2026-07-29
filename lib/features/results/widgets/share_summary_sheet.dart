import 'package:flutter/material.dart';

import '../../../core/theme/theme_extensions.dart';
import '../../../core/widgets/app_modal_sheet.dart';
import '../../../core/widgets/gradient_button.dart';
import '../../../core/widgets/stage_card.dart';

/// Mock share sheet. Only exposes a high-level summary, never raw
/// transcript content, in line with the privacy requirements.
class ShareSummarySheet extends StatelessWidget {
  const ShareSummarySheet({super.key});

  static Future<void> show(BuildContext context) {
    return AppModalSheet.show(
      context: context,
      builder: (_) => const ShareSummarySheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final targets = [
      ('LinkedIn', Icons.business_center_rounded),
      ('Messages', Icons.chat_bubble_outline_rounded),
      ('Email', Icons.mail_outline_rounded),
      ('Copy link', Icons.link_rounded),
    ];

    return AppModalSheet(
      title: 'Share summary',
      subtitle: 'Only a high-level summary is shared — never raw transcripts.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          StageCard(
            elevated: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Session summary',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  'Recovered 6.3s faster after an interruption · Direct '
                  'answers: 3 of 4',
                  style: TextStyle(fontSize: 13, color: colors.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          GridView.count(
            crossAxisCount: 4,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            children: targets
                .map(
                  (t) => InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () {
                      Navigator.of(context).pop();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Shared to ${t.$1} (mock).')),
                      );
                    },
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircleAvatar(
                          radius: 22,
                          backgroundColor: colors.elevatedSurface,
                          child: Icon(t.$2, color: colors.textSecondary),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          t.$1,
                          style: TextStyle(
                            fontSize: 10.5,
                            color: colors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 8),
          GradientButton(
            label: 'Done',
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }
}
