import 'dart:async';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/practice_session.dart';
import '../models/recorded_session.dart';
import '../repositories/recording_repository.dart';
import '../services/camera_service.dart';

/// Global flag: true while on-device speech recognition is using the
/// microphone. Video recording (which captures audio) must not start then.
bool isSpeechRecognitionActive = false;

class RecordingState {
  final RecordingStatus status;
  final Duration elapsed;
  final bool isCameraOn;
  final bool isMuted;
  final String? errorMessage;
  final String? videoPath;
  final bool isInitializing;

  const RecordingState({
    this.status = RecordingStatus.idle,
    this.elapsed = Duration.zero,
    this.isCameraOn = true,
    this.isMuted = false,
    this.errorMessage,
    this.videoPath,
    this.isInitializing = false,
  });

  RecordingState copyWith({
    RecordingStatus? status,
    Duration? elapsed,
    bool? isCameraOn,
    bool? isMuted,
    String? errorMessage,
    String? videoPath,
    bool? isInitializing,
  }) {
    return RecordingState(
      status: status ?? this.status,
      elapsed: elapsed ?? this.elapsed,
      isCameraOn: isCameraOn ?? this.isCameraOn,
      isMuted: isMuted ?? this.isMuted,
      errorMessage: errorMessage ?? this.errorMessage,
      videoPath: videoPath ?? this.videoPath,
      isInitializing: isInitializing ?? this.isInitializing,
    );
  }

  bool get hasError => errorMessage != null;
}

class RecordingController extends StateNotifier<RecordingState> {
  final CameraService _cameraService;
  final RecordingRepository _recordingRepository;

  Timer? _timer;
  DateTime? _startTime;
  String? _currentSessionId;
  PracticeSession? _currentPracticeSession;

  RecordingController(this._cameraService, this._recordingRepository)
    : super(const RecordingState());

  CameraService get cameraService => _cameraService;

  void startSession(PracticeSession practiceSession) {
    _currentPracticeSession = practiceSession;
    _currentSessionId = 'session-${DateTime.now().millisecondsSinceEpoch}';
    _startTime = DateTime.now();

    state = state.copyWith(
      status: RecordingStatus.idle,
      elapsed: Duration.zero,
      errorMessage: null,
    );
  }

  Future<void> initializeCamera() async {
    if (state.isInitializing) return;

    state = state.copyWith(isInitializing: true, errorMessage: null);

    try {
      // Get available cameras
      final cameras = await CameraService.getAvailableCameras();

      if (cameras.isEmpty) {
        throw Exception("No cameras available");
      }

      // Find front camera
      final frontCamera = cameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );

      // Initialize the camera
      final success = await _cameraService.initializeCamera(frontCamera);

      if (!success) {
        throw Exception("Failed to initialize camera");
      }

      state = state.copyWith(isInitializing: false);
    } catch (e) {
      state = state.copyWith(isInitializing: false, errorMessage: e.toString());
    }
  }

  void startRecording() async {
    if (state.status == RecordingStatus.recording) return;

    // Live sessions use on-device speech recognition which needs exclusive
    // access to the microphone — never record video (with audio) there.
    if (isSpeechRecognitionActive) {
      state = state.copyWith(
        errorMessage: 'Recording is disabled while live transcription is active',
      );
      return;
    }

    try {
      state = state.copyWith(status: RecordingStatus.recording);

      // Start the camera if not already started
      if (!_cameraService.isInitialized) {
        // Initialize camera if needed
        await initializeCamera();

        // Check if initialization was successful
        if (!_cameraService.isInitialized) {
          throw Exception("Camera initialization failed");
        }
      }

      await _cameraService.startRecording();

      // Start the timer
      _startTime = DateTime.now();
      _startTimer();
    } catch (e) {
      state = state.copyWith(
        status: RecordingStatus.failed,
        errorMessage: e.toString(),
      );
    }
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (state.status == RecordingStatus.recording && _startTime != null) {
        final elapsed = DateTime.now().difference(_startTime!);
        state = state.copyWith(elapsed: elapsed);
      }
    });
  }

  void pauseRecording() {
    if (state.status != RecordingStatus.recording) return;

    _timer?.cancel();
    state = state.copyWith(status: RecordingStatus.paused);
  }

  void resumeRecording() {
    if (state.status != RecordingStatus.paused) return;

    _startTime = DateTime.now().subtract(state.elapsed);
    _startTimer();
    state = state.copyWith(status: RecordingStatus.recording);
  }

  Future<RecordedSession?> stopRecording() async {
    if (state.status != RecordingStatus.recording &&
        state.status != RecordingStatus.paused)
      return null;

    try {
      _timer?.cancel();

      // Stop the actual recording
      final videoFile = await _cameraService.stopRecording();

      state = state.copyWith(status: RecordingStatus.stopped);

      // Calculate final duration
      final endTime = DateTime.now();
      final duration = _startTime != null
          ? endTime.difference(_startTime!)
          : Duration.zero;

      // Create the recorded session
      final recordedSession = RecordedSession(
        id:
            _currentSessionId ??
            'session-${DateTime.now().millisecondsSinceEpoch}',
        practiceType:
            _currentPracticeSession?.type ?? PracticeType.jobInterview,
        title: _currentPracticeSession?.title ?? 'Practice Session',
        language: _currentPracticeSession?.language ?? PracticeLanguage.english,
        pressureLevel:
            _currentPracticeSession?.pressureLevel ?? PressureLevel.calm,
        startedAt: _startTime ?? DateTime.now(),
        endedAt: endTime,
        duration: duration,
        localVideoPath: videoFile.path,
        recordingStatus: RecordingStatus.stopped,
        cameraDirection: _cameraService.isFrontFacing ? 'front' : 'back',
        fileSizeBytes: await _recordingRepository.getFileSize(videoFile.path),
        createdAt: DateTime.now(),
      );

      // Move the video to the session directory
      final finalVideoPath = await _recordingRepository.moveRecordingToSession(
        videoFile.path,
        recordedSession.id,
      );

      // Update the recorded session with the final path
      final finalRecordedSession = recordedSession.copyWith(
        localVideoPath: finalVideoPath,
      );

      // Save the session metadata
      await _recordingRepository.saveSessionMetadata(finalRecordedSession);

      state = state.copyWith(
        status: RecordingStatus.saved,
        videoPath: finalVideoPath,
      );

      return finalRecordedSession;
    } catch (e) {
      state = state.copyWith(
        status: RecordingStatus.failed,
        errorMessage: e.toString(),
      );
      return null;
    }
  }

  void toggleCamera() async {
    // Get available cameras
    final cameras = await CameraService.getAvailableCameras();

    final frontCamera = cameras.firstWhere(
      (camera) => camera.lensDirection == CameraLensDirection.front,
      orElse: () =>
          cameras.first, // fallback to first camera if no front camera
    );

    final backCamera = cameras.firstWhere(
      (camera) => camera.lensDirection == CameraLensDirection.back,
      orElse: () => cameras.first, // fallback to first camera if no back camera
    );

    await _cameraService.toggleCamera(frontCamera, backCamera);
  }

  void toggleCameraOnOff() {
    state = state.copyWith(isCameraOn: !state.isCameraOn);
  }

  void toggleMute() {
    state = state.copyWith(isMuted: !state.isMuted);
  }

  void reset() {
    _timer?.cancel();
    state = const RecordingState();
    _currentSessionId = null;
    _currentPracticeSession = null;
    _startTime = null;
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
