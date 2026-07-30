import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/theme_extensions.dart';
import '../../core/widgets/metric_chip.dart';
import '../../models/practice_session.dart';
import '../../models/recorded_session.dart'; // Import for RecordingStatus
import '../../providers/app_state_provider.dart';
import '../../providers/practice_setup_provider.dart';
import '../../providers/session_provider.dart';
import '../../providers/recording_provider.dart';
import '../../services/posture_analyzer.dart';
import '../breakpoint/breakpoint_overlay.dart';
import 'recording_review_screen.dart';
import 'widgets/interviewer_avatar.dart';
import 'widgets/live_session_widgets.dart';
import '../../controllers/recording_controller.dart'; // Import for RecordingState

class LiveSessionScreen extends ConsumerStatefulWidget {
  const LiveSessionScreen({super.key});

  @override
  ConsumerState<LiveSessionScreen> createState() => _LiveSessionScreenState();
}

class _LiveSessionScreenState extends ConsumerState<LiveSessionScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final draft = ref.read(practiceSetupProvider);
      final session = PracticeSession(
        id: 'session-${DateTime.now().millisecondsSinceEpoch}',
        type: draft.type ?? PracticeType.jobInterview,
        title: draft.roleName.isNotEmpty
            ? draft.roleName
            : draft.presentationTopic,
        language: draft.language,
        pressureLevel: draft.pressureLevel,
        duration: draft.duration,
        date: DateTime.now(),
        status: SessionStatus.inProgress,
        selectedCues: draft.selectedCues,
      );
      ref.read(liveSessionProvider.notifier).start(session);

      // Initialize the recording controller with the practice session
      final recordingNotifier = ref.read(recordingControllerProvider.notifier);
      recordingNotifier.startSession(session);

      // Initialize camera for live session
      recordingNotifier.initializeCamera();
    });
  }

  String _formatDuration(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final liveState = ref.watch(liveSessionProvider);
    final recordingState = ref.watch(recordingControllerProvider);
    final settings = ref.watch(appSettingsProvider);
    final liveNotifier = ref.read(liveSessionProvider.notifier);
    final recordingNotifier = ref.read(recordingControllerProvider.notifier);

    if (liveState == null) {
      return Scaffold(
        backgroundColor: colors.background,
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                _StatusBar(
                  elapsed: _formatDuration(recordingState.elapsed),
                  pressureLevel: liveState.session.pressureLevel.label,
                  recordingStatus: recordingState.status,
                  onEnd: () => _endSession(context, ref, liveNotifier),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                    child: Column(
                      children: [
                        _VideoArea(
                          question: liveState.currentQuestion,
                          cameraOn: recordingState.isCameraOn,
                          speaking: !liveState.isPaused,
                          reducedMotion: settings.reducedMotion,
                          recordingState: recordingState,
                        ),
                        const SizedBox(height: 16),
                        _TranscriptPanel(
                          lines: liveState.transcriptLines,
                          status: liveState.speechStatus,
                        ),
                        const SizedBox(height: 16),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            MetricChip(
                              label: 'Pace',
                              value: '${liveState.metrics?.paceWpm ?? 128} wpm',
                              icon: Icons.speed_rounded,
                            ),
                            MetricChip(
                              label: 'Fillers',
                              value: '${liveState.metrics?.fillerCount ?? 0}',
                              icon: Icons.record_voice_over_rounded,
                              tone: (liveState.metrics?.fillerCount ?? 0) > 2
                                  ? MetricTone.warning
                                  : MetricTone.neutral,
                            ),
                            MetricChip(
                              label: 'Answer',
                              value: '${recordingState.elapsed.inSeconds}s',
                              icon: Icons.timer_outlined,
                            ),
                            MetricChip(
                              label: 'Gaze',
                              value: liveState.metrics?.gazeStatus ?? 'Steady',
                              icon: Icons.remove_red_eye_outlined,
                              tone:
                                  (liveState.metrics?.gazeStatus ?? 'Steady') ==
                                      'Drifting'
                                  ? MetricTone.warning
                                  : MetricTone.positive,
                            ),
                          ],
                        ),
                        if (liveState.currentCue != null) ...[
                          const SizedBox(height: 16),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: LiveCueCard(message: liveState.currentCue!),
                          ),
                        ],
                        const SizedBox(height: 12),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            onPressed: liveNotifier.triggerPressureEvent,
                            icon: const Icon(Icons.flash_on_rounded, size: 18),
                            label: const Text('Simulate pressure event'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                _ControlsBar(
                  recordingState: recordingState,
                  isMuted: recordingState.isMuted,
                  isCameraOn: recordingState.isCameraOn,
                  onMute: recordingNotifier.toggleMute,
                  onCamera: recordingNotifier.toggleCameraOnOff,
                  onPause: () {
                    if (recordingState.status == RecordingStatus.recording) {
                      recordingNotifier.pauseRecording();
                    } else if (recordingState.status ==
                        RecordingStatus.paused) {
                      recordingNotifier.resumeRecording();
                    }
                  },
                  onEnd: () => _endSession(context, ref, liveNotifier),
                  onStartRecording: recordingNotifier.startRecording,
                ),
              ],
            ),
            if (liveState.breakpointDetected && liveState.activeEvent != null)
              Positioned.fill(
                child: BreakpointOverlay(
                  event: liveState.activeEvent!,
                  onRewindRetry: () {
                    liveNotifier.startRetry();
                    context.push(AppRoutes.pressureReplay);
                  },
                  onContinue: liveNotifier.continueWithoutRetrying,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _endSession(
    BuildContext context,
    WidgetRef ref,
    LiveSessionNotifier liveNotifier,
  ) async {
    final recordingState = ref.read(recordingControllerProvider);
    if (recordingState.status == RecordingStatus.recording ||
        recordingState.status == RecordingStatus.paused) {
      // Show confirmation dialog before ending session
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('End Session?'),
          content: const Text(
            'Do you want to stop recording and end this session?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('End Session'),
            ),
          ],
        ),
      );

      if (confirmed == true && context.mounted) {
        final recordedSession = await ref
            .read(recordingControllerProvider.notifier)
            .stopRecording();
        liveNotifier.endSession();
        if (!context.mounted) return;

        if (recordedSession != null) {
          // Navigate to recording review screen
          await Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (context) => RecordingReviewScreen(
                recordedSession: recordedSession,
                onSaveAndContinue: () {
                  Navigator.of(context).pop(); // Go back to results
                  context.go('/session-results'); // Navigate to results
                },
                onDelete: () async {
                  // Delete the session and go back
                  Navigator.of(context).pop(); // Close review screen
                },
              ),
            ),
          );
        } else {
          // If recording failed, just go back
          context.pop();
        }
      }
    } else {
      // If not recording, just end the session
      liveNotifier.endSession();
      context.pop();
    }
  }
}

