enum LearningGoal { everyday, travel, work, exam }

extension LearningGoalCopy on LearningGoal {
  String get label => switch (this) {
    LearningGoal.everyday => 'Свободнее общаться',
    LearningGoal.travel => 'Путешествия',
    LearningGoal.work => 'Работа',
    LearningGoal.exam => 'Экзамен в будущем',
  };

  String get description => switch (this) {
    LearningGoal.everyday => 'Повседневные темы и активная лексика',
    LearningGoal.travel => 'Практичные ситуации в поездках',
    LearningGoal.work => 'Переписка, встречи и объяснение идей',
    LearningGoal.exam => 'База для будущей академической подготовки',
  };
}

enum TutorMode { explain, correct, practice, challenge }

extension TutorModeCopy on TutorMode {
  String get apiValue => name;
  String get label => switch (this) {
    TutorMode.explain => 'Объяснить',
    TutorMode.correct => 'Исправить',
    TutorMode.practice => 'Практика',
    TutorMode.challenge => 'Сложнее',
  };
}

enum ReviewRating { again, hard, good, easy }

extension ReviewRatingCopy on ReviewRating {
  String get label => switch (this) {
    ReviewRating.again => 'Ещё раз',
    ReviewRating.hard => 'Трудно',
    ReviewRating.good => 'Хорошо',
    ReviewRating.easy => 'Легко',
  };

  String get forecast => switch (this) {
    ReviewRating.again => 'через 10 минут',
    ReviewRating.hard => 'завтра',
    ReviewRating.good => 'через 3 дня',
    ReviewRating.easy => 'через 7 дней',
  };
}

class Correction {
  const Correction({
    required this.type,
    required this.original,
    required this.replacement,
    required this.explanation,
  });

  final String type;
  final String original;
  final String replacement;
  final String explanation;

  factory Correction.fromJson(Map<String, Object?> json) => Correction(
    type: json['type'] as String,
    original: json['original'] as String,
    replacement: json['replacement'] as String,
    explanation: json['explanation'] as String,
  );

  Map<String, Object?> toJson() => {
    'type': type,
    'original': original,
    'replacement': replacement,
    'explanation': explanation,
  };
}

class TutorFeedback {
  const TutorFeedback({
    required this.answer,
    required this.corrections,
    required this.naturalVersion,
    required this.newPhrases,
    required this.errorTags,
    required this.nextTask,
    required this.safetyFlags,
    this.meaningIssue,
    this.difficultyDelta = 0,
  });

  final String answer;
  final List<Correction> corrections;
  final String naturalVersion;
  final String? meaningIssue;
  final List<String> newPhrases;
  final List<String> errorTags;
  final String nextTask;
  final int difficultyDelta;
  final List<String> safetyFlags;

  factory TutorFeedback.fromJson(Map<String, Object?> json) {
    final corrections = json['corrections'];
    if (json['answer'] is! String ||
        corrections is! List<Object?> ||
        corrections.length > 4) {
      throw const FormatException('Invalid tutor response');
    }
    return TutorFeedback(
      answer: json['answer'] as String,
      corrections: corrections
          .map(
            (item) => Correction.fromJson(
              (item! as Map<Object?, Object?>).cast<String, Object?>(),
            ),
          )
          .toList(),
      naturalVersion: (json['naturalVersion'] as String?) ?? '',
      meaningIssue: json['meaningIssue'] as String?,
      newPhrases: (json['newPhrases'] as List<Object?>? ?? const [])
          .cast<String>()
          .take(5)
          .toList(),
      errorTags: (json['errorTags'] as List<Object?>? ?? const [])
          .cast<String>()
          .take(4)
          .toList(),
      nextTask: (json['nextTask'] as String?) ?? '',
      difficultyDelta: (json['difficultyDelta'] as int?) ?? 0,
      safetyFlags: (json['safetyFlags'] as List<Object?>? ?? const [])
          .cast<String>()
          .take(5)
          .toList(),
    );
  }

  Map<String, Object?> toJson() => {
    'answer': answer,
    'corrections': corrections.map((item) => item.toJson()).toList(),
    'naturalVersion': naturalVersion,
    'meaningIssue': meaningIssue,
    'newPhrases': newPhrases,
    'errorTags': errorTags,
    'nextTask': nextTask,
    'difficultyDelta': difficultyDelta,
    'safetyFlags': safetyFlags,
  };
}

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.isUser,
    required this.text,
    required this.createdAt,
    this.feedback,
  });

  final String id;
  final bool isUser;
  final String text;
  final DateTime createdAt;
  final TutorFeedback? feedback;

  factory ChatMessage.fromJson(Map<String, Object?> json) => ChatMessage(
    id: json['id'] as String,
    isUser: json['isUser'] as bool,
    text: json['text'] as String,
    createdAt: DateTime.parse(json['createdAt'] as String),
    feedback: json['feedback'] == null
        ? null
        : TutorFeedback.fromJson(
            (json['feedback']! as Map<Object?, Object?>)
                .cast<String, Object?>(),
          ),
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'isUser': isUser,
    'text': text,
    'createdAt': createdAt.toIso8601String(),
    'feedback': feedback?.toJson(),
  };
}

