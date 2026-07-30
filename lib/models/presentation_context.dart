/// Structured presentation context returned by the backend after
/// document upload and AI analysis.
class PresentationContext {
  const PresentationContext({
    required this.title,
    required this.summary,
    required this.keyTopics,
    required this.mainClaims,
    required this.importantTerms,
    required this.possibleQuestionAreas,
    required this.fileName,
    required this.fileType,
  });

  final String title;
  final String summary;
  final List<String> keyTopics;
  final List<String> mainClaims;
  final List<String> importantTerms;
  final List<String> possibleQuestionAreas;
  final String fileName;
  final String fileType;

  factory PresentationContext.fromJson(Map<String, dynamic> json) {
    return PresentationContext(
      title: json['title'] as String? ?? '',
      summary: json['summary'] as String? ?? '',
      keyTopics: (json['keyTopics'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      mainClaims: (json['mainClaims'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      importantTerms: (json['importantTerms'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      possibleQuestionAreas: (json['possibleQuestionAreas'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      fileName: json['fileName'] as String? ?? '',
      fileType: json['fileType'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'summary': summary,
      'keyTopics': keyTopics,
      'mainClaims': mainClaims,
      'importantTerms': importantTerms,
      'possibleQuestionAreas': possibleQuestionAreas,
      'fileName': fileName,
      'fileType': fileType,
    };
  }

  bool get isEmpty => title.isEmpty && summary.isEmpty;
}