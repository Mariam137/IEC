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

  /// Analyzes the transcript to see if it matches any document topics or facts.
  /// Returns a matching topic/fact if found, otherwise null.
  String? findMatchingTopic(String transcript, List<String> topics, List<String> facts) {
    if (transcript.isEmpty) return null;
    
    final lowerTranscript = transcript.toLowerCase();
    
    // Check topics first (usually broader)
    for (final topic in topics) {
      if (lowerTranscript.contains(topic.toLowerCase())) {
        return topic;
      }
    }
    
    // Check key facts
    for (final fact in facts) {
      // For facts, we look for key words or partial matches since they can be long
      final factWords = fact.toLowerCase().split(' ').where((w) => w.length > 4).toList();
      for (final word in factWords) {
        if (lowerTranscript.contains(word)) {
          return fact;
        }
      }
    }
    
    return null;
  }

  /// Generates a personalized follow-up question based on the matched content.
  String generatePersonalizedQuestion(String matchedContent, bool isTopic) {
    if (isTopic) {
      return 'You mentioned "$matchedContent". Could you elaborate on how this specific aspect fits into your overall strategy?';
    } else {
      return 'Interesting point about "$matchedContent". What evidence or data do you have to support this specific claim?';
    }
  }

  SessionResult buildSessionResult(List<PressureEvent> events, {List<String> transcript = const []}) {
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
      summary: 'You maintained a professional tone throughout the session, especially when faced with skeptical follow-up questions. Your recovery time improved significantly after the second interruption.',
      strengths: const [
        'Excellent eye contact during challenging questions',
        'Strong vocal projection and clarity',
        'Quick recovery from unexpected interruptions',
      ],
      improvements: const [
        'High filler word count ("um", "like") when explaining complex data',
        'Slightly fast speaking pace under time pressure',
        'Initial hesitation before answering skeptical follow-ups',
      ],
      fullTranscript: transcript.isNotEmpty ? transcript : const [
        'Interviewer: Welcome. Let\'s start by discussing your experience with data analysis.',
        'User: Sure, I have worked on several projects involving large datasets...',
        'Interviewer: But how do you handle data inconsistencies?',
        'User: Well, I usually start by cleaning the data and then...',
      ],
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
