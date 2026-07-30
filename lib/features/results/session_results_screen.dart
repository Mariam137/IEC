import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/theme_extensions.dart';
import '../../core/widgets/fingerprint_bar.dart';
import '../../core/widgets/gradient_button.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/stage_card.dart';
import '../../core/widgets/timeline_marker.dart';
import '../../models/practice_session.dart';
import '../../providers/history_provider.dart';
import '../../providers/practice_setup_provider.dart';
import '../../providers/session_provider.dart';
import '../../services/mock_analysis_service.dart';
import 'widgets/result_metric_card.dart';
import 'widgets/share_summary_sheet.dart';

class SessionResultsScreen extends ConsumerWidget {
  const SessionResultsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final sessionState = ref.watch(liveSessionProvider);
    final event = sessionState?.activeEvent;
    
    // Use the real result from session state if available, otherwise fallback to mock
    final result = sessionState?.finalResult ?? 
        MockAnalysisService().buildSessionResult(event != null ? [event] : []);
        
    final history = ref.watch(historyProvider);
    final entriesForType = history.entries
        .where((e) => e.type == sessionState?.session.type)
        .toList();

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(title: const Text('Session complete')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: colors.primaryGradient,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.auto_awesome_rounded,
                    color: Colors.white,
                    size: 26,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Session Status',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    result.summary,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            const SectionHeader(title: 'What went well'),
            const SizedBox(height: 12),
            StageCard(
              child: Column(
                children: result.strengths.map((strength) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.check_circle_outline_rounded, color: colors.success, size: 20),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          strength,
                          style: TextStyle(color: colors.textPrimary, fontSize: 14),
                        ),
                      ),
                    ],
                  ),
                )).toList(),
              ),
            ),
            const SizedBox(height: 24),
            const SectionHeader(title: 'What to improve'),
            const SizedBox(height: 12),
            StageCard(
              child: Column(
                children: result.improvements.map((improvement) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.trending_up_rounded, color: colors.warning, size: 20),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          improvement,
                          style: TextStyle(color: colors.textPrimary, fontSize: 14),
                        ),
                      ),
                    ],
                  ),
                )).toList(),
              ),
            ),
            const SizedBox(height: 24),
            const SectionHeader(title: 'Core metrics'),
            const SizedBox(height: 14),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.5,
              children: [
                ResultMetricCard(
                  label: 'Recovery time',
                  beforeValue:
                      '${event?.recoveryTimeBefore.toStringAsFixed(1) ?? '8.4'} sec',
                  value:
                      '${event?.recoveryTimeAfter?.toStringAsFixed(1) ?? '2.1'} sec',
                  icon: Icons.timer_outlined,
                ),
                ResultMetricCard(
                  label: 'Filler words',
                  value: '${result.fillerCountBefore}',
                  icon: Icons.record_voice_over_rounded,
                ),
                ResultMetricCard(
                  label: 'Direct answers',
                  value: '${result.directAnswers} of ${result.totalQuestions}',
                  icon: Icons.check_circle_outline_rounded,
                ),
                ResultMetricCard(
                  label: 'Avg. answer length',
                  value: '${result.averageAnswerLength.toStringAsFixed(0)} sec',
                  icon: Icons.notes_rounded,
                ),
                ResultMetricCard(
                  label: 'Longest pause',
                  value: '${result.longestPause.toStringAsFixed(1)} sec',
                  icon: Icons.pause_circle_outline_rounded,
                ),
              ],
            ),
            const SizedBox(height: 24),
            const SectionHeader(title: 'Breakpoint timeline'),
            const SizedBox(height: 14),
            StageCard(
              child: const TimelineMarkerRow(
                points: [
                  TimelinePoint(label: 'Start', type: TimelinePointType.normal),
                  TimelinePoint(
                    label: 'Pressure',
                    type: TimelinePointType.pressure,
                  ),
                  TimelinePoint(
                    label: 'Breakpoint',
                    type: TimelinePointType.breakpoint,
                  ),
                  TimelinePoint(
                    label: 'Recovered',
                    type: TimelinePointType.recovery,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            const SectionHeader(title: 'Pressure Fingerprint update'),
            const SizedBox(height: 14),
            StageCard(
              child: Column(
                children: result.pressureFingerprint.entries
                    .map(
                      (e) => Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: FingerprintBar(label: e.key, level: e.value),
                      ),
                    )
                    .toList(),
              ),
            ),
            const SizedBox(height: 24),
            const SectionHeader(title: 'Recommended next drill'),
            const SizedBox(height: 14),
            StageCard(
              elevated: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    result.recommendedDrillTitle,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    result.recommendedDrillDescription,
                    style: TextStyle(
                      fontSize: 13,
                      color: colors.textSecondary,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 16),
                  GradientButton(
                    label: 'Start recommended drill',
                    icon: Icons.play_arrow_rounded,
                    onPressed: () {
                      ref.read(practiceSetupProvider.notifier).reset();
                      ref
                          .read(practiceSetupProvider.notifier)
                          .preselect(
                            sessionState?.session.type ??
                                PracticeType.jobInterview,
                          );
                      context.pushReplacement(AppRoutes.practiceSetup);
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: SecondaryButton(
                    label: 'Return home',
                    icon: Icons.home_rounded,
                    onPressed: () => context.go(AppRoutes.home),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SecondaryButton(
                    label: 'Share summary',
                    icon: Icons.ios_share_rounded,
                    onPressed: () => ShareSummarySheet.show(context),
                  ),
                ),
              ],
            ),
            if (entriesForType.isNotEmpty) const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}
