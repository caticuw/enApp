import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';

import 'models.dart';
import 'storage.dart';
import 'tutor_gateway.dart';

class AppController extends ChangeNotifier {
  AppController({required this.store, required this.tutorGateway});

  static const _messagesKey = 'messages';
  static const _vocabularyKey = 'vocabulary';
  static const _errorsKey = 'errors';
  static const _statsKey = 'stats';

  final LocalStore store;
  final TutorGateway tutorGateway;
  final Random _random = Random.secure();

  bool initialized = false;
  bool onboardingComplete = false;
  bool adultConfirmed = false;
  LearningGoal goal = LearningGoal.everyday;
  int weeklyMinutes = 70;
  bool cloudSharingEnabled = false;
  String readerText = '';
  String writingDraft = '';
  bool isTutorBusy = false;
  String? tutorError;
  TutorFeedback? writingFeedback;
  LearningStats stats = const LearningStats();
  final List<ChatMessage> messages = [];
  final List<VocabularyItem> vocabulary = [];
  final List<ErrorPattern> errors = [];

  String get providerLabel => tutorGateway.label;
  int get dueVocabularyCount => vocabulary
      .where(
        (item) => !item.suspended && !item.nextReviewAt.isAfter(DateTime.now()),
      )
      .length;
  int get activeVocabularyCount =>
      vocabulary.where((item) => item.mastery >= .55 && !item.suspended).length;
  int get targetedDrillCount =>
      errors.where((item) => item.count >= 2 && item.mastery < .8).length;
  VocabularyItem? get reviewItem {
    final available = vocabulary.where((item) => !item.suspended).toList()
      ..sort((left, right) => left.nextReviewAt.compareTo(right.nextReviewAt));
    return available.isEmpty ? null : available.first;
  }

  Future<void> initialize() async {
    onboardingComplete = store.onboardingComplete;
    adultConfirmed = store.adultConfirmed;
    final savedGoals = LearningGoal.values.where(
      (item) => item.name == store.goal,
    );
    goal = savedGoals.isEmpty ? LearningGoal.everyday : savedGoals.first;
    weeklyMinutes = store.weeklyMinutes;
    cloudSharingEnabled = store.cloudSharingEnabled;
    readerText = store.readerText;
    writingDraft = store.writingDraft;
    messages
      ..clear()
      ..addAll(store.readList(_messagesKey).map(ChatMessage.fromJson));
    vocabulary
      ..clear()
      ..addAll(store.readList(_vocabularyKey).map(VocabularyItem.fromJson));
    errors
      ..clear()
      ..addAll(store.readList(_errorsKey).map(ErrorPattern.fromJson));
    final savedStats = store.readMap(_statsKey);
    if (savedStats.isNotEmpty) {
      stats = LearningStats.fromJson(savedStats);
    }
    if (vocabulary.isEmpty) {
      _seedVocabulary();
    }
    if (messages.isEmpty) {
      messages.add(
        ChatMessage(
          id: _id(),
          isUser: false,
          text: 'Напишите короткую мысль по-английски. Я помогу исправить форму и затем попрошу использовать её снова.',
          createdAt: DateTime.now(),
        ),
      );
    }
    initialized = true;
    await _persistAll();
    notifyListeners();
  }

  Future<void> completeOnboarding({
    required LearningGoal selectedGoal,
    required int minutes,
    required bool confirmsAdult,
  }) async {
    if (!confirmsAdult) {
      throw StateError('Подтвердите, что вам исполнилось 18 лет');
    }
    if (![35, 70, 140, 280].contains(minutes)) {
      throw ArgumentError.value(minutes, 'minutes');
    }
    adultConfirmed = confirmsAdult;
    goal = selectedGoal;
    weeklyMinutes = minutes;
    onboardingComplete = true;
    await store.setProfile(
      adultConfirmed: true,
      goal: selectedGoal.name,
      weeklyMinutes: minutes,
    );
    notifyListeners();
  }

