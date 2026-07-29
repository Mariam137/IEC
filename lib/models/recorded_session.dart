import 'dart:convert';
import 'package:intl/intl.dart';

import 'practice_session.dart';

enum RecordingStatus { idle, recording, paused, stopped, saved, failed }

/// Model representing a recorded practice session with metadata
class RecordedSession {
  final String id;
  final PracticeType practiceType;
  final String title;
  final PracticeLanguage language;
  final PressureLevel pressureLevel;
  final DateTime startedAt;
  final DateTime endedAt;
  final Duration duration;
  final String localVideoPath;
  final RecordingStatus recordingStatus;
  final String cameraDirection; // 'front' or 'back'
  final int fileSizeBytes;
  final DateTime createdAt;

  const RecordedSession({
    required this.id,
    required this.practiceType,
    required this.title,
    required this.language,
    required this.pressureLevel,
    required this.startedAt,
    required this.endedAt,
    required this.duration,
    required this.localVideoPath,
    required this.recordingStatus,
    required this.cameraDirection,
    required this.fileSizeBytes,
    required this.createdAt,
  });

  factory RecordedSession.fromMap(Map<String, dynamic> map) {
    return RecordedSession(
      id: map['id'] ?? '',
      practiceType: PracticeType.values.firstWhere(
        (e) => e.toString() == map['practiceType'],
        orElse: () => PracticeType.jobInterview,
      ),
      title: map['title'] ?? '',
      language: PracticeLanguage.values.firstWhere(
        (e) => e.toString() == map['language'],
        orElse: () => PracticeLanguage.english,
      ),
      pressureLevel: PressureLevel.values.firstWhere(
        (e) => e.toString() == map['pressureLevel'],
        orElse: () => PressureLevel.calm,
      ),
      startedAt: DateTime.parse(map['startedAt']),
      endedAt: DateTime.parse(map['endedAt']),
      duration: Duration(seconds: map['duration']),
      localVideoPath: map['localVideoPath'] ?? '',
      recordingStatus: RecordingStatus.values.firstWhere(
        (e) => e.toString() == map['recordingStatus'],
        orElse: () => RecordingStatus.saved,
      ),
      cameraDirection: map['cameraDirection'] ?? 'front',
      fileSizeBytes: map['fileSizeBytes'] ?? 0,
      createdAt: DateTime.parse(map['createdAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'practiceType': practiceType.toString(),
      'title': title,
      'language': language.toString(),
      'pressureLevel': pressureLevel.toString(),
      'startedAt': startedAt.toIso8601String(),
      'endedAt': endedAt.toIso8601String(),
      'duration': duration.inSeconds,
      'localVideoPath': localVideoPath,
      'recordingStatus': recordingStatus.toString(),
      'cameraDirection': cameraDirection,
      'fileSizeBytes': fileSizeBytes,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  String toJson() => jsonEncode(toMap());

  factory RecordedSession.fromJson(String source) =>
      RecordedSession.fromMap(jsonDecode(source));

  RecordedSession copyWith({
    String? id,
    PracticeType? practiceType,
    String? title,
    PracticeLanguage? language,
    PressureLevel? pressureLevel,
    DateTime? startedAt,
    DateTime? endedAt,
    Duration? duration,
    String? localVideoPath,
    RecordingStatus? recordingStatus,
    String? cameraDirection,
    int? fileSizeBytes,
    DateTime? createdAt,
  }) {
    return RecordedSession(
      id: id ?? this.id,
      practiceType: practiceType ?? this.practiceType,
      title: title ?? this.title,
      language: language ?? this.language,
      pressureLevel: pressureLevel ?? this.pressureLevel,
      startedAt: startedAt ?? this.startedAt,
      endedAt: endedAt ?? this.endedAt,
      duration: duration ?? this.duration,
      localVideoPath: localVideoPath ?? this.localVideoPath,
      recordingStatus: recordingStatus ?? this.recordingStatus,
      cameraDirection: cameraDirection ?? this.cameraDirection,
      fileSizeBytes: fileSizeBytes ?? this.fileSizeBytes,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  String get formattedDate => DateFormat('MMM dd, yyyy').format(createdAt);
  String get formattedTime => DateFormat('h:mm a').format(createdAt);
  String get formattedDuration => _formatDuration(duration);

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
}
