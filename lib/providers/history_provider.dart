import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/practice_session.dart';
import '../models/session_result.dart';

/// A lightweight record used by the Home/Progress screens for "recent
/// sessions" and aggregate stats. Kept separate from [PracticeSession] to
/// avoid over-fetching full session detail in list views.
class SessionHistoryEntry {
  const SessionHistoryEntry({
    required this.id,
    required this.type,
    required this.date,
    required this.mainBreakpoint,
    required this.recoveryImprovement,
    required this.result,
  });

  final String id;
  final PracticeType type;
  final DateTime date;
  final String mainBreakpoint;
  final double recoveryImprovement;
  final SessionResult result;
}

class HistoryState {
  const HistoryState({
    this.entries = const [],
    this.totalRetries = 0,
    this.currentStreak = 3,
    this.completedDrills = 2,
  });

  final List<SessionHistoryEntry> entries;
  final int totalRetries;
  final int currentStreak;
  final int completedDrills;

  int get totalSessions => entries.length;

  double get averageRecoveryImprovement {
    if (entries.isEmpty) return 0;
    final sum = entries
        .map((e) => e.recoveryImprovement)
        .reduce((a, b) => a + b);
    return sum / entries.length;
  }

  HistoryState copyWith({
    List<SessionHistoryEntry>? entries,
    int? totalRetries,
    int? currentStreak,
    int? completedDrills,
  }) {
    return HistoryState(
      entries: entries ?? this.entries,
      totalRetries: totalRetries ?? this.totalRetries,
      currentStreak: currentStreak ?? this.currentStreak,
      completedDrills: completedDrills ?? this.completedDrills,
    );
  }
}

/// In-memory mock history, seeded with a couple of demo sessions so the
/// Home/Progress screens never look empty on first launch.
class HistoryNotifier extends StateNotifier<HistoryState> {
  HistoryNotifier() : super(_seed());

  static HistoryState _seed() {
    final now = DateTime.now();
    return HistoryState(
      entries: [
        SessionHistoryEntry(
          id: 'seed-1',
          type: PracticeType.jobInterview,
          date: now.subtract(const Duration(days: 1)),
          mainBreakpoint: 'Challenged by interviewer',
          recoveryImprovement: 6.3,
          result: _seedResult(),
        ),
        SessionHistoryEntry(
          id: 'seed-2',
          type: PracticeType.startupPitch,
          date: now.subtract(const Duration(days: 4)),
          mainBreakpoint: 'Unexpected follow-up question',
          recoveryImprovement: 3.8,
          result: _seedResult(),
        ),
      ],
      totalRetries: 5,
    );
  }

  static SessionResult _seedResult() => const SessionResult(
    recoveryImprovement: 6.3,
    directAnswers: 3,
    totalQuestions: 4,
    averageAnswerLength: 51,
    fillerCountBefore: 5,
    fillerCountAfter: 1,
    longestPause: 4.2,
    pressureFingerprint: {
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
    summary: 'You maintained a professional tone throughout the session, especially when faced with skeptical follow-up questions.',
    strengths: [
      'Excellent eye contact during challenging questions',
      'Strong vocal projection and clarity',
    ],
    improvements: [
      'High filler word count ("um", "like") when explaining complex data',
      'Slightly fast speaking pace under time pressure',
    ],
  );

  void addCompletedSession({
    required PracticeType type,
    required String mainBreakpoint,
    required double recoveryImprovement,
    required SessionResult result,
  }) {
    final entry = SessionHistoryEntry(
      id: 'session-${DateTime.now().millisecondsSinceEpoch}',
      type: type,
      date: DateTime.now(),
      mainBreakpoint: mainBreakpoint,
      recoveryImprovement: recoveryImprovement,
      result: result,
    );
    state = state.copyWith(
      entries: [entry, ...state.entries],
      totalRetries: state.totalRetries + 1,
    );
  }

  void clearHistory() {
    state = const HistoryState(entries: [], totalRetries: 0, currentStreak: 0);
  }
}

final historyProvider = StateNotifierProvider<HistoryNotifier, HistoryState>(
  (ref) => HistoryNotifier(),
);
