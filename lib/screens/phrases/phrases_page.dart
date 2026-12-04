import 'dart:math';

import 'package:flutter/material.dart';

import '../../models/achievement.dart';
import '../../models/challenge.dart';
import '../../models/phrase.dart';
import '../../services/phrase_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/achievement_card.dart';
import '../../widgets/card_share_page.dart';
import '../../widgets/exploration_hero.dart';
import '../../widgets/filter_chip_group.dart';
import '../../widgets/progress_card.dart';
import '../../widgets/saved_challenge_button.dart';
import 'phrase_share_card.dart';

/// Learn a Phrase: everyday phrases in 14 Indian languages, the same phrase
/// side by side in all of them, and quick flashcard practice.
class PhrasesPage extends StatefulWidget {
  final Challenge challenge;
  final Random? random;
  const PhrasesPage({super.key, required this.challenge, this.random});

  @override
  State<PhrasesPage> createState() => _PhrasesPageState();
}

class _PhrasesPageState extends State<PhrasesPage> {
  static const sections = ['Languages', 'One phrase, every language'];
  PhraseBook? book;
  Set<String> learned = {};
  String section = 'Languages';
  String key = 'hello';

  @override
  void initState() {
    super.initState();
    PhraseService.changes.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    PhraseService.changes.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final b = await PhraseService.book();
    final l = await PhraseService.learnedIds();
    if (!mounted) return;
    setState(() {
      book = b;
      learned = l;
    });
  }

  void _practice(List<Phrase> phrases) => Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => PracticePage(phrases: phrases, random: widget.random),
    ),
  );

  void _share(PhraseBook b) => Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) {
        final mine = PhraseLog(b, learned);
        return CardSharePage(
          title: 'Share my languages',
          fileName: 'my-languages.png',
          shareText: mine.shareText(),
          emptyLabel: learned.isEmpty ? 'Learn a phrase to share' : null,
          card: (format, branding) =>
              PhraseLogCard(log: mine, format: format, branding: branding),
        );
      },
    ),
  );

  @override
  Widget build(BuildContext context) {
    final b = book;
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 48,
        actions: [
          if (b != null)
            IconButton(
              key: const ValueKey('phrases-share'),
              tooltip: 'Share my languages',
              icon: const Icon(Icons.ios_share),
              onPressed: () => _share(b),
            ),
          SavedChallengeButton(challengeId: widget.challenge.id),
        ],
      ),
      body: b == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
              children: [
                ExplorationHero(
                  title: widget.challenge.name,
                  accent: AppColors.categoryAccent(widget.challenge.categoryId),
                  icon: Icons.translate,
                  subtitle: widget.challenge.description,
                ),
                ProgressCard(
                  prominent: true,
                  title: 'Your phrase book',
                  summary: learned.isEmpty
                      ? 'Learn your first phrase to start'
                      : '${learned.length} ${learned.length == 1 ? 'phrase' : 'phrases'}'
                            ' in ${b.started(learned).length} '
                            '${b.started(learned).length == 1 ? 'language' : 'languages'}',
                  progress: learned.length / b.phrases.length,
                ),
                if (Achievement.latestFor(widget.challenge.id, learned.length)
                    case final latest?) ...[
                  const SizedBox(height: 12),
                  AchievementCard(achievement: latest),
                ],
                const SizedBox(height: 12),
                FilledButton.icon(
                  key: const ValueKey('phrases-practice'),
                  onPressed: () => _practice(b.phrases),
                  icon: const Icon(Icons.style_outlined),
                  label: const Text('Practise with flashcards'),
                ),
                const SizedBox(height: 14),
                FilterChipGroup(
                  options: sections,
                  selected: section,
                  onChanged: (v) => setState(() => section = v),
                ),
                if (section == 'Languages')
                  for (final l in b.languages) _languageCard(l)
                else ...[
                  FilterChipGroup(
                    options: [for (final (_, english) in b.keys) english],
                    selected: b.keys.firstWhere((k) => k.$1 == key).$2,
                    onChanged: (v) => setState(
                      () => key = b.keys.firstWhere((k) => k.$2 == v).$1,
                    ),
                  ),
                  for (final p in b.sayingAll(key))
                    PhraseTile(
                      phrase: p,
                      learned: learned.contains(p.id),
                      showLanguage: true,
                    ),
                ],
              ],
            ),
    );
  }

  Widget _languageCard(PhraseLanguage l) {
    final done = l.phrases.where((p) => learned.contains(p.id)).length;
    return Card(
      key: ValueKey('language-${l.id}'),
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Container(
          width: 46,
          height: 46,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: .1),
            borderRadius: BorderRadius.circular(14),
          ),
          child: FittedBox(
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Text(
                l.ownName,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                ),
              ),
            ),
          ),
        ),
        title: Text(
          l.name,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        subtitle: Text(
          done == 0
              ? '${l.phrases.length} phrases · ${l.script} script'
              : '$done of ${l.phrases.length} learned',
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) =>
                LanguagePage(languageId: l.id, random: widget.random),
          ),
        ),
      ),
    );
  }
}

