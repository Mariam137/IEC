import 'dart:math';

import '../models/pressure_event.dart';
import '../models/session_result.dart';

/// Small live-metric snapshot displayed during a session.
class LiveMetrics {
  const LiveMetrics({
    required this.paceWpm,
    required this.fillerCount,
    required this.currentAnswerSeconds,
    required this.gazeStatus,
  });

  final int paceWpm;
  final int fillerCount;
  final int currentAnswerSeconds;
  final String gazeStatus;
}

/// Produces mock analysis output. Every method here is deterministic-ish
/// (small randomness) so the prototype feels alive without needing any
/// real audio/video processing.
class MockAnalysisService {
  MockAnalysisService({Random? random}) : _random = random ?? Random();

  final Random _random;

  LiveMetrics baselineMetrics() => const LiveMetrics(
    paceWpm: 128,
    fillerCount: 0,
    currentAnswerSeconds: 0,
    gazeStatus: 'Steady',
  );

  LiveMetrics underPressureMetrics(LiveMetrics current) {
    return LiveMetrics(
      paceWpm: current.paceWpm + 26 + _random.nextInt(10),
      fillerCount: current.fillerCount + 1 + _random.nextInt(2),
      currentAnswerSeconds: current.currentAnswerSeconds,
      gazeStatus: 'Drifting',
    );
  }

  PressureEvent createBreakpointEvent({
    required Duration timestamp,
    required String triggerText,
  }) {
    return PressureEvent(
      id: 'evt-${timestamp.inSeconds}',
      timestamp: timestamp,
      triggerType: 'Challenged by interviewer',
      triggerText: triggerText,
      recoveryTimeBefore: 8.4,
      fillersBefore: 0,
      structureBefore: AnswerStructure.lost,
      paceChangePercent: 38,
      directAnswerBefore: false,
    );
  }

  /// Generates the "Attempt 2" outcome once the user retries a breakpoint.
  PressureEvent generateRetryOutcome(PressureEvent original) {
    return original.copyWith(
      recoveryTimeAfter: 2.1,
      fillersAfter: 1,
      structureAfter: AnswerStructure.maintained,
      directAnswerAfter: true,
    );
  }

  SessionResult buildSessionResult(List<PressureEvent> events) {
    final recoveryImprovement = events.isEmpty
        ? 0.0
        : events
                  .map(
                    (e) =>
                        e.recoveryTimeBefore -
                        (e.recoveryTimeAfter ?? e.recoveryTimeBefore),
                  )
                  .reduce((a, b) => a + b) /
              events.length;

    return SessionResult(
      recoveryImprovement: recoveryImprovement == 0 ? 6.3 : recoveryImprovement,
      directAnswers: 3,
      totalQuestions: 4,
      averageAnswerLength: 51,
      fillerCountBefore: 5,
      fillerCountAfter: 1,
      longestPause: 4.2,
      pressureFingerprint: const {
        'Interruptions': PressureFingerprintLevel.trainingPriority,
        'Silence': PressureFingerprintLevel.strong,
        'Time pressure': PressureFingerprintLevel.developing,
        'Skeptical follow-ups': PressureFingerprintLevel.developing,
        'Unexpected questions': PressureFingerprintLevel.strong,
      },
      recommendedDrillTitle: 'Interruption Recovery Sprint',
      recommendedDrillDescription:
          'Five short questions where the interviewer interrupts and asks '
          'for your individual contribution.',
    );
  }

  Map<String, PressureFingerprintLevel> homeFingerprintPreview() => const {
    'Interruptions': PressureFingerprintLevel.trainingPriority,
    'Skeptical questions': PressureFingerprintLevel.developing,
    'Silence': PressureFingerprintLevel.strong,
    'Time pressure': PressureFingerprintLevel.developing,
    'Unexpected follow-ups': PressureFingerprintLevel.strong,
  };
}
