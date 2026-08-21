import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../models.dart';
import 'common.dart';

class LearnScreen extends StatelessWidget {
  const LearnScreen({required this.controller, super.key});

  final AppController controller;

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 4,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1120),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Учиться',
                    style: Theme.of(context).textTheme.headlineMedium
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 10),
                  const TabBar(
                    isScrollable: true,
                    tabAlignment: TabAlignment.start,
                    tabs: [
                      Tab(icon: Icon(Icons.menu_book_outlined), text: 'Reader'),
                      Tab(icon: Icon(Icons.edit_note_rounded), text: 'Writing'),
                      Tab(icon: Icon(Icons.style_outlined), text: 'Словарь'),
                      Tab(
                        icon: Icon(Icons.track_changes_rounded),
                        text: 'Ошибки',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        Expanded(
          child: TabBarView(
            children: [
              _ReaderPanel(controller: controller),
              _WritingPanel(controller: controller),
              _VocabularyPanel(controller: controller),
              _ErrorsPanel(controller: controller),
            ],
          ),
        ),
      ],
    ),
  );
}

class _ReaderPanel extends StatefulWidget {
  const _ReaderPanel({required this.controller});

  final AppController controller;

  @override
  State<_ReaderPanel> createState() => _ReaderPanelState();
}

class _ReaderPanelState extends State<_ReaderPanel> {
  late final TextEditingController _text = TextEditingController(
    text: widget.controller.readerText,
  );
  List<String> _sentences = const [];

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PageList(
    storageKey: const PageStorageKey('reader'),
    title: 'Reader',
    subtitle: 'Вставьте реальный текст, разберите предложения и сохраните полезные фразы.',
    children: [
      const InfoBanner(
        icon: Icons.privacy_tip_outlined,
        title: 'Локальная обработка',
        message: 'В этом MVP текст не покидает устройство. Cloud-перевод и OCR включаются только после отдельного согласия.',
        tone: BannerTone.info,
      ),
      const SizedBox(height: 16),
      TextField(
        controller: _text,
        minLines: 7,
        maxLines: 18,
        maxLength: 12000,
        decoration: const InputDecoration(
          labelText: 'Английский текст',
          hintText: 'Paste an article, email, or a short paragraph…',
          alignLabelWithHint: true,
        ),
      ),
      const SizedBox(height: 12),
      Wrap(
        spacing: 10,
        runSpacing: 10,
        alignment: WrapAlignment.end,
        children: [
          OutlinedButton.icon(
            onPressed: () async {
              _text.clear();
              setState(() => _sentences = const []);
              await widget.controller.saveReaderText('');
            },
            icon: const Icon(Icons.clear_rounded),
            label: const Text('Очистить'),
          ),
          FilledButton.icon(
            key: const ValueKey('analyze-reader'),
            onPressed: _analyze,
            icon: const Icon(Icons.segment_rounded),
            label: const Text('Разобрать локально'),
          ),
        ],
      ),
      if (_sentences.isNotEmpty) ...[
        const SectionTitle(
          'По предложениям',
          caption: 'Нажмите на слово, чтобы сохранить его для будущего активного задания.',
        ),
        ..._sentences.indexed.map(
          (entry) => Card(
            child: ExpansionTile(
              leading: CircleAvatar(child: Text('${entry.$1 + 1}')),
              title: SelectableText(entry.$2),
              subtitle: const Text(
                'Перевод недоступен в локальном demo — исходный текст сохранён',
              ),
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: Wrap(
                    spacing: 7,
                    runSpacing: 7,
                    children: _words(entry.$2)
                        .map(
                          (word) => ActionChip(
                            label: Text(word),
                            onPressed: () => _showWord(word, entry.$2),
                          ),
                        )
                        .toList(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    ],
  );

  Future<void> _analyze() async {
    final value = _text.text.trim();
    if (value.isEmpty) return;
    await widget.controller.saveReaderText(value);
    setState(() {
      _sentences = value
          .split(RegExp(r'(?<=[.!?])\s+|\n+'))
          .map((item) => item.trim())
          .where((item) => item.isNotEmpty)
          .take(40)
          .toList();
    });
  }

  List<String> _words(String sentence) =>
      RegExp("[A-Za-z]+(?:['’-][A-Za-z]+)?")
          .allMatches(sentence)
          .map((match) => match.group(0)!)
          .toSet()
          .take(30)
          .toList();

  void _showWord(String word, String sentence) {
    const meanings = {
      'figure': 'выяснить (в сочетании figure out)',
      'rather': 'скорее; предпочёл бы',
      'turns': 'оказывается (в it turns out)',
    };
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              word,
              style: Theme.of(context).textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(
              meanings[word.toLowerCase()] ?? 'Перевод нужно проверить после подключения выбранного provider.',
            ),
            const SizedBox(height: 8),
            Text(
              sentence,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: () async {
                final saved = await widget.controller.savePhrase(
                  word,
                  meaning: meanings[word.toLowerCase()] ?? 'Уточнить значение',
                  context: sentence,
                );
                if (context.mounted) {
                  Navigator.pop(context);
                }
                if (mounted) {
                  ScaffoldMessenger.of(this.context).showSnackBar(
                    SnackBar(
                      content: Text(
                        saved
                            ? 'Сохранено для активного повторения'
                            : 'Уже в словаре',
                      ),
                    ),
                  );
                }
              },
              icon: const Icon(Icons.bookmark_add_outlined),
              label: const Text('Сохранить фразу'),
            ),
          ],
        ),
      ),
    );
  }
}

class _WritingPanel extends StatefulWidget {
  const _WritingPanel({required this.controller});

  final AppController controller;

  @override
  State<_WritingPanel> createState() => _WritingPanelState();
}

class _WritingPanelState extends State<_WritingPanel> {
  late final TextEditingController _text = TextEditingController(
    text: widget.controller.writingDraft,
  );
  String _level = 'natural';

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final feedback = widget.controller.writingFeedback;
    return PageList(
      storageKey: const PageStorageKey('writing'),
      title: 'Writing Coach',
      subtitle: 'Оригинал сохраняется. Язык, естественность и смысл показываются отдельно.',
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const Text('Стиль:', style: TextStyle(fontWeight: FontWeight.w700)),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'simple', label: Text('Просто')),
                ButtonSegment(value: 'natural', label: Text('Естественно')),
                ButtonSegment(value: 'academic', label: Text('Формально')),
              ],
              selected: {_level},
              showSelectedIcon: false,
              onSelectionChanged: (value) =>
                  setState(() => _level = value.first),
            ),
          ],
        ),
        const SizedBox(height: 16),
        TextField(
          key: const ValueKey('writing-input'),
          controller: _text,
          minLines: 8,
          maxLines: 20,
          maxLength: 12000,
          decoration: const InputDecoration(
            labelText: 'Ваш текст',
            hintText: 'I am agree with this idea because…',
            alignLabelWithHint: true,
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          alignment: WrapAlignment.end,
          children: [
            OutlinedButton.icon(
              onPressed: () => widget.controller.saveWritingDraft(_text.text),
              icon: const Icon(Icons.save_outlined),
              label: const Text('Сохранить локально'),
            ),
            FilledButton.icon(
              key: const ValueKey('analyze-writing'),
              onPressed: widget.controller.isTutorBusy
                  ? null
                  : () => widget.controller.analyzeWriting(_text.text),
              icon: widget.controller.isTutorBusy
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.auto_fix_high_rounded),
              label: const Text('Проверить'),
            ),
          ],
        ),
        if (widget.controller.tutorError != null) ...[
          const SizedBox(height: 16),
          InfoBanner(
            icon: Icons.cloud_off_outlined,
            title: 'Черновик сохранён',
            message: widget.controller.tutorError!,
            tone: BannerTone.warning,
          ),
        ],
        if (feedback != null) ...[
          const SectionTitle('Сравнение версий'),
          LayoutBuilder(
            builder: (context, constraints) {
              final cards = [
                _VersionCard(label: 'Original', text: _text.text.trim()),
                _VersionCard(label: 'Corrected', text: feedback.naturalVersion),
                _VersionCard(
                  label: _level == 'academic' ? 'Formal draft' : 'Natural',
                  text: feedback.naturalVersion,
                ),
              ];
              if (constraints.maxWidth < 800) {
                return Column(
                  children: cards
                      .map(
                        (card) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: card,
                        ),
                      )
                      .toList(),
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: cards
                    .map(
                      (card) => Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(right: 10),
                          child: card,
                        ),
                      ),
                    )
                    .toList(),
              );
            },
          ),
          if (feedback.corrections.isNotEmpty) ...[
            const SectionTitle('Почему'),
            ...feedback.corrections.map(
              (item) => Card(
                child: ListTile(
                  leading: const Icon(Icons.edit_rounded),
                  title: Text('${item.original} → ${item.replacement}'),
                  subtitle: Text(item.explanation),
                ),
              ),
            ),
          ],
        ],
      ],
    );
  }
}

