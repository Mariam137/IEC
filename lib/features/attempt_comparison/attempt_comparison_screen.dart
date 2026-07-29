import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/theme_extensions.dart';
import '../../core/widgets/attempt_comparison_card.dart';
import '../../core/widgets/gradient_button.dart';
import '../../core/widgets/timeline_marker.dart';
import '../../models/practice_session.dart';
import '../../models/pressure_event.dart';
import '../../providers/history_provider.dart';
import '../../providers/session_provider.dart';
import '../../services/mock_analysis_service.dart';

class AttemptComparisonScreen extends ConsumerStatefulWidget {
  const AttemptComparisonScreen({super.key});

  @override
  ConsumerState<AttemptComparisonScreen> createState() =>
      _AttemptComparisonScreenState();
}

class _AttemptComparisonScreenState
    extends ConsumerState<AttemptComparisonScreen> {
  int _selectedIndex = 3;
  bool _saved = false;

  void _save(PressureEvent event) {
    final analysis = MockAnalysisService();
    final result = analysis.buildSessionResult([event]);
    final session = ref.read(liveSessionProvider);
    ref
        .read(historyProvider.notifier)
        .addCompletedSession(
          type: session?.session.type ?? PracticeType.jobInterview,
          mainBreakpoint: event.triggerType,
          recoveryImprovement:
              event.recoveryTimeBefore - (event.recoveryTimeAfter ?? 0),
          result: result,
        );
    setState(() => _saved = true);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Improvement saved to your progress.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final sessionState = ref.watch(liveSessionProvider);
    final event = sessionState?.activeEvent;

    if (event == null) {
      return Scaffold(
        backgroundColor: colors.background,
        appBar: AppBar(title: const Text('Attempt Comparison')),
        body: const Center(child: Text('No comparison data available.')),
      );
    }

    final improvement =
        event.recoveryTimeBefore -
        (event.recoveryTimeAfter ?? event.recoveryTimeBefore);

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(title: const Text('Attempt Comparison')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          children: [
            Text(
              'Your recovery improved',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 6),
            Text(
              'You recovered ${improvement.toStringAsFixed(1)} seconds faster.',
              style: TextStyle(fontSize: 14, color: colors.textSecondary),
            ),
            const SizedBox(height: 20),
            TimelineMarkerRow(
              selectedIndex: _selectedIndex,
              onSelected: (i) => setState(() => _selectedIndex = i),
              points: const [
                TimelinePoint(label: 'Normal', type: TimelinePointType.normal),
                TimelinePoint(
                  label: 'Pressure',
                  type: TimelinePointType.pressure,
                ),
                TimelinePoint(
                  label: 'Attempt 1',
                  type: TimelinePointType.breakpoint,
                ),
                TimelinePoint(
                  label: 'Attempt 2',
                  type: TimelinePointType.recovery,
                ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: AttemptComparisonCard(
                    attemptLabel: 'Attempt 1',
                    recoveryTime: event.recoveryTimeBefore,
                    fillers: event.fillersBefore + 5,
                    directAnswer: event.directAnswerBefore ?? false,
                    structureMaintained:
                        event.structureBefore == AnswerStructure.maintained,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: AttemptComparisonCard(
                    attemptLabel: 'Attempt 2',
                    recoveryTime: event.recoveryTimeAfter ?? 2.1,
                    fillers: event.fillersAfter ?? 1,
                    directAnswer: event.directAnswerAfter ?? true,
                    structureMaintained:
                        (event.structureAfter ?? AnswerStructure.maintained) ==
                        AnswerStructure.maintained,
                    highlight: true,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            GradientButton(
              label: _saved ? 'Improvement saved' : 'Save this improvement',
              icon: _saved ? Icons.check_rounded : Icons.save_outlined,
              onPressed: _saved ? null : () => _save(event),
            ),
            const SizedBox(height: 12),
            SecondaryButton(
              label: 'Retry once more',
              icon: Icons.replay_rounded,
              onPressed: () {
                ref.read(liveSessionProvider.notifier).startRetry();
                context.pushReplacement(AppRoutes.pressureReplay);
              },
            ),
            const SizedBox(height: 12),
            SecondaryButton(
              label: 'Continue session',
              icon: Icons.arrow_forward_rounded,
              onPressed: () =>
                  context.pushReplacement(AppRoutes.sessionResults),
            ),
          ],
        ),
      ),
    );
  }
}
