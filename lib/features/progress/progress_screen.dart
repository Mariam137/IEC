import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/theme_extensions.dart';
import '../../core/widgets/empty_state_card.dart';
import '../../core/widgets/fingerprint_bar.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/stage_card.dart';
import '../../providers/history_provider.dart';
import '../../services/mock_analysis_service.dart';
import 'widgets/recovery_trend_chart.dart';
import 'widgets/weekly_activity_chart.dart';

class ProgressScreen extends ConsumerWidget {
  const ProgressScreen({super.key});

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
            Text(
              'Your progress',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 18),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.7,
              children: [
                _StatCard(
                  label: 'Total sessions',
                  value: '${history.totalSessions}',
                ),
                _StatCard(
                  label: 'Total retries',
                  value: '${history.totalRetries}',
                ),
                _StatCard(
                  label: 'Avg. recovery gain',
                  value:
                      '+${history.averageRecoveryImprovement.toStringAsFixed(1)}s',
                ),
                _StatCard(
                  label: 'Current streak',
                  value: '${history.currentStreak} days',
                ),
              ],
            ),
            const SizedBox(height: 24),
            const SectionHeader(title: 'Weekly practice activity'),
            const SizedBox(height: 14),
            StageCard(
              child: WeeklyActivityChart(
                values: const [0.4, 0.7, 0.3, 0.9, 0.5, 0.2, 0.6],
              ),
            ),
            const SizedBox(height: 24),
            const SectionHeader(title: 'Recovery-time trend'),
            const SizedBox(height: 14),
            StageCard(
              child: RecoveryTrendChart(
                values: const [8.4, 7.1, 6.0, 4.8, 3.6, 2.1],
              ),
            ),
            const SizedBox(height: 24),
            const SectionHeader(title: 'Pressure Fingerprint'),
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
            const SizedBox(height: 24),
            const SectionHeader(title: 'Most common breakpoint'),
            const SizedBox(height: 14),
            StageCard(
              child: Row(
                children: [
                  Icon(Icons.flash_on_rounded, color: colors.warning),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Challenged by interviewer about individual contribution',
                      style: TextStyle(
                        fontSize: 13.5,
                        color: colors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            SectionHeader(
              title: 'Completed drills',
              trailingLabel: '${history.completedDrills}',
            ),
            const SizedBox(height: 14),
            StageCard(
              child: Row(
                children: [
                  Icon(Icons.verified_rounded, color: colors.success),
                  const SizedBox(width: 12),
                  const Expanded(child: Text('Interruption Recovery Sprint')),
                  Text(
                    '${history.completedDrills}x',
                    style: TextStyle(color: colors.textMuted),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            const SectionHeader(title: 'Recent sessions'),
            const SizedBox(height: 14),
            if (history.entries.isEmpty)
              const EmptyStateCard(
                title: 'No sessions yet',
                message: 'Complete a training round to see it here.',
                icon: Icons.history_rounded,
              )
            else
              ...history.entries.map(
                (entry) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: StageCard(
                    onTap: () => context.push(AppRoutes.sessionResults),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                entry.type.label,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                DateFormat('MMM d, yyyy').format(entry.date),
                                style: TextStyle(
                                  fontSize: 12,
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
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return StageCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(label, style: TextStyle(fontSize: 12, color: colors.textMuted)),
        ],
      ),
    );
  }
}
