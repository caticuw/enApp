import 'package:flutter/material.dart';

import '../app_controller.dart';
import 'common.dart';

class ProgressScreen extends StatelessWidget {
  const ProgressScreen({required this.controller, super.key});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final weeklyTargetWords = (controller.weeklyMinutes * 8).clamp(100, 4000);
    final outputProgress = (controller.stats.writtenWords / weeklyTargetWords)
        .clamp(0, 1)
        .toDouble();
    final repeated = controller.errors.where((item) => item.count >= 2).length;
    return PageList(
      storageKey: const PageStorageKey('progress'),
      title: 'Прогресс',
      subtitle: 'Evidence по активному использованию языка — без официального балла и давления streak.',
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            MetricCard(
              icon: Icons.forum_outlined,
              value: '${controller.stats.completedSessions}',
              label: 'активных сессий',
              detail: 'попытка, а не открытие экрана',
            ),
            MetricCard(
              icon: Icons.notes_rounded,
              value: '${controller.stats.writtenWords}',
              label: 'написанных слов',
              detail: 'самостоятельный output',
            ),
            MetricCard(
              icon: Icons.psychology_alt_outlined,
              value: '${controller.stats.reviewAttempts}',
              label: 'попыток вспомнить',
              detail: 'до показа ответа',
            ),
            MetricCard(
              icon: Icons.record_voice_over_outlined,
              value: '${controller.stats.speakingMinutes}',
              label: 'минут speaking',
              detail: 'voice ещё не подключён',
            ),
          ],
        ),
        const SectionTitle(
          'Недельная цель',
          caption:
              'Нагрузка помогает планировать, но не наказывает за пропуск.',
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Собственный английский',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                    Text(
                      '${controller.stats.writtenWords} / $weeklyTargetWords слов',
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                LinearProgressIndicator(
                  value: outputProgress,
                  minHeight: 10,
                  borderRadius: BorderRadius.circular(10),
                  semanticsLabel:
                      'Недельная цель выполнена на ${(outputProgress * 100).round()} процентов',
                ),
                const SizedBox(height: 10),
                Text(
                  'Цель: ${controller.weeklyMinutes} минут в неделю. Можно вернуться после паузы без закрытия накопленного долга.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
        const SectionTitle('Навыки и evidence'),
        Card(
          child: Column(
            children: [
              _EvidenceTile(
                icon: Icons.style_outlined,
                title: 'Активная лексика',
                value: '${controller.activeVocabularyCount}',
                caption: 'Фразы с повторными попытками',
              ),
              const Divider(height: 1),
              _EvidenceTile(
                icon: Icons.track_changes_rounded,
                title: 'Повторяющиеся ошибки',
                value: '$repeated',
                caption: repeated == 0
                    ? 'Собираем evidence из реальных ответов'
                    : 'Нужна проверка в новом контексте',
              ),
              const Divider(height: 1),
              _EvidenceTile(
                icon: Icons.schedule_rounded,
                title: 'Готово к повторению',
                value: '${controller.dueVocabularyCount}',
                caption: 'Очередь ограничивается доступным временем',
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        const InfoBanner(
          icon: Icons.info_outline_rounded,
          title: 'Не официальный CEFR assessment',
          message: 'Профиль появится только из разных типов задач и отсроченных попыток. Одна беседа не меняет уровень.',
          tone: BannerTone.info,
        ),
      ],
    );
  }
}

class _EvidenceTile extends StatelessWidget {
  const _EvidenceTile({
    required this.icon,
    required this.title,
    required this.value,
    required this.caption,
  });

  final IconData icon;
  final String title;
  final String value;
  final String caption;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
    leading: Icon(icon, color: Theme.of(context).colorScheme.primary),
    title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
    subtitle: Text(caption),
    trailing: Text(
      value,
      style: Theme.of(context).textTheme.headlineSmall
          ?.copyWith(fontWeight: FontWeight.w800),
    ),
  );
}