/// One phrase, big in its own script, with how to say it.
class PhraseTile extends StatelessWidget {
  final Phrase phrase;
  final bool learned;
  final bool showLanguage;
  const PhraseTile({
    super.key,
    required this.phrase,
    required this.learned,
    this.showLanguage = false,
  });

  @override
  Widget build(BuildContext context) => Card(
    key: ValueKey('phrase-${phrase.id}'),
    margin: const EdgeInsets.only(bottom: 8),
    color: learned ? AppColors.completedSurface : null,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  showLanguage ? phrase.languageName : phrase.english,
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  phrase.text,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  phrase.said,
                  style: const TextStyle(
                    fontStyle: FontStyle.italic,
                    color: AppColors.ink,
                  ),
                ),
              ],
            ),
          ),
          Checkbox(
            key: ValueKey('phrase-check-${phrase.id}'),
            value: learned,
            onChanged: (v) => PhraseService.setLearned(phrase.id, v ?? false),
          ),
        ],
      ),
    ),
  );
}

/// All the phrases in one language.
class LanguagePage extends StatefulWidget {
  final String languageId;
  final Random? random;
  const LanguagePage({super.key, required this.languageId, this.random});

  @override
  State<LanguagePage> createState() => _LanguagePageState();
}

class _LanguagePageState extends State<LanguagePage> {
  PhraseLanguage? language;
  Set<String> learned = {};

  @override
  void initState() {
    super.initState();
    PhraseService.changes.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    PhraseService.changes.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final b = await PhraseService.book();
    final l = await PhraseService.learnedIds();
    if (!mounted) return;
    setState(() {
      language = b.language(widget.languageId);
      learned = l;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = language;
    return Scaffold(
      appBar: AppBar(title: Text(l?.name ?? '')),
      body: l == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
              children: [
                Text(
                  l.ownName,
                  key: const ValueKey('language-own-name'),
                  style: const TextStyle(
                    fontSize: 34,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  '${l.script} script · ${l.where}',
                  style: const TextStyle(color: AppColors.muted),
                ),
                const SizedBox(height: 10),
                Text(l.fact, style: const TextStyle(height: 1.4)),
                const SizedBox(height: 14),
                FilledButton.tonalIcon(
                  key: const ValueKey('language-practice'),
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => PracticePage(
                        phrases: l.phrases,
                        random: widget.random,
                      ),
                    ),
                  ),
                  icon: const Icon(Icons.style_outlined),
                  label: Text('Practise ${l.name}'),
                ),
                const SizedBox(height: 14),
                for (final p in l.phrases)
                  PhraseTile(phrase: p, learned: learned.contains(p.id)),
                const SizedBox(height: 16),
                _FirstWordsNote(language: l.name),
              ],
            ),
    );
  }
}

