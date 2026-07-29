import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/theme_extensions.dart';
import '../../core/widgets/gradient_button.dart';
import '../../core/widgets/stage_card.dart';
import '../../providers/session_provider.dart';
import '../../services/mock_interview_service.dart';

/// Attempt 2 flow: 3-2-1 countdown, replayed challenge question, a short
/// retry timer, then navigation to the comparison screen.
class PressureReplayScreen extends ConsumerStatefulWidget {
  const PressureReplayScreen({super.key});

  @override
  ConsumerState<PressureReplayScreen> createState() =>
      _PressureReplayScreenState();
}

class _PressureReplayScreenState extends ConsumerState<PressureReplayScreen> {
  int _countdown = 3;
  bool _countdownDone = false;
  Duration _retryElapsed = Duration.zero;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _runCountdown();
  }

  void _runCountdown() {
    Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      if (_countdown <= 1) {
        timer.cancel();
        setState(() => _countdownDone = true);
        _startRetryTimer();
      } else {
        setState(() => _countdown -= 1);
      }
    });
  }

  void _startRetryTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _retryElapsed += const Duration(seconds: 1));
    });
  }

  void _finishAttempt() {
    _timer?.cancel();
    ref.read(liveSessionProvider.notifier).finishRetryAttempt();
    context.push(AppRoutes.attemptComparison);
  }

  void _tryAgain() {
    _timer?.cancel();
    setState(() {
      _countdown = 3;
      _countdownDone = false;
      _retryElapsed = Duration.zero;
    });
    _runCountdown();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final sessionState = ref.watch(liveSessionProvider);
    final language = sessionState?.session.language;
    const interviewService = MockInterviewService();
    final challenge = language != null
        ? interviewService.pressureFollowUp(language)
        : 'You keep saying "we." What did you personally contribute?';
    final cue = language != null
        ? interviewService.replayCue(language)
        : 'Start with a direct sentence, then give one example.';

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(title: const Text('Pressure Replay')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: !_countdownDone
                ? _CountdownView(count: _countdown)
                : SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: colors.primaryAccent.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            'ATTEMPT 2',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1,
                              color: colors.primaryAccent,
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        StageCard(
                          elevated: true,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Interviewer challenge',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                challenge,
                                style: TextStyle(
                                  fontSize: 15,
                                  color: colors.textPrimary,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        StageCard(
                          borderColor: colors.secondaryAccent.withValues(
                            alpha: 0.5,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.lightbulb_outline_rounded,
                                color: colors.secondaryAccent,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  cue,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    color: colors.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),
                        Text(
                          _formatDuration(_retryElapsed),
                          style: Theme.of(context).textTheme.displayLarge,
                        ),
                        const SizedBox(height: 24),
                        Row(
                          children: [
                            Expanded(
                              child: SecondaryButton(
                                label: 'Try again',
                                icon: Icons.refresh_rounded,
                                onPressed: _tryAgain,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: GradientButton(
                                label: 'Finish attempt',
                                icon: Icons.check_rounded,
                                onPressed: _finishAttempt,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
          ),
        ),
      ),
    );
  }

  String _formatDuration(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }
}

class _CountdownView extends StatelessWidget {
  const _CountdownView({required this.count});
  final int count;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Get ready to retry',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 24),
        TweenAnimationBuilder<double>(
          key: ValueKey(count),
          tween: Tween(begin: 0.6, end: 1.0),
          duration: const Duration(milliseconds: 400),
          builder: (context, scale, child) =>
              Transform.scale(scale: scale, child: child),
          child: Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              gradient: colors.primaryGradient,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                '$count',
                style: const TextStyle(
                  fontSize: 48,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
