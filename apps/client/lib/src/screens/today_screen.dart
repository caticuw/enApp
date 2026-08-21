import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../models.dart';
import 'common.dart';

class TodayScreen extends StatelessWidget {
  const TodayScreen({
    required this.controller,
    required this.navigate,
    super.key,
  });

  final AppController controller;
  final ValueChanged<int> navigate;

  @override
  Widget build(BuildContext context) {
    final dailyMinutes = (controller.weeklyMinutes / 7).round();
    final weakSpots = controller.errors.where((item) => item.count >= 2);
    final weakSpot = weakSpots.isEmpty ? null : weakSpots.first;
    return PageList(
      storageKey: const PageStorageKey('today'),
      title: 'Сегодня',
      subtitle: '${controller.goal.label} · примерно $dailyMinutes минут',
      children: [
        Card(
          color: Theme.of(context).colorScheme.primaryContainer,
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final compact = constraints.maxWidth < 560;
                final copy = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Следующий маленький шаг',
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      controller.messages.any((item) => item.isUser)
                          ? 'Продолжить свою мысль'
                          : 'Сказать мысль и улучшить её',
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Сначала попытка, затем 2–4 важных исправления и новое предложение.',
                    ),
                  ],
                );
                final button = FilledButton.icon(
                  key: const ValueKey('continue-practice'),
                  onPressed: () => navigate(1),
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text('Продолжить'),
                );
                if (compact) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [copy, const SizedBox(height: 20), button],
                  );
                }
                return Row(
                  children: [
                    Expanded(child: copy),
                    const SizedBox(width: 24),
                    button,
                  ],
                );
              },
            ),
          ),
        ),
        const SectionTitle(
          'Быстрая практика',
          caption: 'Выберите одно наблюдаемое действие — написать, вспомнить или разобрать.',
        ),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _QuickAction(
              icon: Icons.edit_outlined,
              title: 'Написать 5 минут',
              subtitle: 'Writing Coach',
              onTap: () => navigate(2),
            ),
            _QuickAction(
              icon: Icons.style_outlined,
              title: 'Повторить ${controller.dueVocabularyCount}',
              subtitle: 'Сначала вспомнить',
              onTap: () => navigate(2),
            ),
            _QuickAction(
              icon: Icons.translate_rounded,
              title: 'Разобрать текст',
              subtitle: 'Reader и фразы',
              onTap: () => navigate(2),
            ),
          ],
        ),
        const SectionTitle('План на сегодня'),
        Card(
          child: Column(
            children: [
              _PlanTile(
                icon: Icons.psychology_alt_outlined,
                title: 'Активное воспроизведение',
                subtitle:
                    '${controller.dueVocabularyCount} фраз готовы к повторению',
                done: controller.dueVocabularyCount == 0,
              ),
              const Divider(height: 1),
              _PlanTile(
                icon: Icons.forum_outlined,
                title: 'Свой ответ',
                subtitle: 'Напишите хотя бы одну новую мысль',
                done: controller.stats.completedSessions > 0,
              ),
              const Divider(height: 1),
              _PlanTile(
                icon: Icons.replay_rounded,
                title: 'Возврат к слабому месту',
                subtitle: controller.targetedDrillCount == 0
                    ? 'Появится после повторяющейся ошибки'
                    : '${controller.targetedDrillCount} targeted drill',
                done: controller.targetedDrillCount == 0,
              ),
            ],
          ),
        ),
        if (weakSpot != null) ...[
          const SectionTitle(
            'Слабое место',
            caption: 'Ошибка возвращается в небольшом задании, а не в длинной лекции.',
          ),
          InfoBanner(
            icon: Icons.track_changes_rounded,
            title: weakSpot.key.replaceAll('_', ' '),
            message:
                'Встречалось ${weakSpot.count} раза. Создайте новое предложение, не копируя старый ответ.',
            tone: BannerTone.warning,
          ),
        ],
        const SectionTitle('Доказательства прогресса'),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            MetricCard(
              icon: Icons.check_circle_outline,
              value: '${controller.stats.completedSessions}',
              label: 'активных сессий',
            ),
            MetricCard(
              icon: Icons.auto_awesome_outlined,
              value: '${controller.activeVocabularyCount}',
              label: 'активных фраз',
            ),
            MetricCard(
              icon: Icons.notes_rounded,
              value: '${controller.stats.writtenWords}',
              label: 'своих слов',
            ),
          ],
        ),
      ],
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 280,
    child: Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: Theme.of(context)
                    .colorScheme
                    .secondaryContainer,
                child: Icon(icon),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded),
            ],
          ),
        ),
      ),
    ),
  );
}

class _PlanTile extends StatelessWidget {
  const _PlanTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.done,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool done;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
    leading: Icon(
      done ? Icons.check_circle_rounded : icon,
      color: done ? Theme.of(context).colorScheme.primary : null,
    ),
    title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
    subtitle: Text(subtitle),
  );
}
