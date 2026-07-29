/// Describes a single pressure/breakpoint moment detected (or simulated)
/// during a practice session, along with before/after retry metrics.
class PressureEvent {
  const PressureEvent({
    required this.id,
    required this.timestamp,
    required this.triggerType,
    required this.triggerText,
    required this.recoveryTimeBefore,
    this.recoveryTimeAfter,
    required this.fillersBefore,
    this.fillersAfter,
    required this.structureBefore,
    this.structureAfter,
    this.paceChangePercent,
    this.directAnswerBefore,
    this.directAnswerAfter,
  });

  final String id;

  /// Elapsed session time (e.g. "01:24") when the event occurred.
  final Duration timestamp;
  final String triggerType;
  final String triggerText;

  final double recoveryTimeBefore;
  final double? recoveryTimeAfter;

  final int fillersBefore;
  final int? fillersAfter;

  final AnswerStructure structureBefore;
  final AnswerStructure? structureAfter;

  final int? paceChangePercent;
  final bool? directAnswerBefore;
  final bool? directAnswerAfter;

  PressureEvent copyWith({
    double? recoveryTimeAfter,
    int? fillersAfter,
    AnswerStructure? structureAfter,
    bool? directAnswerAfter,
  }) {
    return PressureEvent(
      id: id,
      timestamp: timestamp,
      triggerType: triggerType,
      triggerText: triggerText,
      recoveryTimeBefore: recoveryTimeBefore,
      recoveryTimeAfter: recoveryTimeAfter ?? this.recoveryTimeAfter,
      fillersBefore: fillersBefore,
      fillersAfter: fillersAfter ?? this.fillersAfter,
      structureBefore: structureBefore,
      structureAfter: structureAfter ?? this.structureAfter,
      paceChangePercent: paceChangePercent,
      directAnswerBefore: directAnswerBefore,
      directAnswerAfter: directAnswerAfter ?? this.directAnswerAfter,
    );
  }
}

enum AnswerStructure {
  maintained,
  lost;

  String get label =>
      this == AnswerStructure.maintained ? 'Maintained' : 'Lost';
}