/// Flashcards: see the English, try to remember, then reveal.
class PracticePage extends StatefulWidget {
  final List<Phrase> phrases;
  final Random? random;
  final int rounds;
  const PracticePage({
    super.key,
    required this.phrases,
    this.random,
    this.rounds = 8,
  });

  @override
  State<PracticePage> createState() => _PracticePageState();
}

class _PracticePageState extends State<PracticePage> {
  late List<Phrase> deck = _deal();
  int index = 0;
  bool revealed = false;
  int known = 0;

  List<Phrase> _deal() => ([
    ...widget.phrases,
  ]..shuffle(widget.random ?? Random())).take(widget.rounds).toList();

  Future<void> _answer(bool knew) async {
    final p = deck[index];
    if (knew) {
      known++;
      await PhraseService.setLearned(p.id, true);
    }
    if (!mounted) return;
    setState(() {
      index++;
      revealed = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final done = index >= deck.length;
    return Scaffold(
      appBar: AppBar(title: const Text('Practice')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: done ? _summary() : _card(deck[index]),
        ),
      ),
    );
  }

  Widget _summary() => Column(
    key: const ValueKey('practice-done'),
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      const Icon(Icons.celebration_outlined, size: 56),
      const SizedBox(height: 12),
      Text(
        known == 0
            ? 'Good practice!'
            : 'You knew $known ${known == 1 ? 'phrase' : 'phrases'}',
        style: Theme.of(context).textTheme.headlineSmall,
        textAlign: TextAlign.center,
      ),
      const SizedBox(height: 6),
      const Text(
        'Every phrase you know is in your phrase book.',
        style: TextStyle(color: AppColors.muted),
        textAlign: TextAlign.center,
      ),
      const SizedBox(height: 20),
      FilledButton(
        key: const ValueKey('practice-again'),
        onPressed: () => setState(() {
          deck = _deal();
          index = 0;
          known = 0;
          revealed = false;
        }),
        child: const Text('Practise again'),
      ),
    ],
  );

  Widget _card(Phrase p) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      LinearProgressIndicator(value: index / deck.length),
      const SizedBox(height: 24),
      Expanded(
        child: Card(
          key: const ValueKey('practice-card'),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'How do you say',
                  style: const TextStyle(color: AppColors.muted),
                ),
                const SizedBox(height: 6),
                Text(
                  '"${p.english}"',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  'in ${p.languageName}?',
                  style: const TextStyle(color: AppColors.muted),
                ),
                const SizedBox(height: 28),
                if (revealed) ...[
                  Text(
                    p.text,
                    key: const ValueKey('practice-answer'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    p.said,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 18,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ] else
                  OutlinedButton(
                    key: const ValueKey('practice-reveal'),
                    onPressed: () => setState(() => revealed = true),
                    child: const Text('Show me'),
                  ),
              ],
            ),
          ),
        ),
      ),
      const SizedBox(height: 16),
      if (revealed)
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                key: const ValueKey('practice-again-later'),
                onPressed: () => _answer(false),
                child: const Text('Still learning'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton(
                key: const ValueKey('practice-knew'),
                onPressed: () => _answer(true),
                child: const Text('I knew it'),
              ),
            ),
          ],
        ),
    ],
  );
}

/// Sets expectations: testers asked whether there is more to learn here.
/// These are first words, a taste of the language, not a full course.
class _FirstWordsNote extends StatelessWidget {
  final String language;
  const _FirstWordsNote({required this.language});

  @override
  Widget build(BuildContext context) => Container(
    key: const ValueKey('language-first-words'),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: AppColors.accentSurface,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.school_outlined, color: AppColors.primary),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Your first words in $language',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              Text(
                'Enough to say hello and be polite. If $language clicks, '
                'keep going with a class, a friend who speaks it or a '
                'language app.',
                style: const TextStyle(height: 1.4),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
