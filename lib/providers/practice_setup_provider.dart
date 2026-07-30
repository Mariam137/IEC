import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/practice_session.dart';

/// The upload state of the presentation material.
enum UploadStatus {
  idle,
  picking,
  selected,
  uploading,
  analyzing,
  ready,
  failed,
}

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
    this.uploadedFileSize,
    this.selectedFileBytes,
    this.selectedFilePath,
    this.uploadStatus = UploadStatus.idle,
    this.presentationDocumentId,
    this.presentationFilename,
    this.presentationSummary,
    this.presentationTopics = const [],
    this.suggestedQuestionAreas = const [],
    this.keyFacts = const [],
    this.presentationReady = false,
    this.uploadErrorMessage,
    this.language = PracticeLanguage.english,
    this.pressureLevel = PressureLevel.challenging,
    this.selectedCues = const {
      LiveCue.pace,
      LiveCue.gaze,
      LiveCue.fillerWords,
      LiveCue.answerStructure,
    },
    this.duration = const Duration(minutes: 10),
    this.questionTiming = QuestionTiming.during,
    this.presentationDuration = const Duration(minutes: 7),
    this.qaDuration = const Duration(minutes: 3),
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
  final int? uploadedFileSize;
  final Uint8List? selectedFileBytes;
  final String? selectedFilePath;
  final UploadStatus uploadStatus;
  final String? presentationDocumentId;
  final String? presentationFilename;
  final String? presentationSummary;
  final List<String> presentationTopics;
  final List<String> suggestedQuestionAreas;
  final List<String> keyFacts;
  final bool presentationReady;
  final String? uploadErrorMessage;
  final PracticeLanguage language;
  final PressureLevel pressureLevel;
  final Set<LiveCue> selectedCues;
  final Duration duration;
  final QuestionTiming questionTiming;
  final Duration presentationDuration;
  final Duration qaDuration;
  final bool showValidationErrors;

  bool get isValid {
    if (type == null) return false;
    
    // Check for an uploaded document (even if analysis is still pending)
    final hasDocument = uploadedFileName != null;

    // Check for any descriptive context
    bool hasDescription = false;
    if (type == PracticeType.presentation) {
      hasDescription = presentationTopic.trim().isNotEmpty || 
                       presentationOutline.trim().isNotEmpty;
    } else {
      // For interviews, any of these counts as context the AI can use
      hasDescription = roleName.trim().isNotEmpty || 
                       organizationName.trim().isNotEmpty || 
                       jobDescription.trim().isNotEmpty;
    }

    // Session CANNOT start without at least one of these
    return hasDocument || hasDescription;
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
    int? uploadedFileSize,
    Uint8List? selectedFileBytes,
    String? selectedFilePath,
    UploadStatus? uploadStatus,
    String? presentationDocumentId,
    String? presentationFilename,
    String? presentationSummary,
    List<String>? presentationTopics,
    List<String>? suggestedQuestionAreas,
    List<String>? keyFacts,
    bool? presentationReady,
    String? uploadErrorMessage,
    PracticeLanguage? language,
    PressureLevel? pressureLevel,
    Set<LiveCue>? selectedCues,
    Duration? duration,
    QuestionTiming? questionTiming,
    Duration? presentationDuration,
    Duration? qaDuration,
    bool? showValidationErrors,
    bool clearSelectedFile = false,
  }) {
    return PracticeSetupDraft(
      type: type ?? this.type,
      roleName: roleName ?? this.roleName,
      organizationName: organizationName ?? this.organizationName,
      jobDescription: jobDescription ?? this.jobDescription,
      presentationTopic: presentationTopic ?? this.presentationTopic,
      audienceType: audienceType ?? this.audienceType,
      presentationOutline: presentationOutline ?? this.presentationOutline,
      uploadedFileName: clearSelectedFile ? null : (uploadedFileName ?? this.uploadedFileName),
      uploadedFileSize: clearSelectedFile ? null : (uploadedFileSize ?? this.uploadedFileSize),
      selectedFileBytes: clearSelectedFile ? null : (selectedFileBytes ?? this.selectedFileBytes),
      selectedFilePath: clearSelectedFile ? null : (selectedFilePath ?? this.selectedFilePath),
      uploadStatus: uploadStatus ?? this.uploadStatus,
      presentationDocumentId: presentationDocumentId ?? this.presentationDocumentId,
      presentationFilename: presentationFilename ?? this.presentationFilename,
      presentationSummary: presentationSummary ?? this.presentationSummary,
      presentationTopics: presentationTopics ?? this.presentationTopics,
      suggestedQuestionAreas: suggestedQuestionAreas ?? this.suggestedQuestionAreas,
      keyFacts: keyFacts ?? this.keyFacts,
      presentationReady: presentationReady ?? this.presentationReady,
      uploadErrorMessage: uploadErrorMessage ?? this.uploadErrorMessage,
      language: language ?? this.language,
      pressureLevel: pressureLevel ?? this.pressureLevel,
      selectedCues: selectedCues ?? this.selectedCues,
      duration: duration ?? this.duration,
      questionTiming: questionTiming ?? this.questionTiming,
      presentationDuration: presentationDuration ?? this.presentationDuration,
      qaDuration: qaDuration ?? this.qaDuration,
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

  void setQuestionTiming(QuestionTiming timing) =>
      state = state.copyWith(questionTiming: timing);

  void setPresentationDuration(Duration duration) =>
      state = state.copyWith(presentationDuration: duration);

  void setQaDuration(Duration duration) =>
      state = state.copyWith(qaDuration: duration);

  void setUploadStatus(UploadStatus status) {
    state = state.copyWith(uploadStatus: status);
  }

  void setUploadError(String error) {
    state = state.copyWith(
      uploadStatus: UploadStatus.failed,
      uploadErrorMessage: error,
    );
  }

  void setSelectedFile({
    required String fileName,
    Uint8List? bytes,
    String? path,
    required int size,
  }) {
    state = state.copyWith(
      uploadedFileName: fileName,
      uploadedFileSize: size,
      selectedFileBytes: bytes,
      selectedFilePath: path,
      uploadStatus: UploadStatus.selected,
      uploadErrorMessage: null,
      presentationReady: false,
    );
  }

  /// Analyze the selected presentation file.
  Future<void> analyzePresentation() async {
    if (state.uploadedFileName == null) return;

    state = state.copyWith(
      uploadStatus: UploadStatus.uploading,
      uploadErrorMessage: null,
    );

    try {
      state = state.copyWith(uploadStatus: UploadStatus.analyzing);

      final bytes = state.selectedFileBytes;
      final path = state.selectedFilePath ?? '';

      final uri = Uri.parse('${ApiConfig.baseUrl}/api/presentation/analyze');

      final request = http.MultipartRequest('POST', uri);

      if (bytes != null && bytes.isNotEmpty) {
        request.files.add(http.MultipartFile.fromBytes(
          'file',
          bytes,
          filename: state.uploadedFileName,
        ));
      } else if (path.isNotEmpty && !path.startsWith('content://')) {
        request.files.add(await http.MultipartFile.fromPath(
          'file',
          path,
          filename: state.uploadedFileName,
        ));
      } else {
        throw Exception('No readable file bytes or valid file path available');
      }

      request.fields['sessionId'] = 'session-${DateTime.now().millisecondsSinceEpoch}';
      request.fields['presentationType'] = (state.type ?? PracticeType.presentation).toString();

      final streamedResponse = await request.send().timeout(const Duration(seconds: 90));
      final responseBody = await streamedResponse.stream.bytesToString();

      if (streamedResponse.statusCode != 200) {
        String serverError = 'Server error (${streamedResponse.statusCode})';
        try {
          final errJson = jsonDecode(responseBody) as Map<String, dynamic>;
          if (errJson['error'] != null) serverError = errJson['error'].toString();
        } catch (_) {}
        throw Exception(serverError);
      }

      final json = jsonDecode(responseBody) as Map<String, dynamic>;

      if (json['success'] != true) {
        throw Exception(json['error'] as String? ?? 'Unknown server error');
      }

      state = state.copyWith(
        uploadStatus: UploadStatus.ready,
        presentationDocumentId: json['documentId'] as String?,
        presentationFilename: json['filename'] as String? ?? state.uploadedFileName,
        presentationSummary: json['presentationSummary'] as String?,
        presentationTopics: (json['mainTopics'] as List<dynamic>? ?? []).cast<String>(),
        suggestedQuestionAreas: (json['suggestedQuestionAreas'] as List<dynamic>? ?? []).cast<String>(),
        keyFacts: (json['keyFacts'] as List<dynamic>? ?? []).cast<String>(),
        presentationReady: true,
        uploadErrorMessage: null,
      );
    } catch (e) {
      state = state.copyWith(
        uploadStatus: UploadStatus.failed,
        uploadErrorMessage: e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  void removeUploadedMaterial() {
    state = state.copyWith(
      uploadStatus: UploadStatus.idle,
      presentationDocumentId: null,
      presentationFilename: null,
      presentationSummary: null,
      presentationTopics: const [],
      suggestedQuestionAreas: const [],
      keyFacts: const [],
      presentationReady: false,
      uploadErrorMessage: null,
      clearSelectedFile: true,
    );
  }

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
