import 'package:flutter/material.dart';

import 'app_controller.dart';
import 'models.dart';
import 'screens.dart';

class EnglishTutorApp extends StatelessWidget {
  const EnglishTutorApp({required this.controller, super.key});

  final AppController controller;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'English Tutor',
    debugShowCheckedModeBanner: false,
    theme: _theme(Brightness.light),
    darkTheme: _theme(Brightness.dark),
    home: AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        if (!controller.initialized) {
          return const _LoadingScreen();
        }
        if (!controller.onboardingComplete) {
          return OnboardingScreen(controller: controller);
        }
        return AppShell(controller: controller);
      },
    ),
  );

  ThemeData _theme(Brightness brightness) {
    final colors = ColorScheme.fromSeed(
      seedColor: const Color(0xff176b5b),
      brightness: brightness,
      surface: brightness == Brightness.light
          ? const Color(0xfffbfcf8)
          : const Color(0xff101513),
    );
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colors,
      scaffoldBackgroundColor: colors.surface,
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: colors.outlineVariant.withValues(alpha: .7)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colors.surfaceContainerLow,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: colors.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: colors.primary, width: 2),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}

class _LoadingScreen extends StatelessWidget {
  const _LoadingScreen();

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: CircularProgressIndicator.adaptive()));
}

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({required this.controller, super.key});

  final AppController controller;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  LearningGoal _goal = LearningGoal.everyday;
  int _minutes = 70;
  bool _adult = false;
  bool _saving = false;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Padding(
                        padding: EdgeInsets.all(12),
                        child: Icon(Icons.forum_rounded, size: 30),
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                  Text(
                    'Превращайте знание\nв живой английский',
                    style: textTheme.displaySmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      height: 1.05,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Короткая попытка, понятная коррекция и повторение в новом контексте. Без преподавателя, давления и пустых streak.',
                    style: textTheme.titleMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 32),
                  Text(
                    'Для чего вам английский сейчас?',
                    style: textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: LearningGoal.values
                        .map(
                          (goal) => ChoiceChip(
                            selected: _goal == goal,
                            label: Text(goal.label),
                            avatar: Icon(_goalIcon(goal), size: 18),
                            onSelected: (_) => setState(() => _goal = goal),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 28),
                  Text(
                    'Комфортный ритм',
                    style: textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Можно изменить позже. Пропуск дня ничего не обнуляет.',
                    style: textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 12),
                  SegmentedButton<int>(
                    segments: const [
                      ButtonSegment(value: 35, label: Text('5 мин/день')),
                      ButtonSegment(value: 70, label: Text('10 мин/день')),
                      ButtonSegment(value: 140, label: Text('20 мин/день')),
                    ],
                    selected: {_minutes},
                    showSelectedIcon: false,
                    onSelectionChanged: (value) =>
                        setState(() => _minutes = value.first),
                  ),
                  const SizedBox(height: 24),
                  Card(
                    child: CheckboxListTile(
                      value: _adult,
                      onChanged: (value) =>
                          setState(() => _adult = value ?? false),
                      controlAffinity: ListTileControlAffinity.leading,
                      title: const Text('Мне исполнилось 18 лет'),
                      subtitle: const Text(
                        'MVP предназначен для взрослых. Это тренажёр, а не официальный экзамен CEFR.',
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    key: const ValueKey('start-learning'),
                    onPressed: !_adult || _saving
                        ? null
                        : () async {
                            setState(() => _saving = true);
                            await widget.controller.completeOnboarding(
                              selectedGoal: _goal,
                              minutes: _minutes,
                              confirmsAdult: _adult,
                            );
                            if (mounted) setState(() => _saving = false);
                          },
                    icon: _saving
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.arrow_forward_rounded),
                    label: const Text('Начать локально'),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'На старте данные остаются на этом устройстве. Перед включением облачного AI приложение отдельно объяснит, что и зачем отправляется.',
                    textAlign: TextAlign.center,
                    style: textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  IconData _goalIcon(LearningGoal goal) => switch (goal) {
    LearningGoal.everyday => Icons.chat_bubble_outline,
    LearningGoal.travel => Icons.flight_takeoff_rounded,
    LearningGoal.work => Icons.work_outline_rounded,
    LearningGoal.exam => Icons.school_outlined,
  };
}

class AppShell extends StatefulWidget {
  const AppShell({required this.controller, super.key});

  final AppController controller;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;

  static const _destinations = [
    (icon: Icons.home_outlined, selected: Icons.home_rounded, label: 'Сегодня'),
    (icon: Icons.forum_outlined, selected: Icons.forum_rounded, label: 'Tutor'),
    (
      icon: Icons.auto_stories_outlined,
      selected: Icons.auto_stories_rounded,
      label: 'Учиться',
    ),
    (
      icon: Icons.insights_outlined,
      selected: Icons.insights_rounded,
      label: 'Прогресс',
    ),
    (
      icon: Icons.tune_outlined,
      selected: Icons.tune_rounded,
      label: 'Настройки',
    ),
  ];

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final desktop = constraints.maxWidth >= 860;
      final body = IndexedStack(
        index: _index,
        children: [
          TodayScreen(controller: widget.controller, navigate: _navigate),
          TutorScreen(controller: widget.controller),
          LearnScreen(controller: widget.controller),
          ProgressScreen(controller: widget.controller),
          SettingsScreen(controller: widget.controller),
        ],
      );
      if (!desktop) {
        return Scaffold(
          body: SafeArea(child: body),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _index,
            onDestinationSelected: _navigate,
            destinations: _destinations
                .map(
                  (item) => NavigationDestination(
                    icon: Icon(item.icon),
                    selectedIcon: Icon(item.selected),
                    label: item.label,
                  ),
                )
                .toList(),
          ),
        );
      }
      return Scaffold(
        body: SafeArea(
          child: Row(
            children: [
              NavigationRail(
                extended: constraints.maxWidth >= 1180,
                selectedIndex: _index,
                onDestinationSelected: _navigate,
                labelType: constraints.maxWidth >= 1180
                    ? NavigationRailLabelType.none
                    : NavigationRailLabelType.all,
                leading: Padding(
                  padding: const EdgeInsets.only(top: 12, bottom: 24),
                  child: Icon(
                    Icons.forum_rounded,
                    size: 30,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                destinations: _destinations
                    .map(
                      (item) => NavigationRailDestination(
                        icon: Icon(item.icon),
                        selectedIcon: Icon(item.selected),
                        label: Text(item.label),
                      ),
                    )
                    .toList(),
              ),
              const VerticalDivider(width: 1),
              Expanded(child: body),
            ],
          ),
        ),
      );
    },
  );

  void _navigate(int index) => setState(() => _index = index);
}