class _VersionCard extends StatelessWidget {
  const _VersionCard({required this.label, required this.text});

  final String label;
  final String text;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.labelLarge
                ?.copyWith(color: Theme.of(context).colorScheme.primary),
          ),
          const SizedBox(height: 10),
          SelectableText(text.isEmpty ? '—' : text),
        ],
      ),
    ),
  );
}

class _VocabularyPanel extends StatefulWidget {
  const _VocabularyPanel({required this.controller});

  final AppController controller;

  @override
  State<_VocabularyPanel> createState() => _VocabularyPanelState();
}

class _VocabularyPanelState extends State<_VocabularyPanel> {
  bool _revealed = false;
  String? _visibleId;

  @override
  Widget build(BuildContext context) {
    final item = widget.controller.reviewItem;
    if (_visibleId != item?.id) {
      _visibleId = item?.id;
      _revealed = false;
    }
    return PageList(
      storageKey: const PageStorageKey('vocabulary'),
      title: 'Словарь',
      subtitle:
          '${widget.controller.dueVocabularyCount} готовы сейчас · ${widget.controller.activeVocabularyCount} активных',
      actions: [
        IconButton.filledTonal(
          tooltip: 'Добавить фразу',
          onPressed: _addPhrase,
          icon: const Icon(Icons.add_rounded),
        ),
      ],
      children: [
        const InfoBanner(
          icon: Icons.psychology_alt_outlined,
          title: 'Сначала вспомните',
          message: 'Ответ скрыт до попытки. Оценка задаёт понятный срок следующего повторения.',
          tone: BannerTone.info,
        ),
        const SizedBox(height: 18),
        if (item == null)
          const EmptyCard(
            icon: Icons.check_circle_outline,
            title: 'Очередь пуста',
            message: 'Сохраните полезную фразу из Tutor или Reader.',
          )
        else
          Semantics(
            label: 'Карточка активного воспроизведения',
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  children: [
                    Text(
                      'Скажите по-английски',
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    const SizedBox(height: 18),
                    Text(
                      item.meaning,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 24),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 180),
                      child: !_revealed
                          ? FilledButton.tonalIcon(
                              key: const ValueKey('reveal-vocabulary'),
                              onPressed: () => setState(() => _revealed = true),
                              icon: const Icon(Icons.visibility_outlined),
                              label: const Text('Показать после попытки'),
                            )
                          : Column(
                              key: const ValueKey('vocabulary-answer'),
                              children: [
                                Text(
                                  item.phrase,
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineMedium
                                      ?.copyWith(
                                        fontWeight: FontWeight.w800,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .primary,
                                      ),
                                ),
                                const SizedBox(height: 8),
                                Text(item.context, textAlign: TextAlign.center),
                              ],
                            ),
                    ),
                    if (_revealed) ...[
                      const SizedBox(height: 28),
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 8,
                        runSpacing: 8,
                        children: ReviewRating.values
                            .map(
                              (rating) => OutlinedButton(
                                onPressed: () async {
                                  await widget.controller.gradeVocabulary(
                                    item,
                                    rating,
                                  );
                                  if (mounted) {
                                    setState(() => _revealed = false);
                                  }
                                },
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(rating.label),
                                    Text(
                                      rating.forecast,
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelSmall,
                                    ),
                                  ],
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        const SectionTitle('Все фразы'),
        ...widget.controller.vocabulary.map(
          (entry) => Card(
            child: ListTile(
              leading: CircularProgressIndicator(
                value: entry.mastery,
                strokeWidth: 4,
                semanticsLabel:
                    'Освоение ${(entry.mastery * 100).round()} процентов',
              ),
              title: Text(
                entry.phrase,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(entry.meaning),
              trailing: IconButton(
                tooltip: entry.suspended
                    ? 'Вернуть в повторение'
                    : 'Приостановить',
                onPressed: () => widget.controller.setPhraseSuspended(
                  entry,
                  !entry.suspended,
                ),
                icon: Icon(
                  entry.suspended
                      ? Icons.play_arrow_rounded
                      : Icons.pause_rounded,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _addPhrase() {
    final phrase = TextEditingController();
    final meaning = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Новая фраза'),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: phrase,
                autofocus: true,
                decoration: const InputDecoration(labelText: 'Фраза'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: meaning,
                decoration: const InputDecoration(labelText: 'Значение'),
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
            onPressed: () async {
              await widget.controller.savePhrase(
                phrase.text,
                meaning: meaning.text.trim().isEmpty
                    ? 'Уточнить значение'
                    : meaning.text.trim(),
                context: 'Добавлено вручную',
              );
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
  }
}

class _ErrorsPanel extends StatelessWidget {
  const _ErrorsPanel({required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) => PageList(
    storageKey: const PageStorageKey('errors'),
    title: 'Память ошибок',
    subtitle: 'Повторяющиеся паттерны возвращаются в коротких заданиях и могут стать освоенными.',
    children: [
      if (controller.errors.isEmpty)
        const EmptyCard(
          icon: Icons.track_changes_rounded,
          title: 'Пока нет повторяющихся ошибок',
          message: 'Напишите несколько ответов в Tutor или Writing Coach. Исправляется только то, что действительно важно.',
        )
      else
        ...controller.errors.map(
          (error) => Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          error.key.replaceAll('_', ' '),
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                      Chip(label: Text('${error.count}×')),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    error.example,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 12),
                  LinearProgressIndicator(
                    value: error.mastery,
                    semanticsLabel:
                        'Освоение ${(error.mastery * 100).round()} процентов',
                  ),
                  if (error.count >= 2) ...[
                    const SizedBox(height: 14),
                    const InfoBanner(
                      icon: Icons.bolt_rounded,
                      title: 'Targeted drill готов',
                      message: 'Сформулируйте новую мысль с этой конструкцией в Tutor.',
                      tone: BannerTone.warning,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
    ],
  );
}
