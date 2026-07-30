import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_player/video_player.dart';

import '../../core/theme/theme_extensions.dart';
import '../../models/practice_session.dart';
import '../../models/recorded_session.dart';
import '../../services/transcription_service.dart';

class RecordingReviewScreen extends ConsumerStatefulWidget {
  const RecordingReviewScreen({
    super.key,
    required this.recordedSession,
    required this.onSaveAndContinue,
    required this.onDelete,
  });

  final RecordedSession recordedSession;
  final VoidCallback onSaveAndContinue;
  final VoidCallback onDelete;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() =>
      _RecordingReviewScreenState();
}

class _RecordingReviewScreenState extends ConsumerState<RecordingReviewScreen> {
  late VideoPlayerController _controller;
  bool _isPlaying = false;
  bool _isLoading = true;
  bool _hasError = false;
  
  // Transcription state - ensure everything starts fresh
  bool _isTranscribing = false;
  bool _transcriptionCompleted = false;
  String? _transcriptText;
  String? _transcriptionError;
  bool _showTranscript = false;

  @override
  void initState() {
    super.initState();
    _initializeVideoPlayer();
  }

  Future<void> _initializeVideoPlayer() async {
    try {
      _controller = VideoPlayerController.file(
        File(widget.recordedSession.localVideoPath),
      );
      await _controller.initialize();
      setState(() {
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _hasError = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Scaffold(
      appBar: AppBar(title: const Text('Review Recording'), centerTitle: false),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Video Player
            Expanded(
              child: Card(
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(color: colors.border),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: _buildVideoPlayer(context),
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Session Info
            _buildSessionInfo(context),

            const SizedBox(height: 24),

            // Controls
            _buildControls(context),
          ],
        ),
      ),
    );
  }

  Widget _buildVideoPlayer(BuildContext context) {
    final colors = context.colors;
    if (_isLoading) {
      return Container(
        color: colors.elevatedSurface,
        child: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Loading video...'),
            ],
          ),
        ),
      );
    }