class _StatusBar extends StatelessWidget {
  const _StatusBar({
    required this.elapsed,
    required this.pressureLevel,
    required this.recordingStatus,
    required this.onEnd,
  });

  final String elapsed;
  final String pressureLevel;
  final RecordingStatus recordingStatus;
  final VoidCallback onEnd;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Row(
        children: [
          if (recordingStatus == RecordingStatus.recording)
            const RecordingDot(),
          if (recordingStatus == RecordingStatus.paused)
            Icon(Icons.pause, size: 12, color: colors.warning),
          const SizedBox(width: 8),
          Text(
            elapsed,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(width: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: colors.elevatedSurface,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              pressureLevel,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: colors.textSecondary,
              ),
            ),
          ),
          const Spacer(),
          Semantics(
            button: true,
            label: 'End session',
            child: TextButton.icon(
              onPressed: onEnd,
              style: TextButton.styleFrom(foregroundColor: colors.danger),
              icon: const Icon(Icons.call_end_rounded, size: 18),
              label: const Text('End'),
            ),
          ),
        ],
      ),
    );
  }
}

class _VideoArea extends ConsumerWidget {
  const _VideoArea({
    required this.question,
    required this.cameraOn,
    required this.speaking,
    required this.reducedMotion,
    required this.recordingState,
  });

  final String question;
  final bool cameraOn;
  final bool speaking;
  final bool reducedMotion;
  final RecordingState recordingState;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;