  Future<void> submitTutor(String rawText, TutorMode mode) async {
    final text = rawText.trim();
    if (text.isEmpty || isTutorBusy) return;
    if (text.length > 4000) {
      throw ArgumentError('Сообщение длиннее 4000 символов');
    }
    final userMessage = ChatMessage(
      id: _id(),
      isUser: true,
      text: text,
      createdAt: DateTime.now(),
    );
    messages.add(userMessage);
    isTutorBusy = true;
    tutorError = null;
    await _persistMessages();
    notifyListeners();
    try {
      final feedback = await tutorGateway.analyze(
        text: text,
        mode: mode,
        recentContext: messages,
      );
      messages.add(
        ChatMessage(
          id: _id(),
          isUser: false,
          text: feedback.answer,
          createdAt: DateTime.now(),
          feedback: feedback,
        ),
      );
      _recordErrors(feedback, text);
      stats = stats.copyWith(
        completedSessions: stats.completedSessions + 1,
        writtenWords: stats.writtenWords + _wordCount(text),
      );
      await _persistAll();
    } on Object {
      tutorError = 'Ответ сохранён локально. Tutor сейчас недоступен — повторите позже без потери текста.';
    } finally {
      isTutorBusy = false;
      notifyListeners();
    }
  }

  Future<void> analyzeWriting(String rawText) async {
    final text = rawText.trim();
    if (text.isEmpty || isTutorBusy) return;
    writingDraft = rawText;
    await store.setWritingDraft(rawText);
    isTutorBusy = true;
    tutorError = null;
    notifyListeners();
    try {
      writingFeedback = await tutorGateway.analyze(
        text: text,
        mode: TutorMode.correct,
        recentContext: messages,
      );
      _recordErrors(writingFeedback!, text);
      stats = stats.copyWith(
        completedSessions: stats.completedSessions + 1,
        writtenWords: stats.writtenWords + _wordCount(text),
      );
      await _persistAll();
    } on Object {
      tutorError =
          'Черновик сохранён локально. Анализ можно безопасно повторить позже.';
    } finally {
      isTutorBusy = false;
      notifyListeners();
    }
  }

  Future<void> saveReaderText(String value) async {
    readerText = value;
    await store.setReaderText(value);
    notifyListeners();
  }

  Future<void> saveWritingDraft(String value) async {
    writingDraft = value;
    await store.setWritingDraft(value);
    notifyListeners();
  }

  Future<bool> savePhrase(
    String phrase, {
    String meaning = 'Добавьте перевод после проверки',
    String context = 'Сохранено из практики',
  }) async {
    final normalized = phrase.trim();
    if (normalized.isEmpty) return false;
    if (vocabulary.any(
      (item) => item.phrase.toLowerCase() == normalized.toLowerCase(),
    )) {
      return false;
    }
    vocabulary.add(
      VocabularyItem(
        id: _id(),
        phrase: normalized,
        meaning: meaning,
        context: context,
        mastery: 0,
        nextReviewAt: DateTime.now(),
        reviewCount: 0,
      ),
    );
    await _persistVocabulary();
    notifyListeners();
    return true;
  }

  Future<void> gradeVocabulary(VocabularyItem item, ReviewRating rating) async {
    final index = vocabulary.indexWhere((candidate) => candidate.id == item.id);
    if (index < 0) return;
    final now = DateTime.now();
    final next = switch (rating) {
      ReviewRating.again => now.add(const Duration(minutes: 10)),
      ReviewRating.hard => now.add(const Duration(days: 1)),
      ReviewRating.good => now.add(const Duration(days: 3)),
      ReviewRating.easy => now.add(const Duration(days: 7)),
    };
    final delta = switch (rating) {
      ReviewRating.again => -.08,
      ReviewRating.hard => .04,
      ReviewRating.good => .12,
      ReviewRating.easy => .2,
    };
    vocabulary[index] = item.copyWith(
      mastery: (item.mastery + delta).clamp(0, 1),
      nextReviewAt: next,
      reviewCount: item.reviewCount + 1,
    );
    stats = stats.copyWith(reviewAttempts: stats.reviewAttempts + 1);
    await _persistAll();
    notifyListeners();
  }

  Future<void> setPhraseSuspended(VocabularyItem item, bool suspended) async {
    final index = vocabulary.indexWhere((candidate) => candidate.id == item.id);
    if (index < 0) return;
    vocabulary[index] = item.copyWith(suspended: suspended);
    await _persistVocabulary();
    notifyListeners();
  }

  Future<void> setCloudSharingEnabled(bool value) async {
    cloudSharingEnabled = value;
    await store.setCloudSharingEnabled(value);
    notifyListeners();
  }