    if (_hasError) {
      return Container(
        color: colors.elevatedSurface,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error_outline, size: 48, color: colors.danger),
              const SizedBox(height: 16),
              Text(
                'Could not load video',
                style: TextStyle(fontSize: 16, color: colors.textPrimary),
              ),
              const SizedBox(height: 8),
              Text(
                'The recording file may be corrupted or missing',
                style: TextStyle(fontSize: 14, color: colors.textSecondary),
              ),
            ],
          ),
        ),
      );
    }

    if (!_controller.value.isInitialized) {
      return Container(
        color: colors.elevatedSurface,
        child: const Center(
          child: Icon(
            Icons.videocam_off_outlined,
            size: 48,
            color: Colors.grey,
          ),
        ),
      );
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        GestureDetector(
          onTap: _togglePlayPause,
          child: VideoPlayer(_controller),
        ),
        // Play/Pause overlay
        if (!_isPlaying)
          Container(
            color: Colors.black.withValues(alpha: 0.3),
            child: const Center(
              child: Icon(Icons.play_arrow, size: 64, color: Colors.white),
            ),
          ),
        // Controls overlay
        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.transparent,
                  Colors.black.withValues(alpha: 0.7),
                ],
              ),
            ),
            child: Column(
              children: [
                // Progress bar
                VideoProgressIndicator(
                  _controller,
                  allowScrubbing: true,
                  colors: VideoProgressColors(
                    playedColor: colors.primaryAccent,
                    bufferedColor: colors.elevatedSurface,
                    backgroundColor: colors.surface,
                  ),
                ),

                const SizedBox(height: 8),

                // Time and controls
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _formatDuration(_controller.value.position),
                      style: const TextStyle(color: Colors.white, fontSize: 12),
                    ),
                    Row(
                      children: [
                        IconButton(
                          onPressed: _togglePlayPause,
                          icon: Icon(
                            _isPlaying ? Icons.pause : Icons.play_arrow,
                            color: Colors.white,
                          ),
                        ),
                        IconButton(
                          onPressed: _restartVideo,
                          icon: const Icon(Icons.replay, color: Colors.white),
                        ),
                      ],
                    ),
                    Text(
                      _formatDuration(_controller.value.duration),
                      style: const TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSessionInfo(BuildContext context) {
    final colors = context.colors;
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: colors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Session Details',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: colors.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            _buildInfoRow('Title', widget.recordedSession.title),
            _buildInfoRow('Type', widget.recordedSession.practiceType.label),
            _buildInfoRow('Language', widget.recordedSession.language.label),
            _buildInfoRow(
              'Pressure Level',
              widget.recordedSession.pressureLevel.label,
            ),
            _buildInfoRow('Duration', widget.recordedSession.formattedDuration),
            _buildInfoRow('Date', widget.recordedSession.formattedDate),
            _buildInfoRow('Time', widget.recordedSession.formattedTime),
            _buildInfoRow(
              'Camera',
              widget.recordedSession.cameraDirection == 'front'
                  ? 'Front'
                  : 'Back',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              '$label:',
              style: TextStyle(
                color: colors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(value, style: TextStyle(color: colors.textPrimary)),
          ),
        ],
      ),
    );
  }

  Widget _buildControls(BuildContext context) {
    final colors = context.colors;
    return Column(
      children: [
        // Transcription button row
        Row(
          children: [
            Expanded(
              child: _isTranscribing
                  ? Container(
                      height: 48,
                      alignment: Alignment.center,
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                          SizedBox(width: 12),
                          Text('Transcribing...'),
                        ],
                      ),
                    )
                  : _transcriptionCompleted
                      ? Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _startTranscription,
                                icon: const Icon(Icons.refresh),
                                label: const Text('Retry'),
                              ),
                            ),
                          ],
                        )
                      : _transcriptionError != null
                          ? Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: _showRetryDialog,
                                    icon: const Icon(Icons.warning),
                                    label: const Text('Retry'),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: colors.danger,
                                      side: BorderSide(color: colors.danger),
                                    ),
                                  ),
                                ),
                              ],
                            )
                          : ElevatedButton.icon(
                              onPressed: _startTranscription,
                              icon: const Icon(Icons.text_fields),
                              label: const Text('Generate Transcript'),
                            ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        // Transcript display area
        if (_transcriptText != null && _showTranscript)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              border: Border.all(color: colors.border),
              borderRadius: BorderRadius.circular(8),
              color: colors.surface,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Transcript',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: colors.textPrimary,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () {
                        setState(() {
                          _showTranscript = false;
                        });
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  _transcriptText!,
                  style: TextStyle(color: colors.textPrimary),
                ),
              ],
            ),
          ),
        const SizedBox(height: 12),
        // Original delete/save buttons
        Row(
          children: [
            Expanded(
              flex: 1,
              child: OutlinedButton.icon(
                onPressed: _showDeleteConfirmation,
                icon: const Icon(Icons.delete_outline),
                label: const Text('Delete'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: colors.danger,
                  side: BorderSide(color: colors.danger),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: ElevatedButton.icon(
                onPressed: widget.onSaveAndContinue,
                icon: const Icon(Icons.check_circle_outline),
                label: const Text('Save & Continue'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  void _togglePlayPause() {
    if (_controller.value.isPlaying) {
      _controller.pause();
      setState(() {
        _isPlaying = false;
      });
    } else {
      _controller.play();
      setState(() {
        _isPlaying = true;
      });
    }
  }

  void _restartVideo() {
    _controller.seekTo(Duration.zero);
    _controller.play();
    setState(() {
      _isPlaying = true;
    });
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    String hours = twoDigits(duration.inHours.remainder(24));
    String minutes = twoDigits(duration.inMinutes.remainder(60));
    String seconds = twoDigits(duration.inSeconds.remainder(60));

    if (duration.inHours > 0) {
      return '$hours:$minutes:$seconds';
    }
    return '$minutes:$seconds';
  }

  void _showDeleteConfirmation() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Recording?'),
        content: const Text(
          'Are you sure you want to delete this recording? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              widget.onDelete();
            },
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  /// Starts the transcription process
  Future<void> _startTranscription() async {
    if (_isTranscribing) return; // Prevent multiple simultaneous requests

    // Reset previous states completely
    setState(() {
      _isTranscribing = true;
      _transcriptionCompleted = false;
      _transcriptText = null;
      _transcriptionError = null;
      _showTranscript = false;
    });

    try {
      // Validate that the video file exists
      final videoFile = File(widget.recordedSession.localVideoPath);
      if (!await videoFile.exists()) {
        throw TranscriptionException('Recording file does not exist');
      }

      // Determine language mode based on the session
      final languageMode = widget.recordedSession.language == PracticeLanguage.arabic 
          ? 'arabic' 
          : 'english';

      // Create transcription service and call the backend
      final service = TranscriptionService();
      final response = await service.transcribeFile(
        widget.recordedSession.localVideoPath,
        languageMode,
      );

      // Check if no speech was detected
      if (!response.success && response.fullText.isEmpty) {
        // Update state with no speech message
        setState(() {
          _transcriptText = 'No speech was detected. Please record again and speak clearly.';
          _transcriptionCompleted = true;
          _isTranscribing = false;
          _showTranscript = true;
        });
      } else {
        // Update state with successful transcription
        setState(() {
          _transcriptText = response.fullText;
          _transcriptionCompleted = true;
          _isTranscribing = false;
          _showTranscript = true;
        });
      }
    } catch (e) {
      // Handle errors
      String errorMessage = 'Failed to transcribe recording';
      if (e is TranscriptionException) {
        errorMessage = e.message;
      } else {
        errorMessage = e.toString();
      }

      setState(() {
        _transcriptionError = errorMessage;
        _isTranscribing = false;
      });
    }
  }

  /// Shows the transcription result in a dialog
  void _showTranscriptDialog() {
    if (_transcriptText == null) return;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Transcript'),
        content: SingleChildScrollView(
          child: Text(_transcriptText!),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  /// Shows a retry confirmation dialog when transcription fails
  void _showRetryDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Transcription Failed'),
        content: Text(_transcriptionError ?? 'Unknown error occurred'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              _startTranscription();
            },
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}
