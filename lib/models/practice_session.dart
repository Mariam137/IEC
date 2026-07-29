import 'pressure_event.dart';
import 'session_result.dart';

enum PracticeType {
  jobInterview,
  scholarshipInterview,
  presentation,
  startupPitch,
  oralExamination;

  String get label {
    switch (this) {
      case PracticeType.jobInterview:
        return 'Job Interview';
      case PracticeType.scholarshipInterview:
        return 'Scholarship Interview';
      case PracticeType.presentation:
        return 'Presentation';
      case PracticeType.startupPitch:
        return 'Startup Pitch';
      case PracticeType.oralExamination:
        return 'Oral Examination';
    }
  }

  bool get isInterviewLike => this != PracticeType.presentation;
}

enum PracticeLanguage {
  english,
  arabic,
  mixed;

  String get label {
    switch (this) {
      case PracticeLanguage.english:
        return 'English';
      case PracticeLanguage.arabic:
        return 'العربية';
      case PracticeLanguage.mixed:
        return 'Mixed Arabic + English';
    }
  }

  bool get isRtl => this == PracticeLanguage.arabic;
}

enum PressureLevel {
  calm,
  challenging,
  highPressure;

  String get label {
    switch (this) {
      case PressureLevel.calm:
        return 'Calm';
      case PressureLevel.challenging:
        return 'Challenging';
      case PressureLevel.highPressure:
        return 'High Pressure';
    }
  }

  String get description {
    switch (this) {
      case PressureLevel.calm:
        return 'Friendly interviewer, no interruptions';
      case PressureLevel.challenging:
        return 'Follow-up questions, silence, requests for examples';
      case PressureLevel.highPressure:
        return 'Interruptions, skepticism, strict time limits, unexpected '
            'questions';
    }
  }
}

enum SessionStatus { notStarted, inProgress, completed }

/// A user-configured (and eventually completed) training round.
class PracticeSession {
  const PracticeSession({
    required this.id,
    required this.type,
    required this.title,
    required this.language,
    required this.pressureLevel,
    required this.duration,
    required this.date,
    this.status = SessionStatus.notStarted,
    this.selectedCues = const {
      LiveCue.pace,
      LiveCue.gaze,
      LiveCue.fillerWords,
      LiveCue.answerStructure,
    },
    this.questions = const [],
    this.breakpointEvents = const [],
    this.results,
    this.organizationName,
    this.roleName,
    this.jobDescription,
    this.audienceType,
    this.presentationOutline,
    this.uploadedFileName,
  });

  final String id;
  final PracticeType type;
  final String title;
  final PracticeLanguage language;
  final PressureLevel pressureLevel;
  final Duration duration;
  final DateTime date;
  final SessionStatus status;
  final Set<LiveCue> selectedCues;
  final List<String> questions;
  final List<PressureEvent> breakpointEvents;
  final SessionResult? results;

  final String? organizationName;
  final String? roleName;
  final String? jobDescription;
  final String? audienceType;
  final String? presentationOutline;
  final String? uploadedFileName;

  PracticeSession copyWith({
    SessionStatus? status,
    List<PressureEvent>? breakpointEvents,
    SessionResult? results,
    String? uploadedFileName,
  }) {
    return PracticeSession(
      id: id,
      type: type,
      title: title,
      language: language,
      pressureLevel: pressureLevel,
      duration: duration,
      date: date,
      status: status ?? this.status,
      selectedCues: selectedCues,
      questions: questions,
      breakpointEvents: breakpointEvents ?? this.breakpointEvents,
      results: results ?? this.results,
      organizationName: organizationName,
      roleName: roleName,
      jobDescription: jobDescription,
      audienceType: audienceType,
      presentationOutline: presentationOutline,
      uploadedFileName: uploadedFileName ?? this.uploadedFileName,
    );
  }
}

enum LiveCue {
  pace,
  gaze,
  fillerWords,
  answerStructure;

  String get label {
    switch (this) {
      case LiveCue.pace:
        return 'Pace cue';
      case LiveCue.gaze:
        return 'Gaze cue';
      case LiveCue.fillerWords:
        return 'Filler-word cue';
      case LiveCue.answerStructure:
        return 'Answer-structure cue';
    }
  }
}