  Future<void> clearConversation() async {
    messages
      ..clear()
      ..add(
        ChatMessage(
          id: _id(),
          isUser: false,
          text: 'История удалена с устройства. Начните новую мысль — прежний контекст больше не используется.',
          createdAt: DateTime.now(),
        ),
      );
    await _persistMessages();
    notifyListeners();
  }

  Future<void> clearDrafts() async {
    readerText = '';
    writingDraft = '';
    writingFeedback = null;
    await Future.wait([store.setReaderText(''), store.setWritingDraft('')]);
    notifyListeners();
  }

  String exportJson() => const JsonEncoder.withIndent('  ').convert({
    'exportedAt': DateTime.now().toIso8601String(),
    'profile': {
      'adultConfirmed': adultConfirmed,
      'goal': goal.name,
      'weeklyMinutes': weeklyMinutes,
    },
    'vocabulary': vocabulary.map((item) => item.toJson()).toList(),
    'errors': errors.map((item) => item.toJson()).toList(),
    'messages': messages.map((item) => item.toJson()).toList(),
    'stats': stats.toJson(),
    'readerText': readerText,
    'writingDraft': writingDraft,
  });

  Future<void> deleteAllLocalData() async {
    await store.clear();
    onboardingComplete = false;
    adultConfirmed = false;
    goal = LearningGoal.everyday;
    weeklyMinutes = 70;
    cloudSharingEnabled = false;
    readerText = '';
    writingDraft = '';
    writingFeedback = null;
    tutorError = null;
    messages.clear();
    vocabulary.clear();
    errors.clear();
    stats = const LearningStats();
    _seedVocabulary();
    messages.add(
      ChatMessage(
        id: _id(),
        isUser: false,
        text: 'Напишите короткую мысль по-английски. Я помогу исправить форму и затем попрошу использовать её снова.',
        createdAt: DateTime.now(),
      ),
    );
    await _persistAll();
    notifyListeners();
  }

  void _recordErrors(TutorFeedback feedback, String example) {
    for (var index = 0; index < feedback.errorTags.length; index++) {
      final key = feedback.errorTags[index];
      final existing = errors.indexWhere((item) => item.key == key);
      final category = index < feedback.corrections.length
          ? feedback.corrections[index].type
          : 'grammar';
      if (existing >= 0) {
        errors[existing] = errors[existing].seenAgain(example);
      } else {
        errors.add(
          ErrorPattern(
            key: key,
            category: category,
            example: example,
            count: 1,
            mastery: .2,
            lastSeenAt: DateTime.now(),
          ),
        );
      }
    }
  }

  void _seedVocabulary() {
    final now = DateTime.now();
    vocabulary.addAll([
      VocabularyItem(
        id: _id(),
        phrase: 'figure out',
        meaning: 'разобраться, понять',
        context: 'I need to figure out how it works.',
        mastery: .18,
        nextReviewAt: now,
        reviewCount: 0,
      ),
      VocabularyItem(
        id: _id(),
        phrase: 'It turns out that…',
        meaning: 'Оказывается, что…',
        context: 'It turns out that the museum is closed.',
        mastery: .28,
        nextReviewAt: now,
        reviewCount: 1,
      ),
      VocabularyItem(
        id: _id(),
        phrase: "I'd rather…",
        meaning: 'Я бы предпочёл…',
        context: "I'd rather take the train.",
        mastery: .42,
        nextReviewAt: now,
        reviewCount: 2,
      ),
    ]);
  }

  int _wordCount(String value) => value
      .trim()
      .split(RegExp(r'\s+'))
      .where((item) => item.isNotEmpty)
      .length;
  String _id() =>
      '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}-${_random.nextInt(0x7fffffff).toRadixString(36)}';

  Future<void> _persistMessages() => store.writeList(
    _messagesKey,
    messages.map((item) => item.toJson()).toList(),
  );
  Future<void> _persistVocabulary() => store.writeList(
    _vocabularyKey,
    vocabulary.map((item) => item.toJson()).toList(),
  );
  Future<void> _persistErrors() =>
      store.writeList(_errorsKey, errors.map((item) => item.toJson()).toList());
  Future<void> _persistStats() => store.writeMap(_statsKey, stats.toJson());

  Future<void> _persistAll() async {
    await Future.wait([
      _persistMessages(),
      _persistVocabulary(),
      _persistErrors(),
      _persistStats(),
    ]);
  }
}