class VocabularyItem {
  const VocabularyItem({
    required this.id,
    required this.phrase,
    required this.meaning,
    required this.context,
    required this.mastery,
    required this.nextReviewAt,
    required this.reviewCount,
    this.suspended = false,
  });

  final String id;
  final String phrase;
  final String meaning;
  final String context;
  final double mastery;
  final DateTime nextReviewAt;
  final int reviewCount;
  final bool suspended;

  VocabularyItem copyWith({
    double? mastery,
    DateTime? nextReviewAt,
    int? reviewCount,
    bool? suspended,
  }) => VocabularyItem(
    id: id,
    phrase: phrase,
    meaning: meaning,
    context: context,
    mastery: mastery ?? this.mastery,
    nextReviewAt: nextReviewAt ?? this.nextReviewAt,
    reviewCount: reviewCount ?? this.reviewCount,
    suspended: suspended ?? this.suspended,
  );

  factory VocabularyItem.fromJson(Map<String, Object?> json) => VocabularyItem(
    id: json['id'] as String,
    phrase: json['phrase'] as String,
    meaning: json['meaning'] as String,
    context: json['context'] as String,
    mastery: (json['mastery'] as num).toDouble(),
    nextReviewAt: DateTime.parse(json['nextReviewAt'] as String),
    reviewCount: json['reviewCount'] as int,
    suspended: (json['suspended'] as bool?) ?? false,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'phrase': phrase,
    'meaning': meaning,
    'context': context,
    'mastery': mastery,
    'nextReviewAt': nextReviewAt.toIso8601String(),
    'reviewCount': reviewCount,
    'suspended': suspended,
  };
}

class ErrorPattern {
  const ErrorPattern({
    required this.key,
    required this.category,
    required this.example,
    required this.count,
    required this.mastery,
    required this.lastSeenAt,
  });

  final String key;
  final String category;
  final String example;
  final int count;
  final double mastery;
  final DateTime lastSeenAt;

  ErrorPattern seenAgain(String nextExample) => ErrorPattern(
    key: key,
    category: category,
    example: nextExample,
    count: count + 1,
    mastery: (mastery - 0.08).clamp(0, 1),
    lastSeenAt: DateTime.now(),
  );

  factory ErrorPattern.fromJson(Map<String, Object?> json) => ErrorPattern(
    key: json['key'] as String,
    category: json['category'] as String,
    example: json['example'] as String,
    count: json['count'] as int,
    mastery: (json['mastery'] as num).toDouble(),
    lastSeenAt: DateTime.parse(json['lastSeenAt'] as String),
  );

  Map<String, Object?> toJson() => {
    'key': key,
    'category': category,
    'example': example,
    'count': count,
    'mastery': mastery,
    'lastSeenAt': lastSeenAt.toIso8601String(),
  };
}

class LearningStats {
  const LearningStats({
    this.completedSessions = 0,
    this.reviewAttempts = 0,
    this.writtenWords = 0,
    this.speakingMinutes = 0,
  });

  final int completedSessions;
  final int reviewAttempts;
  final int writtenWords;
  final int speakingMinutes;

  LearningStats copyWith({
    int? completedSessions,
    int? reviewAttempts,
    int? writtenWords,
    int? speakingMinutes,
  }) => LearningStats(
    completedSessions: completedSessions ?? this.completedSessions,
    reviewAttempts: reviewAttempts ?? this.reviewAttempts,
    writtenWords: writtenWords ?? this.writtenWords,
    speakingMinutes: speakingMinutes ?? this.speakingMinutes,
  );

  factory LearningStats.fromJson(Map<String, Object?> json) => LearningStats(
    completedSessions: (json['completedSessions'] as int?) ?? 0,
    reviewAttempts: (json['reviewAttempts'] as int?) ?? 0,
    writtenWords: (json['writtenWords'] as int?) ?? 0,
    speakingMinutes: (json['speakingMinutes'] as int?) ?? 0,
  );

  Map<String, Object?> toJson() => {
    'completedSessions': completedSessions,
    'reviewAttempts': reviewAttempts,
    'writtenWords': writtenWords,
    'speakingMinutes': speakingMinutes,
  };
}
