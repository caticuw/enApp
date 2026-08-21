import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'models.dart';

abstract interface class TutorGateway {
  String get label;
  Future<TutorFeedback> analyze({
    required String text,
    required TutorMode mode,
    List<ChatMessage> recentContext = const [],
  });
}

class DemoTutorGateway implements TutorGateway {
  @override
  String get label => 'Локальный demo-режим';

  @override
  Future<TutorFeedback> analyze({
    required String text,
    required TutorMode mode,
    List<ChatMessage> recentContext = const [],
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 350));
    var natural = text.trim();
    final corrections = <Correction>[];
    final errorTags = <String>[];

    void rule(
      String original,
      String replacement,
      String type,
      String explanation,
      String tag,
    ) {
      final index = natural.toLowerCase().indexOf(original.toLowerCase());
      if (index < 0 || corrections.length == 4) return;
      corrections.add(
        Correction(
          type: type,
          original: original,
          replacement: replacement,
          explanation: explanation,
        ),
      );
      errorTags.add(tag);
      natural = natural.replaceRange(
        index,
        index + original.length,
        replacement,
      );
    }

    rule(
      'I am agree',
      'I agree',
      'grammar',
      'После agree глагол be не нужен.',
      'agree_without_be',
    );
    rule(
      'I have went',
      'I have gone',
      'grammar',
      'После have нужна третья форма глагола: gone.',
      'present_perfect_participle',
    );
    rule(
      'He go',
      'He goes',
      'grammar',
      'В Present Simple после he/she/it добавляется -s.',
      'third_person_s',
    );
    rule(
      'depend from',
      'depend on',
      'lexical',
      'В английском используется сочетание depend on.',
      'depend_on',
    );

    final noIssues = corrections.isEmpty;
    return TutorFeedback(
      answer: noIssues
          ? 'Мысль понятна. Теперь выразите её ещё раз с одной дополнительной деталью.'
          : 'Хорошая попытка. Исправим самые важные места и сразу используем конструкцию снова.',
      corrections: corrections,
      naturalVersion: natural,
      newPhrases: mode == TutorMode.explain
          ? const ['a useful way to put it']
          : const [],
      errorTags: errorTags,
      nextTask: 'Напишите одно новое предложение на ту же тему с исправленной конструкцией.',
      difficultyDelta: noIssues ? 1 : 0,
      safetyFlags: const ['demo_provider'],
    );
  }
}

class ApiTutorGateway implements TutorGateway {
  ApiTutorGateway({
    required this.baseUri,
    required this.accessToken,
    http.Client? client,
  }) : _client = client ?? http.Client() {
    if (baseUri.scheme != 'https' &&
        baseUri.host != 'localhost' &&
        baseUri.host != '127.0.0.1') {
      throw ArgumentError('Tutor API must use HTTPS outside localhost');
    }
  }

  final Uri baseUri;
  final Future<String?> Function() accessToken;
  final http.Client _client;

  @override
  String get label => 'Защищённый cloud AI';

  @override
  Future<TutorFeedback> analyze({
    required String text,
    required TutorMode mode,
    List<ChatMessage> recentContext = const [],
  }) async {
    final token = await accessToken();
    if (token == null) throw StateError('Для cloud AI требуется вход');
    final response = await _client
        .post(
          baseUri.resolve('/v1/tutor/turn'),
          headers: {
            'authorization': 'Bearer $token',
            'content-type': 'application/json',
          },
          body: jsonEncode({
            'text': text,
            'mode': mode.apiValue,
            'locale': 'ru',
            'recentContext': recentContext
                .takeLast(6)
                .map(
                  (message) => {
                    'role': message.isUser ? 'user' : 'assistant',
                    'text': message.text.length > 1500
                        ? message.text.substring(0, 1500)
                        : message.text,
                  },
                )
                .toList(),
          }),
        )
        .timeout(const Duration(seconds: 18));
    if (response.statusCode != 200 || response.bodyBytes.length > 131072) {
      throw StateError('Tutor temporarily unavailable');
    }
    final decoded = (jsonDecode(
      utf8.decode(response.bodyBytes),
    ) as Map<Object?, Object?>).cast<String, Object?>();
    return TutorFeedback.fromJson(decoded);
  }
}

extension<T> on Iterable<T> {
  Iterable<T> takeLast(int count) {
    final list = toList();
    return list.skip(list.length > count ? list.length - count : 0);
  }
}
