import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_controller.dart';
import '../models.dart';
import 'common.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({required this.controller, super.key});

  final AppController controller;

  @override
  Widget build(BuildContext context) => PageList(
    storageKey: const PageStorageKey('settings'),
    title: 'Настройки',
    subtitle: 'Цель, режим AI и полный контроль над локальными данными.',
    children: [
      const SectionTitle('Профиль обучения'),
      Card(
        child: Column(
          children: [
            ListTile(
              leading: const Icon(Icons.flag_outlined),
              title: const Text('Цель'),
              subtitle: Text(controller.goal.label),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.schedule_outlined),
              title: const Text('Недельная нагрузка'),
              subtitle: Text(
                '${controller.weeklyMinutes} минут · без наказания за пропуск',
              ),
            ),
            const Divider(height: 1),
            const ListTile(
              leading: Icon(Icons.verified_user_outlined),
              title: Text('Возрастная стратегия'),
              subtitle: Text('MVP 18+'),
            ),
          ],
        ),
      ),
      const SectionTitle('AI и передача данных'),
      Card(
        child: Column(
          children: [
            SwitchListTile(
              value: controller.cloudSharingEnabled,
              onChanged: null,
              secondary: const Icon(Icons.cloud_off_outlined),
              title: const Text('Cloud AI выключен'),
              subtitle: const Text(
                'Поставщик, регион и retention ещё не утверждены. Работает локальный demo.',
              ),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.shield_outlined),
              title: const Text('Текущий provider'),
              subtitle: Text(controller.providerLabel),
            ),
            const Divider(height: 1),
            const ListTile(
              leading: Icon(Icons.mic_none_rounded),
              title: Text('Аудио'),
              subtitle: Text('Не записывается и не хранится в этом MVP'),
            ),
          ],
        ),
      ),
      const SizedBox(height: 16),
      const InfoBanner(
        icon: Icons.privacy_tip_outlined,
        title: 'Privacy by design',
        message: 'Перед будущей отправкой текста или голоса будут показаны цель, provider, срок хранения и локальная альтернатива.',
        tone: BannerTone.info,
      ),
      const SectionTitle('Ваши данные'),
      Card(
        child: Column(
          children: [
            ListTile(
              leading: const Icon(Icons.download_outlined),
              title: const Text('Экспортировать'),
              subtitle: const Text('JSON без raw audio'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => _showExport(context),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.chat_bubble_outline_rounded),
              title: const Text('Удалить историю Tutor'),
              subtitle: const Text('Локальный контекст текущей беседы'),
              trailing: const Icon(Icons.delete_outline_rounded),
              onTap: () => _confirmAction(
                context,
                title: 'Удалить историю?',
                message: 'Сообщения исчезнут с этого устройства. Словарь и ошибки останутся.',
                actionLabel: 'Удалить историю',
                action: controller.clearConversation,
              ),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.drafts_outlined),
              title: const Text('Удалить черновики'),
              subtitle: const Text('Reader и Writing'),
              trailing: const Icon(Icons.delete_outline_rounded),
              onTap: () => _confirmAction(
                context,
                title: 'Удалить черновики?',
                message: 'Тексты Reader и Writing будут удалены локально.',
                actionLabel: 'Удалить',
                action: controller.clearDrafts,
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          foregroundColor: Theme.of(context).colorScheme.error,
          minimumSize: const Size.fromHeight(52),
        ),
        onPressed: () => _confirmDeleteAll(context),
        icon: const Icon(Icons.delete_forever_outlined),
        label: const Text('Удалить все локальные данные'),
      ),
      const SectionTitle('О продукте'),
      const InfoBanner(
        icon: Icons.school_outlined,
        title: 'Образовательный тренажёр',
        message: 'Обратная связь AI может ошибаться. Приложение не выдаёт официальный CEFR-сертификат, экзаменационный балл или терапевтический совет.',
      ),
      const SizedBox(height: 12),
      Text(
        'English Tutor · development MVP 0.1.0',
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodySmall,
      ),
    ],
  );

  void _showExport(BuildContext context) {
    final data = controller.exportJson();
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Локальный экспорт'),
        content: SizedBox(
          width: 680,
          height: 420,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const InfoBanner(
                icon: Icons.warning_amber_rounded,
                title: 'Экспорт содержит ваши тексты',
                message: 'Копируйте его только в доверенное место. Clipboard может быть доступен другим приложениям.',
                tone: BannerTone.warning,
              ),
              const SizedBox(height: 12),
              Expanded(
                child: SingleChildScrollView(
                  child: SelectableText(
                    data,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Закрыть'),
          ),
          FilledButton.icon(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: data));
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Экспорт скопирован по вашему действию'),
                  ),
                );
              }
            },
            icon: const Icon(Icons.copy_rounded),
            label: const Text('Копировать JSON'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmAction(
    BuildContext context, {
    required String title,
    required String message,
    required String actionLabel,
    required Future<void> Function() action,
  }) async {
    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(actionLabel),
          ),
        ],
      ),
    );
    if (accepted == true) await action();
  }

  void _confirmDeleteAll(BuildContext context) {
    final input = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Удалить всё на устройстве?'),
          content: SizedBox(
            width: 460,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Будут удалены история, словарь, ошибки, прогресс и черновики. Действие нельзя отменить.',
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: input,
                  autofocus: true,
                  decoration: const InputDecoration(
                    labelText: 'Введите УДАЛИТЬ',
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Отмена'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.error,
              ),
              onPressed: input.text == 'УДАЛИТЬ'
                  ? () async {
                      await controller.deleteAllLocalData();
                      if (context.mounted) Navigator.pop(context);
                    }
                  : null,
              child: const Text('Удалить данные'),
            ),
          ],
        ),
      ),
    );
  }
}
