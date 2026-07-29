import 'package:flutter/material.dart';

import '../../../core/theme/theme_extensions.dart';
import '../../../core/widgets/app_modal_sheet.dart';
import '../../../core/widgets/stage_card.dart';

class NotificationsSheet extends StatelessWidget {
  const NotificationsSheet({super.key});

  static Future<void> show(BuildContext context) {
    return AppModalSheet.show(
      context: context,
      builder: (_) => const NotificationsSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final items = [
      (
        icon: Icons.bolt_rounded,
        title: 'New drill recommended',
        subtitle: 'Interruption Recovery Sprint is ready for you.',
      ),
      (
        icon: Icons.timeline_rounded,
        title: 'Recovery time improved',
        subtitle: 'You recovered 6.3 seconds faster in your last session.',
      ),
      (
        icon: Icons.emoji_events_rounded,
        title: '3-day streak',
        subtitle: 'Keep practicing to extend your streak.',
      ),
    ];

    return AppModalSheet(
      title: 'Notifications',
      child: Column(
        children: items
            .map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: StageCard(
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: colors.elevatedSurface,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          item.icon,
                          color: colors.primaryAccent,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.title,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              item.subtitle,
                              style: TextStyle(
                                fontSize: 12,
                                color: colors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
            .toList(),
      ),
    );
  }
}
