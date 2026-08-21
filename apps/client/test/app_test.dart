import 'package:en_app/src/app.dart';
import 'package:en_app/src/app_controller.dart';
import 'package:en_app/src/storage.dart';
import 'package:en_app/src/tutor_gateway.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<AppController> controllerWith(Map<String, Object> values) async {
  SharedPreferences.setMockInitialValues(values);
  final controller = AppController(
    store: await SharedPreferencesLocalStore.create(),
    tutorGateway: DemoTutorGateway(),
  );
  await controller.initialize();
  return controller;
}

void main() {
  testWidgets('onboarding requires adult confirmation and opens local home', (
    tester,
  ) async {
    final controller = await controllerWith({});
    await tester.pumpWidget(EnglishTutorApp(controller: controller));

    expect(find.text('Превращайте знание\nв живой английский'), findsOneWidget);
    final start = find.byKey(const ValueKey('start-learning'));
    expect(tester.widget<FilledButton>(start).onPressed, isNull);

    final adultCheckbox = find.byType(CheckboxListTile);
    await tester.ensureVisible(adultCheckbox);
    await tester.tap(adultCheckbox);
    await tester.pump();
    await tester.ensureVisible(start);
    await tester.tap(start);
    await tester.pumpAndSettle();

    expect(controller.onboardingComplete, isTrue);
    expect(find.byKey(const ValueKey('continue-practice')), findsOneWidget);
  });

  testWidgets('tutor keeps the attempt and shows structured correction', (
    tester,
  ) async {
    final controller = await controllerWith({
      'onboardingComplete': true,
      'adultConfirmed': true,
      'goal': 'everyday',
      'weeklyMinutes': 70,
    });
    await tester.pumpWidget(EnglishTutorApp(controller: controller));
    await tester.tap(find.text('Tutor'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('tutor-input')),
      'I am agree with this idea.',
    );
    await tester.tap(find.byKey(const ValueKey('send-tutor-message')));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    expect(controller.messages.any((message) => message.text == 'I am agree with this idea.'), isTrue);
    expect(controller.messages.any((message) => message.feedback?.corrections.first.replacement == 'I agree'), isTrue);
    expect(controller.stats.completedSessions, 1);
  });

  testWidgets('vocabulary answer is gated behind an explicit attempt', (
    tester,
  ) async {
    final controller = await controllerWith({
      'onboardingComplete': true,
      'adultConfirmed': true,
      'goal': 'travel',
      'weeklyMinutes': 70,
    });
    await tester.pumpWidget(EnglishTutorApp(controller: controller));
    await tester.tap(find.text('Учиться'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Словарь'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('vocabulary-answer')), findsNothing);
    final reveal = find.byKey(const ValueKey('reveal-vocabulary'));
    await tester.ensureVisible(reveal);
    await tester.tap(reveal);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('vocabulary-answer')), findsOneWidget);
  });
}
