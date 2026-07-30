/// One completed question/answer exchange in a live practice session.
class InterviewTurn {
  const InterviewTurn({
    required this.question,
    required this.answer,
    required this.startedAt,
    required this.completedAt,
  });

  /// The interviewer question the user was answering.
  final String question;

  /// The user's full recognized answer (final + trailing interim text).
  final String answer;

  /// When the answer attempt started.
  final DateTime startedAt;

  /// When the user tapped "Done answering" / the turn was completed.
  final DateTime completedAt;

  InterviewTurn copyWith({
    String? question,
    String? answer,
    DateTime? startedAt,
    DateTime? completedAt,
  }) {
    return InterviewTurn(
      question: question ?? this.question,
      answer: answer ?? this.answer,
      startedAt: startedAt ?? this.startedAt,
      completedAt: completedAt ?? this.completedAt,
    );
  }
}
