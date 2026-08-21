import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../models.dart';
import 'common.dart';

class TutorScreen extends StatefulWidget {
  const TutorScreen({required this.controller, super.key});

  final AppController controller;

  @override
  State<TutorScreen> createState() => _TutorScreenState();
}

class _TutorScreenState extends State<TutorScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  TutorMode _mode = TutorMode.practice;

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final horizontalPadding = constraints.maxWidth < 600 ? 14.0 : 28.0;
      return Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              horizontalPadding,
              20,
              horizontalPadding,
              10,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 980),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Tutor',
                            style: Theme.of(context).textTheme.headlineMedium
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                        ),
                        Chip(
                          avatar: const Icon(Icons.shield_outlined, size: 17),
                          label: Text(widget.controller.providerLabel),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: SegmentedButton<TutorMode>(
                        segments: TutorMode.values
                            .map(
                              (mode) => ButtonSegment(
                                value: mode,
                                label: Text(mode.label),
                              ),
                            )
                            .toList(),
                        selected: {_mode},
                        showSelectedIcon: false,
                        onSelectionChanged: (value) =>
                            setState(() => _mode = value.first),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 980),
                child: ListView.builder(
                  key: const PageStorageKey('tutor-messages'),
                  controller: _scroll,
                  padding: EdgeInsets.fromLTRB(
                    horizontalPadding,
                    10,
                    horizontalPadding,
                    24,
                  ),
                  itemCount:
                      widget.controller.messages.length +
                      (widget.controller.isTutorBusy ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index == widget.controller.messages.length) {
                      return const _ThinkingBubble();
                    }
                    final message = widget.controller.messages[index];
                    return _MessageBubble(
                      message: message,
                      onSavePhrase: (phrase) async {
                        final saved = await widget.controller.savePhrase(
                          phrase,
                          context: 'Предложено Tutor',
                        );
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                saved
                                    ? 'Фраза сохранена для повторения'
                                    : 'Фраза уже в словаре',
                              ),
                            ),
                          );
                        }
                      },
                    );
                  },
                ),
              ),
            ),
          ),
          if (widget.controller.tutorError != null)
            Padding(
              padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 980),
                child: InfoBanner(
                  icon: Icons.cloud_off_outlined,
                  title: 'Текст не потерян',
                  message: widget.controller.tutorError!,
                  tone: BannerTone.warning,
                ),
              ),
            ),
          Material(
            color: Theme.of(context).colorScheme.surface,
            elevation: 4,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  horizontalPadding,
                  12,
                  horizontalPadding,
                  14,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 980),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        IconButton.filledTonal(
                          tooltip: 'Голосовая практика',
                          onPressed: _showVoicePrivacy,
                          icon: const Icon(Icons.mic_none_rounded),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            key: const ValueKey('tutor-input'),
                            controller: _input,
                            minLines: 1,
                            maxLines: 5,
                            maxLength: 4000,
                            textInputAction: TextInputAction.newline,
                            decoration: const InputDecoration(
                              hintText: 'Напишите мысль по-английски…',
                              counterText: '',
                            ),
                            onSubmitted: (_) {},
                          ),
                        ),
                        const SizedBox(width: 10),
                        IconButton.filled(
                          key: const ValueKey('send-tutor-message'),
                          tooltip: 'Отправить',
                          onPressed: widget.controller.isTutorBusy
                              ? null
                              : _submit,
                          icon: const Icon(Icons.arrow_upward_rounded),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    },
  );

  Future<void> _submit() async {
    final text = _input.text;
    if (text.trim().isEmpty) return;
    _input.clear();
    await widget.controller.submitTutor(text, _mode);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _showVoicePrivacy() => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (context) => Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Icon(Icons.mic_none_rounded, size: 38),
          const SizedBox(height: 14),
          Text(
            'Голос пока не включён',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          const Text(
            'Для безопасного запуска нужно выбрать speech-провайдера и срок хранения. По умолчанию будущая запись будет временной и удалится после transcript. Текстовая практика доступна без микрофона.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Понятно'),
          ),
        ],
      ),
    ),
  );
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.message, required this.onSavePhrase});

  final ChatMessage message;
  final ValueChanged<String> onSavePhrase;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Align(
      alignment: message.isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 720),
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: message.isUser
              ? colors.primaryContainer
              : colors.surfaceContainerLow,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(20),
            topRight: const Radius.circular(20),
            bottomLeft: Radius.circular(message.isUser ? 20 : 6),
            bottomRight: Radius.circular(message.isUser ? 6 : 20),
          ),
          border: Border.all(
            color: colors.outlineVariant.withValues(alpha: .6),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(message.text),
            if (message.feedback case final feedback?) ...[
              if (feedback.corrections.isNotEmpty) ...[
                const SizedBox(height: 14),
                Text(
                  'Главные исправления',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                const SizedBox(height: 8),
                ...feedback.corrections.map(
                  (correction) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: colors.surface,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${correction.original} → ${correction.replacement}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(correction.explanation),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
              if (feedback.naturalVersion.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  'Естественнее',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                const SizedBox(height: 4),
                SelectableText(
                  feedback.naturalVersion,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
              if (feedback.newPhrases.isNotEmpty) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: feedback.newPhrases
                      .map(
                        (phrase) => ActionChip(
                          avatar: const Icon(
                            Icons.bookmark_add_outlined,
                            size: 18,
                          ),
                          label: Text(phrase),
                          onPressed: () => onSavePhrase(phrase),
                        ),
                      )
                      .toList(),
                ),
              ],
              if (feedback.nextTask.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  feedback.nextTask,
                  style: TextStyle(
                    color: colors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
              if (feedback.safetyFlags.contains('demo_provider')) ...[
                const SizedBox(height: 12),
                const Row(
                  children: [
                    Icon(Icons.science_outlined, size: 16),
                    SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Demo-ответ: проверьте формулировку перед использованием.',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _ThinkingBubble extends StatelessWidget {
  const _ThinkingBubble();

  @override
  Widget build(BuildContext context) => const Align(
    alignment: Alignment.centerLeft,
    child: Padding(
      padding: EdgeInsets.all(16),
      child: SizedBox.square(
        dimension: 22,
        child: CircularProgressIndicator(strokeWidth: 2),
      ),
    ),
  );
}