    return AspectRatio(
      aspectRatio: 4 / 5,
      child: Stack(
        children: [
          Container(
            decoration: BoxDecoration(
              color: colors.secondaryBackground,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: colors.border),
            ),
            child: Center(
              child:
                  cameraOn &&
                      ref
                          .read(recordingControllerProvider.notifier)
                          .cameraService
                          .isReady
                  ? ref
                        .read(recordingControllerProvider.notifier)
                        .cameraService
                        .getPreview()
                  : InterviewerAvatar(
                      speaking: speaking,
                      reducedMotion: reducedMotion,
                    ),
            ),
          ),
          Positioned(
            top: 14,
            right: 14,
            child: UserPreviewCard(cameraOn: cameraOn),
          ),
          if (cameraOn)
            Positioned(
              top: 14,
              left: 14,
              child: ValueListenableBuilder<PostureMetrics>(
                valueListenable: ref
                    .read(recordingControllerProvider.notifier)
                    .cameraService
                    .postureMetrics,
                builder: (context, metrics, _) {
                  return _BodyLanguageOverlay(metrics: metrics);
                },
              ),
            ),
          Positioned(
            left: 14,
            right: 14,
            bottom: 14,
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: colors.surface.withValues(alpha: 0.95),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: colors.border),
              ),
              child: Text(
                question,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: colors.textPrimary,
                  height: 1.3,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BodyLanguageOverlay extends StatelessWidget {
  const _BodyLanguageOverlay({required this.metrics});

  final PostureMetrics metrics;

  @override
  Widget build(BuildContext context) {
    if (!metrics.poseDetected) {
      return const _AnalysisBadge(
        icon: Icons.accessibility_new_rounded,
        label: 'Analyzing pose',
        isGood: null,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _AnalysisBadge(
          icon: Icons.self_improvement_rounded,
          label: metrics.isSlouching ? 'Posture warning' : 'Posture good',
          isGood: !metrics.isSlouching,
        ),
        const SizedBox(height: 6),
        _AnalysisBadge(
          icon: Icons.remove_red_eye_outlined,
          label: metrics.isLookingAway ? 'Look at camera' : 'Eye contact good',
          isGood: !metrics.isLookingAway,
        ),
        const SizedBox(height: 6),
        _AnalysisBadge(
          icon: Icons.pan_tool_alt_rounded,
          label: metrics.isFidgeting ? 'Movement warning' : 'Movement good',
          isGood: !metrics.isFidgeting,
        ),
      ],
    );
  }
}

class _AnalysisBadge extends StatelessWidget {
  const _AnalysisBadge({
    required this.icon,
    required this.label,
    required this.isGood,
  });

  final IconData icon;
  final String label;
  final bool? isGood;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final statusColor = isGood == null
        ? colors.textMuted
        : isGood!
        ? colors.success
        : colors.danger;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: colors.surface.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: statusColor.withValues(alpha: 0.8)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: statusColor),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: statusColor,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _TranscriptPanel extends StatelessWidget {
  const _TranscriptPanel({required this.lines, this.status = ''});
  final List<String> lines;
  final String status;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Live transcript',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              if (status.isNotEmpty)
                Text(
                  status,
                  style: TextStyle(
                    fontSize: 12,
                    color: status.contains('Error') || status.contains('Error')
                        ? colors.danger
                        : status.contains('Connected') ||
                              status.contains('Listening')
                        ? colors.success
                        : colors.textMuted,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          if (lines.isEmpty && status.contains('Listening'))
            Text(
              'Speak now...',
              style: TextStyle(
                fontStyle: FontStyle.italic,
                fontSize: 13,
                color: colors.textMuted,
              ),
            )
          else
            ...lines.map(
              (line) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  line,
                  style: TextStyle(
                    fontSize: 13,
                    color: colors.textSecondary,
                    height: 1.4,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ControlsBar extends StatelessWidget {
  const _ControlsBar({
    required this.recordingState,
    required this.isMuted,
    required this.isCameraOn,
    required this.onMute,
    required this.onCamera,
    required this.onPause,
    required this.onEnd,
    required this.onStartRecording,
  });

  final RecordingState recordingState;
  final bool isMuted;
  final bool isCameraOn;
  final VoidCallback onMute;
  final VoidCallback onCamera;
  final VoidCallback onPause;
  final VoidCallback onEnd;
  final VoidCallback onStartRecording;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: colors.secondaryBackground,
        border: Border(top: BorderSide(color: colors.border)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          SessionControlButton(
            icon: isMuted ? Icons.mic_off_rounded : Icons.mic_rounded,
            label: isMuted ? 'Unmute' : 'Mute',
            active: isMuted,
            onTap: onMute,
          ),
          SessionControlButton(
            icon: isCameraOn
                ? Icons.videocam_rounded
                : Icons.videocam_off_rounded,
            label: 'Camera',
            active: !isCameraOn,
            onTap: onCamera,
          ),
          if (recordingState.status == RecordingStatus.idle)
            SessionControlButton(
              icon: Icons.play_arrow_rounded,
              label: 'Start',
              active: false,
              onTap: onStartRecording,
            )
          else if (recordingState.status == RecordingStatus.recording)
            SessionControlButton(
              icon: Icons.pause_rounded,
              label: 'Pause',
              active: false,
              onTap: onPause,
            )
          else if (recordingState.status == RecordingStatus.paused)
            SessionControlButton(
              icon: Icons.play_arrow_rounded,
              label: 'Resume',
              active: false,
              onTap: onPause,
            )
          else
            SessionControlButton(
              icon: Icons.hourglass_empty_rounded,
              label: 'Starting...',
              active: false,
              onTap: () {}, // Disabled during initialization
            ),
          SessionControlButton(
            icon: Icons.call_end_rounded,
            label: 'End',
            danger: true,
            onTap: onEnd,
          ),
        ],
      ),
    );
  }
}
