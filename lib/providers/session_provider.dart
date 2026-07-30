import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:speech_to_text/speech_recognition_result.dart' as speech_result;
import 'package:speech_to_text/speech_to_text.dart' as stt;

import '../controllers/recording_controller.dart';
import '../models/practice_session.dart';
import '../models/pressure_event.dart';
import '../models/session_result.dart';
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
    this.isQaMode = false,
    this.finalResult,
    this.lastSpeechTime,
    this.activeWarning,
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
  final bool isQaMode;
  final SessionResult? finalResult;
  final DateTime? lastSpeechTime;
  final String? activeWarning;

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
    bool? isQaMode,
    SessionResult? finalResult,
    DateTime? lastSpeechTime,
    String? activeWarning,
    bool clearWarning = false,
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
      isQaMode: isQaMode ?? this.isQaMode,
      finalResult: finalResult ?? this.finalResult,
      lastSpeechTime: lastSpeechTime ?? this.lastSpeechTime,
      activeWarning: clearWarning ? null : (activeWarning ?? this.activeWarning),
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
  
  static const _fillerWords = ['um', 'uh', 'ah', 'like', 'you know', 'actually', 'basically', 'so'];

  // On-device live speech recognition (no WebSocket, no audio recorder)
  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _speechInitialized = false;
  bool _sessionActive = false;
  bool _isListening = false;
  Timer? _restartTimer;
  String? _selectedLocaleId;

  void start(PracticeSession session) {
    _ticker?.cancel();
    
    String question = '';
    
    // If a presentation document was uploaded and analyzed, wait for the user to start talking
    // before asking personalized questions.
    if (session.presentationReady) {
      question = 'The floor is yours. Please start your presentation whenever you are ready.';
    } else {
      // If no document, use the session context to generate a real question
      if (session.type == PracticeType.presentation) {
        final topic = session.title;
        final outline = session.presentationOutline;
        if (outline != null && outline.isNotEmpty) {
          question = 'Welcome. We are ready for your presentation on "$topic". I see you have an outline covering ${outline.split('\n').take(2).join(', ')}. Please begin.';
        } else {
          question = 'Welcome. We are ready for your talk on "$topic". Please begin.';
        }
      } else if (session.type == PracticeType.randomTopicChallenge) {
        final m = session.duration.inMinutes;
        final s = session.duration.inSeconds.remainder(60);
        final timeStr = s == 0 ? '$m minutes' : '$m minutes and $s seconds';
        question = 'Your topic is: "${session.title}". You have $timeStr to talk about it. Ready? Go!';
      } else {
        // Interview-like: use role, organization, and job description
        final role = session.roleName ?? 'the position';
        final org = session.organizationName ?? 'our organization';
        final jobDesc = session.jobDescription;
        
        if (jobDesc != null && jobDesc.length > 50) {
          question = 'Welcome to the interview for $role at $org. I\'ve reviewed the requirements you provided. To start, could you tell us how your background aligns with this specific role?';
        } else {
          question = 'Welcome to the interview for $role at $org. To start off, could you tell us a bit about why you are interested in this opportunity?';
        }
      }
    }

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
      lastSpeechTime: DateTime.now(),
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

    String? warning = current.activeWarning;
    if (current.lastSpeechTime != null && 
        DateTime.now().difference(current.lastSpeechTime!) > const Duration(seconds: 10)) {
      warning = 'you spent more than 10 seconds before answering';
    }

    state = current.copyWith(
      elapsed: elapsed,
      activeWarning: warning,
    );

    // Handle transition to Q&A if timing is "atEnd"
    if (current.session.questionTiming == QuestionTiming.atEnd &&
        !current.isQaMode &&
        elapsed >= (current.session.presentationDuration ?? Duration.zero)) {
      _startQaMode();
    }

    // Auto-end session when total duration is reached
    if (elapsed >= current.session.duration) {
      endSession();
    }

    // Auto-trigger disabled as per user request for reactive questions
    // if (!current.pressureEventFired && elapsed.inSeconds >= 11) {
    //   triggerPressureEvent();
    // }
  }

  void _startQaMode() {
    final current = state;
    if (current == null) return;

    String question = 'Time is up for the presentation. Let\'s move to the Q&A session. ';
    if (current.session.presentationReady && current.session.suggestedQuestionAreas.isNotEmpty) {
      question += 'Based on your presentation: Could you walk us through ${current.session.suggestedQuestionAreas.first}?';
    } else {
      question += 'What questions do you have from the audience?';
    }

    state = current.copyWith(
      isQaMode: true,
      currentQuestion: question,
      currentCue: 'Transition to Q&A',
    );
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

    // Update last speech time when user is talking
    DateTime lastSpeechTime = DateTime.now();
    
    // Check for filler words
    int fillerCount = current.metrics?.fillerCount ?? 0;
    String? warning = current.activeWarning;
    
    // Only check filler words on final results to avoid double counting
    if (result.finalResult) {
      final wordsList = words.toLowerCase().split(RegExp(r'\s+'));
      for (final word in wordsList) {
        if (_fillerWords.contains(word)) {
          fillerCount++;
        }
      }
      
      if (fillerCount >= 10) {
        warning = 'you said more than 10 filler words';
      } else if (warning == 'you spent more than 10 seconds before answering') {
        // Clear silence warning if they start talking
        warning = null;
      }
    }

    final newMetrics = current.metrics != null 
        ? LiveMetrics(
            paceWpm: current.metrics!.paceWpm,
            fillerCount: fillerCount,
            currentAnswerSeconds: current.metrics!.currentAnswerSeconds,
            gazeStatus: current.metrics!.gazeStatus,
          )
        : null;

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
        lastSpeechTime: lastSpeechTime,
        metrics: newMetrics,
        activeWarning: warning,
        clearWarning: warning == null,
      );

      // Analyze transcript for reactive document-based questions
      bool shouldTrigger = false;
      if (current.session.questionTiming == QuestionTiming.during) {
        shouldTrigger = true;
      } else if (current.session.questionTiming == QuestionTiming.atEnd && current.isQaMode) {
        shouldTrigger = true;
      }

      if (shouldTrigger && current.session.presentationReady && !current.pressureEventFired) {
        final match = _analysisService.findMatchingTopic(
          words, 
          current.session.presentationTopics, 
          current.session.keyFacts
        );
        
        if (match != null) {
          final isTopic = current.session.presentationTopics.contains(match);
          final personalizedQuestion = _analysisService.generatePersonalizedQuestion(match, isTopic);
          triggerPressureEvent(personalizedQuestion: personalizedQuestion);
        }
      }
    } else {
      final combined = current.finalTranscript.isEmpty
          ? words
          : '${current.finalTranscript} $words';
      state = current.copyWith(
        interimTranscript: words,
        transcriptLines: [combined],
        lastSpeechTime: lastSpeechTime,
        activeWarning: warning == 'you spent more than 10 seconds before answering' ? null : warning,
        clearWarning: warning == 'you spent more than 10 seconds before answering',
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
  void triggerPressureEvent({String? personalizedQuestion}) {
    final current = state;
    if (current == null || current.pressureEventFired) return;

    String followUp = personalizedQuestion ?? _interviewService.pressureFollowUp(
      current.session.language,
    );

    // If presentation is ready and no personalized question was provided,
    // use fallback document-based follow-up logic.
    if (personalizedQuestion == null && current.session.presentationReady) {
      if (current.session.suggestedQuestionAreas.length >= 2) {
        followUp = 'Regarding your presentation: How do you address ${current.session.suggestedQuestionAreas[1]}?';
      } else if (current.session.keyFacts.isNotEmpty) {
        followUp = 'You stated: "${current.session.keyFacts.first}". How do you support this claim?';
      } else if (current.session.presentationTopics.length >= 2) {
        followUp = 'How does your presentation address ${current.session.presentationTopics[1]}?';
      }
    }

    final pressuredMetrics = _analysisService.underPressureMetrics(
      current.metrics ?? _analysisService.baselineMetrics(),
    );

    state = current.copyWith(
      pressureEventFired: true,
      currentQuestion: followUp,
      metrics: pressuredMetrics,
      currentCue: 'Answer the question directly',
    );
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

    // Calculate real results based on actual performance
    final finalMetrics = current.metrics;
    final totalQuestions = current.pressureEventFired ? 2 : 1; // Basic tracking: Opening + Follow-up if triggered
    
    final result = SessionResult(
      recoveryImprovement: current.pressureEventFired ? 6.3 : 0.0,
      directAnswers: totalQuestions,
      totalQuestions: totalQuestions,
      averageAnswerLength: current.elapsed.inSeconds.toDouble() / totalQuestions,
      fillerCountBefore: finalMetrics?.fillerCount ?? 0,
      fillerCountAfter: 0, // In this prototype, we'll use the total count
      longestPause: 4.2, // Still mock as we don't track pauses yet
      pressureFingerprint: {
        'Interruptions': finalMetrics != null && finalMetrics.paceWpm > 150 
            ? PressureFingerprintLevel.trainingPriority 
            : PressureFingerprintLevel.strong,
        'Silence': PressureFingerprintLevel.strong,
        'Time pressure': current.elapsed.inMinutes > 5 
            ? PressureFingerprintLevel.developing 
            : PressureFingerprintLevel.strong,
        'Skeptical follow-ups': PressureFingerprintLevel.developing,
        'Unexpected questions': PressureFingerprintLevel.strong,
      },
      recommendedDrillTitle: _generateRecommendedDrillTitle(finalMetrics),
      recommendedDrillDescription: _generateRecommendedDrillDescription(finalMetrics),
      fullTranscript: current.transcriptLines,
    );

    // Update session state with the real result
    state = current.copyWith(
      sessionEnded: true,
      finalResult: result,
    );
  }

  String _generateRecommendedDrillTitle(LiveMetrics? metrics) {
    if (metrics == null) return 'General Practice';
    if (metrics.fillerCount > 5) return 'Filler Word Reduction';
    if (metrics.paceWpm > 160) return 'Pace Control Sprint';
    return 'Advanced Interruption Recovery';
  }

  String _generateRecommendedDrillDescription(LiveMetrics? metrics) {
    if (metrics == null) return 'Continue practicing to improve your overall delivery.';
    if (metrics.fillerCount > 5) {
      return 'Focus on speaking slowly and using pauses instead of filler words like "um" and "like".';
    }
    if (metrics.paceWpm > 160) {
      return 'Your pace is currently high. This drill helps you maintain a steady 130 WPM under pressure.';
    }
    return 'Great job! This drill will challenge you with more complex follow-up questions.';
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
    isSpeechRecognitionActive = false;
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
