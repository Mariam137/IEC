import '../models/practice_session.dart';

/// Provides scenario-specific interview questions, pressure follow-ups and
/// mixed-language content. This is a pure mock so it can be swapped for a
/// real AI/LLM backed service later without touching UI code.
class MockInterviewService {
  const MockInterviewService();

  List<String> questionsFor(PracticeType type, PracticeLanguage language) {
    switch (language) {
      case PracticeLanguage.arabic:
        return _arabicQuestions[type] ?? _arabicQuestions.values.first;
      case PracticeLanguage.mixed:
        return _mixedQuestions[type] ?? _mixedQuestions.values.first;
      case PracticeLanguage.english:
        return _englishQuestions[type] ?? _englishQuestions.values.first;
    }
  }

  String openingQuestion(PracticeType type, PracticeLanguage language) {
    return questionsFor(type, language).first;
  }

  /// Returns a challenge/interruption question triggered once the mock
  /// pressure event fires.
  String pressureFollowUp(PracticeLanguage language) {
    switch (language) {
      case PracticeLanguage.arabic:
        return 'أنت قلت "نحن" كثيراً. ما الذي ساهمت به أنت شخصياً؟';
      case PracticeLanguage.mixed:
        return 'أنت قلت إن الفريق نجح، but what did you personally '
            'contribute?';
      case PracticeLanguage.english:
        return 'You keep saying "we." What did you personally contribute?';
    }
  }

  String replayCue(PracticeLanguage language) {
    switch (language) {
      case PracticeLanguage.arabic:
        return 'ابدأ بجملة مباشرة، ثم أعطِ مثالاً واحداً.';
      case PracticeLanguage.mixed:
        return 'ابدأ بجملة مباشرة، ثم أعطِ مثالاً واحداً.';
      case PracticeLanguage.english:
        return 'Start with a direct sentence, then give one example.';
    }
  }

  List<String> transcriptLinesFor(PracticeLanguage language) {
    switch (language) {
      case PracticeLanguage.arabic:
        return const [
          'عملت مع فريق خلال مسابقة الاستدامة الخاصة بنا…',
          'كنا نحاول تقليل الفاقد من الموارد بنسبة كبيرة…',
          'الفريق نجح في الوصول للمرحلة النهائية…',
        ];
      case PracticeLanguage.mixed:
        return const [
          'I worked with a team during our sustainability competition…',
          'كنا نحاول نحقق نتيجة أفضل من العام الماضي…',
          'The team made it to the final round…',
        ];
      case PracticeLanguage.english:
        return const [
          'I worked with a team during our sustainability competition…',
          'We were trying to cut resource waste significantly…',
          'The team made it to the final round…',
        ];
    }
  }

  static const Map<PracticeType, List<String>> _englishQuestions = {
    PracticeType.jobInterview: [
      'Tell me about a difficult project you worked on.',
      'Why do you want to join this company?',
      'Describe a time you disagreed with a teammate.',
    ],
    PracticeType.scholarshipInterview: [
      'Why do you deserve this scholarship?',
      'Tell me about a challenge you overcame academically.',
    ],
    PracticeType.presentation: [
      'Walk us through your main topic in one minute.',
      'What is the key takeaway for the audience?',
    ],
    PracticeType.startupPitch: [
      'What problem does your startup solve?',
      'Who is your target customer?',
    ],
    PracticeType.oralExamination: [
      'Explain the core concept behind your thesis.',
      'What would you do differently in your research?',
    ],
  };

  static const Map<PracticeType, List<String>> _arabicQuestions = {
    PracticeType.jobInterview: [
      'حدثني عن مشروع صعب عملت عليه.',
      'لماذا تريد الانضمام إلى هذه الشركة؟',
    ],
    PracticeType.scholarshipInterview: ['لماذا تستحق هذه المنحة الدراسية؟'],
    PracticeType.presentation: ['اشرح لنا موضوعك الرئيسي في دقيقة واحدة.'],
    PracticeType.startupPitch: ['ما المشكلة التي يحلها مشروعك الناشئ؟'],
    PracticeType.oralExamination: ['اشرح الفكرة الأساسية وراء أطروحتك.'],
  };

  static const Map<PracticeType, List<String>> _mixedQuestions = {
    PracticeType.jobInterview: [
      'Tell me about a project where you had to lead a team.',
    ],
    PracticeType.startupPitch: [
      'ما هي المشكلة التي يحلها الـ startup الخاص بك؟',
    ],
  };
}
