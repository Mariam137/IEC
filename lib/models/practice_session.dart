import 'pressure_event.dart';
import 'session_result.dart';

enum PracticeType {
  jobInterview,
  scholarshipInterview,
  presentation,
  startupPitch,
  oralExamination,
  randomTopicChallenge;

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
      case PracticeType.randomTopicChallenge:
        return 'Random Topic Challenge';
    }
  }

  bool get isInterviewLike => 
    this != PracticeType.presentation && 
    this != PracticeType.randomTopicChallenge;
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

enum QuestionTiming {
  during,
  atEnd;

  String get label {
    switch (this) {
      case QuestionTiming.during:
        return 'During presentation';
      case QuestionTiming.atEnd:
        return 'At the end (Q&A)';
    }
  }
}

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
    this.questionTiming = QuestionTiming.during,
    this.presentationDuration,
    this.qaDuration,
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
    this.presentationDocumentId,
    this.presentationFilename,
    this.presentationSummary,
    this.presentationTopics = const [],
    this.suggestedQuestionAreas = const [],
    this.keyFacts = const [],
    this.presentationReady = false,
  });

  final String id;
  final PracticeType type;
  final String title;
  final PracticeLanguage language;
  final PressureLevel pressureLevel;
  final Duration duration;
  final DateTime date;
  final QuestionTiming questionTiming;
  final Duration? presentationDuration;
  final Duration? qaDuration;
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
  final String? presentationDocumentId;
  final String? presentationFilename;
  final String? presentationSummary;
  final List<String> presentationTopics;
  final List<String> suggestedQuestionAreas;
  final List<String> keyFacts;
  final bool presentationReady;

  PracticeSession copyWith({
    SessionStatus? status,
    List<PressureEvent>? breakpointEvents,
    SessionResult? results,
    String? uploadedFileName,
    String? presentationDocumentId,
    String? presentationFilename,
    String? presentationSummary,
    List<String>? presentationTopics,
    List<String>? suggestedQuestionAreas,
    List<String>? keyFacts,
    bool? presentationReady,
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
      presentationDocumentId: presentationDocumentId ?? this.presentationDocumentId,
      presentationFilename: presentationFilename ?? this.presentationFilename,
      presentationSummary: presentationSummary ?? this.presentationSummary,
      presentationTopics: presentationTopics ?? this.presentationTopics,
      suggestedQuestionAreas: suggestedQuestionAreas ?? this.suggestedQuestionAreas,
      keyFacts: keyFacts ?? this.keyFacts,
      presentationReady: presentationReady ?? this.presentationReady,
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
