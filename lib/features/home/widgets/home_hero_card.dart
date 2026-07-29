import 'package:flutter/material.dart';

import '../../../core/theme/theme_extensions.dart';
import '../../../core/widgets/gradient_button.dart';
import '../../../core/widgets/stage_card.dart';

/// "Continue your pressure training" hero card shown at the top of Home.
class HomeHeroCard extends StatelessWidget {
  const HomeHeroCard({
    super.key,
    required this.onContinue,
    required this.onQuickPractice,
    this.level = 3,
    this.completedRetries = 12,
    this.progress = 0.62,
  });

  final VoidCallback onContinue;
  final VoidCallback onQuickPractice;
  final int level;
  final int completedRetries;
  final double progress;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            colors.primaryAccent.withValues(alpha: 0.22),
            colors.secondaryAccent.withValues(alpha: 0.12),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Continue your pressure training',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 6),
          Text(
            'Your current focus: recovering after interruptions',
            style: TextStyle(fontSize: 13, color: colors.textSecondary),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              _statBlock(context, 'Level', '$level'),
              const SizedBox(width: 20),
              _statBlock(context, 'Retries', '$completedRetries'),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: colors.border,
              valueColor: AlwaysStoppedAnimation(colors.primaryAccent),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: GradientButton(
                  label: 'Continue training',
                  onPressed: onContinue,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: SecondaryButton(
                  label: 'Quick practice',
                  onPressed: onQuickPractice,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _statBlock(BuildContext context, String label, String value) {
    final colors = context.colors;
    return StageCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      elevated: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: colors.textPrimary,
            ),
          ),
          Text(label, style: TextStyle(fontSize: 11, color: colors.textMuted)),
        ],
      ),
    );
  }
}
