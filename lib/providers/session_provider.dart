import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:speech_to_text/speech_recognition_result.dart' as stt;
import 'package:speech_to_text/speech_to_text.dart' as stt;

import '../controllers/recording_controller.dart';
import '../models/interview_turn.dart';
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
    this.speechStatus = '',
    this.interviewTurns = const [],
    this.hasLiveTranscript = false,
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
  final String speechStatus;

  /// Completed question/answer turns, shown only after the session ends.
  final List<InterviewTurn> interviewTurns;

  /// True when real speech has been captured (used by the review flow).
  final bool hasLiveTranscript;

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
    String? speechStatus,
    List<InterviewTurn>? interviewTurns,
    bool? hasLiveTranscript,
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
      speechStatus: speechStatus ?? this.speechStatus,
      interviewTurns: interviewTurns ?? this.interviewTurns,
      hasLiveTranscript: hasLiveTranscript ?? this.hasLiveTranscript,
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

  // On-device live speech recognition (no WebSocket, no audio recorder)
  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _speechInitialized = false;
  bool _sessionActive = false;
  bool _isListening = false;
  Timer? _restartTimer;
  String? _selectedLocaleId;

  // Internal transcript buffers — never published to the live-session UI.
  String _currentInterimText = '';
  String _currentFinalAnswer = '';
  DateTime? _answerStartedAt;

  void start(PracticeSession session) {
    _ticker?.cancel();
    final question = _interviewService.openingQuestion(
      session.type,
      session.language,
    );

    // Clear every previous transcript, turn and error state
    _currentInterimText = '';
    _currentFinalAnswer = '';
    _answerStartedAt = null;
    _sessionActive = true;
    isSpeechRecognitionActive = true;
    state = LiveSessionState(
      session: session,
      currentQuestion: question,
      transcriptLines: const [],
      metrics: _analysisService.baselineMetrics(),
      speechStatus: 'Preparing microphone…',
      interviewTurns: const [],
      hasLiveTranscript: false,
    );

    // Start native on-device speech recognition
    _initSpeech();

    // Start the timer for the pressure event (no transcript is generated here)
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tickForPressure());
  }

  void _tickForPressure() {
    final current = state;
    if (current == null || current.isPaused || current.sessionEnded) return;

    final elapsed = current.elapsed + const Duration(seconds: 1);

    state = current.copyWith(
      elapsed: elapsed,
    );

    // Auto-trigger the pressure event around the 11 second mark.
    if (!current.pressureEventFired && elapsed.inSeconds >= 11) {
      triggerPressureEvent();
    }
  }

  /// Initialize the single reusable SpeechToText instance, pick an English
  /// locale installed on the device, then start listening.
  Future<void> _initSpeech() async {
    try {
      if (!_speechInitialized) {
        final available = await _speech.initialize(
          onStatus: _onSpeechStatus,
          onError: _onSpeechError,
          debugLogging: true,
        );
        _speechInitialized = true;

        if (!available) {
          _setStatus('Speech recognition unavailable');
          return;
        }

        // Pick an installed English locale: prefer en_US, then en_GB,
        // otherwise the first locale starting with "en".
        final locales = await _speech.locales();
        stt.LocaleName? chosen;
        for (final l in locales) {
          if (l.localeId == 'en_US') { chosen = l; break; }
        }
        if (chosen == null) {
          for (final l in locales) {
            if (l.localeId == 'en_GB') { chosen = l; break; }
          }
        }
        chosen ??= locales.cast<stt.LocaleName?>().firstWhere(
              (l) => l!.localeId.startsWith('en'),
              orElse: () => locales.isNotEmpty ? locales.first : null,
            );
        if (chosen == null) {
          _setStatus('Speech recognition unavailable');
          return;
        }
        _selectedLocaleId = chosen.localeId;
        print('[STT] Selected locale: $_selectedLocaleId (${chosen.name})');
      }

      _startListening();
    } catch (e) {
      print('[STT] init error: $e');
      _setStatus('Speech recognition error');
    }
  }

  void _startListening() {
    if (!_sessionActive || _isListening || !_speechInitialized) return;
    _isListening = true;

    _speech.listen(
      onResult: _onSpeechResult,
      listenOptions: stt.SpeechListenOptions(
        partialResults: true,
        cancelOnError: false,
        listenMode: stt.ListenMode.dictation,
      ),
      localeId: _selectedLocaleId,
    );

    _setStatus('Listening…');
  }

  void _onSpeechResult(stt.SpeechRecognitionResult result) {
    final words = result.recognizedWords.trim();
    if (words.isEmpty) return; // Silence / empty partials produce nothing.

    final current = state;
    if (current == null || current.sessionEnded) return;

    // Store internally WITHOUT updating state — the transcript is hidden
    // during the live session, so no rebuild is needed per partial result.
    _answerStartedAt ??= DateTime.now();

    if (result.finalResult) {
      // Final results are appended once; interim is cleared.
      _currentFinalAnswer = _currentFinalAnswer.isEmpty
          ? words
          : '$_currentFinalAnswer $words';
      _currentInterimText = '';
    } else {
      // Partial results replace the interim text (cumulative, not appended).
      _currentInterimText = words;
    }
  }

  /// User tapped "Done answering": stop listening, merge final + interim,
  /// dedupe overlapping words, and store the completed interview turn.
  void doneAnswering() {
    final current = state;
    if (current == null || current.sessionEnded) return;

    _speech.stop();
    _isListening = false;

    // Combine finalized text with any trailing interim text.
    var answer = _currentFinalAnswer;
    final interim = _currentInterimText.trim();
    if (interim.isNotEmpty) {
      answer = answer.isEmpty ? interim : _mergeDedup(answer, interim);
    }
    answer = answer.trim();

    if (answer.isNotEmpty) {
      final turn = InterviewTurn(
        question: current.currentQuestion,
        answer: answer,
        startedAt: _answerStartedAt ?? DateTime.now(),
        completedAt: DateTime.now(),
      );
      state = current.copyWith(
        interviewTurns: [...current.interviewTurns, turn],
        hasLiveTranscript: true,
        speechStatus: 'Processing answer',
      );
    }

    // Clear buffers for the next answer.
    _currentInterimText = '';
    _currentFinalAnswer = '';
    _answerStartedAt = null;

    // Resume listening for the next answer after a short pause.
    if (_sessionActive) {
      _restartTimer?.cancel();
      _restartTimer = Timer(const Duration(milliseconds: 300), () {
        if (_sessionActive && !_isListening) _startListening();
      });
    }
  }

  /// Merge [base] and [extra], removing words at the seam that are already
  /// the tail of [base] (final and interim text often overlap).
  String _mergeDedup(String base, String extra) {
    final baseWords = base.split(RegExp(r'\s+'));
    final extraWords = extra.split(RegExp(r'\s+'));
    var overlap = 0;
    final maxOverlap =
        baseWords.length < extraWords.length ? baseWords.length : extraWords.length;
    for (var n = maxOverlap; n > 0; n--) {
      final tail = baseWords.sublist(baseWords.length - n).join(' ');
      final head = extraWords.sublist(0, n).join(' ');
      if (tail.toLowerCase() == head.toLowerCase()) {
        overlap = n;
        break;
      }
    }
    final remaining = extraWords.sublist(overlap).join(' ');
    return remaining.isEmpty ? base : '$base $remaining';
  }

  void _onSpeechStatus(String status) {
    print('[STT] status: $status');
    if (!_sessionActive) return;

    // Android stops recognition after a pause; restart automatically.
    if (status == 'done' || status == 'notListening') {
      _isListening = false;
      _restartTimer?.cancel();
      _restartTimer = Timer(const Duration(milliseconds: 300), () {
        if (_sessionActive && !_isListening) _startListening();
      });
    }
  }

  void _onSpeechError(dynamic error) {
    print('[STT] error: $error');
    _isListening = false;
    if (!_sessionActive) return;

    final message = error?.errorMsg?.toString() ?? '';
    if (message.contains('permission')) {
      _setStatus('Microphone permission denied');
      return; // Do not auto-restart without permission.
    }
    _setStatus('Speech recognition error');

    // With cancelOnError: false, still attempt to resume after a short delay.
    _restartTimer?.cancel();
    _restartTimer = Timer(const Duration(milliseconds: 300), () {
      if (_sessionActive && !_isListening) _startListening();
    });
  }

  void _setStatus(String status) {
    final current = state;
    if (current == null || current.speechStatus == status) return;
    state = current.copyWith(speechStatus: status);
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
    
    // Reset in-progress answer buffers for retry (completed turns are kept)
    _currentInterimText = '';
    _currentFinalAnswer = '';
    _answerStartedAt = null;
    state = state!.copyWith(transcriptLines: const []);
  }

  /// Stop recognition, cancel restart timers, mark session inactive.
  void _cleanupLiveTranscription() {
    _sessionActive = false;
    _isListening = false;
    isSpeechRecognitionActive = false;
    _restartTimer?.cancel();
    _restartTimer = null;
    _speech.stop();
  }

  /// End the live session and clean up resources.
  /// Completed interview turns are preserved for the review screen.
  void endSession() {
    final current = state;
    if (current == null) return;

    // Capture any in-progress answer before shutting down.
    var turns = current.interviewTurns;
    var hasTranscript = current.hasLiveTranscript;
    var pending = _currentFinalAnswer;
    final interim = _currentInterimText.trim();
    if (interim.isNotEmpty) {
      pending = pending.isEmpty ? interim : _mergeDedup(pending, interim);
    }
    pending = pending.trim();
    if (pending.isNotEmpty) {
      turns = [
        ...turns,
        InterviewTurn(
          question: current.currentQuestion,
          answer: pending,
          startedAt: _answerStartedAt ?? DateTime.now(),
          completedAt: DateTime.now(),
        ),
      ];
      hasTranscript = true;
    }

    // Stop recognition, cancel restart timers, mark session inactive.
    _cleanupLiveTranscription();

    // Cancel the ticker
    _ticker?.cancel();

    // Update session state, preserving the completed turns
    state = current.copyWith(
      sessionEnded: true,
      interviewTurns: turns,
      hasLiveTranscript: hasTranscript,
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

  void clear() {
    _ticker?.cancel();
    _restartTimer?.cancel();
    _currentInterimText = '';
    _currentFinalAnswer = '';
    _answerStartedAt = null;
    state = null;
  }

  @override
  void dispose() {
    _sessionActive = false;
    isSpeechRecognitionActive = false;
    _restartTimer?.cancel();
    _ticker?.cancel();
    _speech.cancel();
    super.dispose();
  }
}

final liveSessionProvider =
    StateNotifierProvider<LiveSessionNotifier, LiveSessionState?>(
      (ref) => LiveSessionNotifier(),
    );

final analysisServiceProvider = Provider((ref) => MockAnalysisService());
