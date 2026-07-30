import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:speech_to_text/speech_recognition_result.dart' as speech_result;
import 'package:speech_to_text/speech_to_text.dart' as stt;

import '../controllers/recording_controller.dart';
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
    this.finalTranscript = '',
    this.interimTranscript = '',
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
  final String finalTranscript;
  final String interimTranscript;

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
    String? finalTranscript,
    String? interimTranscript,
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
      finalTranscript: finalTranscript ?? this.finalTranscript,
      interimTranscript: interimTranscript ?? this.interimTranscript,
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

  void start(PracticeSession session) {
    _ticker?.cancel();
    final question = _interviewService.openingQuestion(
      session.type,
      session.language,
    );

    // Clear previous transcript and mark the session active
    _sessionActive = true;
    isSpeechRecognitionActive = true;
    state = LiveSessionState(
      session: session,
      currentQuestion: question,
      transcriptLines: const [],
      metrics: _analysisService.baselineMetrics(),
      speechStatus: 'Preparing microphone…',
      finalTranscript: '',
      interimTranscript: '',
    );

    // Start native on-device speech recognition
    _initSpeech();

    // Start the timer for the pressure event (no transcript is generated here)
    _ticker = Timer.periodic(
      const Duration(seconds: 1),
      (_) => _tickForPressure(),
    );
  }

  void _tickForPressure() {
    final current = state;
    if (current == null || current.isPaused || current.sessionEnded) return;

    final elapsed = current.elapsed + const Duration(seconds: 1);

    state = current.copyWith(elapsed: elapsed);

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
          if (l.localeId == 'en_US') {
            chosen = l;
            break;
          }
        }
        if (chosen == null) {
          for (final l in locales) {
            if (l.localeId == 'en_GB') {
              chosen = l;
              break;
            }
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
      }

      _startListening();
    } catch (_) {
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
        localeId: _selectedLocaleId,
      ),
    );

    _setStatus('Listening…');
  }

  void _onSpeechResult(speech_result.SpeechRecognitionResult result) {
    final words = result.recognizedWords.trim();
    if (words.isEmpty) return; // Silence / empty partials produce nothing.

    final current = state;
    if (current == null || current.sessionEnded) return;

    // speech_to_text returns cumulative recognizedWords for the current
    // utterance, so we replace the interim line rather than appending.
    // When a result is final, append it to the accumulated final transcript.
    if (result.finalResult) {
      final combined = current.finalTranscript.isEmpty
          ? words
          : '${current.finalTranscript} $words';
      state = current.copyWith(
        finalTranscript: combined,
        interimTranscript: '',
        transcriptLines: [combined],
      );
    } else {
      final combined = current.finalTranscript.isEmpty
          ? words
          : '${current.finalTranscript} $words';
      state = current.copyWith(
        interimTranscript: words,
        transcriptLines: [combined],
      );
    }
  }

  void _onSpeechStatus(String status) {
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
    _isListening = false;
    if (!_sessionActive) return;

    final message = error?.errorMsg?.toString() ?? '';
    if (message.contains('permission')) {
      _setStatus('Microphone permission denied');
      return; // Do not auto-restart without permission.
    }
    _setStatus('Speech recognition error');

    // With cancelOnError disabled, still attempt to resume after a short delay.
    _restartTimer?.cancel();
    _restartTimer = Timer(const Duration(milliseconds: 300), () {
      if (_sessionActive && !_isListening) _startListening();
    });
  }

  void _setStatus(String status) {
    final current = state;
    if (current == null) return;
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

    // Reset transcript for retry
    state = state!.copyWith(
      finalTranscript: '',
      interimTranscript: '',
      transcriptLines: const [],
    );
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

  /// End the live session and clean up resources
  void endSession() {
    final current = state;
    if (current == null) return;

    // Clean up live transcription resources
    _cleanupLiveTranscription();

    // Cancel the ticker
    _ticker?.cancel();

    // Update session state
    state = current.copyWith(sessionEnded: true);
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
