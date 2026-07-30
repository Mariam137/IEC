import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/theme_extensions.dart';
import '../../core/widgets/fingerprint_bar.dart';
import '../../core/widgets/scenario_card.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/stage_card.dart';
import '../../models/practice_session.dart';
import '../../providers/history_provider.dart';
import '../../providers/practice_setup_provider.dart';
import '../../services/mock_analysis_service.dart';
import 'widgets/home_hero_card.dart';
import 'widgets/notifications_sheet.dart';
import 'widgets/recent_session_card.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  static const _scenarios = [
    (
      type: PracticeType.jobInterview,
      icon: Icons.work_outline_rounded,
      description: 'Structured Q&A with follow-ups',
      duration: '10 min',
      difficulty: 'Challenging',
    ),
    (
      type: PracticeType.scholarshipInterview,
      icon: Icons.school_outlined,
      description: 'Panel-style scholarship review',
      duration: '10 min',
      difficulty: 'Calm',
    ),
    (
      type: PracticeType.presentation,
      icon: Icons.slideshow_outlined,
      description: 'Timed talk with audience Q&A',
      duration: '15 min',
      difficulty: 'Challenging',
    ),
    (
      type: PracticeType.startupPitch,
      icon: Icons.rocket_launch_outlined,
      description: 'Investor-style pitch pressure',
      duration: '5 min',
      difficulty: 'High Pressure',
    ),
  ];

  void _openSetup(BuildContext context, WidgetRef ref, PracticeType? type) {
    final notifier = ref.read(practiceSetupProvider.notifier);
    notifier.reset();
    if (type != null) notifier.preselect(type);
    context.push(AppRoutes.practiceSetup);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final history = ref.watch(historyProvider);
    final fingerprint = MockAnalysisService().homeFingerprintPreview();

    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Good evening',
                        style: TextStyle(fontSize: 13, color: colors.textMuted),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Ready for your next round?',
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                    ],
                  ),
                ),
                Semantics(
                  button: true,
                  label: 'Notifications',
                  child: IconButton(
                    onPressed: () => NotificationsSheet.show(context),
                    icon: Icon(
                      Icons.notifications_none_rounded,
                      color: colors.textPrimary,
                    ),
                  ),
                ),
                Semantics(
                  button: true,
                  label: 'Profile',
                  child: InkWell(
                    borderRadius: BorderRadius.circular(24),
                    onTap: () => context.push(AppRoutes.profile),
                    child: CircleAvatar(
                      radius: 20,
                      backgroundColor: colors.elevatedSurface,
                      child: Icon(
                        Icons.person_rounded,
                        color: colors.textSecondary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            HomeHeroCard(
              onContinue: () => _openSetup(context, ref, null),
              onQuickPractice: () =>
                  _openSetup(context, ref, PracticeType.jobInterview),
            ),
            const SizedBox(height: 28),
            SectionHeader(
              title: 'Challenges',
              subtitle: 'Spontaneous speaking practice',
            ),
            const SizedBox(height: 14),
            StageCard(
              onTap: () => context.push(AppRoutes.randomTopicChallenge),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: colors.primaryAccent.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.auto_awesome_rounded,
                      color: colors.primaryAccent,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Random Topic Challenge',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: colors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Get a random topic and time limit to speak on the fly.',
                          style: TextStyle(
                            fontSize: 13,
                            color: colors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: colors.textMuted,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            const SectionHeader(title: 'Quick practice'),
            const SizedBox(height: 14),
            LayoutBuilder(
              builder: (context, constraints) {
                final useOneColumn = constraints.maxWidth < 360;
                final columns = useOneColumn
                    ? 1
                    : (constraints.maxWidth > 620 ? 4 : 2);
                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: columns,
                    crossAxisSpacing: 14,
                    mainAxisSpacing: 14,
                    mainAxisExtent: useOneColumn ? 220 : 250,
                  ),
                  itemCount: _scenarios.length,
                  itemBuilder: (context, index) {
                    final s = _scenarios[index];
                    return ScenarioCard(
                      title: s.type.label,
                      description: s.description,
                      icon: s.icon,
                      duration: s.duration,
                      difficulty: s.difficulty,
                      onTap: () => _openSetup(context, ref, s.type),
                    );
                  },
                );
              },
            ),
            const SizedBox(height: 28),
            SectionHeader(
              title: 'Pressure Fingerprint',
              subtitle: 'Where interruptions and pressure affect you most',
              trailingLabel: 'Details',
              onTrailingTap: () => context.push(AppRoutes.progress),
            ),
            const SizedBox(height: 14),
            StageCard(
              child: Column(
                children: fingerprint.entries
                    .map(
                      (e) => Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: FingerprintBar(label: e.key, level: e.value),
                      ),
                    )
                    .toList(),
              ),
            ),
            const SizedBox(height: 28),
            const SectionHeader(title: 'Recent sessions'),
            const SizedBox(height: 14),
            if (history.entries.isEmpty)
              Text(
                'No sessions yet. Start your first round above.',
                style: TextStyle(color: colors.textMuted, fontSize: 13),
              )
            else
              ...history.entries
                  .take(3)
                  .map(
                    (entry) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: RecentSessionCard(
                        entry: entry,
                        onViewResults: () =>
                            context.push(AppRoutes.sessionResults),
                      ),
                    ),
                  ),
          ],
        ),
      ),
    );
  }
}
