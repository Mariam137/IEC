import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/practice_session.dart';

/// Mutable draft used while the user fills in the Practice Setup screen.
class PracticeSetupDraft {
  const PracticeSetupDraft({
    this.type,
    this.roleName = '',
    this.organizationName = '',
    this.jobDescription = '',
    this.presentationTopic = '',
    this.audienceType = '',
    this.presentationOutline = '',
    this.uploadedFileName,
    this.language = PracticeLanguage.english,
    this.pressureLevel = PressureLevel.challenging,
    this.selectedCues = const {
      LiveCue.pace,
      LiveCue.gaze,
      LiveCue.fillerWords,
      LiveCue.answerStructure,
    },
    this.duration = const Duration(minutes: 10),
    this.showValidationErrors = false,
  });

  final PracticeType? type;
  final String roleName;
  final String organizationName;
  final String jobDescription;
  final String presentationTopic;
  final String audienceType;
  final String presentationOutline;
  final String? uploadedFileName;
  final PracticeLanguage language;
  final PressureLevel pressureLevel;
  final Set<LiveCue> selectedCues;
  final Duration duration;
  final bool showValidationErrors;

  bool get isValid {
    if (type == null) return false;
    if (type == PracticeType.presentation) {
      return presentationTopic.trim().isNotEmpty;
    }
    return roleName.trim().isNotEmpty && organizationName.trim().isNotEmpty;
  }

  PracticeSetupDraft copyWith({
    PracticeType? type,
    String? roleName,
    String? organizationName,
    String? jobDescription,
    String? presentationTopic,
    String? audienceType,
    String? presentationOutline,
    String? uploadedFileName,
    PracticeLanguage? language,
    PressureLevel? pressureLevel,
    Set<LiveCue>? selectedCues,
    Duration? duration,
    bool? showValidationErrors,
  }) {
    return PracticeSetupDraft(
      type: type ?? this.type,
      roleName: roleName ?? this.roleName,
      organizationName: organizationName ?? this.organizationName,
      jobDescription: jobDescription ?? this.jobDescription,
      presentationTopic: presentationTopic ?? this.presentationTopic,
      audienceType: audienceType ?? this.audienceType,
      presentationOutline: presentationOutline ?? this.presentationOutline,
      uploadedFileName: uploadedFileName ?? this.uploadedFileName,
      language: language ?? this.language,
      pressureLevel: pressureLevel ?? this.pressureLevel,
      selectedCues: selectedCues ?? this.selectedCues,
      duration: duration ?? this.duration,
      showValidationErrors: showValidationErrors ?? this.showValidationErrors,
    );
  }
}

class PracticeSetupNotifier extends StateNotifier<PracticeSetupDraft> {
  PracticeSetupNotifier() : super(const PracticeSetupDraft());

  void selectType(PracticeType type) {
    state = state.copyWith(type: type);
  }

  void setRoleName(String value) => state = state.copyWith(roleName: value);

  void setOrganizationName(String value) =>
      state = state.copyWith(organizationName: value);

  void setJobDescription(String value) =>
      state = state.copyWith(jobDescription: value);

  void setPresentationTopic(String value) =>
      state = state.copyWith(presentationTopic: value);

  void setAudienceType(String value) =>
      state = state.copyWith(audienceType: value);

  void setPresentationOutline(String value) =>
      state = state.copyWith(presentationOutline: value);

  void setUploadedFile(String fileName) =>
      state = state.copyWith(uploadedFileName: fileName);

  void setLanguage(PracticeLanguage language) =>
      state = state.copyWith(language: language);

  void setPressureLevel(PressureLevel level) =>
      state = state.copyWith(pressureLevel: level);

  void toggleCue(LiveCue cue) {
    final cues = Set<LiveCue>.from(state.selectedCues);
    if (cues.contains(cue)) {
      cues.remove(cue);
    } else {
      cues.add(cue);
    }
    state = state.copyWith(selectedCues: cues);
  }

  void setDuration(Duration duration) =>
      state = state.copyWith(duration: duration);

  /// Returns true if the draft is valid; otherwise flags validation errors
  /// so the UI can highlight missing fields.
  bool validate() {
    if (!state.isValid) {
      state = state.copyWith(showValidationErrors: true);
      return false;
    }
    return true;
  }

  void preselect(PracticeType type) {
    state = state.copyWith(type: type, showValidationErrors: false);
  }

  void reset() => state = const PracticeSetupDraft();
}

final practiceSetupProvider =
    StateNotifierProvider<PracticeSetupNotifier, PracticeSetupDraft>(
      (ref) => PracticeSetupNotifier(),
    );
