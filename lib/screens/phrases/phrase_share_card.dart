import 'package:flutter/material.dart';

import '../../models/phrase.dart';
import '../../models/share_branding_config.dart';
import '../../models/share_highlight.dart';
import '../../widgets/share_kit.dart';

/// The phrases you know, ready for a card.
class PhraseLog {
  final PhraseBook book;
  final Set<String> learned;
  const PhraseLog(this.book, this.learned);

  List<PhraseLanguage> get languages => book.started(learned);

  String shareText({String appName = 'TriJar'}) {
    final n = languages.length;
    return "I've learned ${learned.length} "
        '${learned.length == 1 ? 'phrase' : 'phrases'} in $n Indian '
        '${n == 1 ? 'language' : 'languages'}. Made with $appName.';
  }
}

/// The card: "hello" in every language you've started, in its own script.
class PhraseLogCard extends StatelessWidget {
  final PhraseLog log;
  final ShareCardFormat format;
  final ShareBrandingConfig branding;
  const PhraseLogCard({
    super.key,
    required this.log,
    this.format = ShareCardFormat.story,
    this.branding = const ShareBrandingConfig(),
  });

  @override
  Widget build(BuildContext context) {
    final langs = log.languages;
    final scripts = {for (final l in langs) l.script}.length;
    return VisualShareCard(
      format: format,
      branding: branding,
      theme: ShareTheme.phrases,
      title: 'My Languages',
      subtitle: 'Saying hello across India',
      ratio: log.book.phrases.isEmpty
          ? 0
          : log.learned.length / log.book.phrases.length,
      ringTitle: langs.isEmpty
          ? 'Ready to say hello'
          : '${langs.length} ${langs.length == 1 ? 'language' : 'languages'}',
      ringDetail:
          '${log.learned.length} ${log.learned.length == 1 ? 'phrase' : 'phrases'} learned',
      hero: (story) => BubbleCloud(
        theme: ShareTheme.phrases,
        max: story ? 14 : 6,
        words: [for (final l in langs) (l.phrases.first.text, l.name)],
      ),
      stats: [
        ShareStat('${log.learned.length}', 'Phrases'),
        ShareStat(
          '${langs.length}',
          langs.length == 1 ? 'Language' : 'Languages',
        ),
        ShareStat('$scripts', scripts == 1 ? 'Script' : 'Scripts'),
      ],
    );
  }
}
