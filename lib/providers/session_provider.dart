import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/practice_session.dart';
import '../models/pressure_event.dart';
import '../services/mock_analysis_service.dart';
import '../services/mock_interview_service.dart';

/// Snapshot of the live practice session state machine. Drives the Live
/// Session, Breakpoint, Pressure Replay and Comparison screens.
class LiveSessionState {
  const LiveSessionState({
    required this.session,
    this.elapsed = Duration.zero,
    this.isPaused = false,
    this.isMuted = false,
    this.isCameraOn = true,
    this.currentQuestion = '',
    this.transcriptLines = const [],
    this.metrics,
    this.currentCue,
    this.pressureEventFired = false,
    this.breakpointDetected = false,
    this.activeEvent,
    this.attemptNumber = 1,
    this.sessionEnded = false,
    this.retryFinished = false,
  });

  final PracticeSession session;
  final Duration elapsed;
  final bool isPaused;
  final bool isMuted;
  final bool isCameraOn;
  final String currentQuestion;
  final List<String> transcriptLines;
  final LiveMetrics? metrics;
  final String? currentCue;
  final bool pressureEventFired;
  final bool breakpointDetected;
  final PressureEvent? activeEvent;
  final int attemptNumber;
  final bool sessionEnded;
  final bool retryFinished;

  LiveSessionState copyWith({
    Duration? elapsed,
    bool? isPaused,
    bool? isMuted,
    bool? isCameraOn,
    String? currentQuestion,
    List<String>? transcriptLines,
    LiveMetrics? metrics,
    String? currentCue,
    bool clearCue = false,
    bool? pressureEventFired,
    bool? breakpointDetected,
    PressureEvent? activeEvent,
    int? attemptNumber,
    bool? sessionEnded,
    bool? retryFinished,
  }) {
    return LiveSessionState(
      session: session,
      elapsed: elapsed ?? this.elapsed,
      isPaused: isPaused ?? this.isPaused,
      isMuted: isMuted ?? this.isMuted,
      isCameraOn: isCameraOn ?? this.isCameraOn,
      currentQuestion: currentQuestion ?? this.currentQuestion,
      transcriptLines: transcriptLines ?? this.transcriptLines,
      metrics: metrics ?? this.metrics,
      currentCue: clearCue ? null : (currentCue ?? this.currentCue),
      pressureEventFired: pressureEventFired ?? this.pressureEventFired,
      breakpointDetected: breakpointDetected ?? this.breakpointDetected,
      activeEvent: activeEvent ?? this.activeEvent,
      attemptNumber: attemptNumber ?? this.attemptNumber,
      sessionEnded: sessionEnded ?? this.sessionEnded,
      retryFinished: retryFinished ?? this.retryFinished,
    );
  }
}

class LiveSessionNotifier extends StateNotifier<LiveSessionState?> {
  LiveSessionNotifier()
    : _interviewService = const MockInterviewService(),
      _analysisService = MockAnalysisService(),
      super(null);

  final MockInterviewService _interviewService;
  final MockAnalysisService _analysisService;

  Timer? _ticker;
  int _transcriptIndex = 0;

  void start(PracticeSession session) {
    _ticker?.cancel();
    final question = _interviewService.openingQuestion(
      session.type,
      session.language,
    );
    final lines = _interviewService.transcriptLinesFor(session.language);
    _transcriptIndex = 0;
    state = LiveSessionState(
      session: session,
      currentQuestion: question,
      transcriptLines: [lines.first],
      metrics: _analysisService.baselineMetrics(),
    );
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick(lines));
  }

  void _tick(List<String> lines) {
    final current = state;
    if (current == null || current.isPaused || current.sessionEnded) return;

    final elapsed = current.elapsed + const Duration(seconds: 1);
    var transcriptLines = current.transcriptLines;

    if (elapsed.inSeconds % 4 == 0 && _transcriptIndex < lines.length - 1) {
      _transcriptIndex++;
      transcriptLines = [...transcriptLines, lines[_transcriptIndex]];
    }

    state = current.copyWith(
      elapsed: elapsed,
      transcriptLines: transcriptLines,
    );

    // Auto-trigger the pressure event around the 11 second mark.
    if (!current.pressureEventFired && elapsed.inSeconds >= 11) {
      triggerPressureEvent();
    }
  }

  void togglePause() {
    final current = state;
    if (current == null) return;
    state = current.copyWith(isPaused: !current.isPaused);
  }

  void toggleMute() {
    final current = state;
    if (current == null) return;
    state = current.copyWith(isMuted: !current.isMuted);
  }

  void toggleCamera() {
    final current = state;
    if (current == null) return;
    state = current.copyWith(isCameraOn: !current.isCameraOn);
  }

  /// Fires immediately, either from the auto-timer or the demo button.
  void triggerPressureEvent() {
    final current = state;
    if (current == null || current.pressureEventFired) return;

    final followUp = _interviewService.pressureFollowUp(
      current.session.language,
    );
    final pressuredMetrics = _analysisService.underPressureMetrics(
      current.metrics ?? _analysisService.baselineMetrics(),
    );

    state = current.copyWith(
      pressureEventFired: true,
      currentQuestion: followUp,
      metrics: pressuredMetrics,
      currentCue: 'Pause before continuing',
    );

    Timer(const Duration(seconds: 3), () {
      final latest = state;
      if (latest == null) return;
      final event = _analysisService.createBreakpointEvent(
        timestamp: latest.elapsed,
        triggerText: followUp,
      );
      state = latest.copyWith(
        breakpointDetected: true,
        activeEvent: event,
        currentCue: 'Answer the question directly',
      );
    });
  }

  /// Starts Attempt 2 after the user chooses to rewind and retry.
  void startRetry() {
    final current = state;
    if (current == null) return;
    state = current.copyWith(
      attemptNumber: 2,
      breakpointDetected: false,
      retryFinished: false,
      elapsed: current.elapsed,
      currentCue: null,
      clearCue: true,
    );
  }

  void finishRetryAttempt() {
    final current = state;
    if (current == null || current.activeEvent == null) return;
    final outcome = _analysisService.generateRetryOutcome(current.activeEvent!);
    state = current.copyWith(activeEvent: outcome, retryFinished: true);
  }

  void continueWithoutRetrying() {
    final current = state;
    if (current == null) return;
    state = current.copyWith(breakpointDetected: false);
  }

  void endSession() {
    _ticker?.cancel();
    final current = state;
    if (current == null) return;
    state = current.copyWith(sessionEnded: true);
  }

  void clear() {
    _ticker?.cancel();
    state = null;
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }
}

final liveSessionProvider =
    StateNotifierProvider<LiveSessionNotifier, LiveSessionState?>(
      (ref) => LiveSessionNotifier(),
    );

final analysisServiceProvider = Provider((ref) => MockAnalysisService());
